import Foundation

// A chord, a progression and a tab the player keeps, held to their editors' ranges **where they're read** (ADR 0394
// D3), as a drill's own content is (ADR 0356 D7). So the shelf, a preview, a restored backup and the store all read the
// same thing, and the bytes on disk aren't rewritten. Before this a tab with a huge time signature crashed as it was
// decoded, and one with a huge fret crashed My tabs every time it opened: both overflow an addition, which Swift stops
// the app for.

extension DrillContentLimits {
    /// An open string's pitch. The whole MIDI range: a tab carries whatever strings it was written on.
    static let openPitches = 0...127

    /// A tab's strings, whole or not at all: on any others, every fret names the wrong note.
    static func strings(_ openMidi: [Int]) -> [Int]? {
        (1...mostStrings).contains(openMidi.count) && openMidi.allSatisfy(openPitches.contains) ? openMidi : nil
    }
}

extension SavedProgressionPayload {
    /// Each step's bars and the key, held. The chords aren't cut: the builder has no ceiling.
    var held: SavedProgressionPayload {
        var payload = self
        payload.steps = steps.map { step in
            var held = step
            held.bars = step.bars.clamped(to: DrillContentLimits.barsPerStep)
            return held
        }
        payload.tonic = tonic.map(DrillContentLimits.pitchClass)
        return payload
    }
}

extension WrittenTabPayload {
    /// Every note on its strings and on the neck; the strings and the lengths kept whole or not at all.
    var held: WrittenTabPayload {
        typealias Limits = DrillContentLimits
        var payload = self
        payload.openMidi = openMidi.flatMap(Limits.strings)
        let strings = 0...((payload.openMidi?.count ?? Limits.mostStrings) - 1)
        payload.labels = labels.map { $0?.held(on: strings) }
        payload.lengths = lengths.flatMap { $0.allSatisfy(Limits.lengthTwelfths.contains) ? $0 : nil }
        return payload
    }
}

extension PieceLabel {
    /// Notes on the neck held to it: one note a string, as the neck writes them, and a ✕ only on a free string.
    func held(on strings: ClosedRange<Int>) -> PieceLabel {
        guard case let .fretted(notes, muted, join) = self else { return self }
        var taken: Set<Int> = []
        let kept = notes.map { $0.held(on: strings) }.filter { taken.insert($0.string).inserted }
        let dead = muted.filter { strings.contains($0) && !taken.contains($0) }
        return kept.isEmpty && dead.isEmpty ? .muted : .fretted(kept, muted: dead, into: join)
    }
}

extension FrettedNote {
    /// The string and the fret, on the neck. The bend is held by the decoder already.
    func held(on strings: ClosedRange<Int>) -> FrettedNote {
        var note = self
        note.string = string.clamped(to: strings)
        note.fret = fret.clamped(to: DrillContentLimits.frets)
        if note.leadIn?.direction(into: note.fret) == nil { note.leadIn = nil }
        return note
    }
}
