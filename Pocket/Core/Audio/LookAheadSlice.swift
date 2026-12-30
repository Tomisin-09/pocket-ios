import Foundation

/// The slice the scheduler's look-ahead is sized for (`MetronomeScheduler.horizonFrames`): the latest, except
/// that an asleep phone's is kept for `holdSeconds` of the click's time after the phone wakes. The fills go on
/// waiting as it wakes: on the phone pass of 2026-12-13 a fill waited 323 ms just as the slice fell, and a strum
/// placed on the awake look-ahead of 100 ms came in 90 ms late. Pure, so the timeline tests can run it.
struct LookAheadSlice: Sendable {
    /// How long the asleep look-ahead is kept after the phone wakes.
    static let holdSeconds = 3.0

    /// The asleep slice, and the click sample it is kept until.
    private var held: (slice: Int, until: Int64)?

    /// The slice to size this fill's look-ahead for, given the latest one and the click's render head.
    mutating func slice(latest: Int, render: Int64, sampleRate: Double) -> Int {
        if MetronomeScheduler.isAsleep(slice: latest, sampleRate: sampleRate) {
            held = (latest, render + Int64(Self.holdSeconds * sampleRate))
            return latest
        }
        guard let kept = held, render < kept.until else {
            held = nil
            return latest
        }
        return kept.slice
    }
}
