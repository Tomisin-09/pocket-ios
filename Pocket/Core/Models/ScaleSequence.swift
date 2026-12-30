import Foundation

/// **The order a run plays its notes in**: the "pattern" axis over any generated scale (ADR 0108) or arpeggio (ADR
/// 0428). Straight is one note after another. The others play the *same* notes in the classic practice patterns: jumps
/// (3rds, 4ths, 6ths), three-note chords and rolling groups. A sequence never changes *which* notes the box or layout
/// produced, only the order they're played in, so it goes with every scale, root, position and layout and can't fight
/// the box generator or its span tests.
///
/// **Complete groups only** (ADR 0427 D1): the way up stops at the last group that fits, which ends on the top note. It
/// used to go on through the groups the top cut short, so a run of four-note groups ended on its top note three times.
///
/// String-backed on the payload (the ADR 0036 rule) and decoded as `.straight` when it's absent or unknown, so a run
/// saved before the axis existed, or in a pattern only a newer build has, plays straight.
enum SequencePattern: String, CaseIterable, Identifiable, Codable {
    /// One note after another, straight up (and back). The default.
    case straight
    /// Each note, then the one two above it: 1 3, 2 4, 3 5 …
    case thirds
    /// Each note, then the one three above it: 1 4, 2 5, 3 6 …
    case fourths
    /// Each note, then the one five above it: 1 6, 2 7, 3 8 …
    case sixths
    /// The three-note chord on each note: 1 3 5, 2 4 6, 3 5 7 …
    case triads
    /// Rolling **groups of three**: 1 2 3, 2 3 4, 3 4 5 …
    case groupsOfThree
    /// Rolling **groups of four**: 1 2 3 4, 2 3 4 5 …
    case groupsOfFour

    var id: String { rawValue }

    /// Forgiving decode: an absent or unrecognised stored pattern is straight (mirrors the scale/layout fallbacks, ADR
    /// 0036).
    init(storage raw: String?) { self = raw.flatMap(SequencePattern.init(rawValue:)) ?? .straight }

    /// As an arpeggio keeps it: nothing for straight, so one that never had a sequence encodes as it did before
    /// arpeggios could (ADR 0428 D1).
    var storage: String? { self == .straight ? nil : rawValue }

    /// One group, as steps up the run from the note it starts on. The next group starts a step higher.
    private var group: [Int] {
        switch self {
        case .straight: return [0]
        case .thirds: return [0, 2]
        case .fourths: return [0, 3]
        case .sixths: return [0, 5]
        case .triads: return [0, 2, 4]
        case .groupsOfThree: return [0, 1, 2]
        case .groupsOfFour: return [0, 1, 2, 3]
        }
    }
}

// MARK: - The order (pure)

extension SequencePattern {
    /// The groups a run of `count` notes plays on its way up, as indices into them: one from every note that has the
    /// rest of its group above it.
    func groups(count: Int) -> [[Int]] {
        let reach = group.max() ?? 0
        guard count > reach else { return [] }
        return (0..<(count - reach)).map { start in group.map { start + $0 } }
    }

    /// The way up, as indices into a run's `count` notes. It starts on the lowest and ends on the highest.
    func indices(count: Int) -> [Int] { groups(count: count).flatMap { $0 } }

    /// The way down of an up-and-back run, as indices into its way up (ADR 0427 D1). A sequence comes back through all
    /// of it, so the last group up is the first one down. The top note is played twice there, and the bottom note twice
    /// where one pass meets the next, which keeps every group where it was against the click. Straight leaves both out,
    /// as it always has, unless it rests (`RunRepeats.descentIndices`).
    func descentIndices(ascentCount count: Int, repeats: RunRepeats) -> [Int] {
        self == .straight ? repeats.descentIndices(ascentCount: count) : (0..<count).reversed()
    }
}

// MARK: - What a run can play, and what it's called (pure)

/// `intervals` here are a run's notes within an octave, in semitones from its root, rising: a scale's, or an arpeggio's
/// chord tones.
extension SequencePattern {
    /// The sequences a run of `count` notes over `intervals` can be played in, as its menu lists them (ADR 0428 D3).
    static func choices(over intervals: [Int], count: Int) -> [SequencePattern] {
        allCases.filter { $0.fits(over: intervals, count: count) }
    }

    /// This sequence where a run of `count` notes over `intervals` can play it, and otherwise straight.
    func played(over intervals: [Int], count: Int) -> SequencePattern {
        fits(over: intervals, count: count) ? self : .straight
    }

    /// Whether a run can play it: in two groups or more that leave no note out between them, and with jumps that are
    /// what it's called. A 6th is some 6th only in a scale of seven notes, and a triad needs its 3rds. The rest say what
    /// they do, so they're true anywhere.
    private func fits(over intervals: [Int], count: Int) -> Bool {
        if self == .straight { return true }
        if self == .sixths, !Self.hasSevenNotes(intervals) { return false }
        if self == .triads, !Self.skipsAThird(intervals) { return false }
        let groups = groups(count: count)
        return groups.count > 1 && Set(groups.joined()).count == count
    }

    /// What it's called over `intervals` (ADR 0427 D2). A jump is called a 3rd or a 4th only where it is one: skipping a
    /// note of a pentatonic is a 4th four times in five, so there it's *Skip one*.
    func name(over intervals: [Int]) -> String {
        switch self {
        case .straight: return "Straight"
        case .thirds: return Self.skipsAThird(intervals) ? "In 3rds" : "Skip one"
        case .fourths: return Self.hasSevenNotes(intervals) ? "In 4ths" : "Skip two"
        case .sixths: return "In 6ths"
        case .triads: return "In triads"
        case .groupsOfThree: return "Groups of 3"
        case .groupsOfFour: return "Groups of 4"
        }
    }

    /// Whether skipping a note always lands on a 3rd, minor or major. It does in the scales of seven notes, and in the
    /// two diminished, where it's a minor 3rd every time.
    private static func skipsAThird(_ intervals: [Int]) -> Bool {
        let twoOctaves = intervals + intervals.map { $0 + 12 }
        return zip(intervals, twoOctaves.dropFirst(2)).allSatisfy { (3...4).contains($1 - $0) }
    }

    /// Whether it's a scale with a note for every letter, the only kind where every fourth note along is some 4th, and
    /// every sixth some 6th.
    private static func hasSevenNotes(_ intervals: [Int]) -> Bool { intervals.count == 7 }
}
