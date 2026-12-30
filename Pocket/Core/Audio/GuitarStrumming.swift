import Foundation

/// How the guitar strums (ADR 0362 D3, D4), as Tomisin approved it by ear in `comparisons/guitar/05` and
/// `guitar-mutes/05`, and how it picks (ADR 0431 D2): the notes a chord's shape gives each string, which strings a stroke
/// crosses, in what order and how far apart, how loud, and how fast a string stops. Pure.
enum GuitarStrumming {

    /// A down-strum crosses every string the shape sounds, low to high, this far apart.
    static let downGap = 0.011
    /// An up-strum crosses the top three, high to low, this far apart.
    static let upGap = 0.009
    static let upStrings = 3
    /// An up-strum's level against a down-strum's: 6 dB quieter.
    static let upGain = decibels(-6)
    /// What a rhythm of up-strums alone is turned up by, to sit about as loud as the others (ADR 0362 D2).
    static let upsAloneGain = decibels(9)
    /// The chord without its bass, low to high, this far apart.
    static let upperGap = 0.008
    /// The top three plucked together, as near as fingers do.
    static let pluckGap = 0.002
    static let pluckStrings = 3
    /// Three strings together, and one alone, against the six of a down-strum.
    static let pluckGain = decibels(3)
    static let oneStringGain = decibels(4.8)
    /// A string struck again, or one a new stroke leaves out, stops over this long.
    static let restrikeSeconds = 0.025
    /// A muted strum, an empty bar or a stop stops the strings over this long: the hand lands on them.
    static let handStopSeconds = 0.06
    /// A muted strum crosses the strings faster: all of them down, the top four up.
    static let mutedDownGap = 0.008
    static let mutedUpGap = 0.007
    static let mutedUpStrings = 4
    /// The second take of a muted strum crosses a millisecond slower (and is choked a millisecond later).
    static let takeGap = 0.001
    /// A muted string sounds for this long at most: its choke has died away long before.
    static let mutedSeconds = 0.12

    /// The notes a chord's shape gives each string, high e first (0) to low E (5); `nil` where the shape
    /// leaves a string out. The shape the progression sheet would place (ADR 0218 D4), the player's own
    /// chords aside.
    static func strings(root: Int, quality: ChordGrip.Quality) -> [Int?] {
        let shape = ProgressionResolver.shape(root: root, quality: quality)
        return ChordVoicing.openMidi.indices.map { index in
            guard shape.frets.indices.contains(index), let fret = shape.frets[index] else { return nil }
            return ChordVoicing.openMidi[index] + fret
        }
    }

    /// A string a stroke crosses: its note, and how long after the stroke the pick reaches it, in seconds.
    struct Crossing: Equatable, Sendable {
        let string: Int
        let midi: Int
        let delay: Double
    }

    /// The strings a stroke crosses, in the order it crosses them. `take` is a muted strum's, 0 or 1.
    static func crossed(_ strings: [Int?], by stroke: ChordStroke, take: Int = 0) -> [Crossing] {
        let lowToHigh = strings.indices.reversed().compactMap { index in
            strings[index].map { (string: index, midi: $0) }
        }
        let crossed: [(string: Int, midi: Int)]
        let gap: Double
        switch stroke {
        case .strumDown:
            (crossed, gap) = (lowToHigh, downGap)
        case .strumUp:
            (crossed, gap) = (Array(lowToHigh.reversed().prefix(upStrings)), upGap)
        case .mutedDown:
            (crossed, gap) = (lowToHigh, mutedDownGap + takeGap * Double(take))
        case .mutedUp:
            (crossed, gap) = (Array(lowToHigh.reversed().prefix(mutedUpStrings)), mutedUpGap + takeGap * Double(take))
        case .upper:
            (crossed, gap) = (Array(lowToHigh.dropFirst()), upperGap)
        case .pluck:
            (crossed, gap) = (Array(lowToHigh.dropFirst().suffix(pluckStrings)), pluckGap)
        case .bass, .fifth, .alternate, .middle, .note:
            (crossed, gap) = (oneString(lowToHigh, for: stroke).map { [$0] } ?? [], 0)
        }
        return crossed.enumerated().map { order, string in
            Crossing(string: string.string, midi: string.midi, delay: Double(order) * gap)
        }
    }

    /// The string a single note is played on, of a shape's, low to high. A shape of two or three strings runs out of its top
    /// ones, and its highest stands in for them.
    private static func oneString(_ lowToHigh: [(string: Int, midi: Int)],
                                  for stroke: ChordStroke) -> (string: Int, midi: Int)? {
        guard let bass = lowToHigh.first else { return nil }
        let rest = lowToHigh.dropFirst()
        let isOnTheLowE = bass.string == ChordVoicing.openMidi.count - 1
        switch stroke {
        case .fifth: return rest.first ?? bass
        case .alternate: return isOnTheLowE ? rest.first ?? bass : bass
        case .middle: return rest.first { (1...3).contains($0.string) } ?? rest.first ?? bass
        case .note(let place):
            let top = Array(rest.suffix(pluckStrings))
            return top.isEmpty ? bass : top[min(max(0, place), top.count - 1)]
        default: return bass
        }
    }

    /// A stroke's level against a down-strum's.
    static func gain(of stroke: ChordStroke) -> Float {
        switch stroke {
        case .strumUp: upGain
        case .pluck: pluckGain
        case .bass, .fifth, .alternate, .middle, .note: oneStringGain
        case .strumDown, .mutedDown, .mutedUp, .upper: 1
        }
    }

    static func decibels(_ decibels: Double) -> Float { Float(pow(10, decibels / 20)) }

    /// The stroke a pattern's slot plays: a muted one goes the way the hand is going, down on a beat and up
    /// on an *and*; a rest plays nothing.
    static func stroke(_ slot: StrumSlot, onAnd: Bool) -> ChordStroke? {
        switch slot.direction {
        case .down: .strumDown
        case .up: .strumUp
        case .mute: onAnd ? .mutedUp : .mutedDown
        case .rest: nil
        }
    }
}
