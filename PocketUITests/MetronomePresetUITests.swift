import XCTest

/// **Metronome presets are free** (ADR 0346): save one, move the tempo, load it back, *Update*, rename and delete
/// it, without the plan and without meeting the wall. The two doors into Practice still meet it. What a
/// preset stores is `MetronomePresetTests`.
final class MetronomePresetUITests: UITestCase {

    @MainActor
    func testAPresetSavesLoadsUpdatesAndDeletesWithoutThePlan() {
        let app = launchApp(extraArguments: [UITestHooks.planArgument, UITestHooks.planFree])
        let wall = app.staticTexts[UITestHooks.planWallHeadline]
        openMetronome(in: app)
        // The simulator keeps its store between runs, so the name is this run's own.
        let name = "Preset \(Int(Date().timeIntervalSince1970) % 100_000)"

        openPresets(in: app)
        app.buttons["Save as a preset"].tap()
        let field = app.alerts.textFields["Name"]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "no name prompt")
        field.typeText(name)
        app.alerts.buttons["Save"].tap()

        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + ",")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "the saved preset is not listed")
        app.navigationBars["Presets"].buttons["Done"].tap()

        let chip = app.staticTexts["Preset \(name)"]
        XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout), "the saved preset is not loaded")
        let update = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Update preset:")).firstMatch
        XCTAssertFalse(update.waitForExistence(timeout: 1), "nothing has changed, so there is nothing to update")

        app.buttons["Increase tempo"].tap()
        XCTAssertTrue(update.waitForExistence(timeout: Self.uiTimeout), "no Update after moving the tempo")

        // Loading it again puts its tempo back, and there is nothing to update.
        openPresets(in: app)
        row.tap()
        XCTAssertTrue(update.waitForNonExistence(timeout: Self.uiTimeout), "loading did not restore the tempo")

        app.buttons["Increase tempo"].tap()
        XCTAssertTrue(update.waitForExistence(timeout: Self.uiTimeout))
        update.tap()
        XCTAssertTrue(update.waitForNonExistence(timeout: Self.uiTimeout), "Update did not write the tempo")

        openPresets(in: app)
        XCTAssertTrue(row.label.contains("91 BPM"), "the preset still reads its old tempo: \(row.label)")

        checkBothDoorsIntoPracticeMeetTheWall(in: app, preset: name)

        row.swipeLeft()
        app.buttons["Rename"].tap()
        let renameField = app.alerts.textFields["Name"]
        XCTAssertTrue(renameField.waitForExistence(timeout: Self.uiTimeout), "no rename prompt")
        renameField.typeText(" two")
        app.alerts.buttons["Rename"].tap()
        let renamed = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + " two,")).firstMatch
        XCTAssertTrue(renamed.waitForExistence(timeout: Self.uiTimeout), "the new name is not listed")

        renamed.swipeLeft()
        app.buttons["Delete"].tap()
        app.alerts.buttons["Delete"].tap()
        XCTAssertTrue(renamed.waitForNonExistence(timeout: Self.uiTimeout), "the preset is still listed")
        app.navigationBars["Presets"].buttons["Done"].tap()
        XCTAssertFalse(app.staticTexts["Preset \(name) two"].exists, "a deleted preset stayed on the click")
        XCTAssertFalse(wall.exists, "the wall stayed up")
    }

    /// *Save as exercise* and a preset's *Make exercise* run the template picker, which is on the plan.
    @MainActor
    private func checkBothDoorsIntoPracticeMeetTheWall(in app: XCUIApplication, preset name: String) {
        let wall = app.staticTexts[UITestHooks.planWallHeadline]
        app.buttons["Save as exercise…"].tap()
        XCTAssertTrue(wall.waitForExistence(timeout: Self.uiTimeout), "Save as exercise opened without the plan")
        app.buttons["Not now"].tap()
        XCTAssertTrue(wall.waitForNonExistence(timeout: Self.uiTimeout))

        app.buttons["Options for \(name)"].tap()
        app.buttons["Make exercise…"].tap()
        XCTAssertTrue(wall.waitForExistence(timeout: Self.uiTimeout), "Make exercise opened without the plan")
        app.buttons["Not now"].tap()
        XCTAssertTrue(wall.waitForNonExistence(timeout: Self.uiTimeout))
    }

    /// **A preset keeps the band** (ADR 0364 D1, D4, D7, D8): saved with the drone and the drums on, the
    /// list names them; switched off, *Update* names them; loaded back while the click plays, the band row
    /// shows them on again. Deletes its preset and leaves both off, as an earlier run found them.
    @MainActor
    func testAPresetKeepsTheBand() {
        let app = launchApp(extraArguments: [UITestHooks.planArgument, UITestHooks.planFree])
        openMetronome(in: app)
        let drone = app.switches["Drone"]
        let groove = app.switches["Groove"]
        XCTAssertTrue(set(drone, to: "On", in: app), "the drone didn't turn on from its tile")
        XCTAssertTrue(set(groove, to: "On", in: app), "the drums didn't turn on from their tile")
        let tile = app.buttons["Groove settings"]
        XCTAssertTrue(scrollIntoView(tile, in: app))
        let grooveName = tile.value as? String ?? ""

        let name = "Band \(Int(Date().timeIntervalSince1970) % 100_000)"
        openPresets(in: app)
        app.buttons["Save as a preset"].tap()
        let field = app.alerts.textFields["Name"]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "no name prompt")
        snapshot("presets-name-box", in: app)
        field.typeText(name)
        app.alerts.buttons["Save"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + ",")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "the saved preset is not listed")
        XCTAssertTrue(row.label.contains(" · drone · ") && row.label.hasSuffix(" · \(grooveName)"),
                      "the list names the drone and the groove: \(row.label)")
        snapshot("presets-list", in: app)
        app.navigationBars["Presets"].buttons["Done"].tap()

        XCTAssertTrue(set(drone, to: "Off", in: app), "the drone didn't turn off")
        XCTAssertTrue(set(groove, to: "Off", in: app), "the drums didn't turn off")
        let update = app.buttons["Update preset: drone, groove"]
        XCTAssertTrue(update.waitForExistence(timeout: Self.uiTimeout), "Update doesn't name the parts")
        // Under the meter, above the tiles just switched: back up the page to see it.
        for _ in 0..<4 where !inReach(update, in: app) { app.swipeDown() }
        snapshot("presets-update", in: app)

        // Loaded while the click plays (D4): the band row has the parts on again.
        XCTAssertTrue(tap(app.buttons["Start"], until: app.buttons["Pause"], in: app), "Start didn't start")
        openPresets(in: app)
        row.tap()
        XCTAssertTrue(waitForValue("On", on: drone), "loading while playing didn't turn the drone back on")
        XCTAssertTrue(waitForValue("On", on: groove), "loading while playing didn't turn the drums back on")
        snapshot("presets-loaded-playing", in: app)
        XCTAssertTrue(tap(app.buttons["Stop and reset"], until: app.buttons["Start"], in: app), "Stop didn't stop")
        XCTAssertTrue(app.staticTexts["Preset \(name)"].waitForExistence(timeout: Self.uiTimeout),
                      "stopped, the preset is still loaded")
        XCTAssertFalse(update.waitForExistence(timeout: 1), "and the screen is the preset again")

        openPresets(in: app)
        row.swipeLeft()
        app.buttons["Delete"].tap()
        app.alerts.buttons["Delete"].tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: Self.uiTimeout), "the preset is still listed")
        app.navigationBars["Presets"].buttons["Done"].tap()
        XCTAssertTrue(set(drone, to: "Off", in: app), "the drone didn't turn off at the end")
        XCTAssertTrue(set(groove, to: "Off", in: app), "the drums didn't turn off at the end")
    }

    /// Set a part's power switch, on its tile or in the band row, to `value`.
    @MainActor
    private func set(_ power: XCUIElement, to value: String, in app: XCUIApplication) -> Bool {
        guard power.waitForExistence(timeout: Self.uiTimeout), scrollIntoView(power, in: app) else { return false }
        if power.value as? String != value { power.tap() }
        return waitForValue(value, on: power)
    }

    @MainActor
    private func waitForValue(_ value: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }

    @MainActor
    private func snapshot(_ name: String, in app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// The field stops at 24 characters, so nothing is cut off behind the player's back (ADR 0346 D2).
    @MainActor
    func testAPresetNameStopsAtTheLimit() {
        let app = launchApp(extraArguments: [UITestHooks.planArgument, UITestHooks.planFree])
        openMetronome(in: app)
        openPresets(in: app)
        app.buttons["Save as a preset"].tap()
        let field = app.alerts.textFields["Name"]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "no name prompt")
        field.typeText("abcdefghijklmnopqrstuvwxyz0123")
        XCTAssertEqual(field.value as? String, "abcdefghijklmnopqrstuvwx")
        app.alerts.buttons["Cancel"].tap()
    }

    @MainActor
    private func openMetronome(in app: XCUIApplication) {
        let card = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout), "no Metronome tile on Home")
        XCTAssertTrue(scrollIntoView(card, in: app), "Metronome tile not reachable by scrolling")
        XCTAssertTrue(tap(card, until: app.buttons["Start"], in: app), "the metronome did not open")
    }

    @MainActor
    private func openPresets(in app: XCUIApplication) {
        XCTAssertTrue(tap(app.buttons["Presets"], until: app.navigationBars["Presets"], in: app),
                      "Presets did not open")
    }
}
