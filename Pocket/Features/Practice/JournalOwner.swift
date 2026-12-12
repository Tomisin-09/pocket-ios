import SwiftData
import SwiftUI

/// What a **session** journal entry is written about (ADR 0143) — a routine *sitting*, not a unit.
///
/// A plain value type rather than a model, because a session has no stored identity in this app and
/// doesn't need one: `PracticeLog.Sitting` derives sittings from the log instead of storing them, and
/// the entry's own `uid` + `createdAt` already are the occurrence. What the entry keeps is a **loose
/// copy** of the routine's id and name and of the units practised, so the reflection outlives every
/// one of them (the rule `PracticeRun` states for `routineUID`).
struct SessionJournalContext {
    let routineUID: UUID
    /// The routine's name as it read at the time — stored raw, including empty. The fallback wording
    /// belongs to whichever surface is displaying it, not to the snapshot.
    let routineName: String
    let units: [SessionUnitRef]

    init(routineUID: UUID, routineName: String, units: [SessionUnitRef]) {
        self.routineUID = routineUID
        self.routineName = routineName
        self.units = units
    }

    /// Build the context from the finished player's stages.
    ///
    /// Rests are dropped (nothing was practised), and so are **songs** — a song has no standalone run
    /// surface to link to (ADR 0069 slice 4 / ADR 0142 J5a), so a song pill could only ever be dead
    /// text. Repeats are **deduped by `uid`**, preserving play order: a routine that opens and closes
    /// on the same warm-up practised it once as far as a reader is concerned.
    ///
    /// Titles come from the **stage**, which is where the empty-name fallbacks ("Exercise", "Loop")
    /// already live, so a pill reads exactly as the block did in the player.
    init(routine: Routine, stages: [RoutineStage]) {
        routineUID = routine.uid
        routineName = routine.name
        var seen = Set<UUID>()
        units = stages.compactMap { stage -> SessionUnitRef? in
            if let exercise = stage.exercise {
                return SessionUnitRef(uid: exercise.uid, title: stage.title, kind: .exercise)
            }
            if let loop = stage.loop {
                return SessionUnitRef(uid: loop.uid, title: stage.title, kind: .loop)
            }
            return nil
        }
        .filter { seen.insert($0.uid).inserted }
    }
}

/// What a journal entry belongs to (ADR 0058 / 0143) — a **loop**, an **exercise**, or a whole
/// **session**. Adapts each owner for the shared `JournalSheet` and `JournalWriter`: the entries it
/// holds, and what a freshly written entry snapshots. Loops snapshot mastery + a song-fraction
/// command tempo; exercises snapshot an absolute command BPM and have no mastery (kept honest per
/// ADR 0058/0039); a session has no single tempo at all and snapshots what was practised instead.
enum JournalOwner {
    case loop(Loop)
    case exercise(Exercise)
    /// A routine sitting (ADR 0143). Unlike the other two this owner has **no journal to read** — it
    /// holds no relationship, so `entries` is always empty. It exists only at the write seam (the
    /// session-complete screen) and is never a `JournalSheet` subject; its entries are read on the
    /// aggregated Journal feed like any other.
    case session(SessionJournalContext)
    /// **No owner at all** (ADR 0155) — a note about practice generally, written from the Journal
    /// space or the Metronome. Like `.session` it holds no relationship and has no journal to read,
    /// so it exists only at the write seam; unlike `.session` it carries no context whatsoever,
    /// because there is none to carry.
    case standalone
    /// A sitting at the **free-play metronome** (ADR 0160). Ownerless like `.standalone` — no
    /// relationship, no journal to read, alive only at the write seam — but unlike it, this one
    /// carries a context, because a click has one: tempo, meter, subdivision and withdrawal, captured
    /// when the composer opened.
    case metronome(MetronomeJournalContext)

    /// Entries newest-first — the order the journal lists them in.
    var entriesByRecent: [JournalEntry] {
        switch self {
        case .loop(let loop): loop.journalByRecent
        case .exercise(let exercise): exercise.journalByRecent
        case .session, .standalone, .metronome: []
        }
    }

    /// All entries (unordered) — used for day-grouping and the empty-state check.
    var entries: [JournalEntry] {
        switch self {
        case .loop(let loop): loop.journal
        case .exercise(let exercise): exercise.journal
        case .session, .standalone, .metronome: []
        }
    }

    var isEmpty: Bool { entries.isEmpty }

    /// What to call the owner in a composer that isn't already on its screen — the compact capture
    /// sheet says which unit the note lands on (ADR 0142). Falls back to the owner's kind rather than
    /// an empty string, matching `JournalTimeline.ownerLabel`'s handling of an unnamed unit.
    ///
    /// **`.standalone` has no honest value here** (ADR 0155 §5) — it is never a name because it is
    /// never a thing. Both callers that can reach one go through `destinationLine` instead, and
    /// `JournalNoteComposer` (which still reads this) is only ever hosted on a run screen, so it never
    /// sees a standalone owner. The fallback is deliberately a *string* and not a
    /// `preconditionFailure`: this repo's standing trade is that a sentence reading oddly is a far
    /// smaller failure than a crash, and a visibly silly "your Journal's Journal" is a fine bug signal
    /// if a future surface ever wires one through by mistake.
    var displayName: String {
        switch self {
        case .loop(let loop): loop.name.isEmpty ? "this loop" : loop.name
        case .exercise(let exercise): exercise.name.isEmpty ? "this exercise" : exercise.name
        case .session(let context): context.routineName.isEmpty ? "this session" : context.routineName
        case .standalone: "your Journal"
        case .metronome: "the Metronome"
        }
    }

    /// One true **whole sentence** about where a new entry lands and what it snapshots — the compact
    /// composer's footer copy.
    ///
    /// A whole sentence rather than ADR 0142's two assembled fragments (`"Saves to \(displayName)'s
    /// Journal, \(snapshotBlurb)."`), because neither fragment has an honest value for an owner that
    /// is not a thing and records nothing: patching them yields "Saves to your Journal's Journal"
    /// (ADR 0155 §5). One caller, so owning the whole sentence costs nothing.
    var destinationLine: String {
        switch self {
        case .loop, .exercise:
            return "Saves to \(displayName)'s Journal, snapshotting where the unit stands right now."
        case .session:
            return "Saves to \(displayName)'s Journal, snapshotting what you practised in this session."
        case .standalone:
            return "Saves straight to your Journal — not attached to any loop or exercise."
        case .metronome:
            return "Saves straight to your Journal, snapshotting the click you're playing to."
        }
    }

    /// **The values this note will actually keep**, in the units the row will later show them in —
    /// `"96 BPM · 16ths"`, `"Command 90%"`, the click, the units practised. `nil` for a standalone
    /// note, which snapshots nothing (ADR 0155 §5).
    ///
    /// `JournalSheet` has previewed this since ADR 0058 and the **compact composer never has**
    /// (ADR 0207 D9) — which is the wrong way round, because the compact one is the door most notes
    /// are written through, and `destinationLine` tells you *where* a note lands without telling you
    /// *what it takes with it*. The manual calls that snapshot "the point of writing where you
    /// played"; a composer that never shows it is asking for trust it could simply demonstrate.
    ///
    /// A plain `String` rather than a view, so both composers render one truth and the wording is
    /// unit-testable without a host.
    var captureSummary: String? {
        switch self {
        case .loop(let loop):
            // The command alone: a loop keeps no rating (ADR 0359 D5), and a note written here gives
            // none; only a Done screen's note records the run's.
            return "Command \(LoopProgressFormat.percentLabel(loop.commandTempo))"
        case .exercise(let exercise):
            return LoopProgressFormat.bpmLabel(exercise.commandTempo,
                                               notesPerBeat: exercise.commandNotesPerBeat)
        case .session(let context):
            // A session snapshots *what was practised*, never a tempo (ADR 0143) — it spans several
            // units at several tempos, and any single number would be a claim about one of them.
            return context.units.isEmpty
                ? "What you practised"
                : context.units.map(\.title).joined(separator: ", ")
        case .metronome(let sitting):
            return sitting.summary
        case .standalone:
            // Not "Nothing": absence is the honest answer and the composer omits the line entirely,
            // rather than drawing a label whose value is a word meaning there isn't one.
            return nil
        }
    }
}

/// The single write path for journal entries (ADR 0058), shared by the Practice run screens.
/// Owner-aware: it builds each entry through the matching `JournalEntry.forLoop`/`forExercise`
/// factory so a loop's song-fraction snapshot and an exercise's absolute-BPM snapshot never
/// cross. Pure of haptics/UI — callers fire feedback — so the trim + attach logic stays testable.
enum JournalWriter {

    /// Add a dated entry to the owner's journal, **snapshotting the owner's context** at the
    /// moment of writing (copied, not referenced, so it stays truthful as the unit improves).
    /// Text is trimmed; an all-whitespace entry is ignored. Returns whether an entry was added.
    ///
    /// `snagUID` makes a loop note **the line of a snag** (ADR 0234 D7): written from a snag on a note in
    /// Name the notes, and shown there when the player comes back to that note.
    ///
    /// `commandMove` is the command move a Done screen is committing with this note (ADR 0348), in the
    /// screen's unit: BPM for an exercise, whole percent for a loop. The note is written **before** the
    /// move lands, so its snapshot is the run as played, and the move is kept beside it. Ignored for an
    /// owner with no command.
    ///
    /// `runRating` is the rating a loop drill's Done screen just gave the run (ADR 0359 D5). A loop
    /// keeps no rating of its own, so a loop note records this one beside the command the run was
    /// played against, and a loop note written anywhere else records none. Ignored for an exercise, whose
    /// note records the rating the Done screen has just stamped on it.
    @discardableResult
    static func add(to owner: JournalOwner, text: String, kind: EntryKind, snagUID: UUID? = nil,
                    commandMove: CommandOffer.Revision? = nil, runRating: Int? = nil,
                    into context: ModelContext) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        switch owner {
        case .loop(let loop):
            let entry = JournalEntry.forLoop(text: trimmed, kind: kind,
                                             masteryAtEntry: runRating,
                                             commandTempoAtEntry: loop.commandTempo)
            context.insert(entry)
            entry.loop = loop
            entry.snagUID = snagUID
            entry.commandTempoMovedTo = commandMove.map { Double($0.value) / 100 }
            // Snapshot the caption beside the relationship (ADR 0151): the link nullifies when the
            // loop is deleted, and an unattributed note is a worse record than none.
            entry.ownerLabelAtEntry = JournalTimeline.ownerLabel(loop: loop, exercise: nil, song: nil)
        case .exercise(let exercise):
            // Snapshot the measured command in absolute BPM — `nil` when un-promoted, so the
            // entry records "not yet measured" rather than a defaulted value (ADR 0058/0039).
            // …and the rhythm it was measured in beside it (ADR 0121), so the number stays readable
            // after the drill's rhythm moves. And the self-rating (ADR 0169): exercises have had a
            // `mastery` since ADR 0072, but this path went on passing `nil` on the strength of a
            // stale comment, so an exercise entry recorded the tempo and dropped the rating while a
            // loop entry kept both.
            let entry = JournalEntry.forExercise(text: trimmed, kind: kind,
                                                 commandBpmAtEntry: exercise.commandTempo,
                                                 commandNotesPerBeatAtEntry: exercise.commandNotesPerBeat,
                                                 masteryAtEntry: exercise.mastery)
            context.insert(entry)
            entry.exercise = exercise
            entry.commandBpmMovedTo = commandMove?.value
            entry.ownerLabelAtEntry = JournalTimeline.ownerLabel(loop: nil, exercise: exercise,
                                                                 song: nil)
        case .session(let session):
            // No relationship to assign — a session entry is owned by loose id copies, so it survives
            // the routine and every unit in it being deleted (ADR 0143). Insert and that's all.
            let entry = JournalEntry.forSession(text: trimmed, kind: kind,
                                                routineUID: session.routineUID,
                                                routineName: session.routineName,
                                                units: session.units)
            context.insert(entry)
        case .standalone:
            // No relationship, no snapshot, no caption — the entry declares its ownerlessness with
            // the stored `isStandalone` flag rather than by *not* having an owner, because absence
            // already means `.orphan` (ADR 0155 §1).
            let entry = JournalEntry.forStandalone(text: trimmed, kind: kind)
            context.insert(entry)
        case .metronome(let sitting):
            // Also no relationship — but unlike `.standalone` there is something to record, and the
            // snapshot arrives already taken: it was pinned when the composer opened rather than read
            // here, because the automator can move the tempo while the sheet is up (ADR 0160 §5).
            let entry = JournalEntry.forMetronome(text: trimmed, kind: kind, context: sitting)
            context.insert(entry)
        }
        return true
    }

    /// Edit an existing entry — **text and kind only**. The timestamp and snapshot are immutable
    /// (ADR 0038), so they're never touched. A cleared text leaves the entry unchanged.
    static func update(_ entry: JournalEntry, text: String, kind: EntryKind) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        entry.text = trimmed
        entry.kind = kind
    }

    /// Delete a journal entry from the store.
    static func delete(_ entry: JournalEntry, from context: ModelContext) {
        context.delete(entry)
    }
}
