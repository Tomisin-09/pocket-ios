import Foundation

/// How a ramp's next step is worded (ADR 0363 D7, ADR 0371 D6): *+2 in 3 bars*, *+2 in 12 sec*, *+5% in 2
/// passes*, and with a goal ahead of the step, *, to 120*. One function for the metronome's line and a run's
/// line, so the two can't word a step differently. Pure, so it is tested without a screen.
enum RampStepWords {

    /// The step and how far away it is, then the goal when the step heads toward it. `nil` when the change
    /// ends the ramp or doesn't move the tempo.
    ///
    /// The count is rounded up, so *in 1 bar* holds until the step. The goal is named only when it lies ahead
    /// of the step: a ramp backing off below its summit says the step alone.
    static func step(_ change: PendingTempoChange, goal: Int?, passes: Bool = false) -> String? {
        guard let to = change.to else { return nil }
        let step = to - change.from
        guard step != 0 else { return nil }
        let mark = passes ? "%" : ""
        let words = "\(step > 0 ? "+" : "−")\(abs(step))\(mark) in \(span(change, passes: passes))"
        guard let goal, (goal - to) * step >= 0 else { return words }
        return words + ", to \(goal)\(mark)"
    }

    /// How far off the change is, rounded up: *3 bars*, *12 sec*, or on a loop, whose holds are passes,
    /// *2 passes*.
    static func span(_ change: PendingTempoChange, passes: Bool = false) -> String {
        let units = max(1, Int(change.unitsRemaining.rounded(.up)))
        guard passes else { return change.unit.interval(count: units) }
        return units == 1 ? "1 pass" : "\(units) passes"
    }
}

/// The line under a run's tempo while it plays (ADR 0371 D2): the phase, then what the ramp does next.
/// *Command · +5 in 3 bars, to 100*, or on the last plateau *Back off · ends in 4 bars*. Pure, so every
/// point of a run is tested without a screen.
struct RunRampWords: Equatable {
    /// The phase the run is in, as Practice Settings names it (*Warm-up*, *Command*, *Reach*, *Back off*).
    var phase: RampPhase?
    /// What the ramp does next: the step, or *ends in …* on the last plateau.
    var words: String

    /// The line as one string, the phase first: what VoiceOver reads and the tests compare.
    var text: String {
        guard let phase else { return words }
        return "\(phase.title) · \(words)"
    }

    /// The line for `ramp`, `elapsedBars` into it (passes on a loop, ADR 0046 Phase B), or `nil` once the
    /// ramp has run out. Read from the ramp's own `pendingChange`, the walk that steps the tempo, so the words
    /// and the step agree. The goal is the top of the run (D3): the reach, or command with Reach off.
    static func of(_ ramp: CommandRamp, elapsedBars: Double, elapsedSeconds: TimeInterval = 0,
                   passes: Bool = false) -> RunRampWords? {
        guard let change = ramp.pendingChange(elapsedBars: elapsedBars, elapsedSeconds: elapsedSeconds),
              let words = change.to == nil
                ? "ends in \(RampStepWords.span(change, passes: passes))"
                : RampStepWords.step(change, goal: ramp.plateaus.map(\.bpm).max(), passes: passes)
        else { return nil }
        let index = ramp.currentPlateauIndex(elapsedBars: Int(elapsedBars), elapsedSeconds: elapsedSeconds)
        let phase = CommandRamp.phaseRanges(of: ramp.plateaus, command: ramp.command)
            .first { $0.value.contains(index) }?.key
        return RunRampWords(phase: phase, words: words)
    }
}
