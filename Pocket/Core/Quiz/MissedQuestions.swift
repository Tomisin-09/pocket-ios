import Foundation

/// A question the player missed (ADR 0378 D5): what it asked, enough to ask it again, and when it was
/// missed. Nothing else: no count of tries, no record of right answers, no score.
struct MissedQuestion: Equatable, Codable, Sendable {
    let question: QuizQuestion
    let missed: Date
}

/// What becomes of missed questions (D5). A round brings back up to five of its quizzes' missed questions,
/// the longest waiting first, each inside its quiz's share of the round. A missed question goes the next
/// time it's answered right; missed again, it stays, as missed then. Each quiz keeps its 50 newest. The
/// round's count is never kept anywhere.
enum MissedQuestions {
    static let keptPerQuiz = 50
    static let backPerRound = 5

    /// One question's outcome in a round: right, missed, or `nil` when there was nothing to get right, as
    /// in Fill the gaps with nothing hidden.
    struct Outcome: Equatable, Sendable {
        let question: QuizQuestion
        let wasRight: Bool?
    }

    /// The missed questions a round brings back, given each of its quizzes' share (`QuizRound.shares`):
    /// theirs only, the longest waiting first, up to five, and no more of a quiz's than its share. Without
    /// the plan a round has only the free quiz, so the seven's stay kept but don't come back.
    static func comingBack(from kept: [MissedQuestion], within shares: [Quiz: Int]) -> [QuizQuestion] {
        let oldestFirst = kept.enumerated()
            .sorted { ($0.element.missed, $0.offset) < ($1.element.missed, $1.offset) }
            .map(\.element.question)
        var room = shares
        var back: [QuizQuestion] = []
        for question in oldestFirst where back.count < backPerRound && !back.contains(question) {
            guard let left = room[question.quiz], left > 0 else { continue }
            room[question.quiz] = left - 1
            back.append(question)
        }
        return back
    }

    /// What's kept after a round: a question answered right is gone, one missed is kept as missed at `date`,
    /// and each quiz keeps its 50 newest.
    static func after(_ outcomes: [Outcome], at date: Date, kept: [MissedQuestion]) -> [MissedQuestion] {
        var missed = kept
        for outcome in outcomes {
            guard let wasRight = outcome.wasRight else { continue }
            missed.removeAll { $0.question == outcome.question }
            if !wasRight { missed.append(MissedQuestion(question: outcome.question, missed: date)) }
        }
        let newestFirst = missed.enumerated()
            .sorted { ($0.element.missed, $0.offset) > ($1.element.missed, $1.offset) }
            .map(\.element)
        return Quiz.allCases.flatMap { quiz in
            newestFirst.filter { $0.question.quiz == quiz }.prefix(keptPerQuiz)
        }
    }
}
