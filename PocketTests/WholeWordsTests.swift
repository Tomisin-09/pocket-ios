import SwiftUI
import XCTest
@testable import Pocket

/// **No word is broken in two, or cut, on Home** (ADR 0440 D7), at any text size, in any of the four ways its words are set.
/// At 235% on an iPhone SE its tile said *Metron / ome*.
@available(iOS 18.0, *)
@MainActor
final class WholeWordsTests: XCTestCase {

    /// A phone's with Display Zoom on, an iPhone SE's, an iPhone 17's, and an iPad mini's upright.
    private static let screens: [CGFloat] = [320, 375, 402, 744]
    private static let sizes: [DynamicTypeSize] = [.large, .xxxLarge, .accessibility1, .accessibility2, .accessibility3,
                                                   .accessibility4, .accessibility5]

    override func setUp() async throws {
        let ios18 = OperatingSystemVersion(majorVersion: 18, minorVersion: 0, patchVersion: 0)
        try XCTSkipUnless(ProcessInfo.processInfo.isOperatingSystemAtLeast(ios18),
                          "only from iOS 18 does a text say how it came out")
    }

    /// Home's map as it's built there, with its six names.
    private static let map = HomeTilesThatFit {
        VStack(alignment: .leading, spacing: 20) {
            HomeTileRow { HomeTile(door: .practice, locked: true); HomeTile(door: .metronome) }
            HomeTileRow { HomeTile(door: .library); HomeTile(door: .journal) }
            HomeTileRow { HomeTile(door: .toolkit); HomeTile(door: .puzzles) }
        }
    }

    private func read(_ view: some View, width: CGFloat, _ text: DynamicTypeSize) throws -> ReadsEachText.Page {
        // In the room Home leaves it: 20 points at each side. In a stack, since a link out of one draws as if it were off.
        let page = NavigationStack { ScrollView { view.padding(20) } }
        let screen = try DrawnScreen(page, size: CGSize(width: width, height: 800), text: text)
        defer { screen.close() }
        return screen.read()
    }

    /// The names are one word each but for *Song library*, so any other that takes two lines has been broken.
    func testEveryNameOnHomeIsWhole() throws {
        let doors: [HomeDoor] = [.practice, .metronome, .library, .journal, .toolkit, .puzzles]
        try TextFace.Choice.inEach { face in
            for width in Self.screens {
                for text in Self.sizes {
                    let page = try read(Self.map, width: width, text), state = "\(face) at \(text) in \(width)"
                    XCTAssertEqual(page.cut, 0, state)
                    for door in doors {
                        let drawn = page.drawn.filter { $0.letters == door.title.count }
                        XCTAssertFalse(drawn.isEmpty, "\(door.title) isn't there, \(state)")
                        // The very largest text in the narrowest room there is: iOS hyphenates it.
                        let isTightest = width == 320 && text >= .accessibility4
                        let most = door.title.contains(" ") || isTightest ? 2 : 1
                        XCTAssertLessThanOrEqual(drawn.map(\.lines).max() ?? 0, most, "\(door.title), \(state)")
                    }
                }
            }
        }
    }

    /// Two to a row at the sizes most people have, and one to a row at 235% on an iPhone SE, all of it or none.
    func testTheMapGoesToOneColumnTogether() throws {
        func isInPairs(_ width: CGFloat, _ text: DynamicTypeSize) -> Bool {
            let narrow = HomeTileRow { HomeTile(door: .toolkit); HomeTile(door: .puzzles) }
            let pairs = height(of: narrow.environment(\.homeTileStyle, .pairs), width: width, text: text)
            let rows = height(of: narrow.environment(\.homeTileStyle, .rows), width: width, text: text)
            let map = height(of: Self.map, width: width, text: text)
            // Three rows of two are shorter than six of one.
            XCTAssertGreaterThan(rows, pairs * 1.05, "\(text) in \(width): this can't tell which it is")
            return abs(map - 3 * pairs - 40) < abs(map - 3 * rows - 40)
        }
        for width in Self.screens.map({ $0 - 40 }) {
            XCTAssertTrue(isInPairs(width, .large), "\(width)")
            XCTAssertTrue(isInPairs(width, .xxxLarge) || width == 280, "\(width)")
        }
        XCTAssertFalse(isInPairs(335, .accessibility3))
    }

    func testThisWeeksNumbersAndTheSessionButtonAreWhole() throws {
        let tiles = HomeStatTiles(minutes: 1_284, days: 6, notes: 112)
        try TextFace.Choice.inEach { face in
            for width in Self.screens {
                for text in Self.sizes {
                    let state = "\(face) at \(text) in \(width)"
                    let week = try read(tiles, width: width, text)
                    XCTAssertEqual(week.cut, 0, state)
                    XCTAssertEqual(week.drawn.map(\.lines).max(), 1, "one of this week's is broken, \(state)")
                    for locked in [false, true] {
                        let button = try read(TodaySessionButton(showsLock: locked), width: width, text)
                        XCTAssertEqual(button.cut, 0, "the session's button, \(state)")
                        let says = [TodaySessionButton.title, TodaySessionButton.subtitle]
                        XCTAssertEqual(button.broken(saying: says), [], state)
                    }
                }
            }
        }
    }

    /// *Jump back in* says all of a long name, and all of when it was, at every accessibility size.
    func testJumpBackInIsNeverCutWithLargeText() throws {
        let trailing: [JumpBackInCard.Trailing] = [.progress("slowest 70%", spoken: ""), .mastery(3), .blocks(14),
                                                   .none]
        try TextFace.Choice.inEach { face in
            for width in Self.screens {
                for text in Self.sizes where text.isAccessibilitySize {
                    for (place, readout) in trailing.enumerated() {
                        let card = JumpBackInCard(content: .init(title: "The Long Way Home From Nowhere in Particular",
                                                                 subtitle: "Slow Bend · Active listening",
                                                                 practiced: .now.addingTimeInterval(-86_400 * 12),
                                                                 trailing: readout), locked: place == 0)
                        let page = try read(card, width: width, text)
                        XCTAssertGreaterThanOrEqual(page.texts, 4, "it drew too little to tell")
                        XCTAssertEqual(page.cut, 0, "readout \(place), \(face) at \(text) in \(width)")
                    }
                }
            }
        }
    }

    // MARK: - The parts

    func testAWordAsksForTheLongestOfItsWords() {
        XCTAssertEqual(WholeWords.words(in: "Add a song to  get a song"), ["Add", "a", "song", "to", "get"])
        let font = Font.futura(.body), words = "Start the metronome now"
        func ideal(_ view: some View) -> CGFloat {
            width(of: view.font(font).fixedSize(), in: 9_999, text: .large)
        }
        XCTAssertEqual(ideal(WholeWords(words)), ideal(Text("metronome")), accuracy: 0.5)
        // Given its room, it's the text it always was.
        for room in [60.0, 120, 400] {
            XCTAssertEqual(height(of: WholeWords(words).font(font), width: room, text: .large),
                           height(of: Text(words).font(font), width: room, text: .large), accuracy: 0.5)
        }
    }

    /// A chip wider than the row ran off the end of it. It wraps in the row's width now.
    func testAChipIsNeverWiderThanItsRow() throws {
        let chips = FlowLayout(spacing: 6) {
            ForEach(["Blues", "Minor pentatonic, position 1", "Warm-up"], id: \.self) { tag in TagChip(text: tag) {} }
        }
        for width in Self.screens {
            for text in Self.sizes {
                let page = try read(chips, width: width, text)
                XCTAssertEqual(page.cut, 0, "at \(text) in \(width)")
                let widest = page.drawn.map(\.width).max() ?? .infinity
                XCTAssertLessThanOrEqual(widest, width - 40, "at \(text) in \(width)")
            }
        }
    }
}
