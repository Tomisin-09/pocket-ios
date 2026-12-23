import XCTest
@testable import Pocket

/// **A run screen's step chart, in proportion on an iPad** (ADR 0382 D4).
///
/// First, that the phone keeps its chart: 96 pt at every iPhone size, upright and, should a run screen ever
/// turn, on its side. Then the iPad: the bars grow with the chart's width at the iPhone 17's proportion, up to
/// 300 pt and never past 30% of the screen's height, from D2's wide column (700 pt of the screen's own width).
/// Upright the chart is as wide as the screen; on its side, as wide as the drill's pane (`RunPanesTests`).
///
/// A screen's size is the window less the status bar and the navigation bar, as a full-screen window offers it
/// to a run (no inset at either side). The sidebar beside a run takes 270 pt of its width.
final class RunScreenLayoutTests: XCTestCase {

    private let iPhones: [(width: CGFloat, height: CGFloat)] = [
        (375, 667), (375, 812), (390, 844), (393, 852), (402, 874),
        (414, 896), (428, 926), (430, 932), (440, 956)
    ]

    /// The run screen in a full-screen window of this size, less `besideIt` (the sidebar).
    private func screen(_ width: CGFloat, _ height: CGFloat, besideIt sidebar: CGFloat = 0) -> CGSize {
        CGSize(width: width - sidebar, height: height - 24 - 50)
    }

    private func bars(on size: CGSize) -> (layout: RunScreenLayout, height: CGFloat) {
        let layout = RunScreenLayout(screen: size)
        return (layout, layout.stairsHeight(screen: size))
    }

    // MARK: - The phone

    func testAnIPhoneKeepsItsChart() {
        for phone in iPhones {
            for size in [screen(phone.width, phone.height), screen(phone.height, phone.width)] {
                let result = bars(on: size)
                XCTAssertEqual(result.layout, .phone, "\(size)")
                XCTAssertEqual(result.height, 96, "\(size)")
            }
        }
    }

    /// The proportion is the phone's own: at the iPhone 17's width the iPad's rule would draw what the phone does.
    func testTheProportionIsTheIPhone17s() {
        XCTAssertEqual((402 - 2 * RunScreenLayout.screenPadding) / RunScreenLayout.stairsAspect, 96, accuracy: 0.001)
    }

    // MARK: - The iPad

    /// A full-screen window, and the bars' height it should draw.
    private struct Case {
        let width: CGFloat, height: CGFloat, bars: CGFloat
    }

    func testAnIPadUprightDrawsItInProportion() {
        let cases = [
            Case(width: 834, height: 1194, bars: 213.15),    // an 11-inch: 786 / 3.6875
            Case(width: 744, height: 1133, bars: 188.75),    // a mini
            Case(width: 1032, height: 1376, bars: 266.85),   // a 13-inch, as wide as an iPad on its side
            Case(width: 1024, height: 1366, bars: 264.68),
            Case(width: 756, height: 1024, bars: 192)        // 756 pt wide, just past the wide column
        ]
        for each in cases {
            let result = bars(on: screen(each.width, each.height))
            XCTAssertEqual(result.layout, .wide, "\(each.width) × \(each.height)")
            XCTAssertEqual(result.height, each.bars, accuracy: 0.05, "\(each.width) × \(each.height)")
        }
    }

    /// On its side the chart stands in the drill's pane, and its width there sets it.
    func testAnIPadOnItsSideDrawsItInProportionToTheDrillsPane() {
        let cases = [
            Case(width: 1194, height: 834, bars: 194.18),    // an 11-inch: 716 / 3.6875
            Case(width: 1133, height: 744, bars: 183.26),    // a mini
            Case(width: 1376, height: 1032, bars: 239.73),   // a 13-inch
            Case(width: 1024, height: 768, bars: 160.54)
        ]
        for each in cases {
            let result = bars(on: screen(each.width, each.height))
            XCTAssertEqual(result.layout, .panes, "\(each.width) × \(each.height)")
            XCTAssertEqual(result.height, each.bars, accuracy: 0.05, "\(each.width) × \(each.height)")
        }
    }

    /// A wide window without much height: the share of the height holds the bars.
    func testAWideShortScreenHoldsItToItsShareOfTheHeight() {
        XCTAssertEqual(bars(on: CGSize(width: 1376, height: 600)).height, 180, accuracy: 0.001)
        XCTAssertEqual(bars(on: CGSize(width: 880, height: 600)).height, 180, accuracy: 0.001)
    }

    /// The sidebar beside a run narrows it, and the chart follows: a 13-inch on its side keeps its two panes, and
    /// a mini goes to one column.
    func testTheSidebarBesideARunNarrowsTheChart() {
        let alone = bars(on: screen(1376, 1032)).height
        let beside = bars(on: screen(1376, 1032, besideIt: 270))
        XCTAssertEqual(beside.layout, .panes)
        XCTAssertLessThan(beside.height, alone)
        XCTAssertEqual(bars(on: screen(1133, 744, besideIt: 270)).layout, .wide)
    }

    /// Two panes need the width for both, and a screen wider than it is tall.
    func testTwoPanesStartAt900() {
        XCTAssertEqual(RunScreenLayout(screen: CGSize(width: 899, height: 700)), .wide)
        XCTAssertEqual(RunScreenLayout(screen: CGSize(width: 900, height: 700)), .panes)
        XCTAssertEqual(RunScreenLayout(screen: CGSize(width: 1000, height: 1000)), .wide)
        XCTAssertEqual(RunScreenLayout(screen: CGSize(width: 1000, height: 999)), .panes)
    }

    func testItNeverPassesTheCap() {
        XCTAssertEqual(bars(on: CGSize(width: 2400, height: 2400)).height, 300)
    }

    /// From D2's wide column the screen is `.wide`, and even at its narrowest and shortest the chart is taller
    /// than the phone's: only the room left over the transport (below) takes it down to the floor.
    func testTheWideColumnStartsAt700() {
        XCTAssertEqual(bars(on: CGSize(width: 699, height: 1000)).layout, .phone)
        let narrowest = bars(on: CGSize(width: 700, height: 500))
        XCTAssertEqual(narrowest.layout, .wide)
        XCTAssertEqual(narrowest.height, 150, accuracy: 0.001)
        XCTAssertEqual(bars(on: CGSize(width: 1194, height: 499)).layout, .phone, "a short screen is the phone's")
    }

    /// Before the screen is measured, its size is zero: the phone's chart, never a sliver.
    func testAnUnmeasuredScreenIsThePhones() {
        XCTAssertEqual(bars(on: .zero).height, 96)
    }

    /// What stands over the chart can leave less room than its share: a board and Practice Settings on a mini
    /// with its sidebar, or a fretboard's card in a pane. The bars take what's left, never under the phone's.
    func testTheBarsTakeOnlyTheRoomLeft() {
        for size in [CGSize(width: 863, height: 658), CGSize(width: 1210, height: 723)] {
            let layout = RunScreenLayout(screen: size)
            let full = layout.stairsHeight(screen: size)
            XCTAssertGreaterThan(full, 190, "\(size)")
            XCTAssertEqual(layout.stairsHeight(screen: size, room: 400), full, "room to spare")
            XCTAssertEqual(layout.stairsHeight(screen: size, room: 150), 150)
            XCTAssertEqual(layout.stairsHeight(screen: size, room: 40), 96, "under the phone's, the screen scrolls")
            XCTAssertEqual(layout.stairsHeight(screen: size, room: -80), 96)
        }
    }

    func testAPhoneIgnoresTheRoom() {
        let phone = CGSize(width: 402, height: 800)
        XCTAssertEqual(RunScreenLayout(screen: phone).stairsHeight(screen: phone, room: 40), 96)
        XCTAssertEqual(RunScreenLayout(screen: phone).stairsHeight(screen: phone, room: 1000), 96)
    }

    func testTheRoomIsWhatTheScreenShowsLessTheRest() {
        XCTAssertEqual(RunScreenLayout.stairsRoom(shown: 643, content: 566, bars: 96), 173)
        XCTAssertEqual(RunScreenLayout.stairsRoom(shown: 643, content: 900, bars: 96), -161)
    }

    /// The screen measures its content with the chart in it, then sizes the chart from that. Since the room
    /// leaves the bars out, the chart goes straight to its height and stays there, rather than feeding on the
    /// room it took (the song player's lesson, 2026-12-20, ADR 0382 D2).
    func testAChartSizedByItsRoomSettlesAtOnce() {
        let side = CGSize(width: 863, height: 658)
        let layout = RunScreenLayout(screen: side)
        let full = layout.stairsHeight(screen: side)
        for rest: CGFloat in [300, 470, 600] {
            var bars = RunScreenLayout.phoneStairsHeight
            var heights = [bars]
            for _ in 0..<3 {
                let room = RunScreenLayout.stairsRoom(shown: 643, content: rest + bars, bars: bars)
                bars = layout.stairsHeight(screen: side, room: room)
                heights.append(bars)
            }
            let settled = min(full, max(96, 643 - rest))
            XCTAssertEqual(heights[1], settled, accuracy: 0.05, "\(rest) pt besides the bars")
            XCTAssertEqual(heights[1], heights[3], "\(rest) pt besides the bars: \(heights)")
        }
    }
}
