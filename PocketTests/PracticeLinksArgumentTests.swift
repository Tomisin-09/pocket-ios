import XCTest
@testable import Pocket

/// `-practiceLinks` and `-openPracticeLink` (ADR 0392 D8). The first is an opt-in, so the UI suite and the manual's
/// pictures go on seeing the send screens a release has until links are switched on.
final class PracticeLinksArgumentTests: XCTestCase {

    private let uiTesting = UITestHooks.launchArgument
    private let links = UITestHooks.practiceLinksArgument
    private let open = UITestHooks.openPracticeLinkArgument

    func testOnInADebugBuildRunByHand() {
        XCTAssertTrue(UITestRuntime.parsePracticeLinks(in: []))
        XCTAssertTrue(UITestRuntime.parsePracticeLinks(in: ["/path/to/Pocket.app"]))
    }

    func testAUITestHasToAskForThem() {
        XCTAssertFalse(UITestRuntime.parsePracticeLinks(in: [uiTesting]))
        XCTAssertTrue(UITestRuntime.parsePracticeLinks(in: ["-seedHistory", links, uiTesting]))
    }

    /// `scripts/shoot-manual.sh`'s: a picture of a control no player has would be a picture of the wrong app.
    func testTheShootsOwnArgumentsLeaveThemOff() {
        XCTAssertFalse(UITestRuntime.parsePracticeLinks(in: [uiTesting, "-seedHistory", UITestHooks.shotHourArgument,
                                                             "9"]))
    }

    func testALinkToOpenIsTheArgumentAfterItsFlag() {
        let link = UITestRuntime.parsePracticeLink(in: [uiTesting, open, PracticeLinkFixture.routine])
        XCTAssertEqual(link?.absoluteString, PracticeLinkFixture.routine)
        XCTAssertNil(UITestRuntime.parsePracticeLink(in: [uiTesting]))
        XCTAssertNil(UITestRuntime.parsePracticeLink(in: [uiTesting, open]))
        XCTAssertNil(UITestRuntime.parsePracticeLink(in: [open, ""]))
    }
}
