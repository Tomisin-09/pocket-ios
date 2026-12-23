import XCTest

/// **The Journal on an iPad** (ADR 0382 D4): the practice log stands beside the timeline where the window has room for
/// the sidebar too. The `PocketiPad` plan runs this, in CI's `iPad smoke`. An iPhone opens the log from Home, so there
/// it skips.
final class IPadJournalUITests: UITestCase {

    @MainActor
    func testThePracticeLogStandsBesideTheTimeline() throws {
        try onIPad()
        continueAfterFailure = false
        let app = launchApp(extraArguments: ["-seedHistory"])
        let row = app.buttons[UITestHooks.sidebarRow("Journal")]
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "no sidebar beside Home")
        XCTAssertTrue(tap(row, until: app.navigationBars["Journal"], in: app), "the Journal didn't open")

        let log = app.scrollViews[UITestHooks.practiceLogColumn], scope = app.segmentedControls.firstMatch
        XCTAssertTrue(log.waitForExistence(timeout: Self.uiTimeout), "no practice log beside the timeline")
        XCTAssertTrue(settled(scope))
        let timeline = scope.frame
        XCTAssertLessThanOrEqual(timeline.maxX, log.frame.minX, "the log is over the timeline")
        XCTAssertGreaterThan(timeline.width, 300, "the log left the timeline no room")
        XCTAssertTrue(app.buttons[UITestHooks.practiceLogActions].exists, "the log lost its menu with its bar")
        keepScreenshot("journal-sideways")

        // The log itself, not a picture of it: it pages, and the timeline stays where it was.
        let back = log.buttons["This week"]
        XCTAssertTrue(tap(log.buttons["Earlier week"], until: back, in: app), "the log didn't go back a week")
        XCTAssertEqual(scope.frame, timeline)
        XCTAssertTrue(app.navigationBars["Journal"].exists, "paging the log left the Journal")
        back.tap()
        XCTAssertTrue(waitForDisappearance(of: back), "the log didn't come back to this week")

        // Upright an 11-inch is too narrow for both. A 13-inch isn't (1032 pt).
        if turn(app, .portrait).width >= 1000 {
            XCTAssertTrue(log.waitForExistence(timeout: Self.uiTimeout), "a 13-inch upright has room for both")
        } else {
            XCTAssertTrue(waitForDisappearance(of: log), "the log is still beside the timeline")
            XCTAssertGreaterThan(scope.frame.width, timeline.width, "the timeline didn't take the room")
        }
        keepScreenshot("journal-upright")
    }
}
