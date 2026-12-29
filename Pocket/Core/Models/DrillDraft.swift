import Foundation

/// A drawn drill being written on the shared neck (ADR 0336 D1): the row draft over a drill's content. What
/// only a drill does, a new subdivision, is below; the slot, the neck and the strip are `NoteRowDraft`'s,
/// and lengths, ties and rests `NoteRowDraft+Rhythm`'s, the same rules the tab writer uses.
typealias DrillDraft = NoteRowDraft<DrillContent>

/// What a drawn drill holds while it's written (ADR 0336 D1–D5): its notes in order as the shared editor
/// reads them, a rest as `nil`, each slot's length and whether it's tied (ADR 0341), and how many go to a
/// beat. One note a slot, since a drill plays one at a time (0065 T4): the shared editor's chords, ✕s and
/// lead-ins have nowhere to go in a `FretNote`, so the rules here keep them out. A bend and vibrato do (D6,
/// `FretNote+Marks`), and so does a slide off the end (ADR 0420 D4).
///
/// It's the editor's side of a `FretboardDrill`. `init(drill:legato:beatsPerBar:)` reads one in and
/// `FretboardDrill.drawn(_:legato:beatsPerBar:)` writes one back. Pure and SwiftUI-free.
struct DrillContent: RhythmicRowContent {
    var labels: [PieceLabel?]
    /// Each slot's length in twelfths of a beat (ADR 0341 D1), rests included, parallel to `labels`.
    var lengths: [Int]
    /// Which slots are held on from the one before (ADR 0341 D4), parallel to `labels`.
    var ties: [Bool]
    /// The rate the tempo is counted in: with notes, the fastest note's (D6); with none, the rate the
    /// drawing was given, so an empty one keeps it.
    var notesPerBeat: Int

    /// Every slot at the even length for `notesPerBeat`, none tied: how every drill before lengths reads.
    init(labels: [PieceLabel?] = [], notesPerBeat: Int = 1) {
        self.init(labels: labels, lengths: nil, ties: nil, notesPerBeat: notesPerBeat)
    }

    /// `lengths` and `ties` parallel to `labels`; either left out is even, or untied, throughout.
    init(labels: [PieceLabel?], lengths: [Int]?, ties: [Bool]?, notesPerBeat: Int = 1) {
        self.labels = labels
        self.notesPerBeat = max(1, notesPerBeat)
        self.lengths = lengths ?? Array(repeating: NoteLength.twelfths(perBeat: self.notesPerBeat), count: labels.count)
        self.ties = ties ?? Array(repeating: false, count: labels.count)
        self = normalised
    }

    var count: Int { labels.count }

    /// The rules: a slot is one plain note or a rest, and a join that no longer fits is dropped, as Name the
    /// notes tidies (`NeckJoin.tidied`). Every slot has a length and a tie flag; a tie stays only where it
    /// can be held (`canTie`), and the rate follows the fastest **note**'s length (ADR 0341 D6). Rests don't
    /// count, so a rest written to finish a bar, which reading a drill back trims, never moves the rate.
    var normalised: DrillContent {
        var copy = self
        copy.labels = NeckJoin.tidied(labels.map(Self.oneNote))
        let even = NoteLength.twelfths(perBeat: max(1, notesPerBeat))
        copy.lengths = copy.labels.indices.map { lengths.indices.contains($0) ? max(1, lengths[$0]) : even }
        copy.ties = copy.labels.indices.map { index in
            ties.indices.contains(index) && ties[index] && Self.canTie(index, of: copy.labels)
        }
        let noted = copy.labels.indices.filter { copy.labels[$0] != nil }.map { copy.lengths[$0] }
        copy.notesPerBeat = NoteLength.fastestRate(of: noted) ?? max(1, notesPerBeat)
        return copy
    }

    /// Whether the note at `index` can be held on from the slot before (ADR 0341 D4): both are notes, on the
    /// same string and fret. Such a note can never have a join into it, since a join needs another fret
    /// (`NeckJoin.Blocker.sameFret`), so a tie and *Into it* never meet. One that slid off isn't held on.
    static func canTie(_ index: Int, of labels: [PieceLabel?]) -> Bool {
        guard index > 0, labels.indices.contains(index),
              let note = labels[index]?.singleNote, let before = labels[index - 1]?.singleNote else { return false }
        return note.string == before.string && note.fret == before.fret && before.slideOff == nil
    }

    /// The note `label` is, as a plain note at its string and fret: what *Tie* at the + holds on. `nil` for a rest,
    /// or one that slid off.
    static func held(_ label: PieceLabel?) -> PieceLabel? {
        guard let note = label?.singleNote, note.slideOff == nil else { return nil }
        return .fretted(string: note.string, fret: note.fret)
    }

    /// Every slot at `twelfths`, and the rate with it, so an empty drawing starts at that rate.
    func withAllLengths(_ twelfths: Int) -> DrillContent {
        var changed = self
        changed.lengths = Array(repeating: max(1, twelfths), count: count)
        changed.notesPerBeat = NoteLength(rawValue: twelfths)?.perBeat ?? notesPerBeat
        return changed
    }

    /// A new slot takes the length of the one before it, or the even length; the editor gives a note placed
    /// at the + the length in hand straight after (`NoteRowDraft.adding(length:_:)`).
    func inserting(_ label: PieceLabel?, at index: Int) -> DrillContent {
        var copy = self
        let position = min(max(index, 0), count)
        let length = lengths.indices.contains(position - 1) ? lengths[position - 1]
                                                            : NoteLength.twelfths(perBeat: notesPerBeat)
        copy.labels.insert(label, at: position)
        copy.lengths.insert(length, at: position)
        copy.ties.insert(false, at: position)
        copy.dropJoin(at: position + 1)
        return copy.normalised
    }

    func removing(at index: Int) -> DrillContent {
        guard labels.indices.contains(index) else { return self }
        var copy = self
        copy.labels.remove(at: index)
        copy.lengths.remove(at: index)
        copy.ties.remove(at: index)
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

    /// The note at `index` loses its join, and its tie, since the note before it is no longer the one it
    /// was joined or tied to.
    private mutating func dropJoin(at index: Int) {
        if ties.indices.contains(index) { ties[index] = false }
        guard labels.indices.contains(index), case .fretted(let notes, let muted, _?) = labels[index] else { return }
        labels[index] = .fretted(notes, muted: muted, into: nil)
    }
}

// MARK: - What only a drill does

extension NoteRowDraft where Content == DrillContent {
    /// A new subdivision **keeps the notes** (ADR 0336 D4): the same notes in the same order, each with the
    /// new length. Where the writer is stays put. *All notes* at the length for `perBeat` (ADR 0341 D1).
    mutating func setNotesPerBeat(_ perBeat: Int) {
        setAllLengths(NoteLength.twelfths(perBeat: perBeat))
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

    /// The first slot that differs, by its note, its length or its tie (ADR 0341), so ↶ on a new length
    /// lands on the note it changed.
    func landing(from current: DrillStep) -> Int {
        let now = current.content
        let then = content
        let shared = min(now.count, then.count)
        let firstDiffering: Int? = (0..<shared).first { now.differs(from: then, at: $0) }
        let differing = firstDiffering ?? (now.count == then.count ? nil : shared)
        if let differing, differing < then.count { return differing }
        return min(active, then.count)
    }
}

private extension DrillContent {
    /// Whether slot `index` differs from `other`'s by its note, its length or its tie.
    func differs(from other: DrillContent, at index: Int) -> Bool {
        if labels[index] != other.labels[index] { return true }
        if lengths[index] != other.lengths[index] { return true }
        return ties[index] != other.ties[index]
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
    /// - **So do its length and its tie** (ADR 0341): an even run reads as every slot at its one length.
    init(drill: FretboardDrill, legato: Bool, beatsPerBar: Int) {
        let played = legato ? drill.withLegatoJoins() : drill
        let lengths = drill.slotLengths
        let kept = drill.unevenLengths == nil
            ? Self.trimmingPadding(played.notes, perBar: max(1, drill.notesPerBeat) * max(1, beatsPerBar)).count
            : Self.keptSlots(played.notes, lengths: lengths, bar: NoteLength.twelfthsPerBeat * max(1, beatsPerBar))
        let notes = Array(played.notes.prefix(kept))
        let labels: [PieceLabel?] = notes.map { slot in
            slot.map { note in
                .fretted([note.fretted], into: Self.join(for: note.technique))
            }
        }
        self.init(labels: labels, lengths: Array(lengths.prefix(kept)), ties: notes.map { $0?.tied == true },
                  notesPerBeat: drill.notesPerBeat)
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
            var written = FretNote(string: note.string, fret: note.fret, technique: technique).marked(like: note)
            if ties.indices.contains(index), ties[index] { written.tied = true }
            return written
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
        Array(notes.prefix(keptSlots(notes, lengths: Array(repeating: 1, count: notes.count), bar: perBar)))
    }

    /// How many slots `trimmingPadding` keeps, for slots of `lengths` in bars `bar` long, in the same unit:
    /// every slot to the last note, and at least the first slot that starts in the last bar, so a silent
    /// bar written on purpose stays and writing back pads to the same bars. With no notes, none.
    static func keptSlots(_ notes: [FretNote?], lengths: [Int], bar: Int) -> Int {
        guard let last = notes.lastIndex(where: { $0 != nil }), lengths.count == notes.count else { return 0 }
        let bar = max(1, bar)
        let total = lengths.reduce(0, +)
        let lastBarStart = max(0, (total + bar - 1) / bar - 1) * bar
        var start = 0
        var firstInLastBar: Int?
        for (index, length) in lengths.enumerated() {
            if start >= lastBarStart { firstInLastBar = index; break }
            start += length
        }
        return min(max(last + 1, (firstInLastBar ?? last) + 1), notes.count)
    }
}

extension FretboardDrill {
    /// The drill with the editor's notes and subdivision written in, its strings, root, tuning and version
    /// kept (ADR 0336 D3). **Stored in whole bars**: a last bar left part-full is finished with rests, so
    /// every pass starts on beat 1, as every drawn run always has. With no notes it's one empty bar, as a
    /// new drawing starts.
    func drawn(_ content: DrillContent, legato: Bool, beatsPerBar: Int) -> FretboardDrill {
        FretboardDrill(notesPerBeat: content.notesPerBeat, notes: content.notes(legato: legato),
                       stringCount: stringCount, rootPitchClass: rootPitchClass, openMidi: openMidi,
                       lengths: content.lengths, version: version)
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
    /// transient render fields survive. A run with lengths is finished in twelfths (ADR 0341 D7,
    /// `finishingRests`); an even one in slots, as it always was.
    func paddedToWholeBars(beatsPerBar: Int) -> FretboardDrill {
        var padded = self
        guard let lengths = unevenLengths else {
            let perBar = max(1, notesPerBeat) * max(1, beatsPerBar)
            let bars = max(1, (notes.count + perBar - 1) / perBar)
            padded.notes += Array(repeating: nil, count: bars * perBar - notes.count)
            return padded
        }
        let bar = NoteLength.twelfthsPerBeat * max(1, beatsPerBar)
        let rests = Self.finishingRests(total: lengths.reduce(0, +), bar: bar)
        padded.notes += Array(repeating: nil, count: rests.count)
        padded.lengths = lengths + rests
        return padded
    }

    /// The drill under a new meter **keeping its notes** (ADR 0336 D4): the old last bar's padding comes
    /// off and the new one's goes on, so nothing is dropped and the run stays whole bars.
    func rebarred(from oldBeatsPerBar: Int, to newBeatsPerBar: Int) -> FretboardDrill {
        var trimmed = self
        if let lengths = unevenLengths {
            let kept = DrillContent.keptSlots(notes, lengths: lengths,
                                              bar: NoteLength.twelfthsPerBeat * max(1, oldBeatsPerBar))
            trimmed.notes = Array(notes.prefix(kept))
            trimmed.lengths = Self.storedLengths(Array(lengths.prefix(kept)), count: kept, notesPerBeat: notesPerBeat)
        } else {
            trimmed.notes = DrillContent.trimmingPadding(notes, perBar: max(1, notesPerBeat) * max(1, oldBeatsPerBar))
        }
        return trimmed.paddedToWholeBars(beatsPerBar: newBeatsPerBar)
    }
}
