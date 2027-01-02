import Foundation

/// A round as it's played (ADR 0378 D5, D10): which question it's on, how each was answered and when each
/// showed. From these come the end screen's count, shown once and kept nowhere; the outcomes the missed
/// questions are kept by; and the time the practice log gets. Pure, with the clock passed in, so it's tested.
struct QuizRoundProgress: Equatable, Sendable {
    /// How a question was answered. *Slow* is right, but slower than `slowSeconds` where the player asked for
    /// slow answers to come back (ADR 0379 D3). *Looked again* is right after more than one look (ADR 0439 D2). *Heard* is one with nothing to get right: Fill the gaps with
    /// nothing hidden.
    enum Answer: Equatable, Sendable {
        case right, slow, lookedAgain, missed, heard

        var isRight: Bool { self == .right || self == .slow || self == .lookedAgain }
    }

    /// How long a right answer can take, from the question showing, before it comes back (ADR 0379 D3). No
    /// clock shows it.
    static let slowSeconds: TimeInterval = 4

    /// The most a question counts toward the logged time, so a phone left on the table doesn't add to it
    /// (D10).
    static let mostSecondsPerQuestion: TimeInterval = 60

    let items: [QuizRound.Item]
    private(set) var index = 0
    private(set) var answers: [Answer?]
    /// When each question showed, up to the one showing now.
    private(set) var shown: [Date]
    /// When the question showing now had its first look, which a slow answer is counted from (ADR 0439 D3).
    private var lookedAt: Date?
    /// When the end screen showed; `nil` until it has.
    private(set) var endedAt: Date?

    init(items: [QuizRound.Item], startedAt: Date) {
        self.items = items
        answers = Array(repeating: nil, count: items.count)
        shown = [startedAt]
    }

    /// The first question can be read: until now its screen was still coming up, and a slow answer isn't that slow.
    mutating func begin(at date: Date) {
        guard index == 0, currentAnswer == nil, !isOver else { return }
        shown = [date]
    }

    /// The question showing now has its first look: there was nothing to answer before it.
    mutating func looks(at date: Date) {
        if lookedAt == nil, currentAnswer == nil { lookedAt = date }
    }

    var current: QuizRound.Item? { endedAt == nil && items.indices.contains(index) ? items[index] : nil }
    var currentAnswer: Answer? { answers.indices.contains(index) ? answers[index] : nil }
    var isLast: Bool { index == items.count - 1 }
    var isOver: Bool { endedAt != nil }

    /// How far it has come: a step for each question, each answer and the end.
    var steps: Int { index + answers.filter { $0 != nil }.count + (isOver ? 1 : 0) }

    /// Answer the question showing now. It's answered once: a second tap changes nothing.
    mutating func answer(_ answer: Answer) {
        guard current != nil, currentAnswer == nil else { return }
        answers[index] = answer
    }

    /// Answer right or missed at `date`. With `slowComesBack`, a right answer that took `slowSeconds` or
    /// more from the question showing is slow.
    mutating func answer(right: Bool, at date: Date, slowComesBack: Bool = false, lookedAgain: Bool = false) {
        guard right, !lookedAgain else { return answer(right ? .lookedAgain : .missed) }
        let took = date.timeIntervalSince(lookedAt ?? shown.last ?? date)
        answer(slowComesBack && took >= Self.slowSeconds ? .slow : .right)
    }

    /// On to the next question, or to the end screen after the last.
    mutating func next(at date: Date) {
        guard current != nil, currentAnswer != nil else { return }
        if isLast {
            endedAt = date
        } else {
            index += 1
            shown.append(date)
            lookedAt = nil
        }
    }

    /// Right answers, slow ones too, for the end screen.
    var right: Int { answers.filter { $0?.isRight == true }.count }
    /// Right answers that come back for being slow (ADR 0379 D3).
    var slow: Int { answers.filter { $0 == .slow }.count }
    /// Right answers that come back for another look (ADR 0439 D2).
    var lookedAgain: Int { answers.filter { $0 == .lookedAgain }.count }
    /// Questions that could be right or wrong and were answered.
    var answered: Int { answers.filter { $0?.isRight == true || $0 == .missed }.count }

    /// Every question that could be right was, slow ones too, so the end draws its big tick (ADR 0419). Not a round with
    /// nothing to get right, nor one that isn't over.
    var isAllRight: Bool { isOver && answered > 0 && right == answered }

    /// The questions missed, in the order asked.
    var missed: [QuizQuestion] {
        zip(items, answers).compactMap { $1 == .missed ? $0.question : nil }
    }

    /// What the missed questions are kept by (D5): each question answered, right, slow or missed, and one
    /// heard as having nothing to get right.
    var outcomes: [MissedQuestions.Outcome] {
        zip(items, answers).compactMap { item, answer in
            switch answer {
            case .right: MissedQuestions.Outcome(question: item.question, wasRight: true)
            case .slow: MissedQuestions.Outcome(question: item.question, wasRight: true, wasSlow: true)
            case .lookedAgain:
                MissedQuestions.Outcome(question: item.question, wasRight: true, lookedAgain: true)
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
