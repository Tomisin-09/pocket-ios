import XCTest
@testable import Pocket

/// A timed round's clock (ADR 0435 D2), with every moment passed in: it runs while a question waits and at no other time, and a
/// miss adds five seconds once.
final class QuizClockTests: XCTestCase {

    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private func after(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    func testItRunsWhileAQuestionWaitsAndStopsWhileItsAnswerIsRead() {
        var clock = QuizClock(startedAt: start)
        XCTAssertEqual(clock.seconds(at: start), 0)
        XCTAssertEqual(clock.seconds(at: after(3.4)), 3)
        clock.stop(at: after(4.2))
        XCTAssertFalse(clock.isRunning)
        XCTAssertEqual(clock.seconds(at: after(60)), 4, "a minute reading the answer costs nothing")
        clock.start(at: after(60))
        XCTAssertEqual(clock.seconds(at: after(60.7)), 4)
        XCTAssertEqual(clock.seconds(at: after(60.9)), 5, "it goes on from the part of a second it had")
        clock.stop(at: after(62.5))
        XCTAssertEqual(clock.answering, 6.7, accuracy: 0.001)
        XCTAssertEqual(clock.seconds(at: after(1000)), 6)
    }

    func testStoppingOrStartingItTwiceChangesNothing() {
        var clock = QuizClock(startedAt: start)
        clock.start(at: after(5))
        XCTAssertEqual(clock.seconds(at: after(8)), 8, "started again while it ran, it lost what it had")
        clock.stop(at: after(8))
        clock.stop(at: after(20))
        XCTAssertEqual(clock.answering, 8, accuracy: 0.001)
    }

    func testAMissAddsFiveSecondsAndNothingElseDoes() {
        var clock = QuizClock(startedAt: start)
        clock.stop(at: after(10))
        clock.miss()
        XCTAssertEqual(clock.seconds(at: after(10)), 15)
        clock.start(at: after(11))
        clock.stop(at: after(12))
        clock.miss()
        XCTAssertEqual(clock.seconds(at: after(30)), 21)
        XCTAssertEqual(clock.misses, 2)
        XCTAssertEqual(clock.answering, 11, accuracy: 0.001)
    }

    /// The phone's own clock can be set back mid-question.
    func testAClockSetBackNeverTakesTimeOff() {
        var clock = QuizClock(startedAt: start)
        clock.stop(at: after(-30))
        XCTAssertEqual(clock.seconds(at: after(-30)), 0)
    }

    /// The screen is redrawn at `turnsAt` and every second after, and each time it has a new second to say.
    func testItTurnsAsTheScreenIsRedrawn() throws {
        var clock = QuizClock(startedAt: start)
        clock.stop(at: after(2.75))
        XCTAssertNil(clock.turnsAt, "it's still while it's stopped")
        clock.start(at: after(10))
        let turns = try XCTUnwrap(clock.turnsAt)
        XCTAssertEqual(turns.timeIntervalSince(start), 9.25, accuracy: 0.001)
        for second in 1...100 {
            let redrawn = turns.addingTimeInterval(Double(second))
            XCTAssertEqual(clock.seconds(at: redrawn), 2 + second)
            XCTAssertEqual(clock.seconds(at: redrawn.addingTimeInterval(-0.004)), 2 + second, "drawn a moment early")
            XCTAssertEqual(clock.seconds(at: redrawn.addingTimeInterval(-0.02)), 1 + second)
        }
    }

    // MARK: - What it says

    func testATimeIsMinutesAndSeconds() {
        XCTAssertEqual([0, 9, 60, 84, 605, 3_725].map(QuizCopy.time),
                       ["0:00", "0:09", "1:00", "1:24", "10:05", "62:05"])
        XCTAssertEqual([0, 1, 60, 84, 121].map(QuizCopy.spokenTime),
                       ["0 seconds", "1 second", "1 minute", "1 minute 24 seconds", "2 minutes 1 second"])
    }

    func testTheEndSaysWhetherItsTheQuickest() {
        func said(_ seconds: Int, before: Int?) -> String {
            QuizCopy.verdict(QuizRoundTime(seconds: seconds, misses: 0, before: before))
                .replacingOccurrences(of: QuizCopy.tie, with: " ")
        }
        XCTAssertEqual(said(84, before: nil), "Quickest so far", "the first there's been")
        XCTAssertEqual(said(84, before: 85), "Quickest so far")
        XCTAssertEqual(said(84, before: 84), "The same as your quickest")
        XCTAssertEqual(said(84, before: 72), "Quickest so far 1:12")
        XCTAssertEqual(QuizCopy.spokenVerdict(QuizRoundTime(seconds: 84, misses: 0, before: 72)),
                       "Quickest so far, 1 minute 12 seconds")
    }

    func testItSaysHowMuchOfItIsForMisses() {
        func said(_ misses: Int) -> String? {
            QuizCopy.missesLine(QuizRoundTime(seconds: 84, misses: misses, before: nil))?
                .replacingOccurrences(of: QuizCopy.tie, with: " ")
        }
        XCTAssertNil(said(0))
        XCTAssertEqual(said(1), "5 seconds of it is for 1 miss.")
        XCTAssertEqual(said(3), "15 seconds of it is for 3 misses.")
    }

    func testTheListSaysTheTimeToBeatOrWhatAMissAdds() {
        XCTAssertEqual(QuizCopy.toBeat(72).replacingOccurrences(of: QuizCopy.tie, with: " "), "Quickest so far 1:12")
        XCTAssertEqual(QuizCopy.toBeat(nil).replacingOccurrences(of: QuizCopy.tie, with: " "),
                       "Each miss adds 5 seconds.")
    }

    /// At a large text size these run over a line, and "5" was left at the end of one with "seconds" on the next.
    func testANumberStaysOnTheLineWithItsWord() throws {
        let said = [QuizCopy.toBeat(nil), QuizCopy.toBeat(72), QuizCopy.timeTheRoundDetail,
                    try XCTUnwrap(QuizCopy.missesLine(QuizRoundTime(seconds: 84, misses: 1, before: nil))),
                    try XCTUnwrap(QuizCopy.missesLine(QuizRoundTime(seconds: 84, misses: 3, before: nil)))]
        for line in said {
            XCTAssertNotNil(line.range(of: "[0-9]", options: .regularExpression), line)
            XCTAssertNil(line.range(of: "[0-9] [a-z]", options: .regularExpression), line)
        }
    }
}
