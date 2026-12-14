import XCTest

/// **Practice Settings opens a sheet** (ADR 0366): the screen's row opens it, Command's row is the one
/// open, and an edit made in it goes where the panel's always went (D4) — held for *Save changes* on a
/// run screen (ADR 0057), stored as it is made on a routine's block preview (ADR 0077 §3). Wiring no
/// unit test can see; the rows' words come from `RampSummary`, which `RunWordingTests` covers.
///
/// Neither test leaves the store changed, since the simulator keeps it between runs: the run screen's
/// edit is never saved, and the block preview's is put back.
final class PracticeSettingsSheetUITests: UITestCase {

    /// On a run screen the sheet's edit waits for *Save changes*: Done closes the sheet, the screen
    /// offers to save, and its staircase already says the longer hold. Leaving without saving drops it.
    @MainActor
    func testARunScreensEditWaitsForSaveChanges() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        openRunScreen(of: "Alternate Picking", in: app)
        let before = runLength(in: app)

        changeCommandHold("Longer", in: app)
        let save = app.buttons["Save changes to this exercise"]
        XCTAssertTrue(save.waitForExistence(timeout: Self.uiTimeout), "an edit in the sheet didn't arm Save changes")
        XCTAssertNotEqual(runLength(in: app), before, "the screen's staircase didn't take the sheet's edit")

        // Out without saving, and back in: the edit belonged to the screen (ADR 0057).
        app.navigationBars["Alternate Picking"].buttons.element(boundBy: 0).tap()
        openRunScreen(of: "Alternate Picking", in: app)
        XCTAssertEqual(runLength(in: app), before, "an unsaved edit outlived its screen")
        XCTAssertFalse(save.exists, "Save changes showed with nothing to save")
    }

    /// A block preview has no Start to commit on, so the sheet's edit is stored as it is made: out of the
    /// preview and back in, the block still has it. Then it is put back.
    @MainActor
    func testABlockPreviewsEditIsStoredStraightAway() throws {
        let app = launchApp()
        openMorningRoutine(in: app)
        openFirstBlock(in: app)
        let before = runLength(in: app)

        changeCommandHold("Longer", in: app)
        let after = runLength(in: app)
        XCTAssertNotEqual(after, before, "the block's staircase didn't take the sheet's edit")

        app.navigationBars["Spider Walk"].buttons.element(boundBy: 0).tap()
        openFirstBlock(in: app)
        let reopened = runLength(in: app)
        XCTAssertEqual(reopened, after, "the block's edit wasn't stored: \(before), then \(reopened)")

        changeCommandHold("Shorter", in: app)
        XCTAssertEqual(runLength(in: app), before, "the hold didn't go back")
    }

    // MARK: - Steps

    /// Open the sheet from the screen's row, step Command's hold once, and close it with Done. Finding
    /// the step at all says Command's row is the open one (D5).
    @MainActor
    private func changeCommandHold(_ direction: String, in app: XCUIApplication) {
        let row = app.buttons["Practice settings"]
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "no Practice Settings row")
        let sheet = app.navigationBars["Practice Settings"]
        XCTAssertTrue(tap(row, until: sheet, in: app), "the row didn't open the sheet")
        let step = app.buttons["\(direction) command hold"]
        XCTAssertTrue(step.waitForExistence(timeout: Self.uiTimeout), "Command's row wasn't open in the sheet")
        step.tap()
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "Done didn't close the sheet")
    }

    /// The staircase's length line, `Run length ≈ 1 min 40 s · 36 bars`. The sheet's staircase has one
    /// too, so this is read with the sheet closed, when the screen's is the only one.
    @MainActor
    private func runLength(in app: XCUIApplication) -> String {
        let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Run length")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: Self.uiTimeout), "no length line under the staircase")
        return line.label
    }

    // MARK: - Navigation

    /// From the Exercises library, a drill's run screen.
    @MainActor
    private func openRunScreen(of name: String, in app: XCUIApplication) {
        let drill = app.cells.containing(.staticText, identifier: name).firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded \(name) to open")
        drill.tap()
        XCTAssertTrue(app.buttons["Practice settings"].waitForExistence(timeout: Self.uiTimeout),
                      "\(name)'s run screen has no Practice Settings row")
    }

    /// Home → Practice → Routines → the seeded Morning Routine, not started.
    @MainActor
    private func openMorningRoutine(in app: XCUIApplication) {
        let practiceCard = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(practiceCard.waitForExistence(timeout: Self.uiTimeout), "Practice card missing")
        XCTAssertTrue(tap(practiceCard, until: app.navigationBars["Practice"], in: app),
                      "Practice hub did not open from Home")
        openPracticeLibrary("Routines", in: app)
        let name = app.staticTexts["Morning Routine"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: Self.uiTimeout), "no seeded routine to open")
        XCTAssertTrue(tap(name, until: app.buttons["Start routine"], in: app), "the seeded routine didn't open")
    }

    /// The routine's first block, Spider Walk, pushes its preview. The row's label is the whole line
    /// (`Spider Walk. Command 80 → 85 BPM · 16ths`); a bare `Spider Walk` is its inner text, which isn't
    /// what takes the tap.
    @MainActor
    private func openFirstBlock(in app: XCUIApplication) {
        let block = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@ AND label != %@", "Spider Walk", "Spider Walk"))
            .firstMatch
        XCTAssertTrue(block.waitForExistence(timeout: Self.uiTimeout), "no Spider Walk block in the routine")
        XCTAssertTrue(tap(block, until: app.buttons["Practice settings"], in: app),
                      "Spider Walk's block preview didn't open")
    }
}
