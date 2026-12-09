import XCTest
@testable import Pocket

/// **Goals** (ADR 0351 D6, D7): the order of the rows, their rank numbers, *last practised* under the
/// same rule as the time, the row's summary, the middle day, and the hours figure they print. The
/// claims are written by hand, as `PracticeBreakdownGoalTests` writes them.
final class PracticeGoalsTests: XCTestCase {

    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .autoupdatingCurrent
        return calendar
    }()

    private let picking = UUID()
    private let scales = UUID()
    private let chords = UUID()
    private let slowBend = "slow-bend-source"
    private let sunday = "sunday-source"

    private let songGoal = UUID()
    private let speedGoal = UUID()
    private let chordGoal = UUID()
    private let metGoal = UUID()

    /// June 2026.
    private func date(_ day: Int, _ hour: Int = 12, month: Int = 6) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour)) ?? .distantPast
    }

    private var june: DateInterval { PracticeLog.monthInterval(containing: date(15), calendar: calendar) }

    private func run(_ start: Date, _ kind: PracticeRunKind = .exercise, unit: UUID? = nil, minutes: Double,
                     song: String? = nil) -> SessionRecord {
        SessionRecord(startedAt: start, durationSeconds: minutes * 60, kind: kind, unitUID: unit,
                      songSourceID: song)
    }

    private func claim(_ id: UUID, _ title: String, song: String? = nil, met: Bool = false,
                       units: [UUID] = [], since: Date? = nil) -> PracticeBreakdown.GoalClaim {
        PracticeBreakdown.GoalClaim(id: id, title: title, isMet: met,
                                    songSourceIDs: Set([song].compactMap { $0 }),
                                    units: Set(units.map { PracticeBreakdown.UnitClaim(uid: $0, kind: .exercise) }),
                                    since: since)
    }

    /// Unmet goals in rank order, then the met one, as `GoalAttribution.claims` hands them over. The
    /// speed goal and the chord goal both claim the scale exercise; the speed goal ranks higher.
    private func names(chordSince: Date? = nil) -> PracticeBreakdown.Names {
        var names = PracticeBreakdown.Names(
            exercises: [picking: "Alternate Picking", scales: "Scale Runs", chords: "Chord Changes"],
            songs: [slowBend: "Slow Bend", sunday: "Sunday Morning"])
        names.goals = [
            claim(songGoal, "Play Slow Bend", song: slowBend),
            claim(speedGoal, "Build speed", units: [picking, scales]),
            claim(chordGoal, "Chord improvisation", units: [chords, scales], since: chordSince),
            claim(metGoal, "Learn the major scale", met: true, units: [UUID()])
        ]
        return names
    }

    private func lines(_ month: [SessionRecord], all: [SessionRecord]? = nil,
                       names: PracticeBreakdown.Names? = nil) -> [PracticeGoals.Line] {
        PracticeGoals.lines(month: PracticeLog.records(in: june, from: month), all: all ?? month,
                            names: names ?? self.names())
    }

    // MARK: - Order and rank

    /// The player's order, not the minutes': free play is the biggest row here and still comes last,
    /// and the song goal with the least time still comes first.
    func testRowsFollowTheRankingWithFreePlayLast() {
        let result = lines([
            run(date(2), .song, minutes: 5, song: slowBend),
            run(date(3), unit: picking, minutes: 40),
            run(date(4), unit: chords, minutes: 20),
            run(date(5), .song, minutes: 90, song: sunday)
        ])
        XCTAssertEqual(result.map(\.row.title),
                       ["Play Slow Bend", "Build speed", "Chord improvisation", "Free play"])
        XCTAssertEqual(result.map(\.rank), [1, 2, 3, nil])
        XCTAssertEqual(result.last?.isFreePlay, true)
        XCTAssertEqual(result.map(\.row.minutes), [5, 40, 20, 90], "the time is By goal's own")
    }

    /// A met goal comes after the unmet ones, with no rank, and only when it had time (0298 D4).
    func testAMetGoalComesAfterWithNoRank() {
        var named = names()
        let metUnit = UUID()
        named.goals[3] = claim(metGoal, "Learn the major scale", met: true, units: [metUnit])
        let result = lines([run(date(2), unit: metUnit, minutes: 15), run(date(3), unit: picking, minutes: 10)],
                           names: named)
        XCTAssertEqual(result.map(\.row.title),
                       ["Play Slow Bend", "Build speed", "Chord improvisation", "Learn the major scale"])
        XCTAssertEqual(result.last?.rank, nil)
        XCTAssertEqual(result.last?.isMet, true)

        let without = lines([run(date(3), unit: picking, minutes: 10)], names: named)
        XCTAssertFalse(without.contains { $0.isMet }, "a met goal with no time is finished, not waiting")
    }

    /// A goal set after all of the month's practice isn't listed, and the goals under it keep the
    /// numbers Practice ▸ Edit goals shows them with.
    func testAGoalNotListedStillHoldsItsRank() {
        let named = names(chordSince: date(20))
        let result = lines([run(date(2), .song, minutes: 5, song: slowBend),
                            run(date(3), unit: picking, minutes: 10)], names: named)
        XCTAssertFalse(result.contains { $0.row.title == "Chord improvisation" })

        var reordered = named
        reordered.goals.swapAt(1, 2)  // the late goal now ranks 2nd, the speed goal 3rd
        let after = lines([run(date(2), .song, minutes: 5, song: slowBend),
                           run(date(3), unit: picking, minutes: 10)], names: reordered)
        XCTAssertEqual(after.first { $0.row.title == "Build speed" }?.rank, 3)
    }

    /// The guard the echo's tests kept (0171 D7, which still stands): a goal's line carries no total
    /// to divide by, no share and no target. Its time and its date are facts; a field like *covered*
    /// or *percent* would be a score.
    func testALineCarriesNoTotalToDivideBy() {
        let line = lines([run(date(3), unit: picking, minutes: 10)])[0]
        let fields = Set(Mirror(reflecting: line).children.compactMap(\.label))
        XCTAssertEqual(fields, ["row", "rank", "isMet", "isFreePlay", "lastPlayed"])
    }

    // MARK: - Last practised

    /// Read over the whole log: a goal with no time this month can have been practised before it, and
    /// one practised since the month shown says so.
    func testLastPractisedReadsTheWholeLog() {
        let may = run(date(20, month: 5), unit: chords, minutes: 10)
        let july = run(date(2, month: 7), unit: picking, minutes: 10)
        let juneRun = run(date(3), unit: picking, minutes: 10)
        let result = lines([juneRun], all: [may, juneRun, july])
        XCTAssertEqual(result.first { $0.row.title == "Chord improvisation" }?.lastPlayed, may.startedAt)
        XCTAssertEqual(result.first { $0.row.title == "Chord improvisation" }?.row.seconds, 0)
        XCTAssertEqual(result.first { $0.row.title == "Build speed" }?.lastPlayed, july.startedAt)
    }

    func testAGoalNeverPlayedHasNoDate() {
        let result = lines([run(date(3), unit: picking, minutes: 10)])
        XCTAssertNil(result.first { $0.row.title == "Play Slow Bend" }?.lastPlayed)
    }

    /// The scale exercise is claimed by both the speed goal and the chord goal. Its time goes to the
    /// higher-ranked one, and so does its date: the chord goal doesn't read *No time in June* beside
    /// *last practised* on a June run.
    func testARunTwoGoalsClaimDatesOnlyTheHigherRankedOne() {
        let shared = run(date(10), unit: scales, minutes: 20)
        let result = lines([shared])
        XCTAssertEqual(result.first { $0.row.title == "Build speed" }?.lastPlayed, shared.startedAt)
        XCTAssertEqual(result.first { $0.row.title == "Build speed" }?.row.minutes, 20)
        XCTAssertNil(result.first { $0.row.title == "Chord improvisation" }?.lastPlayed)
    }

    func testTheLatestRunWinsWhateverTheOrderGiven() {
        let earlier = run(date(3), unit: picking, minutes: 10)
        let later = run(date(9), unit: picking, minutes: 10)
        let dates = PracticeGoals.lastPlayed([later, earlier], names: names())
        XCTAssertEqual(dates[speedGoal], later.startedAt)
    }

    // MARK: - The row's summary

    func testTheSummaryGivesBothHalves() {
        let result = lines([run(date(3), unit: picking, minutes: 525),
                            run(date(4), .song, minutes: 1375, song: sunday)])
        XCTAssertEqual(PracticeGoals.summary(result), "8 h 45 min on goals · 22 h 55 min free play")
    }

    func testTheSummaryLeavesOutAHalfThatIsNothing() {
        XCTAssertEqual(PracticeGoals.summary(lines([run(date(3), unit: picking, minutes: 30)])),
                       "30 min on goals")
        XCTAssertEqual(PracticeGoals.summary(lines([run(date(4), .song, minutes: 60, song: sunday)])),
                       "1 h free play")
        XCTAssertNil(PracticeGoals.summary([]))
    }

    // MARK: - The middle day

    /// Of the days played, not of the month: twenty-seven empty June days don't drag it to nothing.
    /// Runs on one day add up into that day.
    func testTheMiddleDayCountsOnlyPractisedDays() {
        let records = [run(date(2, 9), minutes: 10), run(date(2, 19), minutes: 30),   // 40 min
                       run(date(9), minutes: 80),
                       run(date(16), minutes: 15)]
        XCTAssertEqual(PracticeGoals.middleDaySeconds(records, in: june, calendar: calendar), 40 * 60)
    }

    /// With an even count, the shorter of the two middle days: a day that happened.
    func testTheMiddleDayOfAnEvenCountIsTheShorterMiddleOne() {
        let records = [run(date(2), minutes: 10), run(date(3), minutes: 20),
                       run(date(4), minutes: 30), run(date(5), minutes: 90)]
        XCTAssertEqual(PracticeGoals.middleDaySeconds(records, in: june, calendar: calendar), 20 * 60)
    }

    func testTheMiddleDayLeavesOutOtherMonthsAndIsNilForNone() {
        let records = [run(date(31, month: 5), minutes: 200), run(date(3), minutes: 25),
                       run(date(1, month: 7), minutes: 200)]
        XCTAssertEqual(PracticeGoals.middleDaySeconds(records, in: june, calendar: calendar), 25 * 60)
        XCTAssertNil(PracticeGoals.middleDaySeconds([], in: june, calendar: calendar))
    }

    // MARK: - The hours figure

    func testTheHoursFigureReadsInMinutesUnderAnHour() {
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 0).text, "0 min")
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 20).text, "<1 min")
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 20).spoken, "less than a minute")
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 59 * 60).text, "59 min")
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 60).spoken, "1 minute")
    }

    func testTheHoursFigureAddsHoursAndDropsARoundHoursMinutes() {
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 60 * 60).text, "1 h")
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 60 * 60).spoken, "1 hour")
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 80 * 60).text, "1 h 20 min")
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 80 * 60).spoken, "1 hour 20 minutes")
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 1375 * 60).text, "22 h 55 min")
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 121 * 60).spoken, "2 hours 1 minute")
    }

    /// Rounded as the rest of the log rounds: 59 min 40 s is the hour the month section would print.
    func testTheHoursFigureRoundsLikeTheLog() {
        XCTAssertEqual(PracticeLog.HoursFigure(seconds: 59 * 60 + 40).text, "1 h")
    }
}
