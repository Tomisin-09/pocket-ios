import Foundation

/// What a timed round says (ADR 0435).
extension QuizCopy {
    static let timeTheRound = "Time the round"
    /// Why a round isn't timed though the player asked for it: over Start, and under the switch in *New puzzles*.
    static let cantBeTimed = "Puzzles by ear and Numbers in a key can't be timed."
    /// Over Start while a round is timed and this one has no time yet: the one rule worth knowing first.
    static let missesAdd = "Each miss adds \(QuizClock.missSeconds)\(tie)seconds."
    /// Under the switch in *New puzzles*, where there's room for both.
    static let timeTheRoundDetail = "The clock stops while you read an answer. " + missesAdd

    /// "1:24": what the round's clock shows.
    static func time(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }

    /// "1 minute 24 seconds", for VoiceOver.
    static func spokenTime(_ seconds: Int) -> String {
        let minutes = seconds / 60, left = seconds % 60
        let parts = [minutes > 0 ? "\(minutes) \(minutes == 1 ? "minute" : "minutes")" : nil,
                     left > 0 || minutes == 0 ? "\(left) \(left == 1 ? "second" : "seconds")" : nil]
        return parts.compactMap { $0 }.joined(separator: " ")
    }

    static let quickestSoFar = "Quickest so far"

    /// Over Start: "Quickest so far 1:24", or the rule where there's nothing to beat yet.
    static func toBeat(_ quickest: Int?) -> String { quickest.map { "\(quickestSoFar)\(tie)\(time($0))" } ?? missesAdd }
    static func spokenToBeat(_ quickest: Int?) -> String {
        quickest.map { "\(quickestSoFar), \(spokenTime($0))" } ?? missesAdd
    }

    /// Beside the time at the end: that it's the quickest, the one it matched, or the one to beat.
    static func verdict(_ time: QuizRoundTime) -> String {
        guard !time.isQuickest, let before = time.before else { return quickestSoFar }
        return time.seconds == before ? "The same as your quickest" : toBeat(before)
    }
    static func spokenVerdict(_ time: QuizRoundTime) -> String {
        guard !time.isQuickest, let before = time.before, time.seconds != before else { return verdict(time) }
        return spokenToBeat(before)
    }

    /// "10 seconds of it is for 2 misses." `nil` with none.
    static func missesLine(_ time: QuizRoundTime) -> String? {
        guard time.misses > 0 else { return nil }
        let misses = "\(time.misses)\(tie)\(time.misses == 1 ? "miss" : "misses")"
        return "\(time.misses * QuizClock.missSeconds)\(tie)seconds of it is for \(misses)."
    }

    /// Under it all, in place of `keepsMissedNotScore`.
    static let keepsTimeNotScore =
        "Red Moon keeps your quickest time and which questions you missed, not your score."
}
