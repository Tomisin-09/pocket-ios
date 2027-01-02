import XCTest

/// **A line on a snag**, from the waveform (ADR 0238). The rules — which loop's Journal, which kind, one
/// line read the same from both places — are unit-tested (`SnagLineTests`). What only a driven run shows is
/// the wiring: that a hold on a *Snags* row opens the sheet rather than seeking, and that what's saved there
/// comes back under the row and into the sheet.
///
/// The way in is the naming seed (`-seedNamingPiece`): its song has *Verse riff* and starts every launch
/// with no snags and no notes, so the snag this makes, and its line, are new on every run.
final class SnagLineUITests: UITestCase {

    @MainActor
    func testHoldingASnagRowLeavesALineUnderIt() {
        let app = openSnagsPanel()
        let hint = app.staticTexts["Hold a snag to leave a line on it, for when you come back."]
        XCTAssertTrue(hint.waitForExistence(timeout: Self.uiTimeout), "no hint while no snag has a line")

        // The row is one button, its line in what it says (ADR 0440 D8).
        let snag = app.buttons.matching(identifier: "snags.row").firstMatch
        XCTAssertTrue(revealInPanels(snag, in: app), "the snag's row isn't in reach")
        snag.press(forDuration: 1.0)

        // Any type: a vertical-axis `TextField` is exposed as a text field on iOS 26 and as a text view on
        // earlier systems (`UITestHooks.routineDescriptionField`), and CI runs iOS 18.
        let field = app.descendants(matching: .any)["snag.lineField"]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "holding the row didn't open the sheet")
        let words = "The slide into the ninth lands late"
        let itsRow = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        XCTAssertFalse(itsRow.exists, "the line was there before it was written")
        field.tap()
        field.typeText(words)
        attach(app, named: "snag-line-writing")
        app.navigationBars.buttons["Save"].tap()

        XCTAssertTrue(waitForDisappearance(of: field), "Save didn't close the sheet")
        XCTAssertTrue(itsRow.waitForExistence(timeout: Self.uiTimeout), "the line isn't on its row")
        XCTAssertFalse(hint.exists, "the hint stays once a line shows what one is")
        attach(app, named: "snag-line-saved")

        // Back in, the sheet holds what was written.
        XCTAssertTrue(revealInPanels(snag, in: app), "the snag's row isn't in reach")
        snag.press(forDuration: 1.0)
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "a second hold didn't open the sheet")
        XCTAssertEqual(field.value as? String, words, "the sheet didn't open on the line")
        app.navigationBars.buttons["Cancel"].tap()
        XCTAssertTrue(waitForDisappearance(of: field), "Cancel didn't close the sheet")
        XCTAssertTrue(itsRow.exists, "Cancel took the line away")

        // The marker's sheet moved into the same modifier (`PanelRowSheets`), and no test opened it before.
        let markers = app.buttons["Markers, collapsed"]
        XCTAssertTrue(revealInPanels(markers, in: app), "no Markers panel")
        markers.tap()
        let marker = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Go to ")).firstMatch
        XCTAssertTrue(revealInPanels(marker, in: app), "no marker row in reach")
        marker.press(forDuration: 1.0)
        XCTAssertTrue(app.navigationBars["Edit marker"].waitForExistence(timeout: Self.uiTimeout),
                      "holding a marker row didn't open Edit marker")
        app.navigationBars["Edit marker"].buttons["Cancel"].tap()
    }

    // MARK: - The way in

    /// Song library ▸ the seeded song ▸ play *Verse riff* ▸ **Snag** ▸ pause ▸ open *Snags*.
    @MainActor
    private func openSnagsPanel(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument], file: file, line: line)

        openSeededSong(in: app, file: file, line: line)

        let play = app.buttons["Play Verse riff"]
        XCTAssertTrue(play.waitForExistence(timeout: Self.uiTimeout), "no Verse riff row", file: file, line: line)
        play.tap()
        let snag = app.buttons["Snag"]
        XCTAssertTrue(snag.waitForExistence(timeout: Self.uiTimeout), "no Snag button with the loop running",
                      file: file, line: line)
        snag.tap()
        // Stop the playhead: a screen redrawing every frame makes every query after this wait on it.
        let pause = app.buttons["Pause Verse riff"]
        if pause.waitForExistence(timeout: 2) { pause.tap() }

        let header = app.buttons["Snags, collapsed"]
        XCTAssertTrue(revealInPanels(header, in: app), "no Snags panel", file: file, line: line)
        header.tap()
        XCTAssertTrue(app.buttons["Snags, expanded"].waitForExistence(timeout: Self.uiTimeout),
                      "the Snags panel didn't open", file: file, line: line)
        return app
    }

    @MainActor
    private func attach(_ app: XCUIApplication, named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
