import SwiftData
import SwiftUI

/// The reusable **ear-training core** for a loop (ADR 0104) — the identity header, the continuous
/// play control, the live tempo adjuster, and Journal note capture. Rendered as a `Form` with no
/// navigation chrome of its own, so it drops into **three** hosts: the standalone
/// `EarTrainingSheet` (from the loop settings sheet), the pushed `EarTrainingScreen` (from the
/// Loops library), and `EarLoopRunView` (an ear-training block inside a routine). Anything every
/// host must do — keeping the screen awake, logging the run — belongs here rather than on one of
/// them; `RampLessRunLog` records what the second of those cost when it didn't.
///
/// Ear training as "the loops, re-surfaced": an away-from-the-guitar exercise — the loop's own audio
/// cycles continuously so the player can **hum or sing it back** and listen again to compare. No
/// stored answer, no verdict (ADR 0070/0094 T2b): the app plays, nothing listens, the player is the
/// judge. Notes save straight to the loop's **Journal** (ADR 0100/0058) tagged 👂 `.ear`.
///
/// The three structural sections live in `LoopModeSections`, shared with `ImproviseView` (ADR 0135),
/// the sibling ramp-less mode: only the copy and the note's `EntryKind` differ between them.
///
/// **Transcribe** (ADR 0374) is the one section ear training has and improvise doesn't: a card that counts a
/// lick on its own sheet (ADR 0225), keeps the pass as the loop's piece, then names what you heard (ADR 0234
/// D1), with the steps *Count · Name · Tab* at its head. The count's state lives here, so its sheets hang off
/// this body's root and its passes outlast the count sheet for the visit.
///
/// **Takes are on here too** (2026-08-06). The original exclusion reasoned that nothing is *played*
/// over an ear block, which is true and beside the point: singing or humming a line back is the one
/// thing you cannot judge while you are doing it, and a take is the only way to hear it afterwards.
/// Nothing about ADR 0070 moves — the app records and says nothing about what it recorded.
struct EarTrainingView: View {
    let loop: Loop
    /// Owned by the **host**, not by this view (ADR 0141): a routine block has to read what the audio
    /// is doing to end on a region boundary rather than mid-phrase, and it can't reach a `@State`
    /// declared here. The standalone sheet holds one just the same, so the two hosts stay symmetric.
    let player: ContinuousLoopPlayer
    /// Also host-owned, for the same reason and following `ImproviseView`: three hosts, and a
    /// controller declared here would be one per host with none of them owning the lifecycle.
    let recorder: RecordingController
    /// The routine block hosting this core, or `nil` for the standalone sheet and the pushed screen.
    /// Deliberately **not defaulted**: it decides which seam logs the run (`RampLessRunLog`), and a
    /// host that could quietly omit it is exactly how the standalone hosts came to log nothing.
    let routineContext: RoutineRunContext?
    /// The note being written, host-owned too: the host is what's left, and asks first (ADR 0400).
    @Binding var note: String
    /// The note to open Name the notes at on arrival, once (ADR 0234 D7); `nil` opens nothing.
    var namingAt: Int?
    @Environment(\.modelContext) private var modelContext
    /// Latch for `namingAt`: a return from the sheet re-fires `.onAppear`.
    @State private var openedNaming = false
    @State private var showingTakes = false
    /// The saved piece's **Versions** (ADR 0233), presented from this body's root, never from a row.
    @State private var showingVersions = false
    /// *Watch it on the neck* (ADR 0254), from the Transcribe card, presented from this body's root too.
    @State private var showingWatch = false
    /// Set by Name the notes' all-named banner (ADR 0373 D6): Watch opens once the naming sheet has gone,
    /// so only one sheet is ever up at a time.
    @State private var watchAfterNaming = false
    /// The count's own sheet (ADR 0374 D4), from the card's *Count the notes* or *Count again*.
    @State private var showingCount = false
    /// Count the notes (ADR 0225). Held here rather than in its sheet so the passes outlast it for the visit
    /// (ADR 0374 D5), and so the sheets can sit at this body's root, never on a row.
    @State private var counting: CountTheNotesModel
    /// *Count the new part* (ADR 0376 D3): the count sheet on a part the loop has grown by, while it's up.
    @State private var countingNewPart: CountTheNotesModel?
    /// The last part counted, kept for the visit so its passes outlast its sheet too, until the part changes.
    @State private var lastNewPart: CountTheNotesModel?
    /// What the last *Take them out* took (ADR 0376 D6), said on the card until you leave.
    @State private var trimmedLine: String?
    /// A trim whose save failed (ADR 0318): the alert offers to try again.
    @State private var trimFailed = false

    init(loop: Loop, player: ContinuousLoopPlayer, recorder: RecordingController,
         routineContext: RoutineRunContext?, note: Binding<String>, namingAt: Int? = nil) {
        self.loop = loop
        self.player = player
        self.recorder = recorder
        self.routineContext = routineContext
        _note = note
        self.namingAt = namingAt
        _counting = State(initialValue: CountTheNotesModel(loop: loop))
    }

    /// The key you're hearing (ADR 0305 D3): the recording's, moved by the song's shift and the player's.
    private var heard: HeardKey {
        HeardKey(recording: loop.song?.musicalKey ?? .unknown, shift: player.keyShift, song: player.songShift)
    }

    var body: some View {
        KeyboardFollowingScroll {
            Form {
                Section { LoopModeIdentityHeader(loop: loop) }
                introSection
                Section {
                    ContinuousLoopControls(player: player,
                                           playingStatus: "Looping — hum or sing along",
                                           recorder: recorder,
                                           onStopped: finishTake,
                                           takeCount: loop.recordings.count,
                                           bedNoun: "loop",
                                           onOpenTakes: openTakes,
                                           recordingKey: loop.song?.musicalKey ?? .unknown)
                }
                // Straight under the loop, above the Transcribe card: a thought about what you heard is the
                // quick thing, and it shouldn't sit below the counting and naming.
                JournalNoteComposer(owner: .loop(loop), kind: .ear,
                                    header: "Note what you hear",
                                    placeholder: "What did you hear? "
                                        + "(e.g. starts on the b3, descending run)",
                                    draft: $note)
                TranscribeSection(loop: loop, counting: counting, spelling: counting.spelling,
                                  onCount: { showingCount = true }, onEdit: { note in
                    stopForNaming()
                    counting.nameSaved(at: note, hearing: heard)
                }, onCountNewPart: countNewPart, onTrim: trimPiece, trimmedLine: trimmedLine,
                                  onVersions: { showingVersions = true }, onWatch: PieceNeck.canWatch(loop) ? {
                    // Quiet first, as for naming: the sheet plays the loop itself.
                    stopForNaming()
                    showingWatch = true
                } : nil, heard: heard)
            }
            .readableRows()
        }
        .onAppear {
            // The lock screen's stop finishes the take before the bed stops, as ■ does (ADR 0304).
            player.onRemoteStop = finishTake
            if let namingAt, !openedNaming {
                openedNaming = true
                counting.nameSaved(at: namingAt)
            }
        }
        .onDisappear {
            finishTake()     // before the bed stops — see `ContinuousLoopControls`' stop branch
            player.onRemoteStop = nil       // the hook holds this screen; the player mustn't
            player.stop()
        }
        .endsTakeOnInterruption(finishTake)
        .reportsUnsavedTake(recorder)
        // A take that ends while the loop plays on brings it back up, and so do headphones going in (ADR 0414 D1). Here,
        // not on the form's row, which hears nothing once it's scrolled away.
        .onChange(of: recorder.backingGain) { _, gain in player.setSongDuck(gain) }
        .sheet(isPresented: $showingTakes) {
            TakesSheet(owner: .loop(loop, .ear), onDelete: deleteTake)
        }
        // Versions presents Name the notes and Watch for a version's card itself (ADR 0375), quiet first.
        .sheet(isPresented: $showingVersions) {
            PieceVersionsSheet(loop: loop, spelling: counting.spelling,
                               naming: VersionNaming(counting: counting, player: player), quiet: stopForNaming)
        }
        .sheet(isPresented: $showingWatch) {
            WatchOnNeckSheet(loop: loop)
        }
        // The count (ADR 0374 D4). Cancel leaves the loop as it was; Save stops it, the take finished first,
        // since naming is next and needs quiet (D5).
        .sheet(isPresented: $showingCount) {
            CountTheNotesSheet(model: counting, player: player, togglePlay: {
                LoopTransport.toggle(player, recorder: recorder, onStopped: finishTake)
            }, onSaved: {
                stopForNaming()
                showingCount = false
            })
        }
        // The new part's count (ADR 0376 D3), on the same sheet. The player loops only the part while it's up,
        // and the loop again once it's gone, however it went.
        .sheet(item: $countingNewPart, onDismiss: newPartClosed) { model in
            CountTheNotesSheet(model: model, player: player, togglePlay: {
                LoopTransport.toggle(player, recorder: recorder, onStopped: finishTake)
            }, onSaved: {
                stopForNaming()
                countingNewPart = nil
            })
        }
        .saveFailedAlert(isPresented: $trimFailed) {
            if !modelContext.saveOrLog() { trimFailed = true }
        }
        // The count follows the loop from here, not from its sheet (D6), so a loop started before the sheet
        // opens counts from the right pass.
        .onChange(of: player.isPlaying) { _, playing in
            if playing { counting.loopStarted() } else { counting.loopStopped() }
            if playing { countingNewPart?.loopStarted() } else { countingNewPart?.loopStopped() }
        }
        .sheet(item: Bindable(counting).naming, onDismiss: namingClosed) { request in
            // Spelled for the key the sheet's request was made in (ADR 0305 D3), which the player still plays.
            let spelling = request.shifted.map(counting.spelling(hearing:)) ?? counting.spelling
            NameTheNotesSheet(request: request, loop: loop, player: player, spelling: spelling,
                              onWatch: { watchAfterNaming = true },
                              onDone: { counting.finishNaming(request, result: $0, context: modelContext) })
        }
        // On the shared core, so all three hosts get it once (ADR 0050). Humming along is exactly the
        // hands-free practice the setting exists for, and this screen had never asked.
        .keepAwakeDuringPractice()
        .logsRampLessRun(kind: .earLoop, loop: loop, player: player,
                         routineContext: routineContext)
    }

    /// Finalize an in-flight take against *this loop* when the bed stops or the screen exits, so a take
    /// is never left recording after the audio it was hummed over has stopped. Idempotent — the two
    /// seams overlap on purpose.
    private func finishTake() {
        recorder.finishIfRecording(owner: .loop(loop, .ear), context: modelContext)
    }

    /// Relisten, without leaving the loop. **Stops the bed first**: one `RecordingPlayer` and the loop
    /// would otherwise sound at once, and a take of your own humming is unlistenable under the thing
    /// you hummed along to. Finalising first keeps the ordering rule the stop branch states.
    private func openTakes() {
        finishTake()
        player.stop()
        showingTakes = true
    }

    /// Naming needs quiet: stop the loop the way every exit does, the take finalised first, before the
    /// sheet opens (ADR 0225). A slice must never play over the loop it was cut from.
    private func stopForNaming() {
        finishTake()
        player.stop()
    }

    /// *Count the new part* (ADR 0376 D3): quiet first, as for naming, then the player loops the part with its
    /// lead-in, and the sheet opens on it. The same part again keeps its passes from earlier in the visit.
    private func countNewPart(_ part: PieceFit.NewPart) {
        stopForNaming()
        let model = lastNewPart?.part == part ? lastNewPart : CountTheNotesModel(loop: loop, part: part)
        lastNewPart = model
        player.focus(on: part.played)
        countingNewPart = model
    }

    /// The new part's sheet has gone, by Save, Cancel or a swipe: the take finished, and the player loops the
    /// loop again.
    private func newPartClosed() {
        finishTake()
        player.focus(on: nil)
    }

    /// *Take them out* (ADR 0376 D6): the notes outside the loop come off the piece, which is kept whole as an
    /// earlier version, and the card says what came out. A failed save says so (ADR 0318).
    private func trimPiece() {
        guard let removed = loop.trimPieceToLoop() else { return }
        let words = TranscribeCard.trimmed(count: removed, chords: loop.loopType == .chords)
        trimmedLine = words
        haptic(.success)
        AccessibilityNotification.Announcement(words).post()
        if !modelContext.saveOrLog() { trimFailed = true }
    }

    /// The naming sheet has gone: silence, then Watch if its banner asked for it (ADR 0373 D6). The names
    /// were kept before it closed, so Watch opens on them.
    private func namingClosed() {
        player.stop()
        guard watchAfterNaming else { return }
        watchAfterNaming = false
        showingWatch = true
    }

    private func deleteTake(_ take: Recording) {
        try? RecordingStore.delete(fileName: take.fileName)
        modelContext.delete(take)
        modelContext.saveOrLog()
    }

    // MARK: - Intro (hum / sing, away from the guitar)

    /// What the screen is for, pointing at the Transcribe card (ADR 0374 D1).
    private var introSection: some View {
        Section {
            Text(TranscribeCard.intro(for: loop.loopType))
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
        }
    }
}

/// The **standalone** ear-training host — presented from the loop settings sheet (ADR 0104). Wraps
/// `EarTrainingView` in a navigation container with a Done button; the routine block uses
/// `EarLoopRunView` instead.
struct EarTrainingSheet: View {
    let loop: Loop
    @Environment(\.dismiss) private var dismiss
    @MadeOnce private var player: ContinuousLoopPlayer
    @State private var recorder = RecordingController()
    @State private var note = ""

    init(loop: Loop) {
        self.loop = loop
        _player = MadeOnce(wrappedValue: ContinuousLoopPlayer(loop: loop))
    }

    /// Behind the plan (ADR 0256 D3): every route here meets the same wall, and nothing below is built
    /// until the plan is on.
    var body: some View {
        PlanGated(.earTraining, presentation: .modal) { gatedScreen }
    }

    @ViewBuilder private var gatedScreen: some View {
        NavigationStack {
            EarTrainingView(loop: loop, player: player, recorder: recorder,
                            routineContext: nil, note: $note)
                .navigationTitle("Active listening")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        LeaveButton("Done", unsaved: note.hasWords, losing: LeaveWarning.writing) { dismiss() }
                    }
                }
        }
        .pageSheet()
        .sheetHoldsWork(note.hasWords, losing: LeaveWarning.writing)
    }
}

/// The **pushed** ear-training host — what the Loops library navigates to (ADR 0138 G4), and a Journal
/// caption and Home's Jump back in through `LoopModeScreen`. Same core view, same owned player; it
/// differs from `EarTrainingSheet` only in having no modal chrome, since a pushed screen already has a
/// back button.
///
/// **Gated like the sheet** (ADR 0256 D3). It wasn't until ADR 0267: the Loops library only pushes it
/// from inside the gated Practice hub, so nothing showed, but the Journal went free in ADR 0263 and its
/// captions opened this screen for a player without the plan, where 0263 D3 promised the wall.
struct EarTrainingScreen: View {
    let loop: Loop
    /// Open Name the notes at this note once the screen is up: a snag's line in the Journal leads here
    /// (ADR 0234 D7).
    var namingAt: Int?
    @Environment(\.dismiss) private var dismiss
    @MadeOnce private var player: ContinuousLoopPlayer
    @State private var recorder = RecordingController()
    @State private var note = ""

    init(loop: Loop, namingAt: Int? = nil) {
        self.loop = loop
        self.namingAt = namingAt
        _player = MadeOnce(wrappedValue: ContinuousLoopPlayer(loop: loop))
    }

    var body: some View {
        PlanGated(.earTraining) { gatedScreen }
    }

    @ViewBuilder private var gatedScreen: some View {
        EarTrainingView(loop: loop, player: player, recorder: recorder,
                        routineContext: nil, note: $note, namingAt: namingAt)
            .navigationTitle(LoopRunMode.ear.label)
            .navigationBarTitleDisplayMode(.inline)
            .leaveWarningBack(unsaved: note.hasWords, losing: LeaveWarning.writing) { dismiss() }
    }
}

#Preview("Active listening") {
    let song = Song.sample()
    let loop = Loop(name: "Verse riff", start: 0.2, end: 0.35, speed: 0.85, repeats: 4)
    loop.song = song
    loop.loopType = .lick
    loop.commandTempo = 0.85
    loop.tags = ["solo", "bends"]
    return EarTrainingSheet(loop: loop).preferredColorScheme(.dark)
}
