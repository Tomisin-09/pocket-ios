import XCTest

/// What the tests that play a round of puzzles share: opening the list, picking on it, and answering.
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

    /// The length set to ten, returning *Start* so its label can be waited on. The lengths are in the bar over Start,
    /// or with the largest text at the foot of the list, where they have to come clear of it.
    @MainActor
    func lengthTen(_ app: XCUIApplication) -> XCUIElement {
        let ten = app.buttons[UITestHooks.quizLength(10)], start = app.buttons[UITestHooks.quizStart]
        for _ in 0..<12 where ten.frame.maxY > start.frame.minY { app.swipeUp() }
        ten.tap()
        return start
    }

    /// Turn *Mix* on or off (ADR 0417 D1), and wait for it to say so.
    @MainActor
    func turnMix(_ isOn: Bool, in app: XCUIApplication) {
        let mix = app.descendants(matching: .any)[UITestHooks.quizMix].firstMatch, state = isOn ? "On" : "Off"
        XCTAssertTrue(mix.waitForExistence(timeout: Self.uiTimeout), "the list has no Mix")
        XCTAssertNotEqual(mix.value as? String, state, "Mix was \(state) already")
        mix.tap()
        let turned = expectation(for: NSPredicate(format: "value == %@", state), evaluatedWith: mix)
        XCTAssertEqual(XCTWaiter().wait(for: [turned], timeout: Self.uiTimeout), .completed, "Mix isn't \(state)")
    }

    /// Tap a puzzle that isn't picked to pick it, or with *Mix* on, any puzzle to tick or untick it, top to bottom.
    /// Its row is swiped clear of the bar at the foot first: a row behind the bar is on screen and in reach, but a
    /// tap there lands on the bar. The row has to change, so a puzzle that can't be picked fails here rather than as a
    /// round without it. The simulator now and then drops a tap, so a row that hasn't changed is tapped again, as a switch
    /// is (`turnOn`).
    @MainActor
    func choose(_ quiz: String, in app: XCUIApplication) {
        let row = app.buttons[UITestHooks.quizRow(quiz)]
        XCTAssertTrue(findByScrolling(row, in: app), "no \(quiz) row")
        swipeClearOfTheBar(row, in: app)
        let wasChosen = row.isSelected
        for _ in 0..<3 where row.isSelected == wasChosen {
            row.tap()
            let changed = expectation(for: NSPredicate(format: "isSelected == %@", NSNumber(value: !wasChosen)),
                                      evaluatedWith: row)
            _ = XCTWaiter().wait(for: [changed], timeout: 3)
        }
        XCTAssertNotEqual(row.isSelected, wasChosen,
                          "a tap on \(quiz) left it \(wasChosen ? "chosen" : "as it was")")
    }

    /// A puzzle's settings, from the arrow on its row, which is swiped clear of the bar as the row is.
    @MainActor
    func openSettings(of quiz: String, in app: XCUIApplication) {
        let arrow = app.buttons[UITestHooks.quizOptions(quiz)]
        XCTAssertTrue(findByScrolling(arrow, in: app), "no \(quiz) row")
        swipeClearOfTheBar(arrow, in: app)
        arrow.tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizSheetDone].waitForExistence(timeout: Self.uiTimeout),
                      "\(quiz)'s settings didn't open")
    }

    /// At the standard size the bar is the Questions pills over Start, with 8 points above the pills. Measured from
    /// Start alone, a row whose middle sat on the pills passed as clear, and its tap chose 10 questions.
    @MainActor
    private func swipeClearOfTheBar(_ element: XCUIElement, in app: XCUIApplication) {
        let barTop = min(app.buttons[UITestHooks.quizLength(10)].frame.minY,
                         app.buttons[UITestHooks.quizStart].frame.minY) - 8
        for _ in 0..<4 where element.frame.maxY > barTop { app.swipeUp() }
    }

    /// A note on a puzzle's neck, or its guide's, that reads exactly this after its string and fret: "A string, fret 4:
    /// 3rd".
    @MainActor
    func noteOnTheNeck(_ reads: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS ' string, ' AND label ENDSWITH %@", ": \(reads)")).firstMatch
    }

    /// One by how its label ends, whatever is said of it before that.
    @MainActor
    func noteOnTheNeck(ending reads: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS ' string, ' AND label ENDSWITH %@", reads)).firstMatch
    }

    /// A fret of a string, whatever the neck says is on it.
    @MainActor
    func fret(_ fret: Int, on string: String, in app: XCUIApplication) -> XCUIElement {
        let place = "\(string) string, \(fret == 0 ? "open" : "fret \(fret)")"
        return app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", place, "\(place):"))
            .firstMatch
    }

    /// An answer's headline, with the word before it: "Right, Am in root position".
    @MainActor
    func headline(_ app: XCUIApplication) -> String {
        app.staticTexts.matching(identifier: UITestHooks.quizHeadline).firstMatch.label
    }

    /// *Done*, and the row saying what was set. Set up, it's the puzzle picked.
    @MainActor
    func closeSettings(_ app: XCUIApplication, sayingOf quiz: String, _ value: String) {
        app.buttons[UITestHooks.quizSheetDone].tap()
        let row = app.buttons[UITestHooks.quizRow(quiz)]
        let says = expectation(for: NSPredicate(format: "value == %@", tied(value)), evaluatedWith: row)
        XCTAssertEqual(XCTWaiter().wait(for: [says], timeout: Self.uiTimeout), .completed,
                       "its row says \(row.value ?? "nothing")")
        XCTAssertTrue(row.isSelected, "setting it up didn't pick it")
    }

    /// Words as the app writes them: frets with spaces that don't break, and a set of strings with a joiner after each
    /// hyphen.
    func tied(_ words: String) -> String {
        words.replacingOccurrences(of: #"(?<=[Ff]rets) (\d+) to (\d+)"#, with: "\u{a0}$1\u{a0}to\u{a0}$2",
                                   options: .regularExpression)
            .replacingOccurrences(of: "(?<=[A-G])-", with: "-\u{2060}", options: .regularExpression)
    }

    @MainActor
    func startTen(_ app: XCUIApplication) {
        XCTAssertTrue(waitForLabel("Start · 10 questions", on: lengthTen(app)), "Start didn't take the length")
        startRound(app)
    }

    /// Wait for *Full screen* to have turned the round on its side, or back.
    @MainActor
    func waitForSideways(_ sideways: Bool, _ app: XCUIApplication) -> Bool {
        for _ in 0..<40 {
            let window = app.windows.firstMatch.frame
            if (window.width > window.height) == sideways { return true }
            usleep(250_000)
        }
        return false
    }

    /// Past the moment a round lets go of taps in, a turn's being the longest (`QuizTapPause`).
    func letThePausePass() { usleep(900_000) }

    /// *Next*, once the answer shows.
    @MainActor
    func next(_ app: XCUIApplication, after question: Int) {
        let next = app.buttons[UITestHooks.quizNext]
        XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "question \(question)'s answer didn't show")
        XCTAssertTrue(scrollIntoView(next, in: app), "question \(question)'s Next isn't reachable")
        next.tap()
    }

    /// The string a hint names, *Tap a fret on the A string*, or a question's line, *On the A string*; `nil` where it
    /// names none.
    @MainActor
    func string(namedIn hint: String) -> String? {
        guard let named = hint.range(of: "on the ", options: .caseInsensitive),
              let end = hint.range(of: " string", options: .backwards) else { return nil }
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
