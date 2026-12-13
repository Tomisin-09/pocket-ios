import Foundation

/// The playing view's words (ADR 0363 D2, D3, D7): the line under the title and what a ramp does next. Pure,
/// so they are tested without a screen.
enum MetronomeStageWords {

    static let paused = "Paused"

    /// The line under the title while playing. A count-in first; then the chords' bar while they play; else
    /// the bars since the play began, or since a count-in ended.
    static func title(countingIn: Bool, loopBar: (bar: Int, of: Int)?, playBar: Int, meter: String) -> String {
        if countingIn { return "Counting in · \(meter)" }
        if let loopBar { return "Bar \(loopBar.bar + 1) of \(loopBar.of) · \(meter)" }
        return "Bar \(playBar) · \(meter)"
    }

    /// What a ramp does next: *Counting in · 3* down to its first bar; then the step, *+2 in 3 bars, to 120*,
    /// *+2 in 12 sec, to 120*, or with no limit *+2 in 3 bars*; and once it has climbed, *Reached 120*.
    ///
    /// The count is rounded up, so *in 1 bar* holds until the step. The step names where it is going only
    /// when that lies ahead of it: a command ramp backing off below its summit says the step alone.
    static func rampLine(countdown: Int?, change: PendingTempoChange?, ceiling: Int?, reached: Int?) -> String? {
        if let countdown { return "Counting in · \(countdown)" }
        if let change {
            guard let to = change.to else { return "Reached \(change.from)" }
            let step = to - change.from
            guard step != 0 else { return nil }
            let units = max(1, Int(change.unitsRemaining.rounded(.up)))
            let words = "\(step > 0 ? "+" : "−")\(abs(step)) in \(change.unit.interval(count: units))"
            guard let ceiling, (ceiling - to) * step >= 0 else { return words }
            return words + ", to \(ceiling)"
        }
        return reached.map { "Reached \($0)" }
    }
}
