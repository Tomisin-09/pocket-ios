import SwiftData
import XCTest
@testable import Pocket

/// The missed questions in the store (ADR 0378 D5): a finished round's outcomes keep a missed one, delete
/// one answered right, and leave alone a row this build can't read.
@MainActor
final class MissedQuizKeeperTests: XCTestCase {

    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(for: MissedQuizQuestion.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    private func question(_ fret: Int) -> QuizQuestion {
        .nameTheNote(NameTheNoteQuestion(spot: NeckSpot(string: 4, fret: fret), options: .everything))
    }

    private func rows(_ context: ModelContext) throws -> [MissedQuizQuestion] {
        try context.fetch(FetchDescriptor<MissedQuizQuestion>())
    }

    private let first = Date(timeIntervalSinceReferenceDate: 800_000_000)

    func testAMissedQuestionIsKeptAndGoesWhenItsAnsweredRight() throws {
        let context = try makeContext()
        XCTAssertTrue(MissedQuizKeeper.keep([.init(question: question(3), wasRight: false),
                                             .init(question: question(5), wasRight: true)], at: first, in: context))
        XCTAssertEqual(MissedQuizKeeper.kept(in: context), [MissedQuestion(question: question(3), missed: first)])
        XCTAssertEqual(try rows(context).first?.quizRaw, "nameTheNote")

        let later = first.addingTimeInterval(3_600)
        MissedQuizKeeper.keep([.init(question: question(3), wasRight: false)], at: later, in: context)
        XCTAssertEqual(MissedQuizKeeper.kept(in: context), [MissedQuestion(question: question(3), missed: later)],
                       "missed again, it's kept as missed then")
        XCTAssertEqual(try rows(context).count, 1)

        MissedQuizKeeper.keep([.init(question: question(3), wasRight: true)], at: later, in: context)
        XCTAssertTrue(try rows(context).isEmpty)
    }

    func testAQuestionWithNothingToGetRightChangesNothing() throws {
        let context = try makeContext()
        MissedQuizKeeper.keep([.init(question: question(3), wasRight: false)], at: first, in: context)
        MissedQuizKeeper.keep([.init(question: question(3), wasRight: nil)], at: first.addingTimeInterval(60),
                              in: context)
        XCTAssertEqual(MissedQuizKeeper.kept(in: context), [MissedQuestion(question: question(3), missed: first)])
    }

    func testARowThisBuildCantReadIsLeftAsItIs() throws {
        let context = try makeContext()
        let later = MissedQuizQuestion(quizRaw: "aLaterQuiz", questionJSON: Data(#"{"quiz":"aLaterQuiz"}"#.utf8),
                                       missedAt: first)
        context.insert(later)
        MissedQuizKeeper.keep([.init(question: question(3), wasRight: false)], at: first, in: context)
        XCTAssertEqual(MissedQuizKeeper.kept(in: context).count, 1)
        XCTAssertEqual(try rows(context).count, 2)
        XCTAssertTrue(try rows(context).contains { $0.uid == later.uid })
    }

    func testEachQuizKeepsItsFiftyNewest() throws {
        let context = try makeContext()
        let outcomes = (0..<52).map { index in
            MissedQuestions.Outcome(question: .nameTheNote(NameTheNoteQuestion(
                spot: NeckSpot(string: index % 6, fret: index / 6), options: .everything)), wasRight: false)
        }
        MissedQuizKeeper.keep(Array(outcomes.prefix(2)), at: first, in: context)
        MissedQuizKeeper.keep(Array(outcomes.dropFirst(2)), at: first.addingTimeInterval(60), in: context)
        XCTAssertEqual(try rows(context).count, 50)
        XCTAssertFalse(MissedQuizKeeper.kept(in: context).contains { $0.missed == first }, "the two oldest go")
    }
}
