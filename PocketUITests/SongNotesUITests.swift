import XCTest

/// **A song's notes: *Cancel* leaves them, and *Update* says when they couldn't be saved** (ADR 0318 D9).
///
/// The two buttons share a row in a form. Without a style of their own, a tap on either fired both: *Cancel* kept the
/// change and said *Saved*, and *Update* closed the editor before the save. Only the app can show that.
///
/// The seeded song keeps its notes from one run to the next, so words that ought to be kept are new each time.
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
        let words = Self.newWords("But this")
        write(" " + words, in: app)
        update.tap()
        let alert = app.alerts["Couldn’t save"]
        XCTAssertTrue(alert.waitForExistence(timeout: Self.uiTimeout), "notes that couldn't be saved said nothing")
        XCTAssertTrue(update.exists, "the editor closed on notes that weren't saved")
        alert.buttons["Try again"].tap()
        XCTAssertTrue(notes(holding: words, in: app).waitForExistence(timeout: Self.uiTimeout),
                      "Try again didn't save the notes and close the editor")
    }

    /// Typing, *Update* stands clear of the keyboard's ✓, which lay over half of it and took the tap (ADR 0414 D5).
    @MainActor
    func testUpdateIsInReachWithTheKeyboardUp() {
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument])
        openSeededSong(in: app)
        let heading = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test,")).firstMatch
        XCTAssertTrue(hold(heading, opening: app.navigationBars["Song details"]), "no Song details")
        let words = Self.newWords("Kept while typing")
        openEditor(in: app)
        app.typeText(" " + words)

        let update = app.buttons["Update"], checkmark = app.buttons["Dismiss keyboard"].firstMatch
        XCTAssertTrue(checkmark.waitForExistence(timeout: Self.uiTimeout), "no ✓ over the keyboard")
        XCTAssertTrue(settled(update), "the editor is still moving")
        XCTAssertFalse(update.frame.intersects(checkmark.frame),
                       "Update \(update.frame) is under the ✓ \(checkmark.frame)")
        // Near its trailing end, where the ✓ used to be.
        update.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertTrue(notes(holding: words, in: app).waitForExistence(timeout: Self.uiTimeout),
                      "Update didn't keep the notes")
    }

    /// *Done* with the editor open would drop what's in it (ADR 0400), so it asks, and the sheet doesn't swipe away.
    @MainActor
    func testDoneAsksWithNotesHalfWritten() {
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument])
        openSeededSong(in: app)
        let heading = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test,")).firstMatch
        let details = app.navigationBars["Song details"]
        XCTAssertTrue(hold(heading, opening: details), "no Song details")
        write(" Half a thought", in: app)
        swipeDoesNothing(to: details, in: app)
        leaves(by: details.buttons["Done"], losing: "What you’ve written won’t be kept.", in: app)
        XCTAssertTrue(waitForDisappearance(of: details), "Leave didn't close it")

        XCTAssertTrue(hold(heading, opening: details), "Song details didn't open again")
        XCTAssertFalse(notes(holding: "Half a thought", in: app).waitForExistence(timeout: 1), "Leave kept the notes")
        details.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: details), "Done asked with nothing written")
    }

    /// *Map the song* opens over the sheet, and its way to the waveform closes both without asking, so the notes are kept.
    @MainActor
    func testTheMapsWayToTheWaveformKeepsNotesHalfWritten() {
        let app = launchApp(extraArguments: [UITestHooks.watchPieceArgument])
        openSeededSong(in: app)
        let heading = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test,")).firstMatch
        let details = app.navigationBars["Song details"]
        XCTAssertTrue(hold(heading, opening: details), "no Song details")
        let words = Self.newWords("Off to the map")
        write(" " + words, in: app)
        let map = app.buttons["Map the song"], tab = app.segmentedControls.buttons["Tab"]
        XCTAssertTrue(scrollIntoReach(map, in: app), "Song details has no Map the song")
        XCTAssertTrue(tap(map, until: tab, in: app), "the map didn't open")
        tab.tap()
        let setTheOne = app.buttons["Set the tempo and the 1 to see bars"]
        XCTAssertTrue(setTheOne.waitForExistence(timeout: Self.uiTimeout), "no way from the map to the waveform")
        setTheOne.tap()
        XCTAssertTrue(waitForDisappearance(of: setTheOne) && waitForDisappearance(of: details),
                      "it didn't go to the waveform")

        XCTAssertTrue(hold(heading, opening: details), "Song details didn't open again")
        XCTAssertTrue(notes(holding: words, in: app).waitForExistence(timeout: Self.uiTimeout),
                      "the notes went with the sheet")
    }

    private static func newWords(_ words: String) -> String { "\(words) \(Int.random(in: 10_000...99_999))" }

    /// Opens the notes' editor, with its keyboard up. The pencil is in the section's heading, which iOS 18 reads out in
    /// capitals.
    @MainActor
    private func openEditor(in app: XCUIApplication) {
        let edit = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Edit notes")).firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: Self.uiTimeout), "no way to edit the notes")
        XCTAssertTrue(tap(edit, until: app.buttons["Update"], in: app), "the notes' editor didn't open")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: Self.uiTimeout),
                      "the editor opened with no keyboard")
    }

    /// Opens the notes' editor, adds `words`, and puts the keyboard away.
    @MainActor
    private func write(_ words: String, in app: XCUIApplication) {
        openEditor(in: app)
        let keyboard = app.keyboards.firstMatch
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
