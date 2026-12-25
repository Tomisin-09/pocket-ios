import XCTest

/// **The tile beside Toolkit** opens the Quizzes (ADR 0378 D7). It took the place of the player's own tile
/// (ADR 0235 D6, amended), so it no longer says *Hold to change*, and the list opens for everyone: Home's tile
/// draws no lock (D9). The class keeps its name because the pull-request smoke runs it (ADR 0294).
final class HomeToolTileUITests: UITestCase {

    @MainActor
    func testTheTileBesideToolkitOpensTheQuizzes() {
        let app = launchApp()
        let tile = app.buttons[UITestHooks.quizzesTile]
        XCTAssertTrue(tile.waitForExistence(timeout: Self.uiTimeout), "no tile beside Toolkit")
        XCTAssertTrue(scrollIntoView(tile, in: app), "the tile beside Toolkit isn't reachable")
        XCTAssertEqual(tile.label, "Puzzles, fretboard, intervals, scales and progressions")
        XCTAssertFalse(app.staticTexts["Hold to change"].exists, "the old tile's caption is still drawn")

        XCTAssertTrue(tap(tile, until: app.navigationBars["Puzzles"], in: app), "the tile didn't open the Puzzles")
        let free = app.buttons[UITestHooks.quizRow("nameTheNote")]
        XCTAssertTrue(free.waitForExistence(timeout: Self.uiTimeout), "the list has no Name the note")
        XCTAssertTrue(app.buttons[UITestHooks.quizRow("whichProgression")].exists, "the list is missing a quiz")
    }
}
