import XCTest

/// **Techniques in the tab writer**, driven (ADR 0342 D1): *Into it*, *Bend* and *Vibrato* behind one row
/// under the neck, shut as the writer opens, saying what's on the note just placed, as Draw your own's row
/// does (ADR 0340). And a double-stop hammered from two frets, told a string at a time (ADR 0420 D1).
extension MyTabsUITests {

    @MainActor
    func testTechniquesSitBehindOneRowUnderTheNeck() {
        let app = launchApp()
        openMyTabs(in: app)
        app.navigationBars["My tabs"].buttons["New tab"].tap()
        XCTAssertTrue(app.navigationBars["New tab"].waitForExistence(timeout: Self.uiTimeout), "the writer didn't open")
        write("G string, fret 2,", as: "Note 1, G2", at: 0, in: app)

        let techniques = app.buttons["tab.techniques"]
        XCTAssertTrue(scrollDown(to: techniques, in: app), "Techniques isn't reachable by scrolling")
        XCTAssertEqual(techniques.value as? String, "None on note 1", "the shut row misreads the note just placed")
        // Not a lazy stack: a shut row draws no marks at all, so their absence is a real one.
        let vibrato = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Vibrato")).firstMatch
        XCTAssertFalse(vibrato.exists, "the marks are drawn with Techniques shut")
        attach(app, named: "tab-techniques-shut")

        techniques.tap()
        XCTAssertTrue(scrollDown(to: vibrato, in: app), "Vibrato isn't reachable with Techniques open")
        XCTAssertGreaterThan(vibrato.frame.minY, techniques.frame.maxY, "the marks aren't under Techniques")
        vibrato.tap()
        attach(app, named: "tab-techniques-open")
        techniques.tap()
        let marked = expectation(for: NSPredicate(format: "value == %@", "Vibrato"), evaluatedWith: techniques)
        XCTAssertEqual(XCTWaiter().wait(for: [marked], timeout: Self.uiTimeout), .completed,
                       "the shut row says “\(techniques.value as? String ?? "")”, not the vibrato just put on")

        keepThenDelete(in: app)
    }

    /// A G and a B barred at fret 2, hammered to 4 and 3 on one tap: where one string started, then *Another string
    /// too?* and where the other did. The rule is unit-tested (`DoubleStopLegatoTests`); this is the link, the neck
    /// waiting for a second start, and the line that says both.
    @MainActor
    func testTwoStringsHammeredTogetherEachTakeTheirOwnStart() {
        let app = launchApp()
        openMyTabs(in: app)
        app.navigationBars["My tabs"].buttons["New tab"].tap()
        XCTAssertTrue(app.navigationBars["New tab"].waitForExistence(timeout: Self.uiTimeout), "the writer didn't open")
        let chords = app.switches["Chords"]
        XCTAssertTrue(scrollDown(to: chords, in: app), "Chords isn't reachable by scrolling")
        chords.tap()
        let isOn = expectation(for: NSPredicate(format: "value == %@", "1"), evaluatedWith: chords)
        XCTAssertEqual(XCTWaiter().wait(for: [isOn], timeout: Self.uiTimeout), .completed, "Chords didn't turn on")
        write("G string, fret 4,", as: "Note 1, G4", at: 0, in: app)
        spot("B string, fret 3,", in: app).tap()
        XCTAssertTrue(waitForLabel("Note 1, G4·B3", on: chip(0, in: app)), "the B isn't on the same tap")

        let techniques = app.buttons["tab.techniques"]
        XCTAssertTrue(scrollDown(to: techniques, in: app), "Techniques isn't reachable by scrolling")
        techniques.tap()
        choose("Hammer-on", from: "B string, fret 2,", in: app)
        XCTAssertTrue(app.staticTexts["B string hammered on from fret 2; the G string held."]
            .waitForExistence(timeout: Self.uiTimeout), "the first string's start wasn't taken")
        choose("Another string too?", from: "G string, fret 2,", in: app)
        XCTAssertTrue(app.staticTexts["G and B strings hammered on from fret 2."]
            .waitForExistence(timeout: Self.uiTimeout), "the second string's start didn't join the first's")
        XCTAssertEqual(chip(0, in: app).label, "Note 1, G2h4·B2h3")
        attach(app, named: "tab-double-stop-hammered")

        keepThenDelete(in: app)
    }

    /// Tap `button` under *Into it*, then `start` on the neck, where a string's note came from.
    @MainActor
    private func choose(_ button: String, from start: String, in app: XCUIApplication,
                        file: StaticString = #filePath, line: UInt = #line) {
        let choice = app.buttons[button]
        XCTAssertTrue(scrollDown(to: choice, in: app), "no \(button) under the neck", file: file, line: line)
        choice.tap()
        let asked = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Tap the fret")).firstMatch
        XCTAssertTrue(asked.waitForExistence(timeout: Self.uiTimeout), "\(button) didn't ask where it started",
                      file: file, line: line)
        let fret = spot(start, in: app)
        XCTAssertTrue(backUp(to: fret, under: app.navigationBars["New tab"], in: app), "the neck is out of reach",
                      file: file, line: line)
        fret.tap()
    }

    /// Done saves at once (ADR 0342 D2); then the tab comes back out, so nothing is left behind.
    @MainActor
    private func keepThenDelete(in app: XCUIApplication) {
        app.navigationBars["New tab"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["My tabs"].waitForExistence(timeout: Self.uiTimeout))
        let written = app.cells.element(boundBy: 0)
        XCTAssertTrue(written.waitForExistence(timeout: Self.uiTimeout))
        written.swipeLeft()
        app.buttons["Delete Untitled tab"].firstMatch.tap()
        app.navigationBars["My tabs"].buttons.element(boundBy: 0).tap()
    }

    /// Drags in the left margin, clear of the neck's spots, where a drag would place a note instead
    /// of scrolling.
    @MainActor
    private func scrollDown(to element: XCUIElement, in app: XCUIApplication) -> Bool {
        let floor = app.windows.firstMatch.frame.maxY - 100
        func inReach() -> Bool { element.exists && element.isHittable && element.frame.maxY < floor }
        for _ in 0..<6 {
            if inReach() { return true }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.8))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5))
            from.press(forDuration: 0.05, thenDragTo: to)
        }
        return inReach()
    }
}
