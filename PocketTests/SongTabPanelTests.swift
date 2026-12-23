import SwiftUI
import XCTest
@testable import Pocket

/// The song's tab beside an iPad's player (ADR 0386), past the arithmetic: what it's drawn from, and how its column
/// is shared, moves and is read on a real screen. What a tap on a line does to the player is `SongTabPlayerTests`'.
@MainActor
final class SongTabPanelTests: SongTabTestCase {

    // MARK: - What it's drawn from

    func testTheTabSaysHowManyLoopsItsNotesCameFrom() {
        let worked = [loop("Riff", 0.1, 0.2, notes: [11, 12]), loop("Lick", 0.5, 0.6, notes: [52])]
        XCTAssertEqual(SongTab.drawn(from: song(worked)).loopCount, 2)
        let withACount = SongTab.drawn(from: song(worked + [loop("Not started", 0.7, 0.8)]))
        XCTAssertEqual(withACount.loopCount, 2, "a loop with nothing worked out has nothing on the tab")
        let none = SongTab.drawn(from: song([loop("Not started", 0.7, 0.8)]))
        XCTAssertTrue(none.isEmpty)
        XCTAssertEqual(none.loopCount, 0)
    }

    /// A delete waits out its Undo (ADR 0125). Until then the store still has the loop and the screen doesn't.
    func testWhatsBeingDeletedIsGoneFromTheTab() throws {
        let riff = loop("Riff", 0.1, 0.2, notes: [11])
        let lick = loop("Lick", 0.5, 0.6, notes: [52])
        let chorus = Marker(seconds: 40, label: "Chorus")
        chorus.startsSection = true
        let model = try model(song([riff, lick], markers: [chorus]))
        XCTAssertEqual(model.songTab.loopCount, 2)
        XCTAssertEqual(model.songTab.sections.compactMap(\.heading.name), ["Start", "Chorus"])
        model.pendingDeletedLoopUIDs = [lick.uid]
        XCTAssertEqual(model.songTab.loopCount, 1)
        model.pendingDeletedMarkerUIDs = [chorus.uid]
        XCTAssertEqual(model.songTab.sections.count, 1)
        model.pendingDeletedLoopUIDs = [riff.uid, lick.uid]
        XCTAssertTrue(model.songTab.isEmpty)
    }

    // MARK: - The column

    private final class Heights {
        var loops: CGFloat = 0
        var tab: CGFloat = 0
        var tabTop: CGFloat = 0
    }

    private struct Column: View {
        let list: CGFloat
        /// `nil` when the tab is open on its lines, and fills.
        let tab: CGFloat?
        let heights: Heights

        var body: some View {
            SongTabColumn(tabFills: tab == nil) {
                ScrollView { Color.red.frame(height: list) }
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { heights.loops = $0 }
                VStack(spacing: 0) {
                    if let tab { Color.blue.frame(height: tab) } else { ScrollView { Color.blue.frame(height: 2000) } }
                }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                    heights.tab = $0.height
                    heights.tabTop = $0.minY
                }
            }
            .frame(width: 400, height: 700)
            .ignoresSafeArea()
        }
    }

    private func laidOut(list: CGFloat, tab: CGFloat?) async throws -> Heights {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let heights = Heights()
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 400, height: 700)
        window.rootViewController = UIHostingController(rootView: Column(list: list, tab: tab, heights: heights))
        window.isHidden = false
        defer { window.isHidden = true }
        for _ in 0..<100 where heights.loops == 0 || heights.tab == 0 {
            try await Task.sleep(for: .milliseconds(20))
        }
        return heights
    }

    /// The list is asked how tall it is, and a scroll view answers with what's in it. If it ever stopped, the
    /// loops would take half the column however few there were.
    func testTheListIsAskedHowTallItIs() async throws {
        let few = try await laidOut(list: 180, tab: nil)
        XCTAssertEqual(few.loops, 180, accuracy: 0.5)
        XCTAssertEqual(few.tab, 520, accuracy: 0.5)
        XCTAssertEqual(few.tabTop, 180, accuracy: 0.5)
        let many = try await laidOut(list: 1400, tab: nil)
        XCTAssertEqual(many.loops, 350, accuracy: 0.5)
        XCTAssertEqual(many.tab, 350, accuracy: 0.5)
    }

    func testAFoldedTabStandsStraightUnderTheLoops() async throws {
        let few = try await laidOut(list: 180, tab: 60)
        XCTAssertEqual(few.loops, 180, accuracy: 0.5)
        XCTAssertEqual(few.tab, 60, accuracy: 0.5)
        XCTAssertEqual(few.tabTop, 180, accuracy: 0.5)
        let many = try await laidOut(list: 1400, tab: 60)
        XCTAssertEqual(many.loops, 640, accuracy: 0.5)
        XCTAssertEqual(many.tabTop, 640, accuracy: 0.5)
    }

    // MARK: - Following the song

    /// Where the tab's own scroll view stands once it has settled, with the playhead put at `time`.
    private func offset(at time: TimeInterval, _ model: WaveformPracticeModel,
                        _ tab: UIScrollView) async throws -> CGFloat {
        model.engine.seek(toSeconds: time)
        var last = CGFloat.nan
        for _ in 0..<40 {
            try await Task.sleep(for: .milliseconds(100))
            if tab.contentOffset.y == last { break }
            last = tab.contentOffset.y
        }
        return tab.contentOffset.y
    }

    /// The line being played is kept in sight, and so is the next (D2). In a loop whose lines fit, the tab stays
    /// where it is pass after pass.
    func testTheTabMovesWithTheSongAndHoldsStillInALoop() async throws {
        let whole = riff("Song", 0, 1, every: 2)
        let verse = loop("Verse", 0.4, 0.55)
        let model = try model(song([whole, verse]))
        try await model.engine.load(url: try silence(seconds: 100))
        let column = PracticeSideColumn(model: model, loopsOnly: true, width: 400)
        try await hosting(column, CGSize(width: 400, height: 700)) { scrolls in
            let tab = try XCTUnwrap(scrolls.max { $0.contentSize.height < $1.contentSize.height })
            XCTAssertGreaterThan(tab.contentSize.height, tab.bounds.height + 200, "thirteen lines don't fit")
            let start = try await offset(at: 0, model, tab)
            let middle = try await offset(at: 50, model, tab)
            let end = try await offset(at: 99, model, tab)
            let backAtTheStart = try await offset(at: 0, model, tab)
            XCTAssertEqual(start, 0, accuracy: 1)
            XCTAssertGreaterThan(middle, 100, "the line at 50 s was never brought into sight")
            XCTAssertGreaterThan(end, middle)
            XCTAssertEqual(backAtTheStart, 0, accuracy: 1, "the tab stayed at the end")

            model.activeLoopID = verse.uid
            model.applyActiveLoopToEngine()
            let first = try await offset(at: 41, model, tab)
            XCTAssertGreaterThan(first, 100)
            let last = try await offset(at: 54, model, tab)
            let again = try await offset(at: 41, model, tab)
            XCTAssertEqual([last, again], [first, first], "a loop of two lines moved the tab")
        }
    }

    // MARK: - Text size

    /// What the map's Tab view has always drawn at the default size, and under it.
    func testARowsHeightsAreTheMapsOwnUpToTheDefaultSize() {
        for size in [DynamicTypeSize.xSmall, .medium, .large] {
            let metrics = SongTabRowView.Metrics(size)
            XCTAssertEqual([metrics.ruler, metrics.string, metrics.words, metrics.empty], [16, 14, 20, 14], "\(size)")
        }
    }

    /// Fourteen points between strings was fixed, and the largest text's names are three times that tall.
    func testTheStringsStayApartAtEveryTextSize() {
        for size in DynamicTypeSize.allCases {
            let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
            let text = UIFont.preferredFont(forTextStyle: .caption1, compatibleWith: traits).pointSize
            let metrics = SongTabRowView.Metrics(size)
            XCTAssertGreaterThan(metrics.string, text, "\(size): a string's name is on the next one's")
            XCTAssertGreaterThan(metrics.words, text, "\(size)")
        }
    }

    /// Lines are broken for the width and the text size they're really drawn at, so nothing beside a song that's
    /// playing has to be scrolled sideways. Past `largestText` the tab is drawn at that size, and no taller.
    func testNoLineScrollsSidewaysAtAnyTextSize() async throws {
        let model = try model(song([riff("Run", 0, 0.16, every: 0.125)]))
        for width in [SongPlayerLayout.listWidthRange.lowerBound, SongPlayerLayout.listWidthRange.upperBound] {
            var tallest: [DynamicTypeSize: CGFloat] = [:]
            for size in [DynamicTypeSize.large, .xxxLarge, .accessibility1, .accessibility5] {
                let column = PracticeSideColumn(model: model, loopsOnly: true, width: width).dynamicTypeSize(size)
                try await hosting(column, CGSize(width: width, height: 760)) { scrolls in
                    XCTAssertEqual(scrolls.count, 2, "\(size) at \(width): the loops and the tab")
                    XCTAssertTrue(scrolls.allSatisfy { $0.contentSize.width <= $0.bounds.width + 1 },
                                  "\(size) at \(width)")
                    tallest[size] = scrolls.map(\.contentSize.height).max()
                }
            }
            XCTAssertGreaterThan(tallest[.large] ?? 0, 1000, "at \(width): the tab's lines are there")
            XCTAssertGreaterThan(tallest[.accessibility1] ?? 0, tallest[.xxxLarge] ?? 0)
            XCTAssertEqual(tallest[.accessibility5], tallest[.accessibility1], "at \(width)")
        }
    }

    /// Puts `view` on a real screen, and hands over the scroll views in it.
    private func hosting(_ view: some View, _ size: CGSize,
                         _ check: @MainActor ([UIScrollView]) async throws -> Void) async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size)
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(200))
        window.layoutIfNeeded()
        var found: [UIScrollView] = []
        var waiting: [UIView] = [window]
        while let next = waiting.popLast() {
            if let scroll = next as? UIScrollView { found.append(scroll) }
            waiting += next.subviews
        }
        try await check(found)
    }
}
