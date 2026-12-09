import XCTest
@testable import Pocket

/// **When you play** (ADR 0351 D5): parts of the day, weekdays, sitting lengths and the headlines.
/// Boundaries and ties are where this goes quietly wrong, so they are tested rather than eyeballed
/// (AGENTS.md). A fixed UTC, Monday-first, en-GB calendar keeps every hour and weekday a fact.
final class PracticeRhythmTests: XCTestCase {

    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .autoupdatingCurrent
        calendar.firstWeekday = 2
        calendar.locale = Locale(identifier: "en_GB")
        return calendar
    }()

    /// June 2026, which starts on a Monday: the 1st, 8th, 15th… are Mondays, the 7th a Sunday.
    private func date(_ day: Int, _ hour: Int = 12, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 6, day: day, hour: hour, minute: minute))
            ?? .distantPast
    }

    private func run(_ start: Date, minutes: Double) -> SessionRecord {
        SessionRecord(startedAt: start, durationSeconds: minutes * 60, kind: .exercise)
    }

    private var june: DateInterval { PracticeLog.monthInterval(containing: date(15), calendar: calendar) }

    private func rhythm(_ records: [SessionRecord]) -> PracticeRhythm.Month {
        PracticeRhythm.month(records, in: june, calendar: calendar)
    }

    private func seconds(_ part: PracticeRhythm.PartOfDay, in month: PracticeRhythm.Month) -> Double {
        month.parts.first { $0.part == part }?.seconds ?? -1
    }

    // MARK: - Parts of the day

    func testEachHourFallsInTheRightPartOfTheDay() {
        let expected: [Int: PracticeRhythm.PartOfDay] = [
            0: .late, 4: .late, 5: .morning, 11: .morning, 12: .afternoon,
            16: .afternoon, 17: .evening, 21: .evening, 22: .late, 23: .late
        ]
        for (hour, part) in expected {
            XCTAssertEqual(PracticeRhythm.PartOfDay(hour: hour), part, "hour \(hour)")
        }
    }

    /// The part the run **started** in takes all of it, even when it runs past the boundary.
    func testARunCountsInThePartItStartedIn() {
        let month = rhythm([run(date(3, 11, 50), minutes: 30)])
        XCTAssertEqual(seconds(.morning, in: month), 30 * 60)
        XCTAssertEqual(seconds(.afternoon, in: month), 0)
    }

    /// Every part is listed, the empty ones too, in the order of the day.
    func testAllFourPartsAreListedInOrder() {
        let month = rhythm([run(date(3, 19), minutes: 20)])
        XCTAssertEqual(month.parts.map(\.part), [.morning, .afternoon, .evening, .late])
    }

    /// Only runs that started inside the month count: the same half-open window as its figures.
    func testRunsOutsideTheMonthAreLeftOut() {
        let lastOfMay = calendar.date(from: DateComponents(year: 2026, month: 5, day: 31, hour: 23)) ?? .distantPast
        let firstOfJuly = calendar.date(from: DateComponents(year: 2026, month: 7, day: 1, hour: 0)) ?? .distantPast
        let month = rhythm([run(lastOfMay, minutes: 50), run(date(10, 9), minutes: 15),
                            run(firstOfJuly, minutes: 40)])
        XCTAssertEqual(month.parts.reduce(0) { $0 + $1.seconds }, 15 * 60)
        XCTAssertEqual(month.sittingCount, 1)
    }

    // MARK: - Weekdays

    func testWeekdaysFollowTheCalendarsWeekAndAddUpEveryMonday() {
        let month = rhythm([run(date(1, 9), minutes: 10), run(date(8, 9), minutes: 15),   // Mondays
                            run(date(7, 9), minutes: 5)])                                  // a Sunday
        XCTAssertEqual(month.weekdays.map(\.weekday), [2, 3, 4, 5, 6, 7, 1])
        XCTAssertEqual(month.weekdays.first?.seconds, 25 * 60)
        XCTAssertEqual(month.weekdays.last?.seconds, 5 * 60)
    }

    func testWeekOrderStartsOnTheCalendarsFirstWeekday() {
        var sundayFirst = calendar
        sundayFirst.firstWeekday = 1
        XCTAssertEqual(PracticeRhythm.weekOrder(sundayFirst), [1, 2, 3, 4, 5, 6, 7])
        XCTAssertEqual(PracticeRhythm.weekOrder(calendar), [2, 3, 4, 5, 6, 7, 1])
    }

    func testTheBusiestWeekdayNamesItself() {
        let month = rhythm([run(date(7, 9), minutes: 40), run(date(14, 9), minutes: 30),  // Sundays
                            run(date(3, 9), minutes: 20)])                                 // a Wednesday
        XCTAssertEqual(month.weekdayHeadline(calendar: calendar), "Sundays, mostly")
    }

    // MARK: - Headlines and ties

    func testTheBusiestPartOfTheDayIsTheHeadline() {
        let month = rhythm([run(date(2, 19), minutes: 40), run(date(3, 8), minutes: 25)])
        XCTAssertEqual(month.busiestPart, .evening)
        XCTAssertEqual(month.partHeadline, "Evenings, mostly")
    }

    /// Two parts with the same minutes: no part is named, because the numbers didn't name one.
    func testATieNamesNoPart() {
        let month = rhythm([run(date(2, 19), minutes: 30), run(date(3, 8), minutes: 30)])
        XCTAssertNil(month.busiestPart)
        XCTAssertNil(month.partHeadline)
    }

    /// Compared on the rounded minutes the screen prints: 40 and 40.2 both read "40 min", so it is a tie.
    func testATieIsJudgedOnTheMinutesThatArePrinted() {
        let month = rhythm([run(date(2, 19), minutes: 40), run(date(3, 8), minutes: 40.2)])
        XCTAssertNil(month.busiestPart)
    }

    func testAMonthOfNothingHasNoHeadlinesAndNoSummary() {
        let month = rhythm([])
        XCTAssertTrue(month.isEmpty)
        XCTAssertNil(month.busiestPart)
        XCTAssertNil(month.weekdayHeadline(calendar: calendar))
        XCTAssertNil(month.lengthHeadline)
        XCTAssertNil(month.summary)
    }

    // MARK: - Sittings

    /// A gap longer than the log's 30 minutes starts a new sitting; a shorter one doesn't.
    func testSittingsUseTheLogsOwnGap() {
        let month = rhythm([run(date(4, 18), minutes: 10),
                            run(date(4, 18, 30), minutes: 5),    // 20 min after the first ended: same sitting, 15 min
                            run(date(4, 20), minutes: 5)])       // 85 min after: a new one, 5 min
        XCTAssertEqual(month.sittingCount, 2)
        XCTAssertEqual(month.lengths.map(\.count), [1, 1, 0, 0])
    }

    /// Bucketed on the rounded minutes: 9 min 40 s reads "10 min", so it is not *Under 10 min*.
    func testALengthIsBucketedOnItsPrintedMinutes() {
        XCTAssertEqual(PracticeRhythm.SittingLength(minutes: PracticeLog.minutes(9 * 60 + 40)), .tenToTwenty)
        XCTAssertEqual(PracticeRhythm.SittingLength(minutes: 9), .underTen)
        XCTAssertEqual(PracticeRhythm.SittingLength(minutes: 20), .twentyToForty)
        XCTAssertEqual(PracticeRhythm.SittingLength(minutes: 39), .twentyToForty)
        XCTAssertEqual(PracticeRhythm.SittingLength(minutes: 40), .fortyOrMore)
    }

    func testTheMiddleSittingOfAnOddCountIsTheMiddleOne() {
        let month = rhythm([run(date(2, 9), minutes: 10), run(date(3, 9), minutes: 24),
                            run(date(4, 9), minutes: 60)])
        XCTAssertEqual(month.middleSittingMinutes, 24)
        XCTAssertEqual(month.lengthHeadline, "24 min, the middle sitting")
    }

    /// With an even count, the shorter of the two middle sittings: a length a sitting actually ran.
    func testTheMiddleSittingOfAnEvenCountIsTheShorterMiddleOne() {
        let month = rhythm([run(date(2, 9), minutes: 10), run(date(3, 9), minutes: 20),
                            run(date(4, 9), minutes: 30), run(date(5, 9), minutes: 60)])
        XCTAssertEqual(month.middleSittingMinutes, 20)
    }

    // MARK: - The row's summary

    func testTheSummaryJoinsThePartAndTheMiddleSitting() {
        let month = rhythm([run(date(2, 19), minutes: 24), run(date(3, 19), minutes: 30),
                            run(date(4, 8), minutes: 10)])
        XCTAssertEqual(month.summary, "Evenings, mostly · 24 min a sitting")
    }

    func testWithATieTheSummaryIsTheSittingAlone() {
        let month = rhythm([run(date(2, 19), minutes: 30), run(date(3, 8), minutes: 30)])
        XCTAssertEqual(month.summary, "30 min a sitting")
    }
}
