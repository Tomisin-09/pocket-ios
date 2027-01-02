import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// **Settings' pages, and what's chosen from a menu or a sheet, in large text** (ADR 0440 D7), on an iPhone SE. At 235% *You play*
/// said *G…r*, and at 312% the App Icon page said *Matc / hes / them / e*.
@available(iOS 18.0, *)
@MainActor
final class LargeTextSettingsTests: XCTestCase {
    private var container: ModelContainer!

    override func setUp() async throws {
        try skipBeforeTextsSayHowTheyCameOut()
        container = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: .init(isStoredInMemoryOnly: true))
    }

    /// A page as tall as what's asked about, with nothing on it cut, and each of `words` there and whole.
    private func assertPageIsWhole(_ page: some View, says words: [String], height: CGFloat = 2_600,
                                   sizes: [DynamicTypeSize] = DynamicTypeSize.allCases.filter(\.isAccessibilitySize),
                                   file: StaticString = #filePath, line: UInt = #line) throws {
        for text in sizes {
            let whole = NavigationStack { page }.modelContainer(container).environment(PlanStore(preview: .payOnce))
            let screen = try DrawnScreen(whole, size: CGSize(width: 375, height: height), text: text)
            defer { screen.close() }
            let read = screen.read()
            XCTAssertEqual(read.lettersOfWhatIsCut, [], "at \(text)", file: file, line: line)
            XCTAssertEqual(read.broken(saying: words, hyphens: text > .accessibility3), [], "at \(text)",
                           file: file, line: line)
        }
    }

    // MARK: - Settings

    /// *Start* is in each theme's picture, which doesn't grow.
    func testTheThemePageIsWhole() throws {
        try assertPageIsWhole(ThemeSettingsView(), says: ["Blue Moon", "Jade Moon", "Start"])
    }

    func testTheAppIconPageIsWhole() throws {
        try assertPageIsWhole(AppIconSettingsView(), says: ["Matches theme  "] + MoonTheme.allCases.map(\.name))
    }

    func testAppearanceSaysWhichThemeAndWhichIcon() throws {
        try assertPageIsWhole(AppearanceSettingsView(), says: ["Blood Moon", "Matches theme"])
    }

    func testYouSaysWhatWasChosen() throws {
        Profile.setPlays(.other, in: container.mainContext)
        Profile.setCuration(experience: .comfortable, genres: [.blues], dream: .writeMusic,
                            minutesPerDay: .varies, in: container.mainContext)
        // Each with the arrows that say it's a menu: a space and one letter more.
        try assertPageIsWhole(YouSettingsView(),
                              says: ["You play", "Something else  ", "Comfortable, want to level up  ",
                                     "Write my own music  ", "Time most days", "It varies  "])
    }

    /// Every menu that sits in a form's row, by the longest thing it can say.
    func testAMenuSaysWhatWasChosenUnderItsName() throws {
        let menus = [("You play", "Something else"), ("Experience", "Comfortable, want to level up"),
                     ("Jump back in", "Most recent"), ("Snap when seeking", "Structure and beat"),
                     ("Time signature", "12/8 · Slow blues · doo-wop (in 4)"), ("Same as", "Verse 1 · 12:47"),
                     ("Kind", "🚀  Breakthrough")]
        for (title, chosen) in menus {
            let menu = MenuRow(title, chosen: chosen, selection: .constant(1)) { Text(chosen).tag(1) }
            try assertPageIsWhole(Form { menu }, says: [title, chosen + "  "], height: 667)
        }
    }

    // MARK: - Sheets

    /// Named by length, with what the chosen one comes to on a line of its own: in the names, a third of a phone cut it.
    func testBuildASessionSaysItsPiecesAndHowLongItIs() throws {
        let song = Song.sample()
        song.collections = ["Slow blues"]
        container.mainContext.insert(song)
        let sheet = CollectionSessionSheet(collection: "Slow blues", songs: [song])
        let minutes = CollectionSessionBuilder.estimatedMinutes(for: "Slow blues", in: [song], length: .default)
        XCTAssertGreaterThan(minutes, 1)
        let says = ["Exercises", "Loops", "Songs", "About \(minutes) minutes."]
        try assertPageIsWhole(sheet, says: says)
        try assertPageIsWhole(sheet, says: says, sizes: [.large])
    }

    /// Where a folder is, and its name, with the sign for adding it after.
    func testAddToFolderSaysWhereEachFolderIs() throws {
        let sheet = FolderPickerSheet(itemName: "Spider", current: ["Technique/Alternate picking"],
                                      namespace: ["Technique/Alternate picking", "Students/Beginners", "Scales"],
                                      onAdd: { _ in }, onRemove: { _ in }, onCreate: { _ in })
        try assertPageIsWhole(sheet, says: ["Technique/", "Alternate picking", "Students/", "Beginners  ",
                                            "Scales  "])
    }

    /// Three to a row they were *Di…* and *E-sha…*.
    func testAShapeInTheChordPickerSaysItsKindAndItsFamily() throws {
        let key = AppSettings.chordPickerPageKey(for: .guitar), before = UserDefaults.standard.string(forKey: key)
        UserDefaults.standard.set(ChordPickerPage.movable.rawValue, forKey: key)
        defer { UserDefaults.standard.set(before, forKey: key) }
        let grips = ChordPicker.insertMovableGrips.prefix(6)
        let says = Set(grips.map(\.quality.displayName) + grips.map(ChordPicker.movableSubtitle))
        try assertPageIsWhole(ChordPickerSheet(onInsert: { _ in }, onSave: { _ in }),
                              says: [ChordPickerPage.movable.title] + says, height: 2_000)
    }

    /// The fret a shape starts at, beside a box of any size the app draws: it was *…* beside a small one.
    func testAChordsFretIsWholeAtEveryTextSize() throws {
        let barre = ChordVoicing("E", frets: [12, 12, 13, 14, 14, 12])
        for width in [44.0, 85, 200, 335] {
            for text in DynamicTypeSize.allCases {
                let box = ChordDiagramView(voicing: barre, showsName: false).frame(width: width).padding(40)
                let screen = try DrawnScreen(box, size: CGSize(width: 440, height: 520), text: text)
                defer { screen.close() }
                let read = screen.read()
                XCTAssertEqual(read.broken(saying: ["12 fr."]), [], "\(width) wide, at \(text)")
                XCTAssertEqual(read.cut, 0, "\(width) wide, at \(text)")
            }
        }
    }

    // MARK: - Rows in a list

    func testASongsProgressIsWhole() throws {
        try assertPageIsWhole(SongProgressScreen(song: .sample()), says: ["Not measured", "Annotations"], height: 2_000)
    }

    /// A list measures a row and then gives it that height. A column offered its first text half of it, and a name two lines long
    /// came out as one, *Strumming — Down-…*, with the room for the other left empty under it.
    func testWhatAnEntryIsAboutIsWholeInAList() throws {
        let link = JournalThreadLink(count: 12, name: "Strumming") {}
        for name in ["Strumming — Down-Up Eighths · exercise", "Slow Bend · Verse riff",
                     "The Long Way Home · Outro turnaround"] {
            let entry = JournalEntry(text: "Keep the picking hand quiet", kind: .breakthrough, masteryAtEntry: nil,
                                     commandTempoAtEntry: nil, createdAt: .now)
            let row = JournalEntryRow(entry: entry, ownerLabel: name, onOpenOwner: {}, thread: link)
            try assertPageIsWhole(List { row }.listStyle(.plain), says: [name], height: 1_200)
        }
    }
}
