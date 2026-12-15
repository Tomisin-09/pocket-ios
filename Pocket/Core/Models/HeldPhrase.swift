import Foundation

/// **What an exercise's holds step by** (ADR 0367 D5, ADR 0369 D4): the drill's phrase, or, while the band
/// plays a loop of the drill's own and *Keep in step with the chords* is on, the bars after which the drill
/// and the chords start again together. A 5-bar drill over 4 bars of chords steps by 20: the drill 4 times
/// through, the chords 5.
///
/// Pure and Foundation-only (AGENTS.md), and unit-tested in `KeepInStepTests`.
struct HeldPhrase: Equatable, Sendable {
    /// The drill's phrase (0367 D4), `nil` when it doesn't come round in whole bars.
    var drill: Int?
    /// The chords' bars while holds keep in step with them (`ChordsSettings.barsInStep`), `nil` otherwise.
    var chords: Int?

    /// The bars holds step by: the drill and the chords together, or the chords alone on a drill with no
    /// phrase (D4). The drill's when the two only start together after more bars than the longest hold,
    /// since no hold could play them once.
    var bars: Int? {
        guard let chords, chords > 0 else { return drill }
        guard let drill else { return chords }
        let together = DrillPhrase.togetherLength(drill, chords)
        return together <= RunShape.exerciseHoldCeiling ? together : drill
    }

    /// Whether the step is the chords' as well, so a hold names both (D4).
    var namesTheChords: Bool {
        guard let chords, chords > 0, let bars, bars > 1 else { return false }
        return bars % chords == 0
    }

    /// A hold of `hold` bars as the Hold row's caption says it (D4): *drill ×4, chords ×5*, or *chords ×2* on
    /// a drill with no phrase. `nil` while the step isn't the chords'.
    func caption(hold: Int) -> String? {
        guard namesTheChords, let chords else { return nil }
        let chordsPart = "chords ×\(hold / chords)"
        guard let drill else { return chordsPart }
        return "drill ×\(hold / drill), \(chordsPart)"
    }

    /// The same as VoiceOver reads it: *the drill 4 times, the chords 5 times*.
    func spokenCaption(hold: Int) -> String? {
        guard namesTheChords, let chords else { return nil }
        let chordsPart = "the chords \(Self.times(hold / chords))"
        guard let drill else { return chordsPart }
        return "the drill \(Self.times(hold / drill)), \(chordsPart)"
    }

    /// The line under *Keep in step with the chords* (D4), for a drill whose phrase is `drill` playing over
    /// `chords` bars of chords of its own.
    static func keepInStepLine(drill: Int?, chords: Int, isOn: Bool) -> String {
        guard isOn else {
            if let drill, drill > 1 {
                return "Holds go by the drill, every \(drill) bars, and the chords loop on their own."
            }
            return "Holds go by the bar, and the chords loop on their own."
        }
        let inStep = HeldPhrase(drill: drill, chords: chords)
        if inStep.namesTheChords, let step = inStep.bars {
            guard let drill else {
                return "This drill doesn't come round in whole bars, so holds go by the chords, every \(step) bars."
            }
            return "Holds last until the drill and the chords start again together, every \(step) bars: the "
                + "drill \(times(step / drill)), the chords \(times(step / chords))."
        }
        if let drill, DrillPhrase.togetherLength(drill, chords) > RunShape.exerciseHoldCeiling {
            return "The drill and the chords only start again together after "
                + "\(DrillPhrase.togetherLength(drill, chords)) bars, longer than any hold, so holds go by the drill."
        }
        return "Holds go by the bar."
    }

    /// *once*, *twice*, *3 times*.
    static func times(_ count: Int) -> String {
        switch count {
        case ...1: "once"
        case 2: "twice"
        default: "\(count) times"
        }
    }
}
