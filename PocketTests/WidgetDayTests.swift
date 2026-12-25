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

    /// Where they go forward at midnight there isn't one: that day starts at one, and is 23 hours long.
    func testADayWithNoMidnightIsStillADay() throws {
        var havana = calendar
        havana.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Havana"))
        let march = { (day: Int, hour: Int) in
            try XCTUnwrap(havana.date(from: DateComponents(year: 2026, month: 3, day: day, hour: hour)))
        }
        let start = havana.startOfDay(for: try march(8, 12))
        XCTAssertEqual(havana.component(.hour, from: start), 1, "that day has a midnight now, so this shows nothing")

        XCTAssertEqual(WidgetDay.words(for: try march(8, 20), on: try march(9, 9), calendar: havana), "Yesterday")
        XCTAssertEqual(WidgetDay.words(for: try march(8, 20), on: try march(11, 9), calendar: havana), "3 days ago")
        let words = WidgetDay.words(forReminder: try march(9, 7), on: try march(8, 20), calendar: havana,
                                    locale: Locale(identifier: "en_GB"))
        XCTAssertEqual(words, "Tomorrow 07:00")
        XCTAssertEqual(WidgetDay.changes(from: try march(7, 9), days: 2, calendar: havana),
                       [try march(7, 9), start, try march(9, 0)])
        XCTAssertEqual(WidgetDay.changes(from: try march(8, 9), days: 2, calendar: havana),
                       [try march(8, 9), try march(9, 0), try march(10, 0)])
    }

    func testItsDrawnAgainAtEachMidnight() throws {
        let changes = WidgetDay.changes(from: try date(14, 9), calendar: calendar)
        XCTAssertEqual(changes.count, 8)
        XCTAssertEqual(changes.first, try date(14, 9))
        XCTAssertEqual(changes[1], try date(15, 0))
        XCTAssertEqual(changes.last, try date(21, 0))
    }
}
