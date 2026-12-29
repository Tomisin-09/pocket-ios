import XCTest
@testable import Pocket

/// A round as it's played (ADR 0378 D5, D10): each question answered once, the count for the end screen,
/// the outcomes the missed questions are kept by, and the time a finished round logs, a minute a question
/// at most.
final class QuizRoundProgressTests: XCTestCase {

    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func items(_ count: Int) -> [QuizRound.Item] {
        (0..<count).map { index in
            let question = NameTheNoteQuestion(spot: NeckSpot(string: 5, fret: index), options: .everything)
            return QuizRound.Item(question: .nameTheNote(question), isBack: false)
        }
    }

    private func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    func testAQuestionIsAnsweredOnceAndTheRoundMovesOnOnlyOnceItIs() {
        var progress = QuizRoundProgress(items: items(2), startedAt: start)
        progress.next(at: at(5))
        XCTAssertEqual(progress.index, 0, "not before it's answered")
        progress.answer(.missed)
        progress.answer(.right)
        XCTAssertEqual(progress.currentAnswer, .missed, "a second tap changes nothing")
        progress.next(at: at(5))
        XCTAssertEqual(progress.index, 1)
        XCTAssertFalse(progress.isOver)
        progress.answer(.right)
        progress.next(at: at(9))
        XCTAssertTrue(progress.isOver)
        XCTAssertNil(progress.current)
    }

    func testTheCountAndTheOutcomesComeFromTheAnswers() {
        let asked = items(4)
        var progress = QuizRoundProgress(items: asked, startedAt: start)
        for (offset, answer) in [QuizRoundProgress.Answer.right, .missed, .heard, .missed].enumerated() {
            progress.answer(answer)
            progress.next(at: at(Double(offset + 1)))
        }
        XCTAssertEqual(progress.right, 1)
        XCTAssertEqual(progress.answered, 3, "one heard has nothing to get right")
        XCTAssertEqual(progress.missed, [asked[1].question, asked[3].question])
        XCTAssertEqual(progress.outcomes.map(\.wasRight), [true, false, nil, false])
    }

    func testAFinishedRoundLogsEachQuestionsTimeAMinuteAtMost() {
        var progress = QuizRoundProgress(items: items(3), startedAt: start)
        progress.answer(.right)
        progress.next(at: at(20))
        progress.answer(.missed)
        XCTAssertNil(progress.loggedSeconds, "a round left before its end logs nothing")
        progress.next(at: at(20 + 600))
        progress.answer(.right)
        progress.next(at: at(20 + 600 + 45))
        XCTAssertEqual(progress.loggedSeconds, 20 + 60 + 45, "the phone left on the table counts a minute")
        XCTAssertEqual(progress.startedAt, start)
    }

    /// The clock starts as the first question can be read. At Start its screen is still coming up, and may be turning.
    func testTheFirstQuestionsClockStartsOnceItCanBeRead() {
        var progress = QuizRoundProgress(items: items(2), startedAt: start)
        progress.begin(at: at(1))
        progress.answer(right: true, at: at(4.5), slowComesBack: true)
        XCTAssertEqual(progress.currentAnswer, .right, "three and a half seconds of it")
        progress.begin(at: at(5))
        XCTAssertEqual(progress.startedAt, at(1), "it starts once")
        progress.next(at: at(6))
        progress.begin(at: at(9))
        progress.answer(right: true, at: at(10), slowComesBack: true)
        XCTAssertEqual(progress.currentAnswer, .slow, "the second's from when it showed")
    }

    /// Every answer right draws the end's tick (ADR 0419): slow ones are right, one heard has nothing to get right, and a
    /// round of only those, or one that isn't over, has none.
    func testEveryAnswerRightIsForTheEndsTick() {
        func isAllRight(_ answers: [QuizRoundProgress.Answer], ends: Bool = true) -> Bool {
            var progress = QuizRoundProgress(items: items(answers.count), startedAt: start)
            for (offset, answer) in answers.enumerated() {
                progress.answer(answer)
                if ends || offset < answers.count - 1 { progress.next(at: at(Double(offset + 1))) }
            }
            return progress.isAllRight
        }
        XCTAssertTrue(isAllRight([.right, .right, .right]))
        XCTAssertTrue(isAllRight([.right, .slow]), "a slow answer is right, though it comes back")
        XCTAssertTrue(isAllRight([.heard, .right]), "nothing to get right in the one heard")
        XCTAssertFalse(isAllRight([.right, .missed, .right]), "one missed is enough")
        XCTAssertFalse(isAllRight([.heard, .heard]), "a round only heard has nothing to be right about")
        XCTAssertFalse(isAllRight([.right, .right], ends: false), "the last answer isn't the end")
    }
}
