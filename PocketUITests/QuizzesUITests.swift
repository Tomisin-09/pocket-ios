import XCTest

/// **The Quizzes**, driven (ADR 0378). A `-uiTesting` launch resets the list's ticks, settings and length
/// (`AppSettings.resetQuizChoices`), so every test starts with Name the note ticked and 15 questions. The
/// rounds themselves are random, and missed questions from earlier runs come back in them, so a test answers
/// whatever is asked rather than expecting a question.
final class QuizzesUITests: UITestCase {

    // MARK: - A round

    /// Name the note, ten questions, answered C every time (a choice in every preset), to the end: the count
    /// shows once, with what Red Moon keeps, and *Done* goes back to the list.
    @MainActor
    func testANameTheNoteRoundReachesItsEnd() {
        let app = launchApp()
        openQuizzes(app)
        app.buttons[UITestHooks.quizLength(10)].tap()
        startRound(app)

        for question in 1...10 {
            let chip = app.buttons[UITestHooks.quizChip(0)]
            XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout), "question \(question) has no C")
            chip.tap()
            next(app, after: question)
        }

        XCTAssertTrue(app.descendants(matching: .any)[UITestHooks.quizScore].waitForExistence(timeout: Self.uiTimeout),
                      "the round never reached its end")
        XCTAssertTrue(app.staticTexts["Red Moon keeps which questions you missed, not your score."].exists)
        let done = app.buttons[UITestHooks.quizDone]
        XCTAssertTrue(done.exists, "the end has no Done")
        done.tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizStart].waitForExistence(timeout: Self.uiTimeout),
                      "Done didn't go back to the list")
    }

    /// Two notes alone: a *Put* or *Move* question is answered by tapping a fret on the string it names, and
    /// *Which interval?* from its four. A third of the questions are each, so ten hold a tap all but always.
    @MainActor
    func testTwoNotesIsAnsweredOnTheNeck() {
        let app = launchApp()
        openQuizzes(app)
        app.buttons[UITestHooks.quizRow("twoNotes")].tap()
        app.buttons[UITestHooks.quizRow("nameTheNote")].tap()
        XCTAssertTrue(waitForLabel("Start · 10 questions", on: lengthTen(app)), "Start didn't take the length")
        startRound(app)

        var tappedOnTheNeck = 0
        for question in 1...10 {
            let hint = app.staticTexts[UITestHooks.quizHint]
            if hint.waitForExistence(timeout: 2) {
                XCTAssertTrue(tapAFret(named: hint.label, in: app), "no fret answered: \(hint.label)")
                tappedOnTheNeck += 1
            } else {
                let chip = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "quiz.chip."))
                    .firstMatch
                XCTAssertTrue(chip.exists, "question \(question) has neither a hint nor an answer to tap")
                chip.tap()
            }
            next(app, after: question)
        }
        XCTAssertGreaterThan(tappedOnTheNeck, 0, "ten questions and none asked for a tap")
        XCTAssertTrue(app.descendants(matching: .any)[UITestHooks.quizScore].waitForExistence(timeout: Self.uiTimeout))
    }

    /// The three new puzzles mixed (ADR 0379 D4–D6): Find the note answered on the string its hint names,
    /// Which chord? and Numbers in a key from their chips, to the end. Ten mixed questions give each of the three
    /// a share.
    @MainActor
    func testTheNewPuzzlesAreAnsweredToTheEnd() {
        let app = launchApp()
        openQuizzes(app)
        for quiz in ["nameTheNote", "findTheNote", "whichChord", "numbersInAKey"] { toggle(quiz, in: app) }
        XCTAssertTrue(waitForLabel("Start · 10 questions, mixed", on: lengthTen(app)), "the three didn't mix")
        startRound(app)

        let chips = NSPredicate(format: "identifier BEGINSWITH %@ OR identifier BEGINSWITH %@", "quiz.kind.",
                                "quiz.number.")
        var asked = Set<String>()
        for question in 1...10 {
            let hint = app.staticTexts[UITestHooks.quizHint]
            if hint.waitForExistence(timeout: 2) {
                XCTAssertTrue(tapAFret(named: hint.label, in: app), "no fret answered: \(hint.label)")
                asked.insert("find")
            } else {
                let chip = app.buttons.matching(chips).firstMatch
                XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout), "question \(question) has nothing to tap")
                asked.insert(chip.identifier.hasPrefix("quiz.kind.") ? "which chord" : "numbers")
                chip.tap()
            }
            next(app, after: question)
        }
        XCTAssertTrue(app.descendants(matching: .any)[UITestHooks.quizScore].waitForExistence(timeout: Self.uiTimeout),
                      "the round never reached its end")
        XCTAssertEqual(asked, ["find", "which chord", "numbers"], "ten mixed questions didn't ask all three")
    }

    // MARK: - The list

    /// Ticking a second quiz mixes the round, and the bar says so; unticking it doesn't.
    @MainActor
    func testTickingASecondQuizMixesTheRound() {
        let app = launchApp()
        openQuizzes(app)
        let start = app.buttons[UITestHooks.quizStart]
        XCTAssertTrue(waitForLabel("Start · 15 questions", on: start), "a launch didn't start from Name the note")
        app.buttons[UITestHooks.quizRow("triads")].tap()
        XCTAssertTrue(waitForLabel("Start · 15 questions, mixed", on: start), "two ticked didn't read as mixed")
        app.buttons[UITestHooks.quizRow("triads")].tap()
        XCTAssertTrue(waitForLabel("Start · 15 questions", on: start), "unticking left it mixed")
    }

    /// A puzzle's sheet sets what its row says (D3, 0258), and the list keeps it: Name the note's *Everything*
    /// preset (ADR 0379 D1).
    @MainActor
    func testTheSheetSetsTheRowsValue() {
        let app = launchApp()
        openQuizzes(app)
        let row = app.buttons[UITestHooks.quizRow("nameTheNote")]
        XCTAssertEqual(row.value as? String, "Naturals, frets 0 to 5")
        app.buttons[UITestHooks.quizOptions("nameTheNote")].tap()
        let everything = app.buttons[UITestHooks.quizPreset(3)]
        XCTAssertTrue(everything.waitForExistence(timeout: Self.uiTimeout), "the sheet didn't open")
        XCTAssertEqual(everything.label, "Everything: All twelve, whole neck")
        everything.tap()
        app.buttons[UITestHooks.quizSheetDone].tap()
        XCTAssertTrue(waitForValue("All twelve, whole neck", on: row), "the row didn't take the setting")
    }

    /// The length is remembered between visits.
    @MainActor
    func testTheLengthIsRemembered() {
        let app = launchApp()
        openQuizzes(app)
        app.buttons[UITestHooks.quizLength(20)].tap()
        let start = app.buttons[UITestHooks.quizStart]
        XCTAssertTrue(waitForLabel("Start · 20 questions", on: start))
        app.navigationBars["Puzzles"].buttons.firstMatch.tap()
        XCTAssertTrue(waitForDisappearance(of: start), "the list didn't close")
        openQuizzes(app)
        XCTAssertTrue(waitForLabel("Start · 20 questions", on: app.buttons[UITestHooks.quizStart]),
                      "the list forgot its length")
    }

    // MARK: - Without the plan (D9)

    /// The ten draw the lock and read *Needs the plan*; a tap opens the wall titled with the quiz, and a
    /// tick there never reaches a round. Name the note stays free.
    @MainActor
    func testALockedQuizOpensItsWall() {
        let app = launchApp(extraArguments: [UITestHooks.planArgument, UITestHooks.planFree])
        openQuizzes(app)
        let row = app.buttons[UITestHooks.quizRow("twoNotes")]
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertEqual(row.value as? String, "Needs the plan")
        XCTAssertEqual(app.buttons[UITestHooks.quizRow("nameTheNote")].value as? String, "Naturals, frets 0 to 5",
                       "Name the note reads as locked")
        row.tap()
        XCTAssertTrue(app.descendants(matching: .any)[UITestHooks.planWallHeadline]
            .waitForExistence(timeout: Self.uiTimeout), "a locked quiz didn't open the wall")
        XCTAssertTrue(app.navigationBars["Two notes"].exists, "the wall isn't titled with the quiz")
        app.buttons["Not now"].tap()
        XCTAssertTrue(waitForLabel("Start · 15 questions", on: app.buttons[UITestHooks.quizStart]),
                      "a locked quiz reached the round")
        startRound(app)
    }

    /// The list is open to everyone, so Home's tile has no lock to draw (D9).
    @MainActor
    func testTheTileDrawsNoLockWithoutThePlan() {
        let app = launchApp(extraArguments: [UITestHooks.planArgument, UITestHooks.planFree])
        let tile = app.buttons[UITestHooks.quizzesTile]
        XCTAssertTrue(tile.waitForExistence(timeout: Self.uiTimeout), "no tile beside Toolkit")
        XCTAssertNotEqual(tile.value as? String, "Needs the plan", "Home's Puzzles tile reads as locked")
        openQuizzes(app)
    }

    // MARK: - Helpers

    @MainActor
    private func openQuizzes(_ app: XCUIApplication) {
        let tile = app.buttons[UITestHooks.quizzesTile]
        XCTAssertTrue(tile.waitForExistence(timeout: Self.uiTimeout), "no Puzzles tile on Home")
        XCTAssertTrue(tap(tile, until: app.buttons[UITestHooks.quizStart], in: app), "the Quizzes didn't open")
    }

    @MainActor
    private func startRound(_ app: XCUIApplication) {
        app.buttons[UITestHooks.quizStart].tap()
        XCTAssertTrue(app.staticTexts[UITestHooks.quizCounter].waitForExistence(timeout: Self.uiTimeout),
                      "Start didn't begin a round")
    }

    /// The bar's length set to ten, returning *Start* so its label can be waited on.
    @MainActor
    private func lengthTen(_ app: XCUIApplication) -> XCUIElement {
        app.buttons[UITestHooks.quizLength(10)].tap()
        return app.buttons[UITestHooks.quizStart]
    }

    /// Tick or untick a puzzle, top to bottom. Its row is swiped clear of the bar at the foot first: a row
    /// behind the bar is on screen and in reach, but a tap there lands on the bar. The row's own tick has to
    /// change, so a lost tap fails here rather than as a round without the puzzle.
    @MainActor
    private func toggle(_ quiz: String, in app: XCUIApplication) {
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
    private func next(_ app: XCUIApplication, after question: Int) {
        let next = app.buttons[UITestHooks.quizNext]
        XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "question \(question)'s answer didn't show")
        XCTAssertTrue(scrollIntoView(next, in: app), "question \(question)'s Next isn't reachable")
        next.tap()
    }

    /// Tap the frets of the string the hint names, *Tap a fret on the A string*, until one answers. A *Move*
    /// question's own note doesn't answer, so the next fret along is tried.
    @MainActor
    private func tapAFret(named hint: String, in app: XCUIApplication) -> Bool {
        guard let named = hint.range(of: "on the "), let end = hint.range(of: " string", options: .backwards) else {
            return false
        }
        let string = String(hint[named.upperBound..<end.lowerBound])
        let frets = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(string) string, "))
        for index in 0..<min(frets.count, 8) {
            frets.element(boundBy: index).tap()
            if app.buttons[UITestHooks.quizNext].waitForExistence(timeout: 2) { return true }
        }
        return false
    }

    @MainActor
    private func waitForValue(_ value: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }
}
