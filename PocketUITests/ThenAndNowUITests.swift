import XCTest

/// **Then and now** (ADR 0397): a take beside the first one of the same drill. One plays at a time, each keeps its
/// place, and either can be changed for another.
final class ThenAndNowUITests: UITestCase {

    /// How far through its take a strip's playhead is, as VoiceOver hears it.
    @MainActor
    private func place(_ take: String, in app: XCUIApplication) -> String? {
        app.descendants(matching: .any)["\(take) position"].value as? String
    }

    @MainActor
    func testATakePlaysBesideTheFirstOneAndEachKeepsItsPlace() {
        let app = launchApp(extraArguments: [UITestHooks.threeTakesArgument])
        let journal = app.buttons["Journal, your notes and practice takes"]
        XCTAssertTrue(journal.waitForExistence(timeout: Self.uiTimeout), "no Journal card on Home")
        journal.tap()
        let newest = app.buttons[UITestHooks.takeRowOpen].firstMatch
        XCTAssertTrue(newest.waitForExistence(timeout: Self.uiTimeout), "no take in the Journal")
        XCTAssertTrue(scrollIntoView(newest, in: app), "the take was not reachable")
        let row = app.buttons[UITestHooks.thenAndNowRow]
        XCTAssertTrue(tap(newest, until: row, in: app), "the take's screen has no Then and now")
        XCTAssertTrue(row.label.contains("Take 1"), "it offers another than the first: \(row.label)")
        XCTAssertTrue(tap(row, until: app.navigationBars["Then and now"], in: app), "it didn't open")

        app.buttons["Play Take 1"].tap()
        XCTAssertTrue(app.buttons["Pause Take 1"].waitForExistence(timeout: Self.uiTimeout), "the first didn't play")
        app.buttons["Play Take 3"].tap()
        XCTAssertTrue(app.buttons["Pause Take 3"].waitForExistence(timeout: Self.uiTimeout), "the newest didn't play")
        XCTAssertTrue(app.buttons["Play Take 1"].exists, "both are playing")
        app.buttons["Pause Take 3"].tap()
        XCTAssertTrue(app.buttons["Play Take 3"].waitForExistence(timeout: Self.uiTimeout), "it didn't pause")
        XCTAssertNotEqual(place("Take 1", in: app), "0%", "the first lost its place")

        app.buttons["Both from the start"].tap()
        XCTAssertEqual(place("Take 1", in: app), "0%")
        XCTAssertEqual(place("Take 3", in: app), "0%")

        app.buttons["Take 1. Choose another take"].tap()
        let second = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Take 2, ")).firstMatch
        XCTAssertTrue(second.waitForExistence(timeout: Self.uiTimeout), "nothing else to choose")
        second.tap()
        XCTAssertTrue(app.buttons["Play Take 2"].waitForExistence(timeout: Self.uiTimeout), "it isn't there")
        XCTAssertFalse(app.buttons["Play Take 1"].exists, "it went beside the first and not in its place")
        XCTAssertTrue(app.buttons["Play Take 3"].exists, "it took the other's place")
    }
}
