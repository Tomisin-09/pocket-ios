import XCTest

/// **The app's lists on an iPad** (ADR 0382 D4): the rows stand in a readable column, and the page scrolls from
/// anywhere in its window. The `PocketiPad` plan runs this, in CI's `iPad smoke`. On an iPhone the rows fill the
/// window, so there it skips.
final class IPadPagesUITests: UITestCase {

    /// A thumb holds an iPad by its edge, so a drag that starts beside the rows has to scroll them.
    @MainActor
    func testAListScrollsFromBesideItsRows() throws {
        try onIPad()
        continueAfterFailure = false
        let app = launchApp()
        let toolkit = app.buttons[UITestHooks.sidebarRow("Toolkit")]
        XCTAssertTrue(toolkit.waitForExistence(timeout: Self.uiTimeout), "no sidebar beside Home")
        XCTAssertTrue(tap(toolkit, until: app.navigationBars["Toolkit"], in: app), "the Toolkit didn't open")
        let glossary = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Glossary'")).firstMatch
        XCTAssertTrue(tap(glossary, until: app.navigationBars["Glossary"], in: app), "the glossary didn't open")

        // One term by name: the third row on screen is another term once the list has scrolled.
        let list = app.collectionViews.firstMatch
        let row = list.cells.containing(NSPredicate(format: "label BEGINSWITH 'Diminished'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout) && settled(row), "the glossary has no rows")
        let page = list.frame, start = row.frame
        XCTAssertLessThanOrEqual(start.width, 700, "the rows are wider than the column")
        XCTAssertEqual(start.midX, page.midX, accuracy: 1, "the column isn't in the middle of the page")
        XCTAssertGreaterThan(start.minX, page.minX + 60, "nothing is beside the rows to drag from")
        keepScreenshot("glossary-sideways")

        for (side, edge) in [("left", page.minX + 30), ("right", page.maxX - 30)] {
            let before = row.frame.minY
            let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: edge, dy: page.midY))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -90)), withVelocity: .slow,
                       thenHoldForDuration: 0.3)
            XCTAssertLessThan(row.frame.minY, before - 40, "a drag on the rows' \(side) didn't scroll them")
        }
    }
}
