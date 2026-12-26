import XCTest

/// **The metronome on an iPad** (ADR 0382 D4): one of the sidebar's places, and one screen, where Start, Pause and
/// Stop move nothing. The `PocketiPad` plan runs this, in CI's `iPad smoke`. An iPhone swaps one screen for another
/// (`MetronomeStageUITests`), so there it skips.
final class IPadMetronomeUITests: UITestCase {

    /// What the tests read on the screen. On the main actor, as CI's Xcode 16.4 wants (`IPadSongPlayerUITests`).
    @MainActor private struct Screen {
        let app: XCUIApplication
        var row: XCUIElement { app.buttons[UITestHooks.sidebarRow("Metronome")] }
        var card: XCUIElement { app.otherElements["Chord card"] }
        var status: XCUIElement { app.staticTexts["Metronome status"] }

        /// Everything that would jump if starting the click changed the screen.
        var parts: [(name: String, element: XCUIElement)] {
            [("the tempo", app.textFields["Tempo in beats per minute"]), ("the chord card", card),
             ("Click", app.buttons["Click settings"]), ("Groove", app.buttons["Groove settings"]),
             ("the ramp", app.switches["Ramp the tempo"]), ("TAP", app.buttons["Tap to set tempo"])]
        }

        func frames() -> [String: CGRect] {
            Dictionary(uniqueKeysWithValues: parts.map { ($0.name, $0.element.frame.integral) })
        }
    }

    @MainActor private func openMetronome(_ orientation: UIDeviceOrientation) throws -> Screen {
        try onIPad(orientation)
        continueAfterFailure = false
        let app = launchApp()
        let tile = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(tile.waitForExistence(timeout: Self.uiTimeout), "no Metronome tile on Home")
        XCTAssertTrue(scrollIntoView(tile, in: app), "the Metronome tile is out of reach")
        XCTAssertTrue(tap(tile, until: app.buttons["Start"], in: app), "the tile didn't open the metronome")
        return Screen(app: app)
    }

    /// Set a part from its tile's power button. Tapped again when nothing comes of it, as `flip` does: a simulator can lose a tap,
    /// and says so only in its own log (*skipping event*).
    @MainActor private func set(_ part: String, to value: String, in app: XCUIApplication) -> Bool {
        let power = app.switches[part]
        guard power.waitForExistence(timeout: Self.uiTimeout), scrollIntoView(power, in: app) else { return false }
        for _ in 0..<3 where power.value as? String != value {
            power.tap()
            let settled = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: power)
            _ = XCTWaiter().wait(for: [settled], timeout: 3)
        }
        return power.value as? String == value
    }

    @MainActor private func startPauseAndStop(_ screen: Screen, _ name: String) {
        let app = screen.app
        XCTAssertTrue(set("Chords", to: "On", in: app), "Chords didn't turn on from its tile")
        XCTAssertTrue(screen.card.waitForExistence(timeout: Self.uiTimeout), "stopped, the chord card isn't up")
        XCTAssertTrue(settled(screen.card))
        let before = screen.frames()
        for (part, frame) in before { XCTAssertFalse(frame.isEmpty, "\(part) isn't on the screen") }
        keepScreenshot("\(name)-stopped")

        let steps: [(tap: String, shows: String)] = [("Start", "Pause"), ("Pause", "Resume"), ("Resume", "Pause"),
                                                     ("Stop and reset", "Start")]
        for step in steps {
            XCTAssertTrue(tap(app.buttons[step.tap], until: app.buttons[step.shows], in: app),
                          "\(step.tap) didn't show \(step.shows)")
            XCTAssertTrue(settled(screen.card))
            XCTAssertEqual(screen.frames(), before, "\(step.tap) moved the screen")
            keepScreenshot("\(name)-\(step.tap)")
        }
        XCTAssertTrue(set("Chords", to: "Off", in: app), "Chords didn't turn off again")
        XCTAssertTrue(waitForDisappearance(of: screen.card), "with Chords off there's no card")
    }

    /// Beside the sidebar: the tempo on the left, everything that goes with it on the right.
    @MainActor
    func testOnItsSideStartAndPauseMoveNothing() throws {
        let screen = try openMetronome(.landscapeLeft)
        XCTAssertTrue(screen.row.waitForExistence(timeout: Self.uiTimeout), "the sidebar went")
        XCTAssertTrue(screen.row.isSelected, "the Metronome isn't the marked row")
        let tempo = screen.app.textFields["Tempo in beats per minute"].frame
        let click = screen.app.buttons["Click settings"].frame
        XCTAssertLessThan(tempo.maxX, click.minX, "the band isn't beside the tempo")
        startPauseAndStop(screen, "sideways")
    }

    @MainActor
    func testUprightItIsOneColumn() throws {
        let screen = try openMetronome(.portrait)
        let tempo = screen.app.textFields["Tempo in beats per minute"].frame
        XCTAssertLessThan(tempo.maxY, screen.app.buttons["Click settings"].frame.minY, "the band isn't under the tempo")
        startPauseAndStop(screen, "upright")
    }

    /// The ramp's settings stand open beside the tempo. With the chord card up its button is still in view, which is
    /// why it's at the top of them, and a ramp counts in, climbs and stops with it in one place.
    @MainActor
    func testStartingARampMovesNothing() throws {
        let screen = try openMetronome(.landscapeLeft), app = screen.app
        XCTAssertTrue(set("Chords", to: "On", in: app), "Chords didn't turn on")
        XCTAssertTrue(turnOn(app.switches["Ramp the tempo"], in: app), "the ramp's switch didn't turn on")
        let start = app.buttons["Start ramp"], stop = app.buttons["Stop ramp"]
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "the open settings have no Start ramp")
        XCTAssertTrue(settled(start))
        XCTAssertTrue(inReach(start, in: app), "Start ramp is out of reach under the chord card")
        let button = start.frame, before = screen.frames()
        start.tap()
        XCTAssertTrue(stop.waitForExistence(timeout: Self.uiTimeout), "Start ramp didn't start one")
        keepScreenshot("ramp-counting in")
        XCTAssertEqual(stop.frame, button, "the count-in moved the ramp's button")
        XCTAssertTrue(waitForDisappearance(of: app.staticTexts["Counting in"]), "it never finished counting in")
        keepScreenshot("ramp-climbing")
        XCTAssertEqual(stop.frame, button, "the climb moved the ramp's button")
        XCTAssertEqual(screen.frames(), before, "the ramp moved the screen")
        XCTAssertTrue(tap(stop, until: start, in: app), "Stop ramp didn't stop it")
        XCTAssertTrue(app.buttons["Pause"].exists, "stopping the ramp stopped the click")
        XCTAssertTrue(turnOff(app.switches["Ramp the tempo"], in: app), "the ramp's switch didn't turn off")
        XCTAssertTrue(set("Chords", to: "Off", in: app), "Chords didn't turn off again")
    }
}
