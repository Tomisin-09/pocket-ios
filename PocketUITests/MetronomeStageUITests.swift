import XCTest

/// **The playing view** (ADR 0363): Start shows the chord card and the band row; Pause goes back to A with
/// Resume; Chords turned off on stage takes the card away; and a part turned off there reads Off on its tile
/// once the click stops. Each test turns on what it needs from the tiles first, and turns everything it
/// touched off again, as the other metronome tests expect to find it.
final class MetronomeStageUITests: UITestCase {

    @MainActor
    private func openMetronome(in app: XCUIApplication) {
        let card = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout), "no Metronome tile on Home")
        XCTAssertTrue(scrollIntoView(card, in: app), "Metronome tile not reachable by scrolling")
        XCTAssertTrue(tap(card, until: app.buttons["Start"], in: app), "the metronome did not open")
    }

    @MainActor
    private func waitForValue(_ value: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }

    @MainActor
    private func waitForLabel(_ predicate: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: predicate), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }

    /// Set a part's power button, a tile's on A or a switch in the band row, to `value`.
    @MainActor
    private func set(_ part: String, to value: String, in app: XCUIApplication) -> Bool {
        let power = app.switches[part]
        guard power.waitForExistence(timeout: Self.uiTimeout), scrollIntoView(power, in: app) else { return false }
        if power.value as? String != value { power.tap() }
        return waitForValue(value, on: power)
    }

    @MainActor
    private func snapshot(_ name: String, in app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    func testStartShowsTheCardAndTheBandRowAndPauseGoesBackToA() {
        let app = launchApp()
        openMetronome(in: app)
        let tile = app.buttons["Chords settings"]
        XCTAssertTrue(tile.waitForExistence(timeout: Self.uiTimeout), "A has the band's tiles")
        XCTAssertTrue(set("Chords", to: "On", in: app), "Chords didn't turn on from its tile")

        let card = app.otherElements["Chord card"]
        XCTAssertTrue(tap(app.buttons["Start"], until: card, in: app), "Start didn't show the chord card")
        XCTAssertTrue(waitForLabel("label BEGINSWITH 'Chord now '", on: card),
                      "the card says the chord heard once the chords come in: \(card.label)")
        for part in ["Click", "Drone", "Chords", "Groove"] {
            XCTAssertTrue(app.switches[part].exists, "the band row has \(part)'s switch")
        }
        XCTAssertTrue(app.buttons["Mix"].exists, "the band row opens the mix")
        XCTAssertFalse(tile.exists, "the tiles are A's alone")
        let status = app.staticTexts["Metronome status"]
        XCTAssertTrue(waitForLabel("label BEGINSWITH 'Bar ' AND label CONTAINS ' of '", on: status),
                      "the title says the loop's bar: \(status.label)")
        snapshot("stage-chords", in: app)

        XCTAssertTrue(tap(app.buttons["Pause"], until: app.buttons["Resume"], in: app), "Pause didn't offer Resume")
        XCTAssertTrue(waitForDisappearance(of: card), "paused, the card goes with the stage")
        XCTAssertTrue(tile.waitForExistence(timeout: Self.uiTimeout), "paused is A, with the tiles")
        XCTAssertEqual(status.label, "Paused")
        snapshot("paused", in: app)
        XCTAssertTrue(tap(app.buttons["Resume"], until: card, in: app), "Resume brings the stage back")

        XCTAssertTrue(tap(app.buttons["Stop and reset"], until: app.buttons["Start"], in: app), "Stop didn't stop")
        XCTAssertTrue(waitForDisappearance(of: status), "stopped, the title has no line under it")
        XCTAssertTrue(set("Chords", to: "Off", in: app), "Chords didn't turn off again")
    }

    @MainActor
    func testAPartTurnedOffOnStageIsOffOnItsTileAndChordsOffTakesTheCardAway() {
        let app = launchApp()
        openMetronome(in: app)
        XCTAssertTrue(set("Chords", to: "On", in: app), "Chords didn't turn on from its tile")
        XCTAssertTrue(set("Drone", to: "On", in: app), "the drone didn't turn on from its tile")

        let card = app.otherElements["Chord card"]
        XCTAssertTrue(tap(app.buttons["Start"], until: card, in: app), "Start didn't show the chord card")
        XCTAssertTrue(set("Drone", to: "Off", in: app), "the drone's switch didn't turn it off")
        XCTAssertTrue(set("Chords", to: "Off", in: app), "the chords' switch didn't turn them off")
        XCTAssertTrue(waitForDisappearance(of: card), "Chords off takes the card away")
        XCTAssertTrue(app.buttons["Pause"].exists, "and the click plays on")
        let status = app.staticTexts["Metronome status"]
        XCTAssertTrue(waitForLabel("label BEGINSWITH 'Bar ' AND NOT label CONTAINS ' of '", on: status),
                      "with no chords the title counts the play's bars: \(status.label)")
        snapshot("stage-no-chords", in: app)

        XCTAssertTrue(tap(app.buttons["Stop and reset"], until: app.buttons["Start"], in: app), "Stop didn't stop")
        for part in ["Drone", "Chords"] {
            let tile = app.buttons["\(part) settings"]
            XCTAssertTrue(scrollIntoView(tile, in: app), "no \(part) tile")
            XCTAssertEqual(tile.value as? String, "Off", "turned off on stage, \(part) is off on its tile")
        }
    }
}
