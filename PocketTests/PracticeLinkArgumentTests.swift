import XCTest
@testable import Pocket

/// `-openPracticeLink <address>` (ADR 0392): what a Debug build opens at launch as if it had been tapped in a message.
final class PracticeLinkArgumentTests: XCTestCase {

    private let open = UITestHooks.openPracticeLinkArgument

    func testALinkToOpenIsTheArgumentAfterItsFlag() {
        let link = UITestRuntime.parsePracticeLink(in: [UITestHooks.launchArgument, open, PracticeLinkFixture.routine])
        XCTAssertEqual(link?.absoluteString, PracticeLinkFixture.routine)
        XCTAssertNil(UITestRuntime.parsePracticeLink(in: [UITestHooks.launchArgument]))
        XCTAssertNil(UITestRuntime.parsePracticeLink(in: [open]))
        XCTAssertNil(UITestRuntime.parsePracticeLink(in: [open, ""]))
    }
}
