import XCTest
@testable import Pocket

/// **Which reminder the widget shows, and when that changes** (ADR 0406 D2). Everything is asked in one calendar and one time
/// zone, so nothing here turns on where or when it runs. 7 January 2027 is a Thursday.
final class NextReminderTests: XCTestCase {

    private let british = Locale(identifier: "en_GB")

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func january(_ day: Int, _ hour: Int = 0, _ minute: Int = 0) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour, minute: minute)))
    }

    private func routine(_ name: String, on days: Set<Int>, at hour: Int, _ minute: Int = 0)
        -> WidgetSnapshot.RemindedRoutine {
        WidgetSnapshot.RemindedRoutine(
            id: UUID(), name: name, size: "2 blocks", shortSize: "2 blocks", symbols: ["flame", "stairs"],
            schedule: PracticeReminderPlan.Schedule(isOn: true, weekdays: days, hour: hour, minute: minute))
    }

    private let everyDay = Set(PracticeReminderPlan.weekdayRange)
    private let thursday: Set<Int> = [5]

    private func shown(_ reminders: WidgetSnapshot.Reminders, at now: Date) -> String? {
        reminders.showing(at: now, calendar: calendar).map {
            "\($0.routine.name) " + WidgetDay.words(forReminder: $0.date, on: now, calendar: calendar, locale: british)
        }
    }

    // MARK: - Which one

    func testItShowsTheNextToCome() throws {
        let reminders = WidgetSnapshot.Reminders(routines: [routine("Evening", on: thursday, at: 18),
                                                            routine("Morning", on: everyDay, at: 7, 30)])
        XCTAssertEqual(shown(reminders, at: try january(7, 6)), "Morning Today 07:30")
        XCTAssertEqual(shown(reminders, at: try january(7, 12)), "Evening Today 18:00")
        XCTAssertEqual(shown(reminders, at: try january(7, 22)), "Morning Tomorrow 07:30")
        XCTAssertNil(shown(WidgetSnapshot.Reminders(), at: try january(7)))
    }

    /// When a reminder has just gone off is when its Start is wanted, so the widget doesn't move on for an hour.
    func testOneStaysUpForTheHourAfterItGoesOff() throws {
        let reminders = WidgetSnapshot.Reminders(routines: [routine("Evening", on: thursday, at: 18),
                                                            routine("Morning", on: everyDay, at: 7, 30)])
        XCTAssertEqual(shown(reminders, at: try january(7, 7, 30)), "Morning Today 07:30")
        XCTAssertEqual(shown(reminders, at: try january(7, 8, 29)), "Morning Today 07:30")
        XCTAssertEqual(shown(reminders, at: try january(7, 8, 30)), "Evening Today 18:00")
    }

    func testALaterOneTakesItsPlaceAsItGoesOff() throws {
        let reminders = WidgetSnapshot.Reminders(routines: [routine("First", on: everyDay, at: 7, 30),
                                                            routine("Second", on: everyDay, at: 8)])
        XCTAssertEqual(shown(reminders, at: try january(7, 7, 59)), "First Today 07:30")
        XCTAssertEqual(shown(reminders, at: try january(7, 8)), "Second Today 08:00")
        XCTAssertEqual(shown(reminders, at: try january(7, 8, 45)), "Second Today 08:00")
        XCTAssertEqual(shown(reminders, at: try january(7, 9)), "First Tomorrow 07:30")
    }

    /// Two for the same minute: the same one before it goes off and after.
    func testTwoAtOnceDontSwapPlaces() throws {
        let reminders = WidgetSnapshot.Reminders(routines: [routine("First", on: everyDay, at: 8),
                                                            routine("Second", on: everyDay, at: 8)])
        XCTAssertEqual(shown(reminders, at: try january(7, 7)), "First Today 08:00")
        XCTAssertEqual(shown(reminders, at: try january(7, 8, 10)), "First Today 08:00")
    }

    /// The time is the one on the clock, wherever the phone is. A date worked out in London would be half past two in
    /// New York.
    func testItsTheTimeOnThePhonesOwnClock() throws {
        let reminders = WidgetSnapshot.Reminders(routines: [routine("Morning", on: everyDay, at: 7, 30)])
        var newYork = calendar
        newYork.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        let now = try january(7, 10)        // five in the morning there
        let next = try XCTUnwrap(reminders.showing(at: now, calendar: newYork))
        XCTAssertEqual(WidgetDay.words(forReminder: next.date, on: now, calendar: newYork, locale: british),
                       "Today 07:30")
        XCTAssertEqual(next.date, try january(7, 12, 30))
    }

    // MARK: - When it changes

    func testItNamesEachMomentItSaysSomethingElse() throws {
        let reminders = WidgetSnapshot.Reminders(routines: [routine("Morning", on: thursday, at: 7, 30)])
        XCTAssertEqual(reminders.changes(from: try january(7, 6), days: 2, calendar: calendar),
                       [try january(7, 6), try january(7, 7, 30), try january(7, 8, 30), try january(8),
                        try january(9)])
        XCTAssertEqual(reminders.changes(from: try january(7, 8), days: 1, calendar: calendar),
                       [try january(7, 8), try january(7, 8, 30), try january(8)], "its hour is already running")
    }

    /// iOS draws the widget at those moments and at no other, so between two of them nothing it says may change. Checked
    /// every ten minutes for three days, over a midnight inside an hour and two reminders inside one.
    func testNothingChangesBetweenThoseMoments() throws {
        let reminders = WidgetSnapshot.Reminders(routines: [
            routine("Late", on: [4, 5], at: 23, 40), routine("Morning", on: everyDay, at: 7, 30),
            routine("Straight after", on: [5, 6], at: 8)])
        let start = try january(6, 20), moments = reminders.changes(from: start, days: 3, calendar: calendar)
        XCTAssertEqual(moments, moments.sorted())
        XCTAssertEqual(Set(moments).count, moments.count, "drawn twice for one moment")
        var seen = Set<String>()
        for step in 0..<(3 * 24 * 6) {
            let now = start.addingTimeInterval(Double(step) * 600)
            let drawn = try XCTUnwrap(moments.last { $0 <= now }), said = shown(reminders, at: now)
            XCTAssertEqual(said, shown(reminders, at: drawn), "at \(now), drawn at \(drawn)")
            seen.insert(said ?? "")
        }
        XCTAssertTrue(seen.isSuperset(of: ["Late Today 23:40", "Late Yesterday 23:40", "Morning Tomorrow 07:30",
                                           "Straight after Today 08:00"]), "\(seen)")
    }

    /// A hundred routines could name thousands of moments. iOS asks again when it runs out.
    func testTheListIsKeptShort() throws {
        let routines = (0..<12).map { routine("R\($0)", on: everyDay, at: $0 + 6) }
        let reminders = WidgetSnapshot.Reminders(routines: routines)
        let now = try january(7, 5)
        let moments = reminders.changes(from: now, most: 20, calendar: calendar)
        XCTAssertEqual(moments.count, 20)
        XCTAssertEqual(moments.first, now)
        XCTAssertEqual(WidgetSnapshot.Reminders().changes(from: now, days: 1, calendar: calendar),
                       [now, try january(8)])
    }

    // MARK: - What it says

    func testTheDayIsSaidTheWayYouWouldSayIt() throws {
        let now = try january(7, 9)
        func said(_ day: Int, isShort: Bool = false) throws -> String {
            WidgetDay.words(forReminder: try january(day, 18, 5), on: now, isShort: isShort, calendar: calendar,
                            locale: british)
        }
        XCTAssertEqual(try said(7), "Today 18:05")
        XCTAssertEqual(try said(8), "Tomorrow 18:05")
        XCTAssertEqual(try said(9), "Saturday 18:05")
        XCTAssertEqual(try said(13), "Wednesday 18:05")
        XCTAssertEqual(try said(14), "Next Thursday 18:05", "today is a Thursday too")
        XCTAssertEqual(try said(9, isShort: true), "Sat 18:05")
        XCTAssertEqual(try said(14, isShort: true), "Next Thu 18:05")
    }

    /// The clock follows the phone's own setting, as the app's does.
    func testATwelveHourClockSaysSo() throws {
        let said = WidgetDay.words(forReminder: try january(7, 18, 5), on: try january(7), calendar: calendar,
                                   locale: Locale(identifier: "en_US"))
        XCTAssertEqual(said.replacingOccurrences(of: "\u{202F}", with: " "), "Today 6:05 PM")
    }

    // MARK: - The lock and the bell

    /// Nobody who has paid meets a lock because the App Store was slow, and nobody gets the plan for the same reason. Nor is
    /// the bell uncrossed by a launch in the background that never asked.
    func testTheLockAndTheBellAreAsTheyWereUntilTheresAnAnswer() {
        typealias Reminders = WidgetSnapshot.Reminders
        XCTAssertFalse(Reminders.answered(false, before: true))
        XCTAssertTrue(Reminders.answered(true, before: false))
        XCTAssertFalse(Reminders.answered(nil, before: false))
        XCTAssertTrue(Reminders.answered(nil, before: true))
        XCTAssertFalse(Reminders.answered(nil, before: nil))
    }
}
