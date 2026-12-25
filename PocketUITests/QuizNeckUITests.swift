import XCTest

/// **A neck that's answered on**, driven (ADR 0404 D2, D7): pressing, sliding, lifting, and the round on its side.
/// Find the note alone, in open position on one string, so every question names its string and shows frets 0 to 5.
final class QuizNeckUITests: UITestCase {

    /// The finger goes down on one fret, slides to another and lifts: the second is the answer.
    @MainActor
    func testTheFretTheFingerLiftsFromAnswers() throws {
        let app = launchApp()
        let string = try startFindTheNote(app)
        let frets = frets(ofThe: string, in: app)
        frets.element(boundBy: 1).press(forDuration: 0.2, thenDragTo: frets.element(boundBy: 4),
                                        withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertTrue(app.buttons[UITestHooks.quizNext].waitForExistence(timeout: Self.uiTimeout), "nothing answered")
        XCTAssertTrue(marked("\(string) string, fret 4:", in: app).exists, "fret 4 isn't what was answered")
        XCTAssertFalse(marked("\(string) string, fret 1: yours", in: app).exists, "the fret pressed first answered")
    }

    /// Slid off the neck and lifted, nothing is answered, and the page hasn't moved under the finger.
    @MainActor
    func testSlidingOffTheNeckAnswersNothing() throws {
        let app = launchApp()
        let string = try startFindTheNote(app)
        let fret = frets(ofThe: string, in: app).element(boundBy: 2)
        let was = fret.frame
        let hint = app.staticTexts[UITestHooks.quizHint]
        fret.press(forDuration: 0.2, thenDragTo: hint, withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertFalse(app.buttons[UITestHooks.quizNext].waitForExistence(timeout: 1), "lifting off the neck answered")
        XCTAssertTrue(hint.exists, "the question has gone")
        XCTAssertEqual(fret.frame, was, "the page scrolled from the neck")
        fret.tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizNext].waitForExistence(timeout: Self.uiTimeout),
                      "a tap after that didn't answer")
    }

    /// Where a string is named, the whole column is that string's fret: a finger a string away still answers on it.
    @MainActor
    func testAFingerOnTheNextStringAnswersOnTheStringAsked() throws {
        let app = launchApp()
        let string = try startFindTheNote(app)
        let fret = frets(ofThe: string, in: app).element(boundBy: 3)
        // One row down, or up from the lowest string.
        let row = fret.frame.height * (string == "low E" ? -1 : 1)
        fret.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(CGVector(dx: 0, dy: row)).tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizNext].waitForExistence(timeout: Self.uiTimeout), "nothing answered")
        XCTAssertTrue(marked("\(string) string, fret 3:", in: app).exists, "the answer isn't on the \(string) string")
    }

    /// *Full screen* turns the round on its side and back, with the phone upright all along. A neck is answered on
    /// its side with everything in reach, the next round opens turned too, and closing it leaves the list upright.
    @MainActor
    func testFullScreenTurnsTheRoundOnItsSideAndBack() throws {
        let app = launchApp()
        let string = try startFindTheNote(app)
        let upright = frets(ofThe: string, in: app).element(boundBy: 3).frame.width
        let fullScreen = app.buttons[UITestHooks.quizFullScreen]
        XCTAssertEqual(fullScreen.label, "Full screen")
        fullScreen.tap()
        XCTAssertTrue(waitForSideways(true, app), "the round didn't turn")
        keep(app, "1 · on its side, a question")

        let fret = frets(ofThe: string, in: app).element(boundBy: 3)
        XCTAssertGreaterThan(fret.frame.width, upright * 1.5, "the frets are no wider on its side")
        fret.tap()
        let next = app.buttons[UITestHooks.quizNext]
        XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "a tap didn't answer on its side")
        keep(app, "2 · on its side, the answer")
        XCTAssertTrue(scrollIntoView(next, in: app), "Next isn't in reach on its side")
        next.tap()
        XCTAssertTrue(waitForLabel("Question 2 of 10", on: app.staticTexts[UITestHooks.quizCounter]))

        XCTAssertEqual(fullScreen.label, "Leave full screen")
        fullScreen.tap()
        XCTAssertTrue(waitForSideways(false, app), "the round didn't turn back")
        fullScreen.tap()
        XCTAssertTrue(waitForSideways(true, app))
        app.buttons[UITestHooks.quizEndRound].tap()
        let start = app.buttons[UITestHooks.quizStart]
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "closing the round didn't leave the list")
        XCTAssertTrue(waitForSideways(false, app), "the list was left on its side")
        keep(app, "3 · the list, upright again")

        start.tap()
        XCTAssertTrue(waitForSideways(true, app), "the next round didn't open on its side")
        app.buttons[UITestHooks.quizFullScreen].tap()
        XCTAssertTrue(waitForSideways(false, app))
    }

    // MARK: - Helpers

    /// A round of ten of Find the note alone, returning the string its first question names.
    @MainActor
    private func startFindTheNote(_ app: XCUIApplication) throws -> String {
        openQuizzes(app)
        toggle("nameTheNote", in: app)
        toggle("findTheNote", in: app)
        XCTAssertTrue(waitForLabel("Start · 10 questions", on: lengthTen(app)), "Find the note isn't alone")
        startRound(app)
        let hint = app.staticTexts[UITestHooks.quizHint]
        XCTAssertTrue(hint.waitForExistence(timeout: Self.uiTimeout), "the question has no hint")
        return try XCTUnwrap(string(namedIn: hint.label), "no string in: \(hint.label)")
    }

    /// A fret with a note on it, whose label says what the note is after a colon.
    @MainActor
    private func marked(_ start: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }

    @MainActor
    private func waitForSideways(_ sideways: Bool, _ app: XCUIApplication) -> Bool {
        for _ in 0..<40 {
            let window = app.windows.firstMatch.frame
            if (window.width > window.height) == sideways { return true }
            usleep(250_000)
        }
        return false
    }

    /// A screenshot kept with the result, to look at what the test walked through.
    @MainActor
    private func keep(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
