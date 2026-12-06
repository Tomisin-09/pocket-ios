import XCTest

/// **Techniques in the tab writer**, driven (ADR 0342 D1): *Into it*, *Bend* and *Vibrato* behind one row
/// under the neck, shut as the writer opens, saying what's on the note just placed, as Draw your own's row
/// does (ADR 0340).
extension MyTabsUITests {

    @MainActor
    func testTechniquesSitBehindOneRowUnderTheNeck() {
        let app = launchApp()
        openMyTabs(in: app)
        app.navigationBars["My tabs"].buttons["New tab"].tap()
        XCTAssertTrue(app.navigationBars["New tab"].waitForExistence(timeout: Self.uiTimeout), "the writer didn't open")
        write("G string, fret 2,", as: "Note 1, G2", at: 0, in: app)

        let techniques = app.buttons["tab.techniques"]
        XCTAssertTrue(scrollDown(to: techniques, in: app), "Techniques isn't reachable by scrolling")
        XCTAssertEqual(techniques.value as? String, "None on note 1", "the shut row misreads the note just placed")
        // Not a lazy stack: a shut row draws no marks at all, so their absence is a real one.
        let vibrato = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Vibrato")).firstMatch
        XCTAssertFalse(vibrato.exists, "the marks are drawn with Techniques shut")
        attach(app, named: "tab-techniques-shut")

        techniques.tap()
        XCTAssertTrue(scrollDown(to: vibrato, in: app), "Vibrato isn't reachable with Techniques open")
        XCTAssertGreaterThan(vibrato.frame.minY, techniques.frame.maxY, "the marks aren't under Techniques")
        vibrato.tap()
        attach(app, named: "tab-techniques-open")
        techniques.tap()
        let marked = expectation(for: NSPredicate(format: "value == %@", "Vibrato"), evaluatedWith: techniques)
        XCTAssertEqual(XCTWaiter().wait(for: [marked], timeout: Self.uiTimeout), .completed,
                       "the shut row says “\(techniques.value as? String ?? "")”, not the vibrato just put on")

        // Done saves at once (ADR 0342 D2); then take the tab back out.
        app.navigationBars["New tab"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["My tabs"].waitForExistence(timeout: Self.uiTimeout))
        let written = app.cells.element(boundBy: 0)
        XCTAssertTrue(written.waitForExistence(timeout: Self.uiTimeout))
        written.swipeLeft()
        app.buttons["Delete Untitled tab"].firstMatch.tap()
        app.navigationBars["My tabs"].buttons.element(boundBy: 0).tap()
    }

    /// Drags in the left margin, clear of the neck's spots, where a drag would place a note instead
    /// of scrolling.
    @MainActor
    private func scrollDown(to element: XCUIElement, in app: XCUIApplication) -> Bool {
        let floor = app.windows.firstMatch.frame.maxY - 100
        func inReach() -> Bool { element.exists && element.isHittable && element.frame.maxY < floor }
        for _ in 0..<6 {
            if inReach() { return true }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.8))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5))
            from.press(forDuration: 0.05, thenDragTo: to)
        }
        return inReach()
    }
}
