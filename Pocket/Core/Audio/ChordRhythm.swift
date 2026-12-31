import Foundation

/// How the chords are played (ADR 0358 D2, ADR 0362 D2, ADR 0431 D2). The keys and the guitar each offer their own
/// (`shelves`) and keep the one picked. In a meter it has no bar for, a rhythm plays On 1. Pure.
enum ChordRhythm: String, CaseIterable, Identifiable, Codable, Sendable {
    /// The whole chord, struck where a figure says (`ChordFigure`). Mix picks one of the other four for every bar.
    case onOne, twoFeel, charleston, push, mix
    /// The bass and then the chord, or a note at a time (`ChordPattern`).
    case boomChick, bossa, stabs, upAndDown, rolling, travis
    /// The guitar's strums, the app's own patterns (ADR 0071).
    case folk, downUp, reggae
    /// A strum with a muted stroke, which doesn't sound right yet: the guitar can play it, and no page offers it (0362 D7).
    case syncopated
    /// **Yours**: the player's own eighths (`OwnRhythm`).
    case own

    /// What the keys start on.
    static let `default` = ChordRhythm.twoFeel
    /// What the guitar starts on.
    static let guitarDefault = ChordRhythm.folk

    var id: String { rawValue }

    /// The figure a bar plays; `nil` for Mix, which draws one, and for a rhythm that writes its own bar.
    var figure: ChordFigure? {
        switch self {
        case .onOne: .onOne
        case .twoFeel: .twoFeel
        case .charleston: .charleston
        case .push: .push
        default: nil
        }
    }

    var pattern: ChordPattern? {
        switch self {
        case .boomChick: .boomChick
        case .bossa: .bossa
        case .stabs: .stabs
        case .upAndDown: .upAndDown
        case .rolling: .rolling
        case .travis: .travis
        default: nil
        }
    }

    /// The strum pattern this plays, a bar of eighths in 4/4.
    var strum: StrumPattern? {
        switch self {
        case .folk: .folk
        case .downUp: .downUpEighths
        case .reggae: .offbeatUps
        case .syncopated: .syncopatedMute
        default: nil
        }
    }

    /// Whether it has a bar in a meter of `beats`.
    func plays(beatsPerBar beats: Int) -> Bool {
        switch self {
        case .onOne, .own: true
        case .twoFeel: beats == 4 || beats == 6 || beats == 12
        case .charleston, .push, .mix, .folk, .downUp, .reggae, .syncopated: beats == 4
        case .boomChick, .bossa, .stabs, .upAndDown, .rolling, .travis: pattern?.strikes(beatsPerBar: beats) != nil
        }
    }

    /// What's heard in a meter of `beats` with this one picked: itself, or On 1.
    func heard(beatsPerBar beats: Int) -> ChordRhythm { plays(beatsPerBar: beats) ? self : .onOne }

    /// The figure for one bar: Mix draws one from `random`, the others that have one play their own, and the rest, like all of
    /// them in a meter they have no bar for, On 1.
    func figure(beatsPerBar beats: Int, random: inout SeededRandom) -> ChordFigure {
        guard plays(beatsPerBar: beats) else { return .onOne }
        return self == .mix ? ChordFigure.mixed(random.nextUnit()) : figure ?? .onOne
    }
}

/// Where one bar's chord is struck, in halves of a beat from its downbeat. In 4/4 those are eighths: 0 is beat 1, 3 the *and*
/// of 2, 4 beat 3 and 7 the *and* of 4.
enum ChordFigure: Equatable, Sendable {
    case onOne, twoFeel, charleston, push

    /// The strikes of this bar's chord inside its own bar. Push's first strike comes before the bar,
    /// on the previous bar's *and* of 4 (`anticipates`), except at the start of a play.
    func strikes(beatsPerBar beats: Int = 4) -> [Int] {
        switch self {
        case .onOne: [0]
        case .twoFeel: [0, beats]
        case .charleston: [0, 3]
        case .push: [4]
        }
    }

    /// Whether the chord comes in an eighth early, on the previous bar's *and* of 4.
    var anticipates: Bool { self == .push }

    /// The eighth of the previous bar a pushed chord is struck on.
    static let anticipation = 7

    /// Mix's weights (Tomisin, 2026-12-11): evenly picked it was "a bit too restless", so the steadier
    /// two come up more.
    static let mixWeights: [(figure: ChordFigure, weight: Double)] = [
        (.onOne, 0.30), (.twoFeel, 0.40), (.charleston, 0.15), (.push, 0.15)
    ]

    /// The figure a draw in 0..<1 lands on, by Mix's weights.
    static func mixed(_ draw: Double) -> ChordFigure {
        var edge = 0.0
        for entry in mixWeights {
            edge += entry.weight
            if draw < edge { return entry.figure }
        }
        return mixWeights[mixWeights.count - 1].figure
    }
}

/// A small seeded generator (SplitMix64), so Mix can be tested bar by bar and a play draws its own.
struct SeededRandom: Sendable {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    /// A fresh seed from the system's generator.
    static func fresh() -> SeededRandom { SeededRandom(seed: UInt64.random(in: .min ... .max)) }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }

    /// A draw in 0..<1.
    mutating func nextUnit() -> Double { Double(next() >> 11) / Double(UInt64(1) << 53) }
}
