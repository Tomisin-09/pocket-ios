import XCTest
@testable import Pocket

/// The day on a note beside a run: *Today*, *Yesterday*, *15 Dec*, and the year only when it isn't this one.
final class ShortDayTests: XCTestCase {

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/London") ?? .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)))
    }

    private func label(_ date: Date, now: Date) -> String {
        ShortDay.label(date, now: now, calendar: calendar, locale: Locale(identifier: "en_GB"))
    }

    func testTodayAndYesterdayAreSaid() throws {
        let now = try date(2026, 12, 22, hour: 0)
        XCTAssertEqual(label(try date(2026, 12, 22, hour: 23), now: now), "Today")
        XCTAssertEqual(label(try date(2026, 12, 21, hour: 23), now: now), "Yesterday")
        XCTAssertEqual(label(try date(2026, 12, 20), now: now), "20 Dec")
    }

    func testTheYearShowsOnlyWhenItIsntThisOne() throws {
        let now = try date(2026, 1, 1)
        XCTAssertEqual(label(try date(2025, 12, 31), now: now), "Yesterday")
        XCTAssertEqual(label(try date(2025, 12, 15), now: now), "15 Dec 2025")
    }
}
