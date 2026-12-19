import Foundation
import SwiftData

/// **A question the player missed in a quiz** (ADR 0378 D5): what it asked, enough to ask it again, and
/// when it was missed. Nothing else is kept: no count of tries, no record of right answers, no score. A
/// round brings it back and deletes it the next time it's answered right, and each quiz keeps its 50
/// newest. Mastery, goals, the planner and Home never read it; only a round does.
///
/// Model discipline per ADR 0011/0036: a business `uid`, primitive columns, and a declaration default on
/// every other non-optional attribute. The quiz is its raw value and the question its JSON, never an enum
/// (`docs/swiftdata-gotchas.md`). A brand-new entity is additive, so registering it costs no migration
/// (ADR 0189).
@Model
final class MissedQuizQuestion {
    /// Stable business id: the archive's key (never `persistentModelID`, ADR 0090).
    var uid: UUID
    /// `Quiz.rawValue`, so a quiz's rows read without decoding the question.
    var quizRaw: String = ""
    /// The question, `QuizQuestion` as JSON.
    var questionJSON: Data = Data()
    var missedAt: Date = Date.distantPast

    init(uid: UUID = UUID(), quizRaw: String, questionJSON: Data, missedAt: Date) {
        self.uid = uid
        self.quizRaw = quizRaw
        self.questionJSON = questionJSON
        self.missedAt = missedAt
    }

    /// A row for a question just missed; `nil` if it can't be written down.
    static func row(for missed: MissedQuestion) -> MissedQuizQuestion? {
        guard let json = try? JSONEncoder().encode(missed.question) else { return nil }
        return MissedQuizQuestion(quizRaw: missed.question.quiz.rawValue, questionJSON: json, missedAt: missed.missed)
    }

    /// The question as a round asks it again; `nil` when this build can't read it, as one a later build kept.
    var missed: MissedQuestion? {
        guard let question = try? JSONDecoder().decode(QuizQuestion.self, from: questionJSON) else { return nil }
        return MissedQuestion(question: question, missed: missedAt)
    }
}

/// Reading and writing the missed questions (D5). Rows this build can't read are left as they are: a later
/// build kept them, and it can ask them again.
@MainActor
enum MissedQuizKeeper {
    /// The missed questions a round can bring back.
    static func kept(in context: ModelContext) -> [MissedQuestion] {
        rows(in: context).compactMap(\.missed)
    }

    /// Keep what a finished round leaves (`MissedQuestions.after`): a question answered right goes, one
    /// missed is kept as missed at `date`, and each quiz keeps its 50 newest. Returns whether it saved.
    @discardableResult
    static func keep(_ outcomes: [MissedQuestions.Outcome], at date: Date, in context: ModelContext) -> Bool {
        let readable = rows(in: context).compactMap { row in row.missed.map { (row: row, missed: $0) } }
        var unmatched = readable
        var added: [MissedQuestion] = []
        for missed in MissedQuestions.after(outcomes, at: date, kept: readable.map(\.missed)) {
            if let match = unmatched.firstIndex(where: { $0.missed == missed }) {
                unmatched.remove(at: match)
            } else {
                added.append(missed)
            }
        }
        for gone in unmatched { context.delete(gone.row) }
        for missed in added {
            if let row = MissedQuizQuestion.row(for: missed) { context.insert(row) }
        }
        return context.saveOrLog()
    }

    private static func rows(in context: ModelContext) -> [MissedQuizQuestion] {
        (try? context.fetch(FetchDescriptor<MissedQuizQuestion>())) ?? []
    }
}
