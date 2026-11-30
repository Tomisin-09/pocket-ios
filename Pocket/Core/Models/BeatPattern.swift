import Foundation

/// **One tap fills the beat row** (ADR 0326): All, 2 & 4, Downbeat or Offbeats. A pattern is not a
/// second setting stored beside the row. Picking one writes the row, and the row is what plays, so
/// the two can never disagree. A row edited beat by beat matches none of them and reads *Custom*.
enum BeatPattern: String, CaseIterable, Identifiable, Sendable {
    case all, twoAndFour, downbeat, offbeats

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "All"
        case .twoAndFour: return "2 & 4"
        case .downbeat: return "Downbeat"
        case .offbeats: return "Offbeats"
        }
    }

    /// Whether the pattern means anything here. 2 & 4 is a 4/4 idea. Offbeats turns every beat off
    /// and leaves the ticks between them sounding (an off beat silences only itself, ADR 0326 D4),
    /// so without a subdivision it would be silence.
    func isAvailable(in signature: TimeSignature, subdivision: Subdivision) -> Bool {
        switch self {
        case .all, .downbeat: return true
        case .twoAndFour: return signature.beats == 4 && signature.noteValue == 4
        case .offbeats: return subdivision != .none
        }
    }

    /// The row this pattern writes for a bar of `grouping`, which sums to the bar's beats. All accents
    /// the first beat of each group, so a meter's own row is All under its own grouping.
    func row(grouping: [Int]) -> [BeatState] {
        let beats = max(1, grouping.reduce(0, +))
        switch self {
        case .all:
            let starts = Set(BeatGrouping.starts(of: grouping))
            return (0..<beats).map { starts.contains($0) ? .accent : .beat }
        case .twoAndFour:
            return (0..<beats).map { $0 % 2 == 1 ? .accent : .off }
        case .downbeat:
            return (0..<beats).map { $0 == 0 ? .accent : .off }
        case .offbeats:
            return Array(repeating: .off, count: beats)
        }
    }

    /// The available pattern `row` is, or `nil` when it's been edited into something else (*Custom*).
    static func matching(_ row: [BeatState], in signature: TimeSignature, grouping: [Int],
                         subdivision: Subdivision) -> BeatPattern? {
        allCases.first {
            $0.isAvailable(in: signature, subdivision: subdivision) && $0.row(grouping: grouping) == row
        }
    }
}

/// How a bar's beats fall into groups (ADR 0326): 7/8 as 2+2+3, 4+3 and so on. Stored as the group
/// lengths, downbeat first, summing to the bar's beats.
enum BeatGrouping {
    /// The beat each group starts on: `[2, 2, 3]` → `[0, 2, 4]`.
    static func starts(of grouping: [Int]) -> [Int] {
        var starts: [Int] = []
        var position = 0
        for length in grouping {
            starts.append(position)
            position += max(1, length)
        }
        return starts
    }

    /// "2+2+3".
    static func label(_ grouping: [Int]) -> String {
        grouping.map(String.init).joined(separator: "+")
    }
}

extension TimeSignature {
    /// The groupings offered for this meter, its own first (ADR 0326). Only the odd meters have a
    /// choice; 7/8 keeps 4+3, how it has always sounded here (Tomisin, 2026-11-30).
    var groupings: [[Int]] {
        switch (beats, noteValue) {
        case (5, 4): return [[3, 2], [2, 3]]
        case (7, 8): return [[4, 3], [2, 2, 3], [3, 2, 2], [2, 3, 2]]
        default: return []
        }
    }

    /// The meter's own grouping, read off its accents: 4/4 is one group of four, 6/8 is 3+3.
    var defaultGrouping: [Int] {
        let count = max(1, beats)
        let starts = Set(accentBeats.filter { (0..<count).contains($0) } + [0]).sorted()
        return starts.indices.map { index in
            (index + 1 < starts.count ? starts[index + 1] : count) - starts[index]
        }
    }

    /// Whether `grouping` divides this meter's bar.
    func fits(_ grouping: [Int]) -> Bool {
        !grouping.isEmpty && grouping.allSatisfy { $0 > 0 } && grouping.reduce(0, +) == beats
    }
}

/// **Swing** (ADR 0326): how late the second note of each pair lands. Straight is 50 : 50 and Hard is
/// a triplet feel, 67 : 33. It moves the offbeat tick of Eighths and the second of each pair of
/// Sixteenths, so it needs one of those two.
enum Swing: String, CaseIterable, Identifiable, Sendable {
    case straight, light, medium, hard

    var id: String { rawValue }

    var label: String {
        switch self {
        case .straight: return "Straight"
        case .light: return "Light"
        case .medium: return "Medium"
        case .hard: return "Hard"
        }
    }

    /// Where the second note of a pair lands, as a fraction of the pair.
    var ratio: Double {
        switch self {
        case .straight: return 0.5
        case .light: return 0.55
        case .medium: return 0.6
        case .hard: return 2.0 / 3.0
        }
    }

    /// "55 : 45".
    var ratioLabel: String {
        let first = Int((ratio * 100).rounded())
        return "\(first) : \(100 - first)"
    }

    /// Whether a subdivision has pairs to swing.
    static func applies(to subdivision: Subdivision) -> Bool {
        subdivision == .eighths || subdivision == .sixteenths
    }
}

extension BeatState {
    /// The next state a tap gives: Accent → Beat → Ghost → Off → Accent (ADR 0326).
    var next: BeatState {
        switch self {
        case .accent: return .beat
        case .beat: return .ghost
        case .ghost: return .off
        case .off: return .accent
        }
    }

    /// The state before this one in the cycle, for VoiceOver's swipe down.
    var previous: BeatState {
        switch self {
        case .accent: return .off
        case .beat: return .accent
        case .ghost: return .beat
        case .off: return .ghost
        }
    }

    /// The word VoiceOver and the summary use.
    var label: String {
        switch self {
        case .accent: return "Accent"
        case .beat: return "Beat"
        case .ghost: return "Ghost"
        case .off: return "Off"
        }
    }
}
