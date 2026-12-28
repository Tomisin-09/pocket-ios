import SwiftUI
import XCTest
@testable import Pocket

/// **A round of puzzles stands in the column** (ADR 0413 D9): the question and its answer, the bar over them, and the end.
/// Every puzzle's page is a `QuizPage`, so the one with the fewest frets stands for them all.
extension ReadablePageTests {

    func testARoundOfPuzzles() async throws {
        let question = NameTheNoteQuestion(spot: NeckSpot(string: 5, fret: 3), options: .openPosition)
        let model = QuizRoundModel(items: [QuizRound.Item(question: .nameTheNote(question), isBack: false)],
                                   quizzes: [.nameTheNote], settings: QuizSettings(), spelling: .sharps,
                                   instrument: .guitar, tapPause: .none)
        let page = NameTheNotePage(model: model, question: question, isBack: false)
        let bar = QuizRoundBar(progress: model.progress, isAnswered: false, isFullScreen: nil, turn: {}, close: {})
        try await fillsTheColumn(page, "A puzzle", rows: 100..<780, scrolls: false)
        try await fillsTheColumn(atTheTop(bar), "The bar over it", rows: 4..<300, scrolls: false)
        model.settle(false, plays: false)
        try await fillsTheColumn(page, "Its answer", rows: 500..<780, scrolls: false)

        model.next(in: context)
        XCTAssertTrue(model.progress.isOver)
        let end = QuizEndView(model: model, anotherRound: {}, done: {})
        try await fillsTheColumn(end, "A round's end", rows: 100..<600)
        try await fillsTheColumn(end, "Another round, under it", rows: 660..<780)
    }

    /// A guide is one page whichever puzzle it's for (ADR 0418). Over a round that's been turned on its side, it's as wide
    /// as the round.
    func testAPuzzlesGuide() async throws {
        let guide = QuizGuideView(quiz: .twoNotes, instrument: .guitar, spelling: .sharps)
        try await fillsTheColumn(guide, "A guide")
        try await fillsATurnedPhone(guide, "A guide over a turned round")
    }
}
