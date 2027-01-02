import SwiftUI
import XCTest
@testable import Pocket

/// **The Journal and the Practice log in large text** (ADR 0440 D7): nothing they say is cut, and no word is broken in two, at
/// any accessibility text size on an iPhone SE. At 235% a take said *Ta…* and *0:4 / 7*, and the log's 57 was a 5 over a 7.
@available(iOS 18.0, *)
@MainActor
final class LargeTextRowsTests: XCTestCase {
    private static let noon = Date(timeIntervalSince1970: 1_798_891_200)

    override func setUp() async throws { try skipBeforeTextsSayHowTheyCameOut() }

    // MARK: - The Journal

    private func take(named name: String, pinned: Bool) -> Recording {
        let take = Recording(fileName: "none.m4a", duration: 47, createdAt: Self.noon)
        take.title = name
        take.note = "Cleaner"
        take.isPinned = pinned
        return take
    }

    func testATakeSaysItsNameAndBothItsTimes() throws {
        let link = JournalThreadLink(count: 12, name: "Verse riff") {}
        for (name, pinned) in [("Take 1", true), ("Slower, with the other pick", false)] {
            let take = take(named: name, pinned: pinned)
            let owner = "Slow Bend · Verse riff"
            let row = JournalTakeRow(take: take, ownerLabel: owner, onOpenOwner: {}, isPlaying: false,
                                     onToggle: {}, onOpen: {}, thread: link)
            let time = take.createdAt.formatted(date: .omitted, time: .shortened)
            try assertWholeInLargeText(row, says: [name, "0:47", time, "Slow Bend · Verse riff", "12 entries"], name)
        }
    }

    /// The same in the Takes sheet, with its day beside its time. GitHub's simulator has a 12-hour clock: *12:00 PM* is half as wide again.
    func testATakeInItsSheetSaysItsNameItsLengthAndItsDay() throws {
        for name in ["Take 1", "Slower, with the other pick"] {
            let take = take(named: name, pinned: false)
            let row = TakeRow(take: take, isPlaying: false, onToggle: {}, onOpen: {})
            let day = take.createdAt.formatted(date: .abbreviated, time: .shortened)
            try assertWholeInLargeText(row, says: [name + "  ", "0:47", day], name)
        }
    }

    func testAnEntrySaysItsKindItsTimeAndWhatItIsAbout() throws {
        for kind in EntryKind.allCases {
            let entry = JournalEntry(text: "Keep the picking hand quiet", kind: kind, masteryAtEntry: nil,
                                     commandTempoAtEntry: nil, createdAt: Self.noon)
            let row = JournalEntryRow(entry: entry, ownerLabel: "Alternate Picking · exercise", onOpenOwner: {})
            let time = entry.createdAt.formatted(date: .omitted, time: .shortened)
            let says = ["\(kind.emoji) \(kind.label)", time, "Alternate Picking · exercise"]
            try assertWholeInLargeText(row, says: says, kind.label)
        }
    }

    /// Two ends of a line in every width a row can have. Side by side they're both whole, and where they aren't they're one over
    /// the other: with ten points to spare *0:47* was offered half the line, and broke.
    func testTheTwoEndsOfALineAreWholeInAnyWidth() throws {
        let line = LineEnds {
            HStack(spacing: 8) { Text("0:47"); Image(systemName: "text.alignleft") }
        } trailing: {
            HStack(spacing: 8) { Text("12:10") }
        }
        .font(.pocketMono(.caption))
        for width in stride(from: 150.0, through: 400, by: 5) {
            let screen = try DrawnScreen(line, size: CGSize(width: width, height: 300), text: .accessibility3)
            defer { screen.close() }
            XCTAssertEqual(screen.read().broken(saying: ["0:47", "12:10"]), [], "in \(width)")
        }
    }

    func testTheShowChipIsWholeBesideTheMonthsOrOverThem() throws {
        let months = (0..<6).map { Self.noon.addingTimeInterval(-86_400 * 31 * Double($0)) }
        for title in ["Show…", "Show: Loop or Session"] {
            let rail = JournalMonthRail(months: months, showTitle: title, isFiltering: title != "Show…",
                                        onChooseKinds: {}, onPickMonth: { _ in })
            try assertWholeInLargeText(rail.padding(.horizontal, -20), says: [title], title)
        }
    }

    // MARK: - The Practice log

    /// Every day of a month, and the month's name. At 312% the days from the 10th on were *…*, and the name was *Septem / ber*.
    func testAMonthsDaysAreAllThere() throws {
        let calendar = Calendar(identifier: .gregorian)
        let first = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 9, day: 1)))
        let days = (0..<30).compactMap { calendar.date(byAdding: .day, value: $0, to: first) }
        let grid = JournalMonthGrid(daysWithEntries: Set(days), month: .constant(first), onPick: { _ in },
                                    calendar: calendar)
        try assertWholeInLargeText(grid, says: ["September 2026"] + (1...30).map(String.init), "September", margin: 0)
    }

    func testTheLogsFiguresAreWhole() throws {
        let figures = PracticeLogFigures {
            PracticeLogFigure("106", "hours")
            PracticeLogFigure("57", "minutes")
            PracticeLogFigure("128", "sessions")
        }
        try assertWholeInLargeText(figures, says: ["106", "hours", "57", "minutes", "128", "sessions"], "All-time")
    }

    func testAMonthsCardSaysItsName() throws {
        let card = MonthRecapCard(monthName: "September 2026", holds: "5 new tempos · 2 notes")
        try assertWholeInLargeText(card, says: ["5 new tempos · 2 notes"], "the card")
    }

    /// *September* beside its two steps, and a week you've gone back to with its way home as well.
    func testAPeriodsHeadingIsWholeBesideItsButtons() throws {
        let week = Self.noon, back = week.addingTimeInterval(-86_400 * 7)
        for (title, shown) in [("September", week), ("December 2026", back)] {
            let position = PracticeLogPages.Position(starts: [back, week], position: shown)
            let header = PeriodHeader(title: title, unit: "week", position: position, returnLabel: "This week") { _ in }
            try assertWholeInLargeText(header, says: [title] + (shown == week ? [] : ["This week"]), title, margin: 20)
        }
    }

    /// As many columns as the widest word allows, the most first, and the fewest when none will do.
    func testAGridDropsColumnsAsItsWordsGrow() {
        func columns(_ widest: CGFloat) -> Int {
            EvenGrid.count(from: [4, 2, 1], widest: widest, spacing: 10, in: 335)
        }
        XCTAssertEqual(columns(76), 4)
        XCTAssertEqual(columns(77), 2)
        XCTAssertEqual(columns(162), 2)
        XCTAssertEqual(columns(163), 1)
        XCTAssertEqual(columns(900), 1)
    }

    // MARK: - Practice

    /// The longest name of a skill, kept and not, in the list you trim a goal's in.
    func testASkillsNameIsWholeBesideItsMark() throws {
        for (name, kept) in [("Syncopation", true), ("Metronome subdivisions", false)] {
            let row = GoalSkillRow(skillID: "timing", name: name, explanation: "", isKept: kept, reach: nil,
                                   onToggle: {}, onFix: { _ in })
            // The mark is written after it, a space and one letter more.
            try assertWholeInLargeText(row.padding(.horizontal, 16), says: [name + "  "], name)
        }
    }

    /// Beside *Listen*, *turnaround* was broken in two, and a loop's speed took three lines.
    func testALoopHasTheWholeRowAndItsOtherModesAreUnderIt() throws {
        for (name, isBacking, tempo) in [("Outro turnaround", false, nil), ("Verse phrasing", true, 0.85)] {
            let loop = Loop(name: name, start: 0.1, end: 0.2, speed: 1, repeats: 4)
            loop.song = Song(title: "Slow Bend", duration: 120,
                             ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
            loop.isBackingTrack = isBacking
            loop.commandTempo = tempo
            loop.isFavorite = isBacking
            let speed = tempo == nil ? LoopLibraryRow.unmeasuredSummary : "Command 85% → 91%"
            let says = [name + (isBacking ? "  " : ""), "Slow Bend", speed, "Listen"] + (isBacking ? ["Improvise"] : [])
            try assertWholeInLargeText(LoopLibraryRow(loop: loop, name: name) { _ in }, says: says, name)
        }
    }

    /// A setting's name has its words whole beside the ⓘ, or over it, and the switch keeps its own place.
    func testASettingsNameIsWholeBesideWhatExplainsIt() throws {
        let names = ["Auto-start blocks", "Rest length", "Loop song blocks", "Ask to tune up"]
        let form = Form {
            ForEach(names, id: \.self) { name in
                Toggle(isOn: .constant(true)) { FieldInfoLabel(title: name, info: "What it does.") }
            }
        }
        for text in DynamicTypeSize.allCases {
            let screen = try DrawnScreen(form, size: CGSize(width: 375, height: 2_400), text: text)
            defer { screen.close() }
            let page = screen.read()
            XCTAssertEqual(page.cut, 0, "\(text)")
            XCTAssertEqual(page.broken(saying: names), [], "\(text)")
        }
    }

    /// On iOS 26 a switch's row is as tall as its name would like to be. At a line for each of its words, *Feel the song as you
    /// drag* had four empty ones under it.
    func testASettingsNameWouldLikeToBeOnOneLine() {
        func likes(_ title: String, _ text: DynamicTypeSize) -> CGFloat {
            height(of: FieldInfoLabel(title: title, info: "What it does.").fixedSize(), width: 9_999, text: text)
        }
        for text in DynamicTypeSize.allCases {
            XCTAssertEqual(likes("Feel the song as you drag", text), likes("Haptics", text), accuracy: 0.5, "\(text)")
        }
    }

    func testARoutinesBlockHasTheWholeRow() throws {
        let line = RoutineBlockLine(id: UUID(), title: "Chromatic warm-up", detail: "Command 85 to 120 BPM",
                                    symbolName: "pianokeys", kind: .unit, reps: 3, recordsTake: true, wasNotSent: false)
        try assertWholeInLargeText(RoutineBlockLineRow(line: line, number: 12), says: ["12", "Chromatic warm-up",
                                                                            "Command 85 to 120 BPM", "×3"], "a block")
    }

    /// The ramp's three rows, and a number that's typed: UIKit draws that, so what's asked is whether it has the room.
    func testTheRampSaysHowFarItClimbs() throws {
        let engine = StandaloneMetronomeEngine()
        engine.setRampOn(true)
        try assertWholeInLargeText(MetronomeAutomatorPanel(engine: engine),
                        says: ["Ramp the tempo", "Increase by", "Every", "Up to", "BPM", "No limit"], "the ramp")
        for text in DynamicTypeSize.allCases {
            let field = AutomatorNumberField(value: 240, range: 30...300) { _ in }
            let nudges = 88.0, digits = Text("240").font(.pocketMono(.title3)).fixedSize()
            XCTAssertGreaterThanOrEqual(width(of: field.fixedSize(), in: 999, text: text) - nudges,
                                        width(of: digits, in: 999, text: text) + 4, "\(text)")
        }
    }
}
