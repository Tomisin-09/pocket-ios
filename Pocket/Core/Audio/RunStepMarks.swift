import Foundation

/// The marks under a run's line while it plays (ADR 0371 D7): one per step of the run, filled up to the step
/// being played, so the player sees how far through the run they are with the staircase off the screen. Pure,
/// so every point of a run is tested without a screen.
struct RunStepMarks: Equatable {
    /// One mark per plateau of the run.
    let count: Int
    /// How many are filled: the steps played and the one playing.
    let filled: Int

    /// The marks for a run of `steps` plateaus, `current` being the index of the one playing, or `nil` before
    /// the run's first bar. `nil` for a run of one step, which has nowhere to go through.
    init?(steps: Int, current: Int?) {
        guard steps > 1 else { return nil }
        count = steps
        filled = current.map { min(steps, max(0, $0) + 1) } ?? 0
    }

    /// Whether the mark at `index`, counted from the run's first step, is filled.
    func isFilled(_ index: Int) -> Bool { index < filled }

    /// What VoiceOver reads: *Step 3 of 8*.
    var spoken: String { "Step \(max(1, filled)) of \(count)" }
}
