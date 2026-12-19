import Foundation

/// A round as it's played (ADR 0378 D5, D10): which question it's on, how each was answered and when each
/// showed. From these come the end screen's count, shown once and kept nowhere; the outcomes the missed
/// questions are kept by; and the time the practice log gets. Pure, with the clock passed in, so it's tested.
struct QuizRoundProgress: Equatable, Sendable {
    /// How a question was answered. *Heard* is one with nothing to get right: Fill the gaps with nothing
    /// hidden.
    enum Answer: Equatable, Sendable {
        case right, missed, heard
    }

    /// The most a question counts toward the logged time, so a phone left on the table doesn't add to it
    /// (D10).
    static let mostSecondsPerQuestion: TimeInterval = 60

    let items: [QuizRound.Item]
    private(set) var index = 0
    private(set) var answers: [Answer?]
    /// When each question showed, up to the one showing now.
    private(set) var shown: [Date]
    /// When the end screen showed; `nil` until it has.
    private(set) var endedAt: Date?

    init(items: [QuizRound.Item], startedAt: Date) {
        self.items = items
        answers = Array(repeating: nil, count: items.count)
        shown = [startedAt]
    }

    var current: QuizRound.Item? { endedAt == nil && items.indices.contains(index) ? items[index] : nil }
    var currentAnswer: Answer? { answers.indices.contains(index) ? answers[index] : nil }
    var isLast: Bool { index == items.count - 1 }
    var isOver: Bool { endedAt != nil }

    /// Answer the question showing now. It's answered once: a second tap changes nothing.
    mutating func answer(_ answer: Answer) {
        guard current != nil, currentAnswer == nil else { return }
        answers[index] = answer
    }

    /// On to the next question, or to the end screen after the last.
    mutating func next(at date: Date) {
        guard current != nil, currentAnswer != nil else { return }
        if isLast {
            endedAt = date
        } else {
            index += 1
            shown.append(date)
        }
    }

    /// Right answers, for the end screen.
    var right: Int { answers.filter { $0 == .right }.count }
    /// Questions that could be right or wrong and were answered.
    var answered: Int { answers.filter { $0 == .right || $0 == .missed }.count }

    /// The questions missed, in the order asked.
    var missed: [QuizQuestion] {
        zip(items, answers).compactMap { $1 == .missed ? $0.question : nil }
    }

    /// What the missed questions are kept by (D5): each question answered, right or missed, and one heard
    /// as having nothing to get right.
    var outcomes: [MissedQuestions.Outcome] {
        zip(items, answers).compactMap { item, answer in
            switch answer {
            case .right: MissedQuestions.Outcome(question: item.question, wasRight: true)
            case .missed: MissedQuestions.Outcome(question: item.question, wasRight: false)
            case .heard: MissedQuestions.Outcome(question: item.question, wasRight: nil)
            case nil: nil
            }
        }
    }

    /// The time a finished round logs (D10): each question's, from when it showed to when the next one or
    /// the end screen did, at most a minute each. `nil` until the end screen shows: a round left before its
    /// end logs nothing.
    var loggedSeconds: TimeInterval? {
        guard let endedAt else { return nil }
        let ends = Array(shown.dropFirst()) + [endedAt]
        return zip(shown, ends).reduce(0) { total, span in
            total + min(max(0, span.1.timeIntervalSince(span.0)), Self.mostSecondsPerQuestion)
        }
    }

    /// When the round started: the first question showing.
    var startedAt: Date { shown.first ?? .distantPast }
}
