import Foundation

/// The **tempo-change warning** (ADR 0131): what the run screen reads to know that the ramp is about
/// to step, and to what. Split out of `StandaloneMetronomeEngine` like `+Automator` and `+Driver` —
/// the core file sits at the 400-line ceiling, and this is one concern.
///
/// Everything here is derived, never stored: the arithmetic lives on the pure `CommandRamp` /
/// `MetronomeAutomator`, and this only decides *whether a warning applies right now* from state the
/// engine already tracks. Reading these while a run is playing invalidates the observing view on every
/// driver tick, so they belong in small dedicated views (the `BeatIndicator` pattern) rather than in a
/// screen's main `body`.
extension StandaloneMetronomeEngine {

    /// The change the ramp is approaching, **only once it is close enough to warn about** — `nil`
    /// whenever no warning should be showing.
    ///
    /// Four gates before the ramp is even asked. The setting is off; no ramp is driving; the transport
    /// isn't playing; or the run is still **counting in**, where the climb is deliberately held at its
    /// floor (ADR 0048) so any boundary the ramp reports is not actually approaching.
    var tempoWarning: PendingTempoChange? {
        guard AppSettings.tempoChangeWarning != .off,
              isRampActive, transport == .playing, !automatorCountingIn else { return nil }
        guard let change = activeRamp.pendingChange(elapsedBars: automatorBarsElapsed,
                                                    elapsedSeconds: automatorSecondsElapsed)
        else { return nil }
        return change.isArmed(bpm: bpm, beatsPerBar: timeSignature.beats) ? change : nil
    }

    /// What a training run's line under the tempo says while it plays (ADR 0371 D2): the phase and the next
    /// step, read from the ramp's own counter. `nil` with no training run, and while it counts in, where the
    /// countdown speaks instead (D5). The staircase pre-light this replaced had nothing left to light once
    /// the staircase stopped showing while a run plays (D1).
    var runRampWords: RunRampWords? {
        guard let trainingRamp, !automatorCountingIn else { return nil }
        return RunRampWords.of(trainingRamp, elapsedBars: automatorBarsElapsed,
                               elapsedSeconds: automatorSecondsElapsed)
    }

    /// The marks under the line (ADR 0371 D7): one per step of the training run, filled to the step playing,
    /// read from the same counter as the line. `nil` with no training run, and while it counts in.
    var runStepMarks: RunStepMarks? {
        guard let trainingRamp, !automatorCountingIn else { return nil }
        return RunStepMarks(steps: trainingRamp.plateaus.count, current: currentRampPlateau)
    }
}
