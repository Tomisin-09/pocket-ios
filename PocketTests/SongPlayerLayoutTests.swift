import XCTest
@testable import Pocket

/// **The song player's layout, and its waveform's proportions** (ADR 0382 D4).
///
/// First, that the phone keeps its player: upright is `.phone` with the 140 pt waveform, on its side `.rail`
/// with the waveform filling the height, at every iPhone size. Then the iPad: two columns from 900 pt of the
/// player's own width, which the sidebar beside it takes 270 pt from, and a waveform drawn about 2.76 : 1 to
/// its width (the first canvas's 262 pt for a 722 pt column), never under 140 pt and never over 300.
///
/// Window sizes are the whole window; the player's size is the window less the status bar and the home
/// indicator, as an iPad full screen offers it (no inset at either side).
final class SongPlayerLayoutTests: XCTestCase {

    private let iPhones: [(width: CGFloat, height: CGFloat)] = [
        (375, 667), (375, 812), (390, 844), (393, 852), (402, 874),
        (414, 896), (428, 926), (430, 932), (440, 956),
        (320, 568), (320, 693)      // an SE and a 17 with the display zoomed
    ]

    /// The player in a full-screen window of this size, less `besideIt` (the sidebar).
    private func player(_ width: CGFloat, _ height: CGFloat, besideIt sidebar: CGFloat = 0)
        -> (layout: SongPlayerLayout, waveform: WaveformHeight) {
        let size = CGSize(width: width - sidebar, height: height - 24 - 20)
        let layout = SongPlayerLayout(window: WindowLayout(width: width, height: height), size: size)
        return (layout, layout.waveform(playerSize: size))
    }

    private func height(_ waveform: WaveformHeight, file: StaticString = #filePath, line: UInt = #line)
        -> CGFloat {
        guard case .upTo(let height) = waveform else {
            XCTFail("\(waveform) isn't drawn in proportion", file: file, line: line)
            return 0
        }
        return height
    }

    // MARK: - The phone

    func testAnIPhoneUprightKeepsItsPlayer() {
        for phone in iPhones {
            let result = player(phone.width, phone.height)
            XCTAssertEqual(result.layout, .phone, "\(phone.width) × \(phone.height)")
            XCTAssertEqual(result.waveform, .between(least: 96, most: 140), "\(phone.width) × \(phone.height)")
        }
    }

    /// A Pro Max on its side is 956 pt wide, past the columns' edge, and it is still the rail: the window is
    /// short, and that is checked first.
    func testAnIPhoneOnItsSideKeepsItsRail() {
        for phone in iPhones {
            let result = player(phone.height, phone.width)
            XCTAssertEqual(result.layout, .rail, "\(phone.height) × \(phone.width)")
            XCTAssertEqual(result.waveform, .fills, "\(phone.height) × \(phone.width)")
        }
    }

    /// What the waveform's frame resolves to: the phone's 140, as before, where its rows leave room for it (ADR 0438),
    /// and the rail's whatever is left, which was never under 120 until ADR 0437.
    func testTheFramesAPhoneHas() {
        XCTAssertEqual(WaveformHeight.between(least: 96, most: 140).minimum, 96)
        XCTAssertEqual(WaveformHeight.between(least: 96, most: 140).maximum, 140)
        XCTAssertEqual(WaveformHeight.fixed(140).minimum, 140)
        XCTAssertEqual(WaveformHeight.fixed(140).maximum, 140)
        XCTAssertEqual(WaveformHeight.fills.minimum, 48)
        XCTAssertEqual(WaveformHeight.fills.maximum, .infinity)
        XCTAssertEqual(WaveformHeight.upTo(270).minimum, 96, "short of room it gives way, as the phone's does")
        XCTAssertEqual(WaveformHeight.upTo(270).maximum, 270)
    }

    // MARK: - The iPad, at ADR 0382 D2's widths

    /// Upright, the minis and the 11-inch stack, as the first canvas's portrait board draws them.
    func testAnIPadUprightStacks() {
        XCTAssertEqual(player(744, 1133).layout, .stacked)
        XCTAssertEqual(player(756, 1158).layout, .stacked)
        XCTAssertEqual(player(834, 1194).layout, .stacked)
        XCTAssertEqual(player(834, 1210).layout, .stacked)
    }

    /// The 13-inch upright is wide enough for columns, with the sidebar hidden; shown beside it, it stacks.
    /// On the main actor, and read into a constant first: the sidebar's width is a view's, and Xcode 16.4 won't
    /// read it inside an assertion's autoclosure.
    @MainActor
    func testThirteenInchesUprightHasColumnsUntilTheSidebarShows() {
        let sidebar = HomeSidebar.width
        XCTAssertEqual(player(1024, 1366).layout, .columns)
        XCTAssertEqual(player(1032, 1376).layout, .columns)
        XCTAssertEqual(player(1024, 1366, besideIt: sidebar).layout, .stacked)
    }

    /// On its side every iPad has two columns with the sidebar hidden, which the player does when it opens.
    /// With it brought back, the 11- and 13-inch keep them and the mini stacks.
    @MainActor
    func testAnIPadOnItsSideHasColumns() {
        let sidebar = HomeSidebar.width
        for (width, height) in [(1133, 744), (1194, 834), (1210, 834), (1376, 1032)] as [(CGFloat, CGFloat)] {
            XCTAssertEqual(player(width, height).layout, .columns, "\(width) × \(height)")
        }
        XCTAssertEqual(player(1194, 834, besideIt: sidebar).layout, .columns)
        XCTAssertEqual(player(1376, 1032, besideIt: sidebar).layout, .columns)
        XCTAssertEqual(player(1133, 744, besideIt: sidebar).layout, .stacked)
    }

    func testANarrowOrShortIPadWindowIsThePhonesPlayer() {
        XCTAssertEqual(player(375, 1100).layout, .phone, "Slide Over")
        XCTAssertEqual(player(592, 834).layout, .phone, "half of an 11-inch on its side")
        XCTAssertEqual(player(790, 834).layout, .stacked, "two thirds of it")
        XCTAssertEqual(player(1194, 480).layout, .rail, "a wide, short window")
    }

    /// Over the window's line, which is 500 pt, and still too short for the rows and a loop under them (ADR 0438).
    func testAShortPlayerHasTheRail() {
        XCTAssertEqual(player(688, 516).layout, .rail, "a quarter of a 13-inch on its side")
        XCTAssertEqual(player(834, 605).layout, .rail, "the top half of an 11-inch upright")
        XCTAssertEqual(player(1032, 688).layout, .columns, "the top half of a 13-inch upright")
        for (width, upright) in [(375, .phone), (834, .stacked), (1194, .columns)] as [(CGFloat, SongPlayerLayout)] {
            XCTAssertEqual(player(width, 44 + 594).layout, .rail, "\(width) wide")
            XCTAssertEqual(player(width, 44 + 595).layout, upright, "\(width) wide")
        }
        XCTAssertEqual(SongPlayerLayout(window: .phone, size: .zero), .phone, "before it has been measured")
    }

    func testTheColumnsEdge() {
        let window = WindowLayout.sidebar
        XCTAssertEqual(SongPlayerLayout(window: window, size: CGSize(width: 899.5, height: 790)), .stacked)
        XCTAssertEqual(SongPlayerLayout(window: window, size: CGSize(width: 900, height: 790)), .columns)
        XCTAssertEqual(SongPlayerLayout(window: .wideColumn, size: CGSize(width: 950, height: 790)), .columns,
                       "the player's width decides, not the window's band")
    }

    // MARK: - The waveform's proportions

    /// The first canvas's waveform, which Tomisin chose as the proportional one (2026-12-20).
    func testTheFirstCanvasWaveform() {
        XCTAssertEqual(SongPlayerLayout.waveformHeight(forWidth: 722), 262, accuracy: 0.01)
    }

    func testItNeverGoesUnderThePhonesHeightOrOverTheCap() {
        XCTAssertEqual(SongPlayerLayout.waveformHeight(forWidth: 200), 140)
        XCTAssertEqual(SongPlayerLayout.waveformHeight(forWidth: 2000), 300)
        XCTAssertLessThan(SongPlayerLayout.waveformHeightCap, 340, "the second canvas's height, which was too tall")
        for width in stride(from: CGFloat(300), through: 1400, by: 50) {
            let height = SongPlayerLayout.waveformHeight(forWidth: width)
            XCTAssertTrue((140...300).contains(height), "\(width) gave \(height)")
        }
    }

    /// Between the floor and the cap it widens in proportion: width over height stays the first canvas's.
    func testBetweenThemItKeepsTheCanvasRatio() {
        for width in [400, 500, 600, 722, 800] as [CGFloat] {
            let height = SongPlayerLayout.waveformHeight(forWidth: width)
            XCTAssertEqual(width / height, 722 / 262, accuracy: 0.001, "\(width)")
        }
    }

    /// On an 11-inch iPad on its side the waveform comes out close to the canvas the layout was drawn from:
    /// a list of about 404 pt beside a waveform of about 262 pt.
    func testAnElevenInchOnItsSideIsCloseToTheCanvas() {
        XCTAssertEqual(SongPlayerLayout.listWidth(playerWidth: 1194), 404, accuracy: 3)
        let waveform = height(player(1194, 834).waveform)
        XCTAssertEqual(waveform, 262, accuracy: 15)
    }

    /// The 13-inch on its side is where the cap holds.
    func testThirteenInchesOnItsSideReachesTheCap() {
        XCTAssertEqual(height(player(1376, 1032).waveform), 300)
    }

    /// Upright, an 11-inch iPad's stacked waveform is in proportion to the full width.
    func testAStackedWaveformFollowsTheWidth() {
        XCTAssertEqual(height(player(834, 1194).waveform),
                       SongPlayerLayout.waveformHeight(forWidth: 834 - 32), accuracy: 0.01)
    }

    /// A wide window that isn't tall enough: the stacked waveform leaves the list its room.
    func testAStackedWaveformLeavesTheListRoomInAShortWindow() {
        let size = CGSize(width: 834, height: 640)
        let waveform = height(SongPlayerLayout.stacked.waveform(playerSize: size))
        XCTAssertEqual(waveform, 192, accuracy: 0.01, "less than its proportion: 30% of the height")
        XCTAssertEqual(height(SongPlayerLayout.stacked.waveform(playerSize: CGSize(width: 834, height: 450))), 140,
                       "never under the phone's")
    }

    func testTheListColumnStaysAboutAPhonesWidth() {
        XCTAssertEqual(SongPlayerLayout.listWidth(playerWidth: 900), 360)
        XCTAssertEqual(SongPlayerLayout.listWidth(playerWidth: 1376), 420)
        XCTAssertEqual(SongPlayerLayout.listWidth(playerWidth: 1100), 374, accuracy: 0.01)
    }

    // MARK: - Markers and snags under the transport (2026-12-22)

    /// Every full-screen iPad with columns has them under the transport: on its side, the 11-inches, the mini
    /// (the shortest, a 700 pt player) and the 13-inch, and the 13-inch upright too.
    func testEveryFullScreenIPadWithColumnsHasThemUnderTheTransport() {
        let iPads: [(width: CGFloat, height: CGFloat)] = [(1194, 834), (1210, 834), (1133, 744), (1376, 1032),
                                                          (1032, 1376)]
        for iPad in iPads {
            let place = "\(iPad.width) × \(iPad.height)"
            XCTAssertEqual(player(iPad.width, iPad.height).layout, .columns, place)
            XCTAssertTrue(SongPlayerLayout.listsUnderTransport(playerHeight: iPad.height - 24 - 20), place)
        }
    }

    /// A window made short keeps them under the loops, where a 140 pt waveform, the cockpit's other rows (about
    /// 300 pt), the header (43) and their least height no longer fit.
    func testAShortWindowKeepsThemUnderTheLoops() {
        let edge = SongPlayerLayout.listsUnderTransportFromHeight
        XCTAssertTrue(SongPlayerLayout.listsUnderTransport(playerHeight: edge))
        XCTAssertFalse(SongPlayerLayout.listsUnderTransport(playerHeight: edge - 0.5))
        XCTAssertFalse(SongPlayerLayout.listsUnderTransport(playerHeight: 560), "a short window with columns")
        XCTAssertGreaterThanOrEqual(edge, 43 + 300 + 140 + SongPlayerLayout.listsMinimumHeight)
    }

    /// Side by side where each panel gets 280 pt; markers over snags below that, as beside the sidebar on an
    /// 11-inch on its side. On the main actor, and read into a constant first: the sidebar's width is a view's.
    @MainActor
    func testTheyStandSideBySideWhereEachHasRoom() {
        let sidebar = HomeSidebar.width
        XCTAssertTrue(SongPlayerLayout.listsSideBySide(playerWidth: 1194), "an 11-inch on its side")
        XCTAssertTrue(SongPlayerLayout.listsSideBySide(playerWidth: 1133), "a mini on its side")
        XCTAssertTrue(SongPlayerLayout.listsSideBySide(playerWidth: 1032), "a 13-inch upright")
        XCTAssertTrue(SongPlayerLayout.listsSideBySide(playerWidth: 1376 - sidebar), "a 13-inch beside the sidebar")
        XCTAssertFalse(SongPlayerLayout.listsSideBySide(playerWidth: 1194 - sidebar), "an 11-inch beside it")
        // The edge: a 576 pt cockpit holds two 280 pt panels and the 16 pt between them.
        XCTAssertEqual(SongPlayerLayout.cockpitWidth(playerWidth: 969), 576, accuracy: 0.01)
        XCTAssertTrue(SongPlayerLayout.listsSideBySide(playerWidth: 969))
        XCTAssertFalse(SongPlayerLayout.listsSideBySide(playerWidth: 968.5))
    }

    // MARK: - The song's tab under the loops (ADR 0386)

    /// Open, the tab takes what the loops leave, and never less than half the column.
    func testAnOpenTabTakesWhatTheLoopsLeave() {
        let few = SongPlayerLayout.sideColumn(height: 700, loops: 180, tab: nil)
        XCTAssertEqual(few.loops, 180, "three loops need no more than their own height")
        XCTAssertEqual(few.tab, 520)
        let many = SongPlayerLayout.sideColumn(height: 700, loops: 1400, tab: nil)
        XCTAssertEqual(many.loops, 350, "thirty scroll in their half")
        XCTAssertEqual(many.tab, 350)
    }

    /// Folded, or saying *None*, the tab is its own height straight under the loops, which have the rest.
    func testAFoldedTabLeavesTheLoopsTheColumn() {
        let few = SongPlayerLayout.sideColumn(height: 700, loops: 180, tab: 60)
        XCTAssertEqual(few.loops, 180, "it stands under the last loop, not at the bottom of the column")
        XCTAssertEqual(few.tab, 60)
        let many = SongPlayerLayout.sideColumn(height: 700, loops: 1400, tab: 60)
        XCTAssertEqual(many.loops, 640)
        XCTAssertEqual(many.loops + many.tab, 700, "and never past the bottom")
        XCTAssertEqual(SongPlayerLayout.sideColumn(height: 40, loops: 180, tab: 60).loops, 0)
    }
}
