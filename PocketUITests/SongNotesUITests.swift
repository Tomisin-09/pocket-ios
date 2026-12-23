import XCTest

/// **A song's notes: *Cancel* leaves them, and *Update* says when they couldn't be saved** (ADR 0318 D9).
///
/// The two buttons share a row in a form. Without a style of their own, a tap on either fired both: *Cancel* kept the
/// change and said *Saved*, and *Update* closed the editor before the save. Only the app can show that.
final class SongNotesUITests: UITestCase {

    @MainActor
    func testCancelLeavesTheNotesAndUpdateKeepsTheEditorOpenUntilTheyreSaved() {
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument, UITestHooks.failSaveInArgument,
                                             "Pocket/SongDetailsSheet.swift"])
        openSeededSong(in: app)
        let heading = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test,")).firstMatch
        XCTAssertTrue(hold(heading, opening: app.navigationBars["Song details"]), "no Song details")

        write(" Not this", in: app)
        app.buttons["Cancel"].firstMatch.tap()
        let update = app.buttons["Update"]
        XCTAssertTrue(waitForDisappearance(of: update), "Cancel left the editor open")
        XCTAssertFalse(notes(holding: "Not this", in: app).waitForExistence(timeout: 1), "Cancel kept the change")

        // The save fails once: the editor stays up under the alert, and Try again saves the notes and closes it.
        write(" But this", in: app)
        update.tap()
        let alert = app.alerts["Couldn’t save"]
        XCTAssertTrue(alert.waitForExistence(timeout: Self.uiTimeout), "notes that couldn't be saved said nothing")
        XCTAssertTrue(update.exists, "the editor closed on notes that weren't saved")
        alert.buttons["Try again"].tap()
        XCTAssertTrue(notes(holding: "But this", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "Try again didn't save the notes and close the editor")
    }

    /// Opens the notes' editor, adds `words`, and puts the keyboard away: its ✓ floats over *Update*. The pencil is
    /// in the section's heading, which iOS 18 reads out in capitals.
    @MainActor
    private func write(_ words: String, in app: XCUIApplication) {
        let edit = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Edit notes")).firstMatch
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: Self.uiTimeout), "no way to edit the notes")
        XCTAssertTrue(tap(edit, until: app.buttons["Update"], in: app), "the notes' editor didn't open")
        XCTAssertTrue(keyboard.waitForExistence(timeout: Self.uiTimeout), "the editor opened with no keyboard")
        app.typeText(words)
        // By coordinate, for the reason `KeyboardDismissUITests.tapCheckmark` gives.
        app.buttons["Dismiss keyboard"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(waitForDisappearance(of: keyboard), "the keyboard stayed up")
    }

    @MainActor
    private func notes(holding words: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
    }
}
