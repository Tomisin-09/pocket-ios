import Foundation

/// Hear the gap (ADR 0378 D2): two notes play, and which interval they are. Going up or together the lower
/// note comes first, going down the higher; both ways mixes the two.
struct GapQuestion: Equatable, Codable, Sendable {
    enum Direction: String, Codable, Sendable {
        case ascending, descending, together
    }

    let interval: Int
    let direction: Direction
    /// The note played first, in MIDI.
    let first: Int
    /// The answers offered, rising.
    let choices: [Int]

    /// Where the first note is taken from, as the mockup took it: A2 to A3 going up or together, A3 to E4
    /// going down, so either note stays inside the recording (D6).
    static let firstNotesUp = 45...57
    static let firstNotesDown = 57...64

    func isRight(_ pick: Int) -> Bool { pick == interval }

    /// What asks, and what *Hear it* plays.
    var sound: GuitarPhrase { Self.sound(interval, from: first, direction) }

    /// *Hear yours*: the interval picked, from the same note, the same way.
    func sound(ofPick pick: Int) -> GuitarPhrase { Self.sound(pick, from: first, direction) }

    private static func sound(_ interval: Int, from first: Int, _ direction: Direction) -> GuitarPhrase {
        let lower = direction == .descending ? first - interval : first
        guard let notes = QuizNeck.guitar.pair(lower: lower, upper: lower + interval) else { return GuitarPhrase() }
        switch direction {
        case .ascending: return .interval(notes.lower, notes.upper)
        case .descending: return .interval(notes.upper, notes.lower)
        case .together: return .interval(notes.lower, notes.upper, together: true)
        }
    }

    /// The shape the answer shows (D4): from a root at the A string's 5th fret, the interval on the same
    /// string where it fits by the 12th, and on the next string up, the D, or the G past a 5th. A bass's
    /// A, D and G are its three lowest strings but one, as the guitar's are, so the shape is the same (D12).
    struct Shape: Equatable, Sendable {
        let root: NeckSpot
        let sameString: NeckSpot?
        let nextString: NeckSpot
    }

    func shape(on neck: QuizNeck) -> Shape {
        let aString = neck.strings.upperBound - 2
        let root = NeckSpot(string: aString, fret: 5)
        let same = root.fret + interval <= QuizNeck.frets.upperBound
            ? NeckSpot(string: aString, fret: root.fret + interval) : nil
        let across = interval <= 7
            ? NeckSpot(string: aString - 1, fret: interval) : NeckSpot(string: aString - 2, fret: interval - 5)
        return Shape(root: root, sameString: same, nextString: across)
    }

    /// An interval picked, never the one just asked while another is picked, played as set: both ways
    /// takes up or down at random. With four or more picked, they are the answers; with fewer, the nearest
    /// of the rest make four.
    static func make(intervals: IntervalSet, plays: GapPlays, previous: GapQuestion?,
                     using generator: inout some RandomNumberGenerator) -> GapQuestion {
        let others = intervals.semitones.filter { $0 != previous?.interval }
        let interval = (others.isEmpty ? intervals.semitones : others).randomElement(using: &generator) ?? 7
        let direction = plays.directions.randomElement(using: &generator) ?? .ascending
        let first = Int.random(in: direction == .descending ? firstNotesDown : firstNotesUp, using: &generator)
        return GapQuestion(interval: interval, direction: direction, first: first,
                           choices: choices(for: interval, from: intervals, using: &generator))
    }

    /// The answers: the intervals picked where they're four or more, otherwise four around the right one.
    static func choices(for interval: Int, from intervals: IntervalSet,
                        using generator: inout some RandomNumberGenerator) -> [Int] {
        intervals.semitones.count >= 4 ? intervals.semitones : intervals.choices(around: interval, using: &generator)
    }
}
