import Foundation

/// The rhythms that take a chord apart (ADR 0431 D2): its bass and then the rest of it, or a note at a time. What each plays in
/// a bar, for the guitar and the keys alike. Pure.
enum ChordPattern: CaseIterable, Sendable {
    /// The bass, then the chord.
    case boomChick, bossa, stabs
    /// A note at a time.
    case upAndDown, rolling, travis

    /// What it plays in a bar of `beats`, or `nil` where it has none. `bar` counts from where the chords came in: Bossa's two
    /// bars differ.
    ///
    /// Each begins on the bass. Where a split bar's chord changes `ChordSchedule` begins it again, so the new chord comes in
    /// on its own bass.
    func strikes(beatsPerBar beats: Int, bar: Int = 0) -> [ChordStrike]? {
        switch self {
        case .boomChick: Self.boomChick(beats)
        case .upAndDown: Self.upAndDown(beats)
        case .bossa: beats == 4 ? Self.bossa(bar) : nil
        case .stabs: beats == 4 ? Self.fiveStabs : nil
        case .rolling: beats == 4 ? Self.roll : nil
        case .travis: beats == 4 ? Self.travisPicking : nil
        }
    }

    /// In 6/8 and 12/8 the metronome's beats are the eighths, so the bass has each group of three to itself.
    private static func boomChick(_ beats: Int) -> [ChordStrike]? {
        switch beats {
        case 2: [ChordStrike(0, .bass, for: 1), ChordStrike(1, .upper, for: 0.7)]
        case 3: [ChordStrike(0, .bass), ChordStrike(1, .upper, for: 0.8), ChordStrike(2, .upper, for: 0.8)]
        case 4: [ChordStrike(0, .bass, for: 1), ChordStrike(1, .upper, for: 0.7),
                 ChordStrike(2, .fifth, for: 1), ChordStrike(3, .upper, for: 0.7)]
        case 6, 12: (0..<beats).map(boomChickEighth)
        default: nil
        }
    }

    private static func boomChickEighth(_ eighth: Int) -> ChordStrike {
        let place = Double(eighth)
        guard eighth % 3 == 0 else { return ChordStrike(place, .upper, for: 0.8) }
        return ChordStrike(place, eighth % 6 == 0 ? .bass : .fifth, for: 3)
    }

    private static func bossa(_ bar: Int) -> [ChordStrike] {
        let chords: [Double] = bar % 2 == 0 ? [0, 1, 2.5] : [0.5, 1.5, 3]
        return [ChordStrike(0, .bass, for: 1.9), ChordStrike(2, .fifth, for: 1.9)]
            + chords.map { ChordStrike($0, .pluck, for: 0.55) }
    }

    private static let fiveStabs: [ChordStrike] = {
        let chords: [Double] = [0, 0.75, 1.5, 2.5, 3.25]
        return [ChordStrike(0, .bass, for: 1.4), ChordStrike(2.5, .bass, for: 1.2)]
            + chords.map { ChordStrike($0, .pluck, for: 0.24) }
    }()

    private static func upAndDown(_ beats: Int) -> [ChordStrike]? {
        let turn: [ChordStroke] = [.note(0), .note(1), .note(2), .note(1), .note(0)]
        return switch beats {
        case 3: picked([.bass] + turn)
        case 4: picked([.bass] + turn + [.note(1), .note(2)])
        case 6: picked([.bass] + turn, perBeat: 1)
        case 12: picked([.bass] + turn + [.fifth] + turn, perBeat: 1)
        default: nil
        }
    }

    private static let roll = picked([.bass, .note(0), .note(1), .note(2), .fifth, .note(0), .note(1), .note(2)])

    private static let travisPicking = [
        ChordStrike(0, .bass), ChordStrike(0, .note(2)), ChordStrike(1, .middle), ChordStrike(1.5, .note(1)),
        ChordStrike(2, .alternate), ChordStrike(2.5, .note(2)), ChordStrike(3, .middle), ChordStrike(3.5, .note(1))
    ]

    /// One note after another, each left to ring.
    private static func picked(_ strokes: [ChordStroke], perBeat: Int = 2) -> [ChordStrike] {
        strokes.enumerated().map { ChordStrike(Double($0.offset) / Double(perBeat), $0.element) }
    }
}
