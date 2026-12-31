import XCTest
@testable import Pocket

/// When a page says a finger is scrolling it, so that its buttons aren't pressed by a scroll (ADR 0430 D5).
@MainActor
final class PageScrollTests: XCTestCase {
    private let now = Date(timeIntervalSinceReferenceDate: 1_000)

    func testAPageAtRestIsUnderNoFinger() {
        XCTAssertFalse(PageScroll().isUnderAFinger(at: now))
    }

    func testAScrollCountsWhileItsHeldAndForAMomentAfter() {
        let scroll = PageScroll()
        scroll.changes(isHeld: true, at: now)
        XCTAssertTrue(scroll.isUnderAFinger(at: now.addingTimeInterval(60)), "held still, it's still held")
        scroll.changes(isHeld: false, at: now.addingTimeInterval(60))
        XCTAssertTrue(scroll.isUnderAFinger(at: now.addingTimeInterval(60 + PageScroll.aMoment / 2)))
        XCTAssertFalse(scroll.isUnderAFinger(at: now.addingTimeInterval(60 + PageScroll.aMoment * 2)))
    }

    /// Coasting, then at rest: neither is the finger letting go again.
    func testWhatHappensAfterTheFingerLiftsDoesntStartTheMomentAgain() {
        let scroll = PageScroll()
        scroll.changes(isHeld: true, at: now)
        scroll.changes(isHeld: false, at: now)
        scroll.changes(isHeld: false, at: now.addingTimeInterval(1))
        XCTAssertFalse(scroll.isUnderAFinger(at: now.addingTimeInterval(1)))
    }

    func testAPageInsideAnotherCountsForBoth() {
        let page = PageScroll(), strip = PageScroll()
        strip.outer = page
        page.changes(isHeld: true, at: now)
        XCTAssertTrue(strip.isUnderAFinger(at: now))
        page.changes(isHeld: false, at: now)
        strip.changes(isHeld: true, at: now.addingTimeInterval(5))
        XCTAssertTrue(strip.isUnderAFinger(at: now.addingTimeInterval(5)))
        XCTAssertFalse(page.isUnderAFinger(at: now.addingTimeInterval(5)), "the page isn't scrolled by its strip")
    }
}
