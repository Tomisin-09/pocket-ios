import Foundation

/// The neck the quizzes' notes sit on (ADR 0378 D6): the strings' open notes, the highest string first as
/// everywhere in the app, and frets 0 to 12, which keeps the guitar inside its recording, E2 to E5. Only
/// the guitar's is used. Its rules read the strings' open notes rather than knowing the guitar's, so a
/// four-string bass would be another value of this, not other rules.
struct QuizNeck: Equatable, Sendable {
    /// High string first.
    let openMidi: [Int]

    static let guitar = QuizNeck(openMidi: ChordVoicing.openMidi)
    static let frets = 0...12

    var strings: Range<Int> { openMidi.indices }

    /// The note a spot sounds, in MIDI; `nil` off the strings or past the 12th fret.
    func midi(_ spot: NeckSpot) -> Int? {
        guard strings.contains(spot.string), Self.frets.contains(spot.fret) else { return nil }
        return openMidi[spot.string] + spot.fret
    }

    /// Where `string` sounds `midi`; `nil` when that's not between its open note and its 12th fret.
    func spot(of midi: Int, on string: Int) -> NeckSpot? {
        guard strings.contains(string) else { return nil }
        let spot = NeckSpot(string: string, fret: midi - openMidi[string])
        return Self.frets.contains(spot.fret) ? spot : nil
    }

    /// Where a note goes beside `other`: on another string, as near its fret as it can be, then on the
    /// higher string.
    func spot(of midi: Int, beside other: NeckSpot) -> NeckSpot? {
        strings.filter { $0 != other.string }
            .compactMap { spot(of: midi, on: $0) }
            .min { (abs($0.fret - other.fret), $0.string) < (abs($1.fret - other.fret), $1.string) }
    }

    /// Two notes as a hand plays them: the lower on a lower string, as few frets apart as they can be, then
    /// as near the nut. `nil` when no two strings hold them.
    func pair(lower: Int, upper: Int) -> (lower: NeckSpot, upper: NeckSpot)? {
        let pairs = strings.flatMap { low in
            strings.filter { $0 < low }.compactMap { high -> (lower: NeckSpot, upper: NeckSpot)? in
                guard let bottom = spot(of: lower, on: low), let top = spot(of: upper, on: high) else { return nil }
                return (bottom, top)
            }
        }
        return pairs.min { first, second in
            (abs(first.lower.fret - first.upper.fret), max(first.lower.fret, first.upper.fret), first.lower.string)
                < (abs(second.lower.fret - second.upper.fret), max(second.lower.fret, second.upper.fret),
                   second.lower.string)
        }
    }

    /// Whether going from one string to the other crosses a pair of neighbouring strings that aren't a 4th
    /// apart: on the guitar, the G and B, where a shape moves up a fret (D4's explanation for Two notes).
    func crossesTheOddStep(_ first: Int, _ second: Int) -> Bool {
        let high = min(first, second), low = max(first, second)
        guard strings.contains(high), strings.contains(low) else { return false }
        return (high..<low).contains { openMidi[$0] - openMidi[$0 + 1] != 5 }
    }
}
