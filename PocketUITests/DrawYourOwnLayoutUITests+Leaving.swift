import XCTest

/// **Leaving a drawing** (ADR 0343): New exercise keeps a drill only on *Create*. With a note on the neck the
/// sheet won't swipe away, and Back to the template picker asks first; *Leave* goes without the drawing.
extension DrawYourOwnLayoutUITests {

    @MainActor
    func testBackAsksBeforeLosingADrawingAndTheSheetHolds() {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        openDrawYourOwn(in: app)
        let form = app.navigationBars["New scales"]
        XCTAssertTrue(form.waitForExistence(timeout: Self.uiTimeout), "the scales form didn't open")

        // Nothing drawn, the swipe closes the sheet: proof the swipe below is one that would.
        swipeSheetDown(in: app)
        XCTAssertTrue(waitForDisappearance(of: form), "the swipe didn't close the sheet with nothing drawn")
        let add = app.buttons["New exercise"]
        XCTAssertTrue(add.waitForExistence(timeout: Self.uiTimeout), "New exercise + missing after the swipe")
        add.tap()
        openDrawYourOwn(in: app)
        XCTAssertTrue(form.waitForExistence(timeout: Self.uiTimeout), "the scales form didn't open again")

        lowEString(in: app).tap()
        XCTAssertTrue(waitForLabel("Tap the neck for note 2.", on: app.staticTexts["drill.hint"]), "no note placed")
        // With a note drawn, the same swipe would close the sheet on it: it holds. Give the swipe time to play
        // out, then ask that the sheet is there: a wait for it to be gone counts a lookup that fails, as one can
        // on a loaded runner, as gone.
        swipeSheetDown(in: app)
        _ = XCTWaiter().wait(for: [XCTestExpectation(description: "the swipe plays out")], timeout: 3)
        XCTAssertTrue(form.waitForExistence(timeout: Self.uiTimeout), "the sheet swiped away with a note drawn")

        let back = form.buttons["Back"]
        XCTAssertTrue(back.waitForExistence(timeout: Self.uiTimeout), "no Back that asks, with a note drawn")
        back.tap()
        let leave = app.buttons["Leave"]
        XCTAssertTrue(leave.waitForExistence(timeout: Self.uiTimeout), "Back didn't ask before losing the drawing")
        XCTAssertTrue(app.staticTexts["This exercise won’t be kept."].exists, "the warning doesn't say what's lost")
        attach(app, named: "Draw your own, Back asks")
        leave.tap()
        XCTAssertTrue(app.navigationBars["New exercise"].waitForExistence(timeout: Self.uiTimeout),
                      "Leave didn't go back to the template picker")
        app.buttons["Cancel"].tap()
    }

    /// Drags the sheet down from its bar, the way a person closes it.
    @MainActor
    private func swipeSheetDown(in app: XCUIApplication) {
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.09))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)),
                  withVelocity: .fast, thenHoldForDuration: 0)
    }
}
