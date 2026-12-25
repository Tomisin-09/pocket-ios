import SwiftData
import XCTest
@testable import Pocket

/// A round gone on with from the puzzle's widget (ADR 0407 D4). What it does with its first question is in `QuizRoundTests`, and
/// the tap that opens one is in `WidgetPuzzleUITests`.
@MainActor
final class WidgetRoundTests: XCTestCase {

    /// What was tapped is asked first, and the widget goes on to its next, that one being asked here now. Without the plan one of
    /// its puzzles opens nothing, and the widget stays where it was.
    func testItStartsWithTheQuestionTappedAndTheWidgetGoesOn() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let context = container.mainContext
        var generator = SeededGenerator(seed: 11)
        let puzzles = WidgetPuzzles.refreshed(nil, answers: .init(), offering: [.nameTheNote, .twoNotes],
                                              from: .init(in: context), using: &generator)
        let first = puzzles.decks[1].questions[0], second = puzzles.decks[1].questions[1]
        XCTAssertNil(WidgetRound.model(for: first.id, from: folder, in: context, isLocked: false), "from no file")
        XCTAssertTrue(try puzzles.write(to: folder))

        XCTAssertNil(WidgetRound.model(for: first.id, from: folder, in: context, isLocked: true))
        XCTAssertNil(PuzzleAnswers.read(from: folder), "it went on from a question that opened nothing")
        let round = try XCTUnwrap(WidgetRound.model(for: first.id, from: folder, in: context, isLocked: false))
        XCTAssertEqual(round.quizzes, [.twoNotes])
        XCTAssertEqual(round.item?.question, try JSONDecoder().decode(QuizQuestion.self, from: first.kept))
        let answers = try XCTUnwrap(PuzzleAnswers.read(from: folder))
        XCTAssertEqual(answers.showing(in: puzzles.decks[1], at: .now)?.question, second)
        XCTAssertEqual(answers.showing(in: puzzles.decks[0], at: .now)?.question, puzzles.decks[0].questions[0])
    }

    /// One that opened before the App Store had answered is finished, and without the plan it's the last.
    func testAnotherRoundOfAPuzzleOnThePlanNeedsThePlan() throws {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        func another(_ quiz: Quiz, hasPlan: Bool) -> Set<Quiz>? {
            WidgetRound.another(of: [quiz], in: container.mainContext, hasPlan: hasPlan)
                .map { Set($0().map(\.question.quiz)) }
        }
        XCTAssertNil(another(.twoNotes, hasPlan: false))
        XCTAssertEqual(another(.twoNotes, hasPlan: true), [.twoNotes])
        XCTAssertEqual(another(.nameTheNote, hasPlan: false), [.nameTheNote], "the free one goes on")
        XCTAssertEqual(another(.nameTheNote, hasPlan: true), [.nameTheNote])
    }
}
