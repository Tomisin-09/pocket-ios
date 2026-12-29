import XCTest

/// **An exercise's band** (ADR 0368, 0369): the Backing row opens its sheet on the Click page, with Mix,
/// Drone, Chords and Groove beside it; the click can't go off with nothing else on; the drone follows the
/// drill's key; the chords follow a chord drill's, or are a scale's own in its key; while the drill plays a
/// card names the chord heard; and a band edit waits for *Save changes* (ADR 0057) and is there when the
/// drill is opened again. Wiring no unit test can see.
///
/// It turns `A Minor Pentatonic`'s drone and chords on and puts them back, since the simulator keeps its
/// store between runs. Other classes find that drill by its name, and its band changes nothing they look at.
final class ExerciseBandUITests: UITestCase {

    /// In the Backing row's value while the drone plays in the drill's key, A.
    private static let droneInA = "drone in A"
    /// In the row's value whatever plays: the click's words come first.
    private static let click = "Time signature"
    /// In the row's value while the drill's own notes play.
    private static let itsNotes = "the drill's notes"

    @MainActor
    func testAnExercisesBandIsSetFromItsBackingRowAndKept() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        let backing = openPentatonic(in: app)
        // From no band, whatever an earlier run left behind.
        let left = (backing.value as? String ?? "").lowercased()
        if ["drone", "groove", "drums"].contains(where: left.contains) {
            setDrone(on: false, in: app)
            saveChanges(in: app)
        }
        XCTAssertTrue(waitForNoBand(on: backing), "the row names a part that's off: \(backing.value ?? "")")

        // The sheet opens on Click, with the exercise's other parts beside it, Chords among them (ADR 0369 D3).
        let sheet = app.navigationBars["Backing"]
        XCTAssertTrue(tap(backing, until: sheet, in: app), "the Backing sheet didn't open")
        XCTAssertTrue(app.segmentedControls.buttons["Click"].isSelected, "the sheet didn't open on Click")
        XCTAssertTrue(app.segmentedControls.buttons["Chords"].exists, "an exercise's sheet has no Chords page")
        XCTAssertTrue(app.staticTexts["In a routine this plays as saved. Change it here."].exists,
                      "the sheet doesn't say a routine plays it as saved")

        checkMix(in: app)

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
        XCTAssertTrue(waitForDisappearance(of: sheet), "the Backing sheet didn't close")

        XCTAssertTrue(waitForValue(containing: Self.droneInA, on: backing), "the row doesn't say the drone")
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
        XCTAssertTrue(waitForNoBand(on: reopened), "the band didn't go back to off: \(reopened.value ?? "")")
    }

    /// A chord drill's chords are the band's (ADR 0369 D1, D3, D6): the Chords page follows them, its strip
    /// says where they come from, and the row names them. Nothing is saved: leaving drops the edit (ADR 0057).
    @MainActor
    func testAChordDrillsBandFollowsItsChords() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        let backing = openDrill("Pop Changes — G · D · Em · C", in: app)
        let sheet = app.navigationBars["Backing"]
        XCTAssertTrue(tap(backing, until: sheet, in: app), "the Backing sheet didn't open")
        app.segmentedControls.buttons["Chords"].tap()

        let follow = app.switches["chordsFollowDrill"]
        XCTAssertTrue(follow.waitForExistence(timeout: Self.uiTimeout), "a chord drill has no Follow switch")
        XCTAssertEqual(follow.value as? String, "1", "the band doesn't follow the drill's chords by default")
        XCTAssertTrue(app.staticTexts["4 BARS, FROM THE DRILL"].exists, "the strip doesn't say whose chords")
        XCTAssertFalse(app.buttons["Start from"].exists || app.staticTexts["Start from"].exists,
                       "Start from shows while the drill's chords play")

        let power = app.switches["Play chords"]
        if power.value as? String != "1" { power.tap() }
        XCTAssertEqual(power.value as? String, "1", "the chords didn't turn on")
        snapshot("exercise-band-chords-follow", in: app)
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "the Backing sheet didn't close")
        XCTAssertTrue(waitForValue(containing: "the drill's chords", on: backing),
                      "the row doesn't name the drill's chords: \(backing.value ?? "")")
        snapshot("exercise-backing-chords", in: app)
    }

    /// A scale has no chords: its loop is its own, in the drill's key, said rather than picked (ADR 0369 D1).
    @MainActor
    func testAScalesChordsAreItsOwnInItsKey() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        let backing = openPentatonic(in: app)
        let sheet = app.navigationBars["Backing"]
        XCTAssertTrue(tap(backing, until: sheet, in: app), "the Backing sheet didn't open")
        app.segmentedControls.buttons["Chords"].tap()

        XCTAssertTrue(app.switches["Play chords"].waitForExistence(timeout: Self.uiTimeout), "no Chords page")
        XCTAssertFalse(app.switches["chordsFollowDrill"].exists, "a scale offers chords it doesn't have")
        XCTAssertTrue(app.staticTexts["4 BARS, THEN AROUND AGAIN"].exists, "the scale's loop isn't its own")
        let key = app.descendants(matching: .any)["chordsDrillKey"]
        XCTAssertTrue(findByScrolling(key, in: app), "Key isn't the drill's")
        XCTAssertTrue(key.label.contains("A, the drill's"), "Key says \(key.label)")
        snapshot("exercise-band-chords-own", in: app)
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "the Backing sheet didn't close")
    }

    /// A drill's own notes are the last of its Backing's pages (ADR 0416 D1): on, the row says so, they have a fader, the
    /// drill runs with them, and *Save changes* keeps them. A chord drill has no such page.
    @MainActor
    func testAScalesOwnNotesPlayUnderItsRun() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        let backing = openPentatonic(in: app)
        setNotes(on: true, in: app)
        XCTAssertTrue(waitForValue(containing: Self.itsNotes, on: backing),
                      "the row doesn't say the drill's notes play: \(backing.value ?? "")")
        snapshot("exercise-backing-notes", in: app)

        let start = app.buttons["Start training routine"]
        let stop = app.buttons["Stop and reset"]
        XCTAssertTrue(tap(start, until: stop, in: app), "the drill didn't start")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.uiTimeout), "the drill isn't playing")
        XCTAssertTrue(tap(stop, until: start, in: app), "Stop didn't stop")

        app.navigationBars["A Minor Pentatonic"].buttons.element(boundBy: 0).tap()
        let reopened = openPentatonic(in: app)
        XCTAssertTrue(waitForValue(containing: Self.itsNotes, on: reopened),
                      "the notes weren't kept: \(reopened.value ?? "")")
        setNotes(on: false, in: app)
        XCTAssertFalse((reopened.value as? String ?? "").contains(Self.itsNotes), "they didn't turn off")

        app.navigationBars["A Minor Pentatonic"].buttons.element(boundBy: 0).tap()
        let chords = openDrill("Pop Changes — G · D · Em · C", in: app)
        XCTAssertTrue(tap(chords, until: app.navigationBars["Backing"], in: app), "the Backing sheet didn't open")
        XCTAssertTrue(app.segmentedControls.buttons["Groove"].exists)
        XCTAssertFalse(app.segmentedControls.buttons["Notes"].exists, "a chord drill has notes of its own")
    }

    /// While the drill plays with chords, a card above the tempo says the chord heard and the next, each with
    /// its numeral (ADR 0369 D5). With them off there's none. Start saves the band with the rest of the
    /// exercise, so the chords are set off first and turned off and saved at the end, as the drill was.
    @MainActor
    func testTheRunScreenSaysTheChordNowAndNext() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        _ = openPentatonic(in: app)
        let start = app.buttons["Start training routine"]
        let stop = app.buttons["Stop and reset"]
        let card = app.otherElements["Run chord card"]

        setChords(on: false, in: app)
        XCTAssertTrue(tap(start, until: stop, in: app), "the drill didn't start")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.uiTimeout), "the drill isn't playing")
        XCTAssertFalse(card.waitForExistence(timeout: 1), "a card for chords that are off")
        XCTAssertTrue(tap(stop, until: start, in: app), "Stop didn't stop")

        setChords(on: true, in: app)
        XCTAssertTrue(tap(start, until: card, in: app), "Start didn't show the chord card")
        let playing = NSPredicate(format: "label MATCHES %@", "Bar [0-9]+ of [0-9]+, chord now .+, [♭♯]?[IViv]+.*")
        let heard = expectation(for: playing, evaluatedWith: card)
        XCTAssertEqual(XCTWaiter().wait(for: [heard], timeout: Self.uiTimeout), .completed,
                       "the card doesn't say the bar, the chord and its numeral: \(card.label)")
        snapshot("exercise-run-chord-card", in: app)
        XCTAssertTrue(tap(stop, until: start, in: app), "Stop didn't stop")
        XCTAssertTrue(waitForDisappearance(of: card), "stopped, the card stays")
        setChords(on: false, in: app)
    }

    /// Mix, from nothing but the click: the drone on, the click off, and the click back on, leaving the drone playing. Whatever
    /// the page's line says, or nothing, it all stays put, or the next tap would land on a fader.
    @MainActor
    private func checkMix(in app: XCUIApplication) {
        // Mix: alone, the click can't go off.
        app.segmentedControls.buttons["Mix"].tap()
        XCTAssertTrue(power("Click", in: app).waitForExistence(timeout: Self.uiTimeout), "no Mix page")
        XCTAssertFalse(power("Click", in: app).isEnabled, "the click can go off with nothing else playing")
        XCTAssertTrue(app.staticTexts["The click turns off while another part plays."].exists)
        snapshot("exercise-band-mix", in: app)
        let place = power("Click", in: app).frame.minY

        power("Drone", in: app).tap()
        XCTAssertTrue(waitForValue(containing: "On", on: power("Drone", in: app)), "the drone didn't turn on")
        XCTAssertTrue(power("Click", in: app).isEnabled, "under the drone the click still can't go off")
        XCTAssertEqual(power("Click", in: app).frame.minY, place, accuracy: 1, "turning the drone on moved the page")
        XCTAssertFalse(app.staticTexts["The click still counts you in."].exists, "it's said while the click is on")
        snapshot("exercise-band-mix-drone", in: app)
        // Off, it still counts you in, and the page says so (ADR 0423 D3).
        power("Click", in: app).tap()
        XCTAssertTrue(app.staticTexts["The click still counts you in."].waitForExistence(timeout: Self.uiTimeout),
                      "a click that's off doesn't say it counts in")
        XCTAssertEqual(power("Click", in: app).frame.minY, place, accuracy: 1, "turning the click off moved the page")
        snapshot("exercise-band-mix-click-off", in: app)
        power("Click", in: app).tap()
        XCTAssertTrue(waitForValue(containing: "On", on: power("Click", in: app)), "the click didn't come back on")
    }

    /// From the Exercises library, A Minor Pentatonic's run screen. Returns its Backing row.
    @MainActor
    private func openPentatonic(in app: XCUIApplication) -> XCUIElement {
        openDrill("A Minor Pentatonic", in: app)
    }

    /// From the Exercises library, a seeded drill's run screen. Returns its Backing row.
    @MainActor
    private func openDrill(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let drill = app.cells.containing(.staticText, identifier: name).firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded \(name)")
        drill.tap()
        let backing = app.buttons["Backing"]
        XCTAssertTrue(backing.waitForExistence(timeout: Self.uiTimeout), "no Backing row on the exercise")
        XCTAssertTrue(scrollIntoView(backing, in: app), "the Backing row isn't reachable")
        return backing
    }

    /// A part's power button on the Mix page. Its name is also a page's, so it is told apart by its value,
    /// On or Off. Its toggle trait may show it to XCUI as a switch rather than a button.
    @MainActor
    private func power(_ part: String, in app: XCUIApplication) -> XCUIElement {
        let types = [XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.switch.rawValue]
        return app.descendants(matching: .any)
            .matching(NSPredicate(format: "elementType IN %@ AND label == %@ AND value IN %@", types, part,
                                  ["On", "Off"]))
            .firstMatch
    }

    /// Open the Backing sheet, set the drone's power on its Mix page, turn the drums off, and close it.
    @MainActor
    private func setDrone(on droneOn: Bool, in app: XCUIApplication) {
        let sheet = app.navigationBars["Backing"]
        XCTAssertTrue(tap(app.buttons["Backing"], until: sheet, in: app), "the Backing sheet didn't open")
        app.segmentedControls.buttons["Mix"].tap()
        for (part, wanted) in [("Drone", droneOn), ("Groove", false)] {
            let button = power(part, in: app)
            XCTAssertTrue(button.waitForExistence(timeout: Self.uiTimeout), "no \(part) power on Mix")
            if (button.value as? String == "On") != wanted { button.tap() }
        }
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "the Backing sheet didn't close")
    }

    /// Open the Backing sheet, set Play chords on its Chords page, and close it; then save the edit, so it
    /// is what the drill keeps whether or not a run starts.
    @MainActor
    private func setChords(on chordsOn: Bool, in app: XCUIApplication) {
        let sheet = app.navigationBars["Backing"]
        XCTAssertTrue(tap(app.buttons["Backing"], until: sheet, in: app), "the Backing sheet didn't open")
        app.segmentedControls.buttons["Chords"].tap()
        let power = app.switches["Play chords"]
        let flipped = chordsOn ? turnOn(power, in: app) : turnOff(power, in: app)
        XCTAssertTrue(flipped, "Play chords didn't turn \(chordsOn ? "on" : "off")")
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "the Backing sheet didn't close")
        if app.buttons["Save changes to this exercise"].waitForExistence(timeout: 2) { saveChanges(in: app) }
    }

    /// Open the Backing sheet, set *Play the drill's notes* on its Notes page, look at their fader on Mix, and close it;
    /// then save the edit.
    @MainActor
    private func setNotes(on notesOn: Bool, in app: XCUIApplication) {
        let sheet = app.navigationBars["Backing"]
        XCTAssertTrue(tap(app.buttons["Backing"], until: sheet, in: app), "the Backing sheet didn't open")
        app.segmentedControls.buttons["Notes"].tap()
        let play = app.switches["Play the drill's notes"]
        XCTAssertTrue(notesOn ? turnOn(play, in: app) : turnOff(play, in: app),
                      "Play the drill's notes didn't turn \(notesOn ? "on" : "off")")
        if notesOn { snapshot("exercise-band-notes", in: app) }
        app.segmentedControls.buttons["Mix"].tap()
        XCTAssertTrue(waitForValue(containing: notesOn ? "On" : "Off", on: power("Notes", in: app)),
                      "Mix has no fader for them")
        if notesOn { snapshot("exercise-band-mix-notes", in: app) }
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "the Backing sheet didn't close")
        if app.buttons["Save changes to this exercise"].waitForExistence(timeout: 2) { saveChanges(in: app) }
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

    /// The row says the click and names neither the drone nor the drums. Its value must hold the click's
    /// words, so an empty value can't pass for a band that's off.
    @MainActor
    private func waitForNoBand(on element: XCUIElement) -> Bool {
        let predicate = NSPredicate(format: "value CONTAINS %@ AND NOT (value CONTAINS[c] %@) "
                                        + "AND NOT (value CONTAINS[c] %@) AND NOT (value CONTAINS[c] %@)",
                                    Self.click, "drone", "groove", "drums")
        let settled = expectation(for: predicate, evaluatedWith: element)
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
