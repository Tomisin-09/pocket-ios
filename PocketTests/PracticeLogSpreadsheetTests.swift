import XCTest
@testable import Pocket

/// **Export as spreadsheet** (ADR 0351 D8): the CSV's columns, its order, the names it gives, and that
/// what a spreadsheet reads back is the text that went in, never a formula.
final class PracticeLogSpreadsheetTests: XCTestCase {

    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .autoupdatingCurrent
        return calendar
    }()

    private let spider = UUID(), riff = UUID(), gone = UUID()

    private var names: PracticeBreakdown.Names {
        PracticeBreakdown.Names(exercises: [spider: "Spider Walk"],
                                loops: [riff: .init(name: "Main riff", songSourceID: "bend")],
                                songs: ["bend": "Slow Bend"],
                                exerciseSongs: [spider: "bend"])
    }

    private func date(_ day: Int, hour: Int = 19, minute: Int = 5) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))
            ?? .distantPast
    }

    private func rows(_ records: [SessionRecord]) -> [[String]] {
        records.sorted { $0.startedAt < $1.startedAt }
            .map { PracticeLogSpreadsheet.row($0, names: names, calendar: calendar) }
    }

    // MARK: - Rows

    func testAnExerciseRunSaysWhenHowLongWhatAndItsTempo() {
        let run = SessionRecord(startedAt: date(3, hour: 7, minute: 30), durationSeconds: 754, kind: .exercise,
                                unitUID: spider, tempoBPM: 96, notesPerBeat: 4)
        XCTAssertEqual(rows([run]).first,
                       ["2026-11-03", "07:30", "12.6", "Exercise", "Spider Walk", "Slow Bend", "96", "Sixteenths", ""])
    }

    func testALoopRunGivesItsSpeedAndItsSongNotABPM() {
        let run = SessionRecord(startedAt: date(4), durationSeconds: 600, kind: .loop, unitUID: riff,
                                tempoPercent: 85, songSourceID: "bend")
        XCTAssertEqual(rows([run]).first,
                       ["2026-11-04", "19:05", "10.0", "Loop", "Main riff", "Slow Bend", "", "", "85"])
    }

    func testAPlayAlongIsItsSongTwiceAndAMetronomeRunHasNoSong() {
        let playAlong = SessionRecord(startedAt: date(5), durationSeconds: 300, kind: .song, songSourceID: "bend")
        let click = SessionRecord(startedAt: date(6), durationSeconds: 300, kind: .metronome, notesPerBeat: 2)
        XCTAssertEqual(rows([playAlong, click]).map { Array($0[3...8]) },
                       [["Song", "Slow Bend", "Slow Bend", "", "", ""],
                        ["Metronome", "Metronome", "", "", "", ""]],
                       "a rhythm with no tempo says nothing on its own")
    }

    func testADeletedUnitReadsByTheNameItWasLoggedUnder() {
        let exercise = SessionRecord(startedAt: date(7), durationSeconds: 60, kind: .exercise, unitUID: gone,
                                     unitLabel: "Legato runs")
        let song = SessionRecord(startedAt: date(8), durationSeconds: 60, kind: .song,
                                 songSourceID: "deleted", unitLabel: "Old tune")
        XCTAssertEqual(rows([exercise, song]).map { [$0[4], $0[5]] },
                       [["Legato runs", ""], ["Old tune", "Old tune"]])
    }

    func testRunsAreOldestFirstUnderTheHeader() {
        let late = SessionRecord(startedAt: date(20), durationSeconds: 60, kind: .metronome)
        let early = SessionRecord(startedAt: date(2), durationSeconds: 60, kind: .metronome)
        let lines = PracticeLogSpreadsheet.text([late, early], names: names, calendar: calendar)
            .components(separatedBy: "\r\n")
        XCTAssertEqual(lines.count, 4, "header, two runs, and the empty string after the last CRLF")
        XCTAssertEqual(lines[0], PracticeLogSpreadsheet.header.joined(separator: ","))
        XCTAssertTrue(lines[1].hasPrefix("2026-11-02,"))
        XCTAssertTrue(lines[2].hasPrefix("2026-11-20,"))
        XCTAssertEqual(lines[3], "")
    }

    func testTheDateIsTheCalendarsDayNotUTCs() {
        var tokyo = Calendar(identifier: .gregorian)
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo") ?? .autoupdatingCurrent
        // 20:00 UTC on 2 November is 05:00 on 3 November in Tokyo.
        let run = SessionRecord(startedAt: date(2, hour: 20, minute: 0), durationSeconds: 60, kind: .metronome)
        let row = PracticeLogSpreadsheet.row(run, names: names, calendar: tokyo)
        XCTAssertEqual(Array(row[0...1]), ["2026-11-03", "05:00"])
    }

    // MARK: - Cells

    func testACellWithACommaQuoteOrLineBreakIsQuoted() {
        XCTAssertEqual(PracticeLogSpreadsheet.cell("Slow Bend"), "Slow Bend")
        XCTAssertEqual(PracticeLogSpreadsheet.cell("Bend, slowly"), "\"Bend, slowly\"")
        XCTAssertEqual(PracticeLogSpreadsheet.cell("The \"big\" riff"), "\"The \"\"big\"\" riff\"")
        XCTAssertEqual(PracticeLogSpreadsheet.cell("Verse\nChorus"), "\"Verse\nChorus\"")
        XCTAssertEqual(PracticeLogSpreadsheet.cell(" padded"), "\" padded\"")
    }

    func testANameThatStartsLikeAFormulaIsReadAsText() {
        XCTAssertEqual(PracticeLogSpreadsheet.cell("=HYPERLINK(\"x\")"), "\"'=HYPERLINK(\"\"x\"\")\"")
        XCTAssertEqual(PracticeLogSpreadsheet.cell("+44 riff"), "'+44 riff")
        XCTAssertEqual(PracticeLogSpreadsheet.cell("-5 drill"), "'-5 drill")
        XCTAssertEqual(PracticeLogSpreadsheet.cell("@home"), "'@home")
        XCTAssertEqual(PracticeLogSpreadsheet.cell("\tTabbed"), "'\tTabbed")
        XCTAssertEqual(PracticeLogSpreadsheet.cell("Riff = good"), "Riff = good", "only the first character counts")
    }

    // MARK: - The file

    func testTheFileOpensWithAByteOrderMarkAndIsUTF8() throws {
        let run = SessionRecord(startedAt: date(3), durationSeconds: 60, kind: .song, songSourceID: "bend")
        let data = PracticeLogSpreadsheet.data([run], names: names, calendar: calendar)
        XCTAssertEqual(Array(data.prefix(3)), [0xEF, 0xBB, 0xBF])
        let text = try XCTUnwrap(String(bytes: data.dropFirst(3), encoding: .utf8), "not UTF-8")
        XCTAssertEqual(text, PracticeLogSpreadsheet.text([run], names: names, calendar: calendar))
    }

    func testAnEmptyLogIsTheHeaderAlone() {
        XCTAssertEqual(PracticeLogSpreadsheet.text([], names: names, calendar: calendar),
                       PracticeLogSpreadsheet.header.joined(separator: ",") + "\r\n")
    }

    func testTheFileIsNamedForTheDayItWasTaken() {
        let name = PracticeLogSpreadsheet.fileName(now: date(9), locale: Locale(identifier: "en_GB"),
                                                   timeZone: TimeZone(secondsFromGMT: 0) ?? .autoupdatingCurrent)
        XCTAssertEqual(name, "Red Moon practice log · 9 Nov 2026.csv")
    }
}
