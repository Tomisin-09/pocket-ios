import XCTest

/// What the tests that play a round of puzzles share: opening the list, ticking it, and answering.
extension UITestCase {
    @MainActor
    func openQuizzes(_ app: XCUIApplication) {
        let tile = app.buttons[UITestHooks.quizzesTile]
        XCTAssertTrue(tile.waitForExistence(timeout: Self.uiTimeout), "no Puzzles tile on Home")
        XCTAssertTrue(tap(tile, until: app.buttons[UITestHooks.quizStart], in: app), "the Quizzes didn't open")
    }

    @MainActor
    func startRound(_ app: XCUIApplication) {
        app.buttons[UITestHooks.quizStart].tap()
        XCTAssertTrue(app.staticTexts[UITestHooks.quizCounter].waitForExistence(timeout: Self.uiTimeout),
                      "Start didn't begin a round")
    }

    /// The bar's length set to ten, returning *Start* so its label can be waited on.
    @MainActor
    func lengthTen(_ app: XCUIApplication) -> XCUIElement {
        app.buttons[UITestHooks.quizLength(10)].tap()
        return app.buttons[UITestHooks.quizStart]
    }

    /// Tick or untick a puzzle, top to bottom. Its row is swiped clear of the bar at the foot first: a row
    /// behind the bar is on screen and in reach, but a tap there lands on the bar. The row's own tick has to
    /// change, so a lost tap fails here rather than as a round without the puzzle.
    @MainActor
    func toggle(_ quiz: String, in app: XCUIApplication) {
        let row = app.buttons[UITestHooks.quizRow(quiz)]
        XCTAssertTrue(findByScrolling(row, in: app), "no \(quiz) row")
        // At the standard size the bar is the Questions pills over Start, with 8 points above the pills.
        // Measured from Start alone, a row whose middle sat on the pills passed as clear, and its tap chose
        // 10 questions.
        let barTop = min(app.buttons[UITestHooks.quizLength(10)].frame.minY,
                         app.buttons[UITestHooks.quizStart].frame.minY) - 8
        for _ in 0..<4 where row.frame.maxY > barTop { app.swipeUp() }
        let wasTicked = row.isSelected
        row.tap()
        let changed = expectation(for: NSPredicate(format: "isSelected == %@", NSNumber(value: !wasTicked)),
                                  evaluatedWith: row)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: Self.uiTimeout), .completed,
                       "\(quiz) didn't \(wasTicked ? "untick" : "tick")")
    }

    /// *Next*, once the answer shows.
    @MainActor
    func next(_ app: XCUIApplication, after question: Int) {
        let next = app.buttons[UITestHooks.quizNext]
        XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "question \(question)'s answer didn't show")
        XCTAssertTrue(scrollIntoView(next, in: app), "question \(question)'s Next isn't reachable")
        next.tap()
    }

    /// The string a hint names, *Tap a fret on the A string*; `nil` where it names none.
    @MainActor
    func string(namedIn hint: String) -> String? {
        guard let named = hint.range(of: "on the "), let end = hint.range(of: " string", options: .backwards) else {
            return nil
        }
        return String(hint[named.upperBound..<end.lowerBound])
    }

    /// The frets of a string that a tap can answer on, from the nut.
    @MainActor
    func frets(ofThe string: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(string) string, "))
    }

    /// Tap the frets of the string the hint names until one answers. A *Move* question's own note doesn't
    /// answer, so the next fret along is tried.
    @MainActor
    func tapAFret(named hint: String, in app: XCUIApplication) -> Bool {
        guard let string = string(namedIn: hint) else { return false }
        let frets = frets(ofThe: string, in: app)
        for index in 0..<min(frets.count, 8) {
            frets.element(boundBy: index).tap()
            if app.buttons[UITestHooks.quizNext].waitForExistence(timeout: 2) { return true }
        }
        return false
    }
}
