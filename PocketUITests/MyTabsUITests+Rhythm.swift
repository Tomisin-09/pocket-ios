import XCTest

/// **Rhythm in a written tab**, driven (ADR 0341 D9). The rules are unit-tested (`TabRhythmTests`); what only
/// a driven run shows is the wiring: the Rhythm sheet setting the tab's time signature, *Length*, *Tie* and
/// *Rest* in the writer's controls in place of *Bar line*, the chips and the tally saying what was written,
/// and the tab read back in the list and the reading view, spaced by length.
extension MyTabsUITests {

    @MainActor
    func testATimeSignatureGivesATabLengthsAndTies() {
        let app = launchApp()
        openMyTabs(in: app)
        app.navigationBars["My tabs"].buttons["New tab"].tap()
        XCTAssertTrue(app.navigationBars["New tab"].waitForExistence(timeout: Self.uiTimeout), "the writer didn't open")

        let rhythm = app.buttons["tab.rhythm"]
        XCTAssertTrue(rhythm.waitForExistence(timeout: Self.uiTimeout), "no Rhythm row")
        XCTAssertEqual(rhythm.value as? String, "None")
        rhythm.tap()
        let fourFour = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "4/4")).firstMatch
        XCTAssertTrue(fourFour.waitForExistence(timeout: Self.uiTimeout), "no 4/4 in the Rhythm sheet")
        fourFour.tap()
        XCTAssertTrue(app.descendants(matching: .any)["tab.rhythm.start"].waitForExistence(timeout: Self.uiTimeout),
                      "no first-note stepper once a time signature was picked")
        attach(app, named: "tab-rhythm-sheet")
        app.buttons["tab.rhythm.done"].tap()
        let timed = expectation(for: NSPredicate(format: "value == %@", "4/4"), evaluatedWith: rhythm)
        XCTAssertEqual(XCTWaiter().wait(for: [timed], timeout: Self.uiTimeout), .completed, "Rhythm doesn't say 4/4")
        XCTAssertFalse(app.buttons["tab.barLine"].exists, "| Bar line stayed with a time signature")

        pickLength("Quarter", in: app)
        write("G string, fret 2,", as: "Note 1, G2, a quarter", at: 0, in: app)
        pickLength("Eighth", in: app)
        write("G string, fret 4,", as: "Note 2, G4, an eighth", at: 1, in: app)
        app.buttons["tab.tie"].tap()
        XCTAssertTrue(waitForLabel("Note 3, G4, an eighth, tied to note 2", on: chip(2, in: app)),
                      "Tie held nothing on")
        app.buttons["tab.rest"].tap()
        XCTAssertTrue(waitForLabel("Note 4, an eighth rest", on: chip(3, in: app)), "Rest wrote no rest")
        XCTAssertEqual(app.staticTexts["tab.tally"].label, "1 bar · 3 notes, 1 rest · 1½ beats short")
        attach(app, named: "tab-rhythm-writer")

        app.navigationBars["New tab"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["My tabs"].waitForExistence(timeout: Self.uiTimeout))
        let written = app.cells.element(boundBy: 0)
        XCTAssertTrue(written.waitForExistence(timeout: Self.uiTimeout))
        let words = written.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Untitled tab")).firstMatch
        XCTAssertTrue(words.label.contains("3 notes, 1 rest · 4/4"), words.label)
        written.tap()
        let staff = app.descendants(matching: .any)["piece.tab"]
        XCTAssertTrue(staff.waitForExistence(timeout: Self.uiTimeout), "the tab isn't drawn")
        XCTAssertEqual(staff.label, "Tab in 4/4, spaced by length, 1 row")
        attach(app, named: "tab-rhythm-reading")

        // Back out to the list and take it out again.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["My tabs"].waitForExistence(timeout: Self.uiTimeout))
        app.cells.element(boundBy: 0).swipeLeft()
        app.buttons["Delete Untitled tab"].firstMatch.tap()
        app.navigationBars["My tabs"].buttons.element(boundBy: 0).tap()
    }

    @MainActor
    private func pickLength(_ label: String, in app: XCUIApplication) {
        let segment = app.segmentedControls["Note length"].buttons
            .matching(NSPredicate(format: "label ENDSWITH %@", label)).firstMatch
        XCTAssertTrue(segment.waitForExistence(timeout: Self.uiTimeout), "Length has no \(label)")
        segment.tap()
    }
}
