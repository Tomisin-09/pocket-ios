import XCTest

/// **An exercise's click** (ADR 0365): the Backing row opens its sheet on the Click page, Time & feel for
/// the exercise (ADR 0368 D2, D3); its edits wait for *Save changes* (ADR 0057), and a saved subdivision and
/// swing are there when the drill is opened again. Wiring that no unit test can see.
///
/// It changes `Alternate Picking`'s click and puts it back, since the simulator keeps its store between
/// runs. Other classes find that drill's row by its name, and the click changes nothing they look at.
final class ExerciseClickUITests: UITestCase {

    private static let plain = "subdivision None"
    private static let swung = "subdivision Eighths, swing Light"

    @MainActor
    func testAnExercisesClickKeepsItsSubdivisionAndSwing() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        let click = openAlternatePicking(in: app)
        // From the plain click, whatever an earlier run left behind.
        if !(click.value as? String ?? "").contains(Self.plain) {
            setClick(subdivision: "None", in: app)
            saveChanges(in: app)
        }
        snapshot("exercise-backing", in: app)

        setClick(subdivision: "Eighths", swing: "Light", shot: "exercise-time-and-feel", in: app)
        XCTAssertTrue(waitForValue(containing: Self.swung, on: click), "the row doesn't say the edit")
        saveChanges(in: app)

        // Out and back in: it was stored, not only held by the screen.
        app.navigationBars["Alternate Picking"].buttons.element(boundBy: 0).tap()
        let reopened = openAlternatePicking(in: app)
        XCTAssertTrue(waitForValue(containing: Self.swung, on: reopened),
                      "the saved click didn't come back: \(reopened.value ?? "")")
        snapshot("exercise-backing-swung", in: app)

        // Put it back as it was.
        setClick(subdivision: "None", in: app)
        saveChanges(in: app)
        XCTAssertTrue(waitForValue(containing: Self.plain, on: reopened), "the click didn't go back to plain")
    }

    /// In a routine an exercise's only setting is its tempo (ADR 0077), and its click plays as saved
    /// (D2): the block's setup has Practice Settings and no Backing row. The seeded routine opens on
    /// an exercise block, which can start on its own (`shouldAutoStart`), so it is stopped first: the
    /// setup is drawn only while stopped.
    @MainActor
    func testARoutinesExerciseBlockHasNoBackingSection() throws {
        let app = launchApp()
        playMorningRoutine(in: app)
        let stop = app.buttons["Stop and reset"]
        if stop.waitForExistence(timeout: 3) { stop.tap() }
        let settings = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Practice settings"))
            .firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: Self.uiTimeout), "the block's run screen never appeared")
        XCTAssertFalse(app.buttons["Backing"].exists, "a routine's block shows the Backing row")

        let alert = app.alerts["Leave this routine?"]
        XCTAssertTrue(tap(app.buttons["Close player"], until: alert, in: app), "✕ didn't ask before leaving")
        alert.buttons["Leave"].tap()
        XCTAssertTrue(waitForDisappearance(of: alert), "Leave didn't close the player")
    }

    /// Home → Practice → Routines → the seeded routine → Start routine, past the tune-up question if
    /// it is asked.
    @MainActor
    private func playMorningRoutine(in app: XCUIApplication) {
        let practiceCard = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(practiceCard.waitForExistence(timeout: Self.uiTimeout), "Practice card missing")
        XCTAssertTrue(tap(practiceCard, until: app.navigationBars["Practice"], in: app),
                      "Practice hub did not open from Home")
        openPracticeLibrary("Routines", in: app)

        let name = app.staticTexts["Morning Routine"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: Self.uiTimeout), "no seeded routine to open")
        let start = app.buttons["Start routine"]
        XCTAssertTrue(tap(name, until: start, in: app), "the seeded routine didn't open")
        let opened = app.buttons.matching(NSPredicate(format: "label IN %@", ["Not now", "Skip to next block"]))
            .firstMatch
        XCTAssertTrue(tap(start, until: opened, in: app), "Start routine didn't start it")
        let notNow = app.buttons["Not now"]
        if notNow.waitForExistence(timeout: Self.uiTimeout) { notNow.tap() }
        XCTAssertTrue(app.buttons["Skip to next block"].waitForExistence(timeout: Self.uiTimeout),
                      "the routine player never opened")
    }

    /// From the Exercises library, Alternate Picking's run screen. Returns its Backing row.
    @MainActor
    private func openAlternatePicking(in app: XCUIApplication) -> XCUIElement {
        let drill = app.cells.containing(.staticText, identifier: "Alternate Picking").firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded exercise to open")
        drill.tap()
        let backing = app.buttons["Backing"]
        XCTAssertTrue(backing.waitForExistence(timeout: Self.uiTimeout), "no Backing row on the exercise")
        XCTAssertTrue(scrollIntoView(backing, in: app), "the Backing row isn't reachable")
        return backing
    }

    /// Open the Backing row's sheet, which opens on the click's Time & feel, pick a subdivision and a
    /// swing, and close it.
    @MainActor
    private func setClick(subdivision: String, swing: String? = nil, shot: String? = nil,
                          in app: XCUIApplication) {
        let sheet = app.navigationBars["Backing"]
        XCTAssertTrue(tap(app.buttons["Backing"], until: sheet, in: app), "the Backing sheet didn't open")
        XCTAssertTrue(app.segmentedControls.buttons["Click"].isSelected, "the sheet didn't open on Click")
        if let shot { snapshot(shot, in: app) }
        for chip in [subdivision] + (swing.map { [$0] } ?? []) {
            let button = app.buttons[chip]
            // A Form draws only the rows near the screen, and under the sheet's pages Swing starts below them.
            XCTAssertTrue(findByScrolling(button, in: app), "no \(chip) chip")
            button.tap()
        }
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "the Backing sheet didn't close")
    }

    @MainActor
    private func saveChanges(in app: XCUIApplication) {
        let save = app.buttons["Save changes to this exercise"]
        XCTAssertTrue(save.waitForExistence(timeout: Self.uiTimeout), "a click edit didn't arm Save changes")
        XCTAssertTrue(scrollIntoView(save, in: app), "Save changes isn't reachable")
        save.tap()
        XCTAssertTrue(waitForDisappearance(of: save), "Save changes stayed after saving")
    }

    @MainActor
    private func waitForValue(containing text: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: "value CONTAINS %@", text), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }

    @MainActor
    private func snapshot(_ name: String, in app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
