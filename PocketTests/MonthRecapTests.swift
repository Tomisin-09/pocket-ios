import XCTest
@testable import Pocket

/// **‹Month›, in full** (ADR 0351 D1, D2): what the recap says and when its card shows. The tempo
/// lines, *Played most*, the counts and the card's week are pure, so they are pinned here; the picture
/// itself is checked by eye.
final class MonthRecapTests: XCTestCase {

    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .autoupdatingCurrent
        calendar.firstWeekday = 2
        return calendar
    }()

    private let spider = UUID(), pentatonic = UUID(), arpeggio = UUID(), scale = UUID()

    private var names: PracticeBreakdown.Names {
        PracticeBreakdown.Names(exercises: [spider: "Spider Walk", pentatonic: "A minor pentatonic",
                                            arpeggio: "Major arpeggio", scale: "Major scale"],
                                songs: ["bend": "Slow Bend", "sunday": "Sunday Morning", "late": "Late Show"])
    }

    private func date(_ day: Int, month: Int = 11, year: Int = 2026, hour: Int = 19) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? .distantPast
    }

    private var november: DateInterval { PracticeLog.monthInterval(containing: date(15), calendar: calendar) }

    private func drill(_ unit: UUID, _ when: Date, bpm: Int, minutes: Double = 10,
                       perBeat: Int? = 2, label: String? = nil) -> SessionRecord {
        SessionRecord(startedAt: when, durationSeconds: minutes * 60, kind: .exercise, unitUID: unit,
                      tempoBPM: bpm, notesPerBeat: perBeat, unitLabel: label)
    }

    private func song(_ sourceID: String?, _ when: Date, minutes: Double) -> SessionRecord {
        SessionRecord(startedAt: when, durationSeconds: minutes * 60, kind: .song, songSourceID: sourceID)
    }

    private func summary(_ records: [SessionRecord], moments: MonthRecap.Moments = .init()) -> MonthRecap.Summary? {
        MonthRecap.summary(records, month: november, names: names, moments: moments)
    }

    // MARK: - Tempos reached

    func testADrillRaisedTwiceIsOneLineFromWhereTheMonthFoundItToWhereItLeftIt() throws {
        let records = [drill(spider, date(20, month: 10), bpm: 80),
                       drill(spider, date(3), bpm: 84),
                       drill(spider, date(12), bpm: 90),
                       drill(spider, date(25), bpm: 96)]
        let recap = try XCTUnwrap(summary(records))
        XCTAssertEqual(recap.tempos.map(\.name), ["Spider Walk"])
        XCTAssertEqual(recap.tempos.first?.from, 80, "from the best before the month's first new tempo")
        XCTAssertEqual(recap.tempos.first?.to, 96)
        XCTAssertEqual(recap.newTempos, 3, "the count stays the month section's: every new tempo")
    }

    func testATempoIsNewAgainstAllOfHistoryNotTheMonth() throws {
        // 100 in October, so November's 96 beats nothing.
        let records = [drill(spider, date(1, month: 10), bpm: 90), drill(spider, date(2, month: 10), bpm: 100),
                       drill(spider, date(5), bpm: 96)]
        let recap = try XCTUnwrap(summary(records))
        XCTAssertTrue(recap.tempos.isEmpty)
        XCTAssertEqual(recap.newTempos, 0)
    }

    func testDrillsAreOrderedByTheMonthsMinutesNotByTheSizeOfTheJump() throws {
        let records = [drill(spider, date(1), bpm: 60), drill(pentatonic, date(1), bpm: 60),
                       drill(spider, date(4), bpm: 100, minutes: 5),      // +40, little time
                       drill(pentatonic, date(6), bpm: 64, minutes: 40)]  // +4, most time
        let recap = try XCTUnwrap(summary(records))
        XCTAssertEqual(recap.tempos.map(\.name), ["A minor pentatonic", "Spider Walk"])
    }

    func testAtMostThreeDrillsThenHowManyMore() throws {
        var records: [SessionRecord] = []
        for (index, unit) in [spider, pentatonic, arpeggio, scale].enumerated() {
            records.append(drill(unit, date(1), bpm: 60, minutes: Double(40 - index)))
            records.append(drill(unit, date(9), bpm: 70, minutes: Double(40 - index)))
        }
        let recap = try XCTUnwrap(summary(records))
        XCTAssertEqual(recap.tempos.map(\.name), ["Spider Walk", "A minor pentatonic", "Major arpeggio"])
        XCTAssertEqual(recap.moreTempos, 1)
    }

    func testTheRhythmIsNamedOnlyWhenOneDrillHasTwo() throws {
        let records = [drill(spider, date(1), bpm: 80, perBeat: 2), drill(spider, date(2), bpm: 88, perBeat: 2),
                       drill(spider, date(3), bpm: 60, perBeat: 4), drill(spider, date(4), bpm: 66, perBeat: 4),
                       drill(scale, date(5), bpm: 70, perBeat: 2), drill(scale, date(6), bpm: 72, perBeat: 2)]
        let recap = try XCTUnwrap(summary(records))
        XCTAssertEqual(Set(recap.tempos.map(\.name)), ["Spider Walk · 8ths", "Spider Walk · 16ths", "Major scale"])
    }

    func testADeletedDrillKeepsTheNameItWasLoggedUnder() throws {
        let gone = UUID()
        let records = [drill(gone, date(1), bpm: 80, label: "Legato runs"),
                       drill(gone, date(8), bpm: 84, label: "Legato runs")]
        XCTAssertEqual(try XCTUnwrap(summary(records)).tempos.map(\.name), ["Legato runs"])
    }

    // MARK: - Played most

    func testPlayedMostIsTheTwoLibrarySongsWithTheMostTime() throws {
        let records = [song("bend", date(2), minutes: 30), song("sunday", date(3), minutes: 50),
                       song("late", date(4), minutes: 10), song(nil, date(5), minutes: 90),
                       song("deleted-song", date(6), minutes: 80)]
        let recap = try XCTUnwrap(summary(records))
        XCTAssertEqual(recap.playedMost, ["Sunday Morning", "Slow Bend"],
                       "Song not recorded and a song gone from the library are not named")
    }

    // MARK: - Counts and lines

    func testTakesAndNotesAreTheMonthsOwn() throws {
        let moments = MonthRecap.Moments(takes: [date(3), date(30, month: 10), date(1, month: 12, hour: 0)],
                                         notes: [date(1, hour: 0), date(29), date(30, hour: 23)])
        let recap = try XCTUnwrap(summary([song("bend", date(2), minutes: 30)], moments: moments))
        XCTAssertEqual(recap.takes, 1, "midnight on 1 December belongs to December")
        XCTAssertEqual(recap.notes, 3)
    }

    func testTheLineNamesOnlyWhatIsntZero() throws {
        let records = [drill(spider, date(1), bpm: 80), drill(spider, date(2), bpm: 84)]
        let both = try XCTUnwrap(summary(records, moments: .init(takes: [date(3)], notes: [date(4), date(5)])))
        XCTAssertEqual(both.holds, "1 new tempo · 1 take · 2 notes")
        XCTAssertEqual(both.made, "1 take · 2 notes")
        let tempoOnly = try XCTUnwrap(summary(records))
        XCTAssertEqual(tempoOnly.holds, "1 new tempo")
        XCTAssertNil(tempoOnly.made)
    }

    func testAMonthWithNothingToCountReadsItsTime() throws {
        let recap = try XCTUnwrap(summary([song("bend", date(2), minutes: 80)]))
        XCTAssertEqual(recap.holds, "1 h 20 min")
    }

    func testAMonthWithNoNewTempoOpensOnItsMonthPicture() throws {
        let raised = try XCTUnwrap(summary([drill(spider, date(1), bpm: 80), drill(spider, date(2), bpm: 84)]))
        XCTAssertEqual(RecapPicture.Kind.opening(for: raised), .tempos)
        let flat = try XCTUnwrap(summary([song("bend", date(2), minutes: 30)]))
        XCTAssertEqual(RecapPicture.Kind.opening(for: flat), .month,
                       "a Tempos picture with no tempos on it is mostly empty")
    }

    func testAMonthWithNoPracticeHasNoRecap() {
        XCTAssertNil(summary([song("bend", date(2, month: 10), minutes: 30)]))
    }

    // MARK: - The card's week

    func testTheCardShowsForTheFirstSevenDaysOfTheNextMonth() {
        let records = [song("bend", date(12), minutes: 30)]
        XCTAssertEqual(MonthRecap.cardMonth(records, now: date(1, month: 12, hour: 0), calendar: calendar), november)
        XCTAssertEqual(MonthRecap.cardMonth(records, now: date(7, month: 12, hour: 23), calendar: calendar), november)
        XCTAssertNil(MonthRecap.cardMonth(records, now: date(8, month: 12, hour: 0), calendar: calendar))
    }

    func testNoCardForAMonthWithoutPractice() {
        let records = [song("bend", date(12, month: 10), minutes: 30)]
        XCTAssertNil(MonthRecap.cardMonth(records, now: date(2, month: 12), calendar: calendar))
    }

    func testJanuarysCardIsForLastYearsDecember() throws {
        let records = [song("bend", date(20, month: 12), minutes: 30)]
        let month = try XCTUnwrap(MonthRecap.cardMonth(records, now: date(3, month: 1, year: 2027), calendar: calendar))
        XCTAssertEqual(month.start, date(1, month: 12, hour: 0))
    }

    func testAMonthHasARecapRowOnceItIsOver() {
        XCTAssertFalse(MonthRecap.hasEnded(november, now: date(30, hour: 23)))
        XCTAssertTrue(MonthRecap.hasEnded(november, now: date(1, month: 12, hour: 0)))
    }

    func testTheInstrumentLine() {
        XCTAssertEqual(MonthRecap.instrumentLine(.guitar), "on guitar")
        XCTAssertEqual(MonthRecap.instrumentLine(.piano), "on keys")
        XCTAssertEqual(MonthRecap.instrumentLine(.singing), "singing")
        XCTAssertNil(MonthRecap.instrumentLine(.other))
        XCTAssertNil(MonthRecap.instrumentLine(nil))
    }
}
