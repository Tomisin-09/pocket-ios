import XCTest
@testable import Pocket

/// When the practice log stands beside the Journal's timeline (ADR 0382 D4). `IPadJournalUITests` has the screen.
final class JournalColumnsTests: XCTestCase {

    private func showsLog(_ window: WindowLayout?, isThread: Bool = false, largeText: Bool = false) -> Bool {
        JournalTabView.showsLog(in: window, isThread: isThread, largeText: largeText)
    }

    func testTheLogStandsBesideTheTimelineWhereTheSidebarHasRoomToo() {
        XCTAssertTrue(showsLog(.sidebar))
        for window in [WindowLayout.short, .phone, .wideColumn] { XCTAssertFalse(showsLog(window), "\(window)") }
        XCTAssertFalse(showsLog(nil), "a journal outside Home's stack")
    }

    func testAThreadAndTheLargestTextHaveTheScreenToThemselves() {
        XCTAssertFalse(showsLog(.sidebar, isThread: true))
        XCTAssertFalse(showsLog(.sidebar, largeText: true))
    }
}
