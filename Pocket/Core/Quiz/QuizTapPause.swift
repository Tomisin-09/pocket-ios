import Foundation

/// The moment after something new shows in a round, when taps are let go (ADR 0404). The second tap of a double tap
/// lands on whatever has just come up under the finger: after *Next* it answered a question nobody had read, and after
/// *Show the rest* it skipped the answer.
struct QuizTapPause {
    /// After a question, an answer or the end shows: as long as a double tap takes.
    let asItChanges: Duration
    /// After the round turns, which takes most of this.
    let asItTurns: Duration
    /// A clock that never jumps, as the time of day can.
    private let now: () -> ContinuousClock.Instant
    private var end: ContinuousClock.Instant?

    init(asItChanges: Duration = .milliseconds(350), asItTurns: Duration = .milliseconds(600),
         now: @escaping () -> ContinuousClock.Instant = { .now }) {
        self.asItChanges = asItChanges
        self.asItTurns = asItTurns
        self.now = now
    }

    /// For a test that answers as fast as it can.
    static var none: Self { Self(asItChanges: .zero, asItTurns: .zero) }

    var isOver: Bool { end.map { now() >= $0 } ?? true }

    /// From now, and never less than what's left of the last.
    mutating func begin(turning: Bool = false) {
        let new = now() + (turning ? asItTurns : asItChanges)
        end = max(end ?? new, new)
    }
}
