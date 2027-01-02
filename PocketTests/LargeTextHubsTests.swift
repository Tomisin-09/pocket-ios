import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// **The Toolkit, the Practice hub, and what they open, in large text** (ADR 0440 D7), on an iPhone SE. At 235% the Toolkit said
/// *Tun / er*, and a tile on a shelf *Wa…*.
@available(iOS 18.0, *)
@MainActor
final class LargeTextHubsTests: XCTestCase {

    override func setUp() async throws { try skipBeforeTextsSayHowTheyCameOut() }

    // MARK: - The Toolkit

    func testEveryRowOfTheToolkitIsWhole() throws {
        let counts = ["None yet", "12 saved", "3 to file", "Guitar", "113"]
        for (place, section) in ToolkitSection.allCases.enumerated() {
            let info = section.info, count = counts[place % counts.count]
            let row = ToolkitSectionRow(icon: info.icon, title: info.title, subtitle: info.subtitle, trailing: count)
            try assertWholeInLargeText(row, says: [info.subtitle, count, info.title], info.title, margin: 20)
            // And inside the page on a phone with its display zoomed, at the very largest.
            XCTAssertLessThanOrEqual(width(of: row, in: 280, text: .accessibility5), 280.5, info.title)
        }
    }

    /// The row it always was at the ordinary size, and the words under the symbol once one of them would be broken.
    func testAToolkitRowIsARowUntilAWordWouldBreak() {
        let info = ToolkitSection.myProgressions.info
        let row = ToolkitSectionRow(icon: info.icon, title: info.title, subtitle: info.subtitle, trailing: "None yet")
        XCTAssertLessThan(height(of: row, width: 335, text: .large), 130)
        XCTAssertGreaterThan(height(of: row, width: 335, text: .accessibility3), 250)
    }

    /// Every row the same way round in large text, the ones with short words too: *Help & FAQs* was the one row still on its side.
    func testTheToolkitsRowsStandTheSameWayInLargeText() {
        func row(_ title: String) -> some View {
            ToolkitSectionRow(icon: "tuningfork", title: title, subtitle: "A", trailing: "1")
        }
        for text in DynamicTypeSize.allCases {
            let short = height(of: row("A"), width: 335, text: text)
            let onItsSide = 32 + max(40, height(of: VStack(alignment: .leading, spacing: 2) {
                Text("A").font(.futura(.headline)); Text("A").font(.futura(.subheadline))
            }, width: 335, text: text))
            if text.isAccessibilitySize {
                XCTAssertGreaterThan(short, onItsSide + 30, "\(text)")
            } else {
                XCTAssertEqual(short, onItsSide, accuracy: 1, "\(text)")
            }
        }
    }

    // MARK: - The Practice hub's shelves

    /// Every kind of exercise by its whole name, at every size there is: a tile gets wider as the text does, and then it's a
    /// column of them.
    func testATileSaysItsWholeNameAtEverySize() throws {
        for kind in ExerciseTemplate.allCases {
            let shelf = ShelfRow {
                ShelfColumn {
                    ShelfTile(icon: kind.iconName, tint: PocketColor.practice, wash: PocketColor.practiceCircleWash,
                              title: kind.displayName, caption: "12 drills", fitsItsName: true)
                }
            }
            try assertWholeInLargeText(shelf, says: [kind.displayName, "12 drills"], kind.displayName, margin: 0,
                                       sizes: DynamicTypeSize.allCases)
        }
    }

    func testARoutinesCardSaysAllOfItInLargeText() throws {
        let line = PracticeHubShelves.RoutineCardLine.practised(times: 11, last: .now.addingTimeInterval(-86_400 * 3))
        let card = RoutineShelfCard(name: "Morning Routine", isFavorite: true, summary: "4 blocks · 2 rests · ~8 min",
                                    line: line, onPlay: {}, destination: { EmptyView() })
        let shelf = ShelfRow { card; DashedNewTile(title: "New routine", width: 120, stacked: true) }
        let says = ["Morning Routine", "4 blocks · 2 rests · ~8 min", "New routine"]
        try assertWholeInLargeText(shelf, says: says, "the card", margin: 0)
    }

    func testAShelfIsARowUntilLargeTextOnAPhone() {
        let tile = ShelfTile(icon: "guitars", tint: PocketColor.practice, wash: PocketColor.practiceCircleWash,
                             title: "Scales", caption: "2 drills")
        func shelf(_ sizeClass: UserInterfaceSizeClass) -> some View {
            ShelfRow { ForEach(0..<3) { _ in tile } }.environment(\.horizontalSizeClass, sizeClass)
        }
        func isColumn(_ sizeClass: UserInterfaceSizeClass, _ text: DynamicTypeSize) -> Bool {
            height(of: shelf(sizeClass), width: 375, text: text) > 2.5 * height(of: tile, width: 343, text: text)
        }
        XCTAssertFalse(isColumn(.compact, .large))
        XCTAssertFalse(isColumn(.compact, .xxxLarge))
        XCTAssertTrue(isColumn(.compact, .accessibility1))
        XCTAssertFalse(isColumn(.regular, .accessibility3), "an iPad has the room for a row")
    }

    // MARK: - What the Toolkit opens

    func testAChordsNameIsWholeInMyChords() throws {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let names = ["Dsus4", "Cadd9", "Fmaj7", "A♯maj7", "Bm7♭5"]
        for name in names { container.mainContext.insert(SavedChord(ChordVoicing(name, frets: [3, 3, 2, 0, 1, 0]))) }
        for text in DynamicTypeSize.allCases {
            let page = NavigationStack { MyChordsView() }.modelContainer(container)
            let screen = try DrawnScreen(page, size: CGSize(width: 375, height: 4_000), text: text)
            defer { screen.close() }
            XCTAssertEqual(screen.read().broken(saying: names), [], "at \(text)")
        }
    }

    func testTuneSettingsSaysEveryChoiceWhole() throws {
        let tunings = Instrument.guitar.tunings
        for text in DynamicTypeSize.allCases {
            let screen = try DrawnScreen(TuneSettingsSheet(), size: CGSize(width: 375, height: 4_000), text: text)
            defer { screen.close() }
            let says = ["Guitar", "Bass", "Guided", "Chromatic", "Standard concert pitch"]
                + tunings.dropFirst().map(\.name) + [tunings[0].name + (text.isAccessibilitySize ? "  " : "")]
            XCTAssertEqual(screen.read().broken(saying: says), [], "at \(text)")
        }
    }

    func testAReferencesNoteIsWholeInLargeText() throws {
        let note = "The down-up bit starts at four minutes, and the written pattern is in the description."
        let link = ReferenceLink(title: "Strumming lesson", note: note, urlString: "https://example.com/lesson")
        let row = ReferenceLinkRow(link: link, accent: PocketColor.practice) {}
        try assertWholeInLargeText(row, says: [note], "a reference")
    }

    /// In the library, which a list insets by 16 and gives an arrow.
    func testAReferencesTitleIsWholeInTheLibrary() throws {
        let link = ReferenceLink(title: "Strumming lesson for the whole run", note: "Starts at 4:10",
                                 urlString: "https://example.com/lesson")
        let row = ReferenceSourceRow(source: ReferenceSource(id: "a", rows: [link])).padding(.trailing, 50)
        try assertWholeInLargeText(row, says: [link.title, "Starts at 4:10"], "a reference", margin: 16)
    }
}
