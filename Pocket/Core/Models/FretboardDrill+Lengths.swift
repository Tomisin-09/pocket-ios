import Foundation

/// A drawn note's **length** (ADR 0341 D1): the four the *Length* control offers, in twelfths of a beat,
/// the smallest unit that holds a quarter, an eighth, a triplet eighth and a sixteenth as whole numbers.
/// Nothing longer than a beat: a longer note is a note and a tie (D4). Pure and SwiftUI-free.
enum NoteLength: Int, CaseIterable, Identifiable, Sendable {
    case quarter = 12
    case eighth = 6
    case triplet = 4
    case sixteenth = 3

    /// Twelfths in a beat: every length, and every position in a run with lengths, is counted in these.
    static let twelfthsPerBeat = 12

    var id: Int { rawValue }
    var twelfths: Int { rawValue }

    /// Notes of this length to a beat: the note rate (ADR 0121) a run whose fastest note this is counts
    /// its tempo in.
    var perBeat: Int { Self.twelfthsPerBeat / rawValue }

    /// The length that fills a beat `perBeat` times, or `nil` for a rate outside the four.
    init?(perBeat: Int) {
        guard perBeat > 0, Self.twelfthsPerBeat % perBeat == 0 else { return nil }
        self.init(rawValue: Self.twelfthsPerBeat / perBeat)
    }

    /// What the control and the + chip show: ♩ ♪ 3 ♬, as board 1 draws them.
    var glyph: String {
        switch self {
        case .quarter: "♩"
        case .eighth: "♪"
        case .triplet: "3"
        case .sixteenth: "♬"
        }
    }

    /// The control's word under the glyph.
    var label: String {
        switch self {
        case .quarter: "Quarter"
        case .eighth: "Eighth"
        case .triplet: "Triplet"
        case .sixteenth: "16th"
        }
    }

    /// The length said in a sentence: *a quarter*, *an eighth*, *a triplet*, *a sixteenth*.
    var spoken: String {
        switch self {
        case .quarter: "a quarter"
        case .eighth: "an eighth"
        case .triplet: "a triplet"
        case .sixteenth: "a sixteenth"
        }
    }

    /// The even length a slot has at `perBeat` notes to a beat: 12 ÷ the rate, a twelfth at least. Exact for
    /// the four rates; a rate outside them (only from a decoded blob) rounds down.
    static func twelfths(perBeat: Int) -> Int {
        max(1, twelfthsPerBeat / max(1, perBeat))
    }

    /// The rate of the fastest of the four lengths among `lengths`, or `nil` when none is one of them: given
    /// a run's notes' lengths, the note rate it counts its tempo in (ADR 0341 D6). A length outside the four
    /// is passed over.
    static func fastestRate(of lengths: [Int]) -> Int? {
        lengths.compactMap(NoteLength.init(rawValue:)).map(\.perBeat).max()
    }
}

extension FretboardDrill {
    /// The lengths as stored: `nil` unless they fit the notes (one a slot, a twelfth at least) **and** some
    /// slot differs from the even length, so a run that is even after all is written exactly as before.
    static func storedLengths(_ lengths: [Int]?, count: Int, notesPerBeat: Int) -> [Int]? {
        guard let lengths, lengths.count == count, lengths.allSatisfy({ $0 > 0 }) else { return nil }
        let even = NoteLength.twelfths(perBeat: notesPerBeat)
        return lengths.allSatisfy { $0 == even } ? nil : lengths
    }

    /// The stored lengths when the drill can play by them: one a slot, each a twelfth at least. Otherwise
    /// `nil`, and the run is the even grid, so a list from a newer build or a damaged blob plays evenly
    /// rather than wrongly.
    var unevenLengths: [Int]? {
        guard let lengths, !lengths.isEmpty, lengths.count == notes.count, lengths.allSatisfy({ $0 > 0 }) else {
            return nil
        }
        return lengths
    }

    /// Every slot's length in twelfths: the stored ones, else the even grid's.
    var slotLengths: [Int] {
        unevenLengths ?? Array(repeating: NoteLength.twelfths(perBeat: notesPerBeat), count: notes.count)
    }

    /// The slot sounding `beat` beats in, wrapping, over `lengths` in twelfths. Pure, for
    /// `activeNoteIndex(atBeat:)`.
    static func slot(atBeat beat: Double, lengths: [Int]) -> Int? {
        let total = lengths.reduce(0, +)
        guard total > 0 else { return nil }
        let position = (beat * Double(NoteLength.twelfthsPerBeat)).truncatingRemainder(dividingBy: Double(total))
        var end = 0
        for (index, length) in lengths.enumerated() {
            end += length
            if position < Double(end) { return index }
        }
        return lengths.count - 1
    }

    /// The rests that take a run `total` twelfths long to a whole number of bars of `bar` twelfths, one bar
    /// at least (ADR 0341 D7): first whatever finishes the beat it stopped in, then a quarter rest a beat.
    /// The first can be any length (a sixteenth and a triplet in one beat leave a twelfth), which is why it
    /// is never shown: reading a drill in trims these again (`DrillContent.keptSlots`).
    static func finishingRests(total: Int, bar: Int) -> [Int] {
        let bar = max(1, bar)
        let bars = max(1, (total + bar - 1) / bar)
        var remaining = bars * bar - total
        var rests: [Int] = []
        let toBeat = (NoteLength.twelfthsPerBeat - total % NoteLength.twelfthsPerBeat) % NoteLength.twelfthsPerBeat
        if toBeat > 0, remaining > 0 {
            rests.append(min(toBeat, remaining))
            remaining -= rests[0]
        }
        while remaining > 0 {
            let rest = min(NoteLength.twelfthsPerBeat, remaining)
            rests.append(rest)
            remaining -= rest
        }
        return rests
    }
}
