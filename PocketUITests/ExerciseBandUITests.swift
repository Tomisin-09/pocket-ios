import XCTest

/// **An exercise's band** (ADR 0368): the Backing section's Band row opens the band sheet on Mix, with
/// the exercise's parts and no Chords; the click can't go off with nothing else on; the drone follows the
/// drill's key; and a band edit waits for *Save changes* (ADR 0057) and is there when the drill is opened
/// again. Wiring no unit test can see.
///
/// It turns `A Minor Pentatonic`'s drone on and puts it back, since the simulator keeps its store between
/// runs. Other classes find that drill by its name, and its band changes nothing they look at.
final class ExerciseBandUITests: UITestCase {

    private static let off = "Drone and drums off"
    private static let droneInA = "Drone in A"

    @MainActor
    func testAnExercisesBandIsSetFromItsBandRowAndKept() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        let band = openPentatonic(in: app)
        // From no band, whatever an earlier run left behind.
        if !(band.value as? String ?? "").contains(Self.off) {
            setDrone(on: false, in: app)
            saveChanges(in: app)
        }
        XCTAssertTrue(waitForValue(containing: Self.off, on: band), "the row doesn't say the band is off")

        // The sheet opens on Mix, with the exercise's parts and no Chords. Alone, the click can't go off.
        let sheet = app.navigationBars["The band"]
        XCTAssertTrue(tap(band, until: sheet, in: app), "the band sheet didn't open")
        XCTAssertTrue(app.segmentedControls.buttons["Mix"].isSelected, "the sheet didn't open on Mix")
        XCTAssertFalse(app.segmentedControls.buttons["Chords"].exists, "an exercise's sheet offers chords")
        XCTAssertFalse(app.segmentedControls.buttons["Click"].exists, "an exercise's sheet has a Click page")
        XCTAssertFalse(power("Click", in: app).isEnabled, "the click can go off with nothing else playing")
        XCTAssertTrue(app.staticTexts["The click turns off while the drone or the drums play."].exists)
        snapshot("exercise-band-mix", in: app)

        power("Drone", in: app).tap()
        XCTAssertTrue(waitForValue(containing: "On", on: power("Drone", in: app)), "the drone didn't turn on")
        XCTAssertTrue(power("Click", in: app).isEnabled, "under the drone the click still can't go off")

        // The drone's page: it follows the drill, whose key is A, and says so.
        app.segmentedControls.buttons["Drone"].tap()
        let follow = app.switches["Follow the drill's key"]
        XCTAssertTrue(follow.waitForExistence(timeout: Self.uiTimeout), "no Follow the drill's key")
        XCTAssertEqual(follow.value as? String, "1", "the drone doesn't follow the drill by default")
        // Below the fold at the largest text sizes, where a List hasn't drawn it.
        let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "From the drill: A."))
        XCTAssertTrue(findByScrolling(line.firstMatch, in: app), "the Key section doesn't say the drill's key")
        snapshot("exercise-band-drone", in: app)
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "the band sheet didn't close")

        XCTAssertTrue(waitForValue(containing: Self.droneInA, on: band), "the row doesn't say the drone")
        saveChanges(in: app)

        // Out and back in: it was stored, not only held by the screen.
        app.navigationBars["A Minor Pentatonic"].buttons.element(boundBy: 0).tap()
        let reopened = openPentatonic(in: app)
        XCTAssertTrue(waitForValue(containing: Self.droneInA, on: reopened),
                      "the saved band didn't come back: \(reopened.value ?? "")")
        snapshot("exercise-backing-band", in: app)

        // Put it back as it was.
        setDrone(on: false, in: app)
        saveChanges(in: app)
        XCTAssertTrue(waitForValue(containing: Self.off, on: reopened), "the band didn't go back to off")
    }

    /// From the Exercises library, A Minor Pentatonic's run screen. Returns its Band row.
    @MainActor
    private func openPentatonic(in app: XCUIApplication) -> XCUIElement {
        let drill = app.cells.containing(.staticText, identifier: "A Minor Pentatonic").firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded A Minor Pentatonic")
        drill.tap()
        let band = app.buttons["Band"]
        XCTAssertTrue(band.waitForExistence(timeout: Self.uiTimeout), "no Band row on the exercise")
        XCTAssertTrue(scrollIntoView(band, in: app), "the Band row isn't reachable")
        return band
    }

    /// A part's power button on the Mix page. Its name is also a row's or a page's, so it is told apart by
    /// its value, On or Off. Its toggle trait may show it to XCUI as a switch rather than a button.
    @MainActor
    private func power(_ part: String, in app: XCUIApplication) -> XCUIElement {
        let types = [XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.switch.rawValue]
        return app.descendants(matching: .any)
            .matching(NSPredicate(format: "elementType IN %@ AND label == %@ AND value IN %@", types, part,
                                  ["On", "Off"]))
            .firstMatch
    }

    /// Open the band sheet, set the drone's power, turn the drums off, and close it.
    @MainActor
    private func setDrone(on droneOn: Bool, in app: XCUIApplication) {
        let sheet = app.navigationBars["The band"]
        XCTAssertTrue(tap(app.buttons["Band"], until: sheet, in: app), "the band sheet didn't open")
        for (part, wanted) in [("Drone", droneOn), ("Groove", false)] {
            let button = power(part, in: app)
            XCTAssertTrue(button.waitForExistence(timeout: Self.uiTimeout), "no \(part) power on Mix")
            if (button.value as? String == "On") != wanted { button.tap() }
        }
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "the band sheet didn't close")
    }

    @MainActor
    private func saveChanges(in app: XCUIApplication) {
        let save = app.buttons["Save changes to this exercise"]
        XCTAssertTrue(save.waitForExistence(timeout: Self.uiTimeout), "a band edit didn't arm Save changes")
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
