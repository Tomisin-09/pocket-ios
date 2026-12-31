import XCTest

/// The rhythm picked, on its card (ADR 0431 D3, D5, D6).
extension MetronomeChordsUITests {

    /// **Yours**: a start fills the bar and a tap moves an eighth on. Then the rhythm is heard with a groove, and the tile
    /// says it. Ends on Two-feel with the chords off, as it found the keys. The simulator keeps the bar tapped out here, so a
    /// start comes before any tap.
    @MainActor
    func testYoursIsTappedOutAndHeardWithAGroove() {
        let app = launchApp()
        openChords(in: app)
        let power = app.switches["Play chords"]
        XCTAssertTrue(turnOn(power, in: app), "the chords didn't turn on")
        let yours = app.buttons["Yours"]
        XCTAssertTrue(reveal(yours, in: app), "Yours is not reachable under the bars")
        let first = app.buttons["rhythmSlot0"], second = app.buttons["rhythmSlot1"]
        XCTAssertTrue(tap(yours, until: first, in: app), "its eighths did not appear")
        XCTAssertTrue(yours.isSelected, "Yours is marked once picked")

        let offTheBeat = app.buttons["Off the beat"]
        XCTAssertTrue(reveal(offTheBeat, in: app), "the starts are out of reach")
        offTheBeat.tap()
        XCTAssertTrue(waitForValue("left out", on: first), "beat 1 is \(String(describing: first.value))")
        XCTAssertEqual(second.value as? String, "played")
        XCTAssertEqual(second.label, "The and of 1")
        second.tap()
        XCTAssertTrue(waitForValue("louder", on: second), "a tap on one that's played makes it louder")
        second.tap()
        XCTAssertTrue(waitForValue("left out", on: second), "and one more leaves it out")
        first.tap()
        XCTAssertTrue(waitForValue("played", on: first), "and round to played")
        snapshot("chords-yours", in: app)

        checkTheGroove(in: app)

        app.navigationBars["The band"].buttons["Done"].tap()
        let tile = app.buttons["Chords settings"], twoFeel = app.buttons["Two-feel"]
        XCTAssertTrue(scrollIntoView(tile, in: app))
        XCTAssertTrue((tile.value as? String)?.hasSuffix("· Yours") == true, String(describing: tile.value))
        XCTAssertTrue(tap(tile, until: power, in: app), "the Chords page did not open again")
        XCTAssertTrue(turnOff(power, in: app), "the chords didn't turn off")
        XCTAssertTrue(reveal(twoFeel, in: app), "Two-feel is out of reach")
        twoFeel.tap()
        XCTAssertTrue(waitForDisappearance(of: first), "only Yours has eighths to tap")
    }

    /// *With Rock* reads Stop while it's heard, and a second tap stops it.
    @MainActor
    private func checkTheGroove(in app: XCUIApplication) {
        let together = app.buttons["rhythmListenWith"]
        XCTAssertTrue(reveal(together, in: app), "the rhythm's groove is out of reach")
        let what = together.label
        XCTAssertTrue(what.hasPrefix("Listen to Yours with "), what)
        together.tap()
        XCTAssertTrue(waitForLabel("Stop", on: together), "it isn't sounding")
        together.tap()
        XCTAssertTrue(waitForLabel(what, on: together), "a second tap didn't stop it")
    }

    @MainActor
    private func waitForValue(_ value: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }
}
