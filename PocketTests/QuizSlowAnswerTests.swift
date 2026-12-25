import SwiftData
import XCTest
@testable import Pocket

/// Slow answers come back (ADR 0379 D3): with the setting on, a right Name the note answer given four seconds
/// or more after its question showed is slow. It counts as right on the end screen, and it's kept to come
/// back, as a missed one is. Nothing is shown counting, and no other puzzle is timed.
@MainActor
final class QuizSlowAnswerTests: XCTestCase {

    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    /// A Name the note question on the A string; fret 3 is C.
    private func note(_ fret: Int) -> QuizQuestion {
        .nameTheNote(NameTheNoteQuestion(spot: NeckSpot(string: 4, fret: fret), options: .everything))
    }

    private func items(_ questions: [QuizQuestion]) -> [QuizRound.Item] {
        questions.map { QuizRound.Item(question: $0, isBack: false) }
    }

    func testARightAnswerIsSlowFromFourSecondsAfterItsQuestionShowedOnlyWhenAsked() {
        var progress = QuizRoundProgress(items: items([note(3), note(5), note(7), note(8)]), startedAt: start)
        progress.answer(right: true, at: at(3.9), slowComesBack: true)
        XCTAssertEqual(progress.currentAnswer, .right)
        progress.next(at: at(30))
        progress.answer(right: true, at: at(34), slowComesBack: true)
        XCTAssertEqual(progress.currentAnswer, .slow, "four seconds from the question showing, not the round")
        progress.next(at: at(35))
        progress.answer(right: false, at: at(60), slowComesBack: true)
        XCTAssertEqual(progress.currentAnswer, .missed, "a wrong answer is missed however long it took")
        progress.next(at: at(61))
        progress.answer(right: true, at: at(90), slowComesBack: false)
        XCTAssertEqual(progress.currentAnswer, .right, "nothing is slow with the setting off")
        XCTAssertEqual(QuizRoundProgress.slowSeconds, 4, "the mockup's")
        XCTAssertEqual(progress.right, 3, "a slow answer is right on the end screen")
        XCTAssertEqual(progress.slow, 1)
        XCTAssertEqual(progress.answered, 4)
        XCTAssertEqual(progress.outcomes.map(\.wasSlow), [false, true, false, false])
        XCTAssertEqual(progress.outcomes.map(\.comesBack), [false, true, true, false])
    }

    func testASlowAnswerIsKeptAndALaterQuickOneLetsItGo() {
        let slow = MissedQuestions.Outcome(question: note(3), wasRight: true, wasSlow: true)
        let kept = MissedQuestions.after([slow], at: at(100), kept: [])
        XCTAssertEqual(kept, [MissedQuestion(question: note(3), missed: at(100))])
        XCTAssertEqual(MissedQuestions.after([slow], at: at(300), kept: kept),
                       [MissedQuestion(question: note(3), missed: at(300))], "kept once, as of its newest")
        let quick = MissedQuestions.Outcome(question: note(3), wasRight: true)
        XCTAssertEqual(MissedQuestions.after([quick], at: at(200), kept: kept), [])
        XCTAssertFalse(MissedQuestions.Outcome(question: note(3), wasRight: nil, wasSlow: true).comesBack)
    }

    /// The round screen times Name the note only, and the end keeps the slow one.
    func testTheRoundTimesNameTheNoteOnlyAndKeepsTheSlowOne() throws {
        var settings = QuizSettings()
        settings.nameTheNote.slowComesBack = true
        let gap = QuizQuestion.hearTheGap(GapQuestion(interval: 7, direction: .ascending, first: 45,
                                                      choices: [3, 4, 7, 12]))
        let model = QuizRoundModel(items: items([note(3), gap, note(5)]), quizzes: [.nameTheNote, .hearTheGap],
                                   settings: settings, spelling: .sharps, instrument: .guitar,
                                   startedAt: start.addingTimeInterval(-3), tapPause: .none)
        XCTAssertEqual(model.progress.startedAt, at(-3))
        model.begin(at: start)
        XCTAssertEqual(model.progress.startedAt, start, "its first question could be read three seconds after Start")
        let container = try ModelContainer(for: PracticeRun.self, MissedQuizQuestion.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        model.choose(0, at: at(6))
        XCTAssertTrue(model.wasRight)
        XCTAssertTrue(model.wasSlow, "C, six seconds in")
        model.next(in: context, at: at(7))
        model.choose(7, at: at(40))
        XCTAssertTrue(model.wasRight)
        XCTAssertFalse(model.wasSlow, "Hear the gap isn't timed")
        model.next(in: context, at: at(41))
        model.choose(2, at: at(43))
        XCTAssertTrue(model.wasRight)
        XCTAssertFalse(model.wasSlow, "two seconds after it showed")
        model.next(in: context, at: at(44))
        XCTAssertTrue(model.progress.isOver)
        let kept = try context.fetch(FetchDescriptor<MissedQuizQuestion>())
        XCTAssertEqual(kept.compactMap(\.missed).map(\.question), [note(3)])
        XCTAssertEqual(model.progress.right, 3)
        XCTAssertEqual(model.progress.slow, 1)
    }

    func testWithTheSettingOffNameTheNoteIsNeverSlow() {
        let model = QuizRoundModel(items: items([note(3)]), quizzes: [.nameTheNote], settings: QuizSettings(),
                                   spelling: .sharps, instrument: .guitar, startedAt: start, tapPause: .none)
        model.choose(0, at: at(600))
        XCTAssertTrue(model.wasRight)
        XCTAssertFalse(model.wasSlow)
        XCTAssertFalse(QuizSettings().nameTheNote.slowComesBack, "it starts off")
    }

    func testTheEndScreenSaysHowManySlowAnswersComeBack() {
        XCTAssertEqual(QuizCopy.slowComeBack(1), "One slow answer comes back too.")
        XCTAssertEqual(QuizCopy.slowComeBack(3), "3 slow answers come back too.")
        XCTAssertEqual(QuizCopy.slowAnswer, "It took a while, so it comes back in a later round.")
    }
}
