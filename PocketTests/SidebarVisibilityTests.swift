import XCTest
@testable import Pocket

/// **When an iPad's sidebar shows** (ADR 0382 D3): beside the screen when the window is wide, over it on its
/// button when it isn't, out of the way of a song or a run, and never on a phone.
final class SidebarVisibilityTests: XCTestCase {

    private func sidebar(in layout: WindowLayout) -> SidebarVisibility {
        var sidebar = SidebarVisibility()
        sidebar.windowBecame(layout)
        return sidebar
    }

    func testAPhoneHasNone() {
        for layout in [WindowLayout.phone, .short] {
            var sidebar = sidebar(in: layout)
            XCTAssertFalse(sidebar.isAvailable, "\(layout)")
            XCTAssertFalse(sidebar.needsButton, "\(layout)")
            sidebar.toggle()
            XCTAssertFalse(sidebar.isBeside || sidebar.isOver, "\(layout)")
        }
    }

    func testAWideWindowStandsItBesideTheScreen() {
        var sidebar = sidebar(in: .sidebar)
        XCTAssertTrue(sidebar.isBeside)
        XCTAssertFalse(sidebar.needsButton, "its own button is on it")
        sidebar.toggle()
        XCTAssertFalse(sidebar.isBeside)
        XCTAssertTrue(sidebar.needsButton)
        sidebar.toggle()
        XCTAssertTrue(sidebar.isBeside)
    }

    func testAWideColumnOpensItOverTheScreen() {
        var sidebar = sidebar(in: .wideColumn)
        XCTAssertFalse(sidebar.isOver, "closed until its button is tapped")
        XCTAssertTrue(sidebar.needsButton)
        sidebar.toggle()
        XCTAssertTrue(sidebar.isOver)
        XCTAssertFalse(sidebar.isBeside, "it takes no width")
        XCTAssertTrue(sidebar.needsButton, "the bar under it doesn't change")
        sidebar.closeIfOver()
        XCTAssertFalse(sidebar.isOver)
    }

    /// Picking a row closes it only where it covers the screen.
    func testPickingARowLeavesItStandingBeside() {
        var sidebar = sidebar(in: .sidebar)
        sidebar.closeIfOver()
        XCTAssertTrue(sidebar.isBeside)
        sidebar.takeRoom()
        sidebar.toggle()
        sidebar.closeIfOver()
        XCTAssertTrue(sidebar.isBeside, "brought back beside a song")
    }

    func testASongHidesItAndTheButtonBringsItBack() {
        var sidebar = sidebar(in: .sidebar)
        sidebar.takeRoom()
        XCTAssertFalse(sidebar.isBeside)
        XCTAssertTrue(sidebar.needsButton)
        sidebar.toggle()
        XCTAssertTrue(sidebar.isBeside)
        sidebar.giveRoom()
        XCTAssertTrue(sidebar.isBeside, "back as it was before the song")
    }

    /// Leaving a song puts the sidebar back the way the person had it, whatever they did during the song.
    func testAClosedSidebarStaysClosedAfterASong() {
        var sidebar = sidebar(in: .sidebar)
        sidebar.toggle()
        sidebar.takeRoom()
        sidebar.toggle()
        XCTAssertTrue(sidebar.isBeside)
        sidebar.giveRoom()
        XCTAssertFalse(sidebar.isBeside)
    }

    /// A run opened over a song: hidden again as it opens, and still hidden for the song behind it.
    func testRoomIsCounted() {
        var sidebar = sidebar(in: .sidebar)
        sidebar.takeRoom()
        sidebar.toggle()
        sidebar.takeRoom()
        XCTAssertFalse(sidebar.isBeside)
        sidebar.giveRoom()
        XCTAssertFalse(sidebar.isBeside)
        sidebar.giveRoom()
        XCTAssertTrue(sidebar.isBeside)
        sidebar.giveRoom()
        XCTAssertEqual(sidebar.roomTakers, 0, "an extra release doesn't go negative")
    }

    /// Turning an 11-inch iPad, and Split View and back.
    func testTheWindowChangingClosesWhatWasOpenedByHand() {
        var sidebar = sidebar(in: .wideColumn)
        sidebar.toggle()
        sidebar.windowBecame(.sidebar)
        XCTAssertTrue(sidebar.isBeside)
        XCTAssertFalse(sidebar.isOver)
        sidebar.windowBecame(.wideColumn)
        XCTAssertFalse(sidebar.isOver, "it doesn't come back over the screen by itself")

        sidebar.windowBecame(.sidebar)
        sidebar.toggle()
        sidebar.windowBecame(.phone)
        sidebar.windowBecame(.sidebar)
        XCTAssertFalse(sidebar.isBeside, "closed is remembered across a narrow window")
    }
}
