import Foundation

extension MetronomeTimeline {

    /// What a tempo change does to the clicks still to come: each moves out from the last one queued, or in to it.
    struct Retiming: Equatable, Sendable {
        /// The last queued tick's place on the even grid, which the ticks after it are counted from.
        let anchor: Int64
        /// Where that tick sounds. It's queued, so nothing up to it moves.
        let queuedThrough: Int64
        /// A beat's new length over its old one.
        let ratio: Double

        /// Where what was due at `sample` is due now.
        func moved(_ sample: Int64) -> Int64 {
            guard sample > queuedThrough else { return sample }
            return anchor + Int64((Double(sample - anchor) * ratio).rounded())
        }
    }
}
