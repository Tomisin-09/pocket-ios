import XCTest
@testable import Pocket

/// How long ago, in a widget's words, and when they change (ADR 0396 D3).
final class WidgetDayTests: XCTestCase {

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/London") ?? .gmt
        calendar.locale = Locale(identifier: "en_GB")
        return calendar
    }

    /// A time in October 2026, when the clocks go back on the 25th.
    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 10, day: day, hour: hour, minute: minute)))
    }

    /// By the calendar's days, not by hours: late last night is yesterday.
    func testTheWordsGoByTheDay() throws {
        let words = { practised, day in WidgetDay.words(for: practised, on: day, calendar: self.calendar) }
        XCTAssertEqual(words(try date(14, 7), try date(14, 23)), "Today")
        XCTAssertEqual(words(try date(13, 23, 50), try date(14, 0, 5)), "Yesterday")
        XCTAssertEqual(words(try date(11, 23), try date(14, 6)), "3 days ago")
        XCTAssertEqual(words(try date(14, 12), try date(14, 9)), "Today", "a clock put back says nothing odd")
    }

    /// The night the clocks go back is 25 hours long.
    func testAChangeOfClocksIsStillOneDay() throws {
        let words = WidgetDay.words(for: try date(24, 23, 30), on: try date(25, 23), calendar: calendar)
        XCTAssertEqual(words, "Yesterday")
        let changes = WidgetDay.changes(from: try date(24, 18), days: 2, calendar: calendar)
        XCTAssertEqual(changes, [try date(24, 18), try date(25, 0), try date(26, 0)])
    }

    func testItsDrawnAgainAtEachMidnight() throws {
        let changes = WidgetDay.changes(from: try date(14, 9), calendar: calendar)
        XCTAssertEqual(changes.count, 8)
        XCTAssertEqual(changes.first, try date(14, 9))
        XCTAssertEqual(changes[1], try date(15, 0))
        XCTAssertEqual(changes.last, try date(21, 0))
    }
}
