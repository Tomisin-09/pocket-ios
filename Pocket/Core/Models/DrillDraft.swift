import Foundation

/// A drawn drill being written on the shared neck (ADR 0336 D1): the row draft over a drill's content. What
/// only a drill does, a rest and a new subdivision, is below; the slot, the neck and the strip are
/// `NoteRowDraft`'s, the same rules the tab writer uses.
typealias DrillDraft = NoteRowDraft<DrillContent>

/// What a drawn drill holds while it's written (ADR 0336 D1–D5): its notes in order as the shared editor
/// reads them, a rest as `nil`, and how many go to a beat. One note a slot, since a drill plays one at a
/// time (0065 T4): the shared editor's chords, ✕s and lead-ins have nowhere to go in a `FretNote`, so the
/// rules here keep them out. A bend and vibrato do (D6, `FretNote+Marks`).
///
/// It's the editor's side of a `FretboardDrill`. `init(drill:legato:beatsPerBar:)` reads one in and
/// `FretboardDrill.drawn(_:legato:beatsPerBar:)` writes one back. Pure and SwiftUI-free.
struct DrillContent: NoteRowContent {
    var labels: [PieceLabel?]
    var notesPerBeat: Int

    init(labels: [PieceLabel?] = [], notesPerBeat: Int = 1) {
        self.labels = labels
        self.notesPerBeat = max(1, notesPerBeat)
        self = normalised
    }

    var count: Int { labels.count }

    /// The rules: a slot is one plain note or a rest, and a join that no longer fits is dropped, as Name the
    /// notes tidies (`NeckJoin.tidied`).
    var normalised: DrillContent {
        var copy = self
        copy.notesPerBeat = max(1, notesPerBeat)
        copy.labels = NeckJoin.tidied(labels.map(Self.oneNote))
        return copy
    }

    func inserting(_ label: PieceLabel?, at index: Int) -> DrillContent {
        var copy = self
        copy.labels.insert(label, at: min(max(index, 0), count))
        copy.dropJoin(at: min(max(index, 0), count) + 1)
        return copy.normalised
    }

    func removing(at index: Int) -> DrillContent {
        guard labels.indices.contains(index) else { return self }
        var copy = self
        copy.labels.remove(at: index)
        copy.dropJoin(at: index)
        return copy.normalised
    }

    /// A slot as a drill can hold it: one note on the neck, with its bend and vibrato but no ✕s and no
    /// lead-in, keeping its join; or a rest. A name given by ear has no string and fret, so it's a rest here.
    private static func oneNote(_ label: PieceLabel?) -> PieceLabel? {
        guard case .fretted(let notes, _, let into) = label, var note = notes.first else { return nil }
        note.leadIn = nil
        return .fretted([note], into: into)
    }

    private mutating func dropJoin(at index: Int) {
        guard labels.indices.contains(index), case .fretted(let notes, let muted, _?) = labels[index] else { return }
        labels[index] = .fretted(notes, muted: muted, into: nil)
    }
}

// MARK: - What only a drill does

extension NoteRowDraft where Content == DrillContent {
    /// *Rest*: a rest at the +, or over the picked note, moving on as placing does (ADR 0336 D2).
    mutating func rest() {
        awaitingStart = nil
        if let note = selected {
            replace(note, with: nil)
        } else {
            insert(nil)
        }
    }

    /// A new subdivision **keeps the notes** (ADR 0336 D4): the same notes in the same order, each with the
    /// new length. Where the writer is stays put.
    mutating func setNotesPerBeat(_ perBeat: Int) {
        change { content in
            var regridded = content
            regridded.notesPerBeat = perBeat
            return regridded
        }
    }

    /// The draft as a step of the history: the notes and the subdivision, and the note picked, or the end.
    var step: DrillStep { DrillStep(content: content, active: selected ?? count) }

    /// A step put back: on the note it changed, else the + at the end.
    mutating func restore(_ step: DrillStep) {
        change { _ in step.content }
        land(on: step.active)
    }
}

/// One step of Draw your own's history (ADR 0336 D2): the notes and the subdivision, so a new subdivision
/// comes back as one step, and where the editor was.
struct DrillStep: EditStep {
    var content: DrillContent
    var active: Int

    func changes(_ other: DrillStep) -> Bool { content != other.content }

    func landing(from current: DrillStep) -> Int {
        let now = current.content.labels
        let then = content.labels
        let shared = min(now.count, then.count)
        let differing = (0..<shared).first { now[$0] != then[$0] } ?? (now.count == then.count ? nil : shared)
        if let differing, differing < then.count { return differing }
        return min(active, then.count)
    }
}

// MARK: - Reading a drill in, writing it back

extension DrillContent {
    /// A stored drill as the editor reads it (ADR 0336 D3, D5).
    ///
    /// - **The padding comes off.** A drawn run is stored in whole bars, and the rests that only finish
    ///   the last bar aren't notes anyone wrote, so they're trimmed and the + sits after the last note. A
    ///   silent bar at the end stays, as rests; a drill with no notes at all opens empty.
    /// - **Joins become `Into it`'s.** A hammer-on or pull-off is a legato join, a slide a slide, and a
    ///   note picked on purpose has none. In a Legato drill the automatic joins (0251 D1) are read in too,
    ///   so they show as the starting point.
    /// - **A bend and vibrato come with the note** (D6), as `FretNote.fretted` reads them.
    init(drill: FretboardDrill, legato: Bool, beatsPerBar: Int) {
        let played = legato ? drill.withLegatoJoins() : drill
        let notes = Self.trimmingPadding(played.notes, perBar: max(1, drill.notesPerBeat) * max(1, beatsPerBar))
        let labels: [PieceLabel?] = notes.map { slot in
            slot.map { note in
                .fretted([note.fretted], into: Self.join(for: note.technique))
            }
        }
        self.init(labels: labels, notesPerBeat: drill.notesPerBeat)
    }

    /// The notes as a drill stores them (ADR 0336 D5). A legato join is a hammer-on going up or a pull-off
    /// coming down, worked out again from the frets on every write so it can't disagree with them. In a
    /// Legato drill a join the automatic rule would make anyway is stored as none, so the rule keeps it,
    /// and a note it would join but the player picked is stored as `.pick`, which the rule leaves alone.
    /// A bend and vibrato are written as keys of their own (D6), only when the note has them. A release
    /// *join* has nowhere to go in a drill and isn't offered (`NeckEditorParts.releaseJoins`); a bend let
    /// down is the bent note's own `release`.
    func notes(legato: Bool) -> [FretNote?] {
        let plain: [PieceLabel?] = labels.map { label in
            label.map { .fretted($0.frettedNotes, into: nil) }
        }
        return labels.indices.map { index in
            guard case .fretted(let notes, _, let into)? = labels[index], let note = notes.first else { return nil }
            let automatic = legato && NeckJoin.direction(into: index, of: plain) != nil
            let technique: FretTechnique?
            switch into {
            case .legato?:
                technique = automatic ? nil : NeckJoin.direction(into: index, of: labels).map {
                    $0 == .upward ? .hammerOn : .pullOff
                }
            case .slide?:
                technique = .slide
            case .release?, nil:
                technique = automatic ? .pick : nil
            }
            return FretNote(string: note.string, fret: note.fret, technique: technique).marked(like: note)
        }
    }

    /// How a stored technique reads as a join into the note.
    private static func join(for technique: FretTechnique?) -> Join? {
        switch technique {
        case .hammerOn?, .pullOff?: return .legato
        case .slide?: return .slide
        case .pick?, nil: return nil
        }
    }

    /// The notes without the rests that only finish the last bar, so writing them back pads to exactly the
    /// bars there were: opening a drill never changes what it plays. A silent bar written on purpose stays,
    /// as rests up to the last bar. With no notes at all, nothing.
    static func trimmingPadding(_ notes: [FretNote?], perBar: Int) -> [FretNote?] {
        guard let last = notes.lastIndex(where: { $0 != nil }) else { return [] }
        let perBar = max(1, perBar)
        // At least one slot of the last bar, or the bars written back would be one fewer.
        let bars = (notes.count + perBar - 1) / perBar
        let keep = max(last + 1, (bars - 1) * perBar + 1)
        return Array(notes.prefix(min(keep, notes.count)))
    }
}

extension FretboardDrill {
    /// The drill with the editor's notes and subdivision written in, its strings, root, tuning and version
    /// kept (ADR 0336 D3). **Stored in whole bars**: a last bar left part-full is finished with rests, so
    /// every pass starts on beat 1, as every drawn run always has. With no notes it's one empty bar, as a
    /// new drawing starts.
    func drawn(_ content: DrillContent, legato: Bool, beatsPerBar: Int) -> FretboardDrill {
        FretboardDrill(notesPerBeat: content.notesPerBeat, notes: content.notes(legato: legato),
                       stringCount: stringCount, rootPitchClass: rootPitchClass, openMidi: openMidi, version: version)
            .paddedToWholeBars(beatsPerBar: beatsPerBar)
    }

    /// The strings the shared neck draws for this drill, highest first: its stamped tuning, else bass standard
    /// for a four-string drill and guitar standard otherwise, so the count always matches `stringCount`.
    var editorOpenMidi: [Int] {
        if let openMidi, openMidi.count == stringCount { return openMidi }
        if stringCount == Instrument.bass.stringCount { return Instrument.bass.engineOpenMidi }
        return Self.guitarOpenMidi
    }

    /// The drill finished with rests to a whole number of bars, one at least. Copies `self`, so the
    /// transient render fields survive.
    func paddedToWholeBars(beatsPerBar: Int) -> FretboardDrill {
        let perBar = max(1, notesPerBeat) * max(1, beatsPerBar)
        let bars = max(1, (notes.count + perBar - 1) / perBar)
        var padded = self
        padded.notes += Array(repeating: nil, count: bars * perBar - notes.count)
        return padded
    }

    /// The drill under a new meter **keeping its notes** (ADR 0336 D4): the old last bar's padding comes
    /// off and the new one's goes on, so nothing is dropped and the run stays whole bars.
    func rebarred(from oldBeatsPerBar: Int, to newBeatsPerBar: Int) -> FretboardDrill {
        var trimmed = self
        trimmed.notes = DrillContent.trimmingPadding(notes, perBar: max(1, notesPerBeat) * max(1, oldBeatsPerBar))
        return trimmed.paddedToWholeBars(beatsPerBar: newBeatsPerBar)
    }
}
