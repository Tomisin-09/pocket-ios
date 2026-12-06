import Foundation

/// What Draw your own's row draws for its rhythm (ADR 0341 D2, D3): where the bar lines fall, which notes
/// are beamed together, where a triplet's 3 goes, and how short the last bar is. Just enough to read the
/// rhythm under the chips; not an engraver. Pure and SwiftUI-free, so the rules are unit-tested.
struct DrillRowRhythm: Equatable, Sendable {
    /// Each slot's length in twelfths of a beat.
    let lengths: [Int]
    /// Which slots are notes; a rest has no stem and breaks a beam.
    let isNote: [Bool]
    /// Twelfths in a bar.
    let bar: Int
    /// Where each slot starts, in twelfths, with the end of the run after the last.
    let starts: [Int]

    init(lengths: [Int], isNote: [Bool], beatsPerBar: Int) {
        self.lengths = lengths
        self.isNote = lengths.indices.map { isNote.indices.contains($0) && isNote[$0] }
        self.bar = NoteLength.twelfthsPerBeat * max(1, beatsPerBar)
        var starts = [0]
        for length in lengths { starts.append(starts[starts.count - 1] + length) }
        self.starts = starts
    }

    /// The run's length in twelfths.
    var total: Int { starts[starts.count - 1] }

    /// Whether a bar line goes before slot `index` (`lengths.count` is the end, where the + is): when the
    /// slot starts in a later bar than the slot before it. A note that runs over a bar line isn't split; the
    /// line falls before the first slot that starts past it.
    func barLine(before index: Int) -> Bool {
        guard index > 0, starts.indices.contains(index) else { return false }
        return starts[index] / bar > starts[index - 1] / bar
    }

    /// Whether slot `index` and the slot after it share a beam: both notes shorter than a beat, in the same
    /// beat.
    func beamed(_ index: Int) -> Bool {
        guard index >= 0, index + 1 < lengths.count, beamable(index), beamable(index + 1) else { return false }
        return beat(of: index) == beat(of: index + 1)
    }

    /// Whether slot `index` and the one after it share a second beam: two sixteenths beamed together.
    func doubleBeamed(_ index: Int) -> Bool {
        beamed(index) && lengths[index] == NoteLength.sixteenth.twelfths
            && lengths[index + 1] == NoteLength.sixteenth.twelfths
    }

    /// Whether slot `index` is a note shorter than a beat that shares a beam with neither neighbour, and so
    /// takes a flag.
    func flagged(_ index: Int) -> Bool {
        beamable(index) && !beamed(index) && !beamed(index - 1)
    }

    /// Whether slot `index` is a note: it has a stem.
    func stemmed(_ index: Int) -> Bool {
        isNote.indices.contains(index) && isNote[index]
    }

    /// Whether the triplet 3 goes under slot `index`: the middle of a beat's three, the triplet that starts
    /// a third of the way in.
    func tripletMark(_ index: Int) -> Bool {
        lengths.indices.contains(index) && lengths[index] == NoteLength.triplet.twelfths
            && starts[index] % NoteLength.twelfthsPerBeat == NoteLength.triplet.twelfths
    }

    /// How many twelfths the last bar is short of full, 0 when it's full or there's nothing.
    var shortOfBar: Int {
        guard total > 0 else { return 0 }
        return (bar - total % bar) % bar
    }

    /// `twelfths` as the header says it: *½ beat*, *1 beat*, *1¾ beats*. A fraction outside quarters and
    /// thirds (a sixteenth and a triplet in one beat) is said in twelfths.
    static func beats(_ twelfths: Int) -> String {
        number(twelfths) + (twelfths > NoteLength.twelfthsPerBeat ? " beats" : " beat")
    }

    /// `twelfths` as a number of beats alone: *½*, *1*, *1¾*, what a rest's chip says under it.
    static func number(_ twelfths: Int) -> String {
        let whole = twelfths / NoteLength.twelfthsPerBeat
        let part = twelfths % NoteLength.twelfthsPerBeat
        let fractions = [3: "¼", 4: "⅓", 6: "½", 8: "⅔", 9: "¾"]
        let fraction: String
        if part == 0 {
            fraction = ""
        } else if let named = fractions[part] {
            fraction = named
        } else {
            fraction = whole > 0 ? " \(part)/12" : "\(part)/12"
        }
        return whole > 0 ? "\(whole)\(fraction)" : fraction
    }

    private func beamable(_ index: Int) -> Bool {
        stemmed(index) && lengths[index] < NoteLength.twelfthsPerBeat
    }

    private func beat(of index: Int) -> Int {
        starts[index] / NoteLength.twelfthsPerBeat
    }
}
