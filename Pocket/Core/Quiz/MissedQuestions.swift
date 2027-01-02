import Foundation

/// A question the player missed (ADR 0378 D5): what it asked, enough to ask it again, and when it was
/// missed. Nothing else: no count of tries, no record of right answers, no score.
struct MissedQuestion: Equatable, Codable, Sendable {
    let question: QuizQuestion
    let missed: Date
}

/// What becomes of missed questions (D5). A round brings back up to five of its quizzes' missed questions,
/// the longest waiting first, each inside its quiz's share of the round and only where the settings would ask
/// it (ADR 0404 D1). A missed question goes the next time a round gets it right; missed again, it stays, as
/// missed then. Each quiz keeps its 50 newest. The round's count is never kept anywhere.
enum MissedQuestions {
    static let keptPerQuiz = 50
    static let backPerRound = 5

    /// One question's outcome in a round: right, missed, or `nil` when there was nothing to get right, as
    /// in Fill the gaps with nothing hidden. A right answer can be slow too, where the player asked for slow
    /// answers to come back (ADR 0379 D3).
    struct Outcome: Equatable, Sendable {
        let question: QuizQuestion
        let wasRight: Bool?
        var wasSlow = false
        /// Right, after more than one look (ADR 0439 D2).
        var lookedAgain = false

        /// Whether it comes back in a later round: missed, or right but slow or after another look.
        var comesBack: Bool { wasRight == false || (wasRight == true && (wasSlow || lookedAgain)) }
    }

    /// The missed questions a round brings back, given each of its quizzes' share (`QuizRound.shares`):
    /// theirs only, the longest waiting first, up to five, and no more of a quiz's than its share. One the
    /// settings wouldn't ask waits until they would, and one they would is asked as they ask it (ADR 0404 D1).
    /// Without the plan a round has only the free puzzle, so the others' stay kept but don't come back.
    static func comingBack(from kept: [MissedQuestion], within shares: [Quiz: Int], settings: QuizSettings,
                           using generator: inout some RandomNumberGenerator) -> [QuizQuestion] {
        let oldestFirst = kept.enumerated()
            .sorted { ($0.element.missed, $0.offset) < ($1.element.missed, $1.offset) }
            .map(\.element.question)
        var room = shares
        var back: [QuizQuestion] = []
        for missed in oldestFirst where back.count < backPerRound {
            guard let left = room[missed.quiz], left > 0,
                  let question = missed.within(settings, using: &generator),
                  !back.contains(where: question.isTheSame(as:)) else { continue }
            room[question.quiz] = left - 1
            back.append(question)
        }
        return back
    }

    /// What's kept after a round: a question answered right is gone, whatever it was set to when it was missed
    /// (ADR 0404 D1), one missed is kept as missed at `date`, as is one right but slow (ADR 0379 D3), and each
    /// puzzle keeps its 50 newest. One missed and then right in the same round is kept: the end's list says it
    /// comes back.
    static func after(_ outcomes: [Outcome], at date: Date, kept: [MissedQuestion]) -> [MissedQuestion] {
        var missed = kept.filter { old in
            !outcomes.contains { $0.wasRight != nil && $0.question.isTheSame(as: old.question) }
        }
        for outcome in outcomes where outcome.comesBack {
            missed.removeAll { $0.question.isTheSame(as: outcome.question) }
            missed.append(MissedQuestion(question: outcome.question, missed: date))
        }
        let newestFirst = missed.enumerated()
            .sorted { ($0.element.missed, $0.offset) > ($1.element.missed, $1.offset) }
            .map(\.element)
        return Quiz.allCases.flatMap { quiz in
            newestFirst.filter { $0.question.quiz == quiz }.prefix(keptPerQuiz)
        }
    }
}
