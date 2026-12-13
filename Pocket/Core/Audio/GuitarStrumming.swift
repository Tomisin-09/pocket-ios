import Foundation

/// A stroke of the strumming hand (ADR 0362 D4).
enum GuitarStroke: Equatable, Sendable {
    case strumDown, strumUp, mutedDown, mutedUp

    var isMuted: Bool { self == .mutedDown || self == .mutedUp }
}

/// How the guitar strums (ADR 0362 D3, D4), as Tomisin approved it by ear in `comparisons/guitar/05` and
/// `guitar-mutes/05`: the notes a chord's shape gives each string, which strings a stroke crosses, in
/// what order and how far apart, and how fast a string stops. Pure.
enum GuitarStrumming {

    /// A down-strum crosses every string the shape sounds, low to high, this far apart.
    static let downGap = 0.011
    /// An up-strum crosses the top three, high to low, this far apart.
    static let upGap = 0.009
    static let upStrings = 3
    /// An up-strum's level against a down-strum's: 6 dB quieter.
    static let upGain = Float(pow(10, -6.0 / 20))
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
    static func crossed(_ strings: [Int?], by stroke: GuitarStroke, take: Int = 0) -> [Crossing] {
        let lowToHigh = strings.indices.reversed().compactMap { index in strings[index].map { (index, $0) } }
        let crossed: [(Int, Int)]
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
        }
        return crossed.enumerated().map { order, string in
            Crossing(string: string.0, midi: string.1, delay: Double(order) * gap)
        }
    }

    /// The stroke a pattern's slot plays: a muted one goes the way the hand is going, down on a beat and up
    /// on an *and*; a rest plays nothing.
    static func stroke(_ slot: StrumSlot, onAnd: Bool) -> GuitarStroke? {
        switch slot.direction {
        case .down: .strumDown
        case .up: .strumUp
        case .mute: onAnd ? .mutedUp : .mutedDown
        case .rest: nil
        }
    }
}
