import Foundation

/// How the keys comp (ADR 0358 D2): four figures for a 4/4 bar, and Mix, which picks one of them for
/// every bar. Two-feel is the default. Pure.
enum ChordRhythm: String, CaseIterable, Identifiable, Codable, Sendable {
    case onOne, twoFeel, charleston, push, mix

    static let `default` = ChordRhythm.twoFeel

    var id: String { rawValue }

    var label: String {
        switch self {
        case .onOne: "On 1"
        case .twoFeel: "Two-feel"
        case .charleston: "Charleston"
        case .push: "Push"
        case .mix: "Mix"
        }
    }

    /// The figure a bar plays, for every rhythm but Mix.
    var figure: ChordFigure? {
        switch self {
        case .onOne: .onOne
        case .twoFeel: .twoFeel
        case .charleston: .charleston
        case .push: .push
        case .mix: nil
        }
    }

    /// The figure for one bar: Mix draws one from `random`, the others always play their own. In any
    /// meter but 4/4 every rhythm plays On 1, since the figures are 4/4 figures.
    func figure(fourFour: Bool, random: inout SeededRandom) -> ChordFigure {
        guard fourFour else { return .onOne }
        return figure ?? ChordFigure.mixed(random.nextUnit())
    }
}

/// Where one bar's chord is struck, in eighths of a 4/4 bar from its downbeat: 0 is beat 1, 3 the *and*
/// of 2, 4 beat 3 and 7 the *and* of 4.
enum ChordFigure: Equatable, Sendable {
    case onOne, twoFeel, charleston, push

    /// The strikes of this bar's chord inside its own bar. Push's first strike comes before the bar,
    /// on the previous bar's *and* of 4 (`anticipates`), except at the start of a play.
    var strikes: [Int] {
        switch self {
        case .onOne: [0]
        case .twoFeel: [0, 4]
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
