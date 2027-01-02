import Foundation

/// **A timed round's clock** (ADR 0435 D2). It runs while a question waits for its answer, and stops while the answer is read and
/// while Red Moon isn't in front, so reading is never rushed and a phone call costs nothing. A miss adds five seconds, once,
/// however many wrong taps it took. Pure, with every moment passed in, so it's tested.
struct QuizClock: Equatable, Sendable {
    /// What a miss adds. *Show the rest* is one.
    static let missSeconds = 5

    /// Time spent answering, up to when it last stopped.
    private(set) var answering: TimeInterval = 0
    private(set) var misses = 0
    /// When it last started, while it's running.
    private(set) var runningSince: Date?

    /// The round starts, and its first question shows: `nil` where that waits for a look (ADR 0439).
    init(startedAt date: Date?) { runningSince = date }

    var isRunning: Bool { runningSince != nil }

    mutating func start(at date: Date) {
        if runningSince == nil { runningSince = date }
    }

    mutating func stop(at date: Date) {
        answering = answered(by: date)
        runningSince = nil
    }

    mutating func miss() { misses += 1 }

    /// The whole seconds it shows, misses and all. A round's time is the last of them, so the end says what the clock said.
    /// The hundredth is for a screen redrawn as a second turns, which can come a moment before it.
    func seconds(at date: Date) -> Int { Int(answered(by: date) + 0.01) + misses * Self.missSeconds }

    /// A moment its seconds turn at, for a screen that shows them to count from. `nil` while it's stopped.
    var turnsAt: Date? {
        runningSince.map { $0.addingTimeInterval(-answering.truncatingRemainder(dividingBy: 1)) }
    }

    private func answered(by date: Date) -> TimeInterval {
        answering + (runningSince.map { max(0, date.timeIntervalSince($0)) } ?? 0)
    }
}

/// A timed round once it's over (ADR 0435 D3): its time as the clock showed it, how many misses are in it, and the quickest
/// before it, where there was one.
struct QuizRoundTime: Equatable, Sendable {
    let seconds: Int
    let misses: Int
    let before: Int?

    var isQuickest: Bool { seconds < before ?? .max }
}
