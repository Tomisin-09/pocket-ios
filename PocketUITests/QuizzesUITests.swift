import XCTest

/// **The Quizzes**, driven (ADR 0378). A `-uiTesting` launch resets the list's ticks, settings and length
/// (`AppSettings.resetQuizChoices`), so every test starts with Name the note picked and 15 questions. The
/// rounds themselves are random, and missed questions from earlier runs come back in them, so a test answers
/// whatever is asked rather than expecting a question.
final class QuizzesUITests: UITestCase {

    // MARK: - A round

    /// Name the note, ten questions, answered C every time (a choice in every preset), to the end: the count
    /// shows once, with what Red Moon keeps. The ones missed can be tried again there, and nothing else is asked
    /// (ADR 0417 D5).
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
        XCTAssertTrue(app.buttons[UITestHooks.quizAnotherRound].exists, "the end has no Another round")
        // C is one of the seven it asks, so most of the ten are missed.
        let tryThem = app.buttons[UITestHooks.quizTryMissed]
        XCTAssertTrue(tryThem.exists, "the ones missed can't be tried again")
        let missed = tryThem.label.replacingOccurrences(of: "Try these ", with: "")
        XCTAssertNotNil(Int(missed), "it reads '\(tryThem.label)'")
        tryThem.tap()
        XCTAssertTrue(waitForLabel("Question 1 of \(missed)", on: app.staticTexts[UITestHooks.quizCounter]),
                      "the round after it isn't the \(missed) missed")
        app.buttons[UITestHooks.quizEndRound].tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizStart].waitForExistence(timeout: Self.uiTimeout),
                      "closing it didn't go back to the list")
    }

    /// Two notes: a *Put* or *Move* question is answered by tapping a fret on the string it names, and *Which
    /// interval?* from its four. A third of the questions are each, so ten hold a tap all but always. *Done* at the
    /// end goes back to the list.
    @MainActor
    func testTwoNotesIsAnsweredOnTheNeck() {
        let app = launchApp()
        openQuizzes(app)
        choose("twoNotes", in: app)
        XCTAssertTrue(waitForLabel("Start · 10 questions", on: lengthTen(app)), "Start didn't take the length")
        startRound(app)

        var tappedOnTheNeck = 0
        for question in 1...10 {
            let hint = app.staticTexts[UITestHooks.quizHint]
            if hint.waitForExistence(timeout: 2) {
                // The root is there to be heard, so VoiceOver has something to press on it too.
                XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", ": the root")).firstMatch
                    .exists, "the root isn't a button")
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
        let done = app.buttons[UITestHooks.quizDone]
        XCTAssertTrue(done.exists, "the end has no Done")
        done.tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizStart].waitForExistence(timeout: Self.uiTimeout),
                      "Done didn't go back to the list")
    }

    /// Three more puzzles mixed (ADR 0379 D4–D6): Find the note answered on the string its hint names,
    /// Which chord? and Numbers in a key from their chips, to the end. Ten mixed questions give each of the three
    /// a share.
    @MainActor
    func testFindWhichChordAndNumbersAreAnsweredToTheEnd() {
        let app = launchApp()
        openQuizzes(app)
        turnMix(true, in: app)
        for quiz in ["nameTheNote", "findTheNote", "whichChord", "numbersInAKey"] { choose(quiz, in: app) }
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

    /// The three about scales mixed (ADR 0404 D6): Which scale? from its chips, Make the mode by a note of the shape
    /// on the neck, and Finish the scale given up with *Show the rest*.
    @MainActor
    func testTheScalePuzzlesAreAnsweredToTheEnd() {
        let app = launchApp()
        openQuizzes(app)
        turnMix(true, in: app)
        for quiz in ["nameTheNote", "whichScale", "makeTheMode", "finishTheScale"] { choose(quiz, in: app) }
        XCTAssertTrue(waitForLabel("Start · 10 questions, mixed", on: lengthTen(app)), "the three didn't mix")
        startRound(app)

        let chip = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "quiz.scale.")).firstMatch
        let note = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", " string, ")).firstMatch
        let showTheRest = app.buttons[UITestHooks.quizShowTheRest]
        var asked = Set<String>()
        for question in 1...10 {
            let title = app.staticTexts[UITestHooks.quizTitle]
            XCTAssertTrue(title.waitForExistence(timeout: Self.uiTimeout), "question \(question) has no title")
            if title.label == "Which scale?" {
                chip.tap()
                asked.insert("which")
            } else if title.label == "Finish the scale" {
                showTheRest.tap()
                asked.insert("finish")
            } else {
                XCTAssertTrue(title.label.hasPrefix("Make it "), "question \(question) is \(title.label)")
                note.tap()
                asked.insert("make")
            }
            next(app, after: question)
        }
        XCTAssertTrue(app.descendants(matching: .any)[UITestHooks.quizScore].waitForExistence(timeout: Self.uiTimeout),
                      "the round never reached its end")
        XCTAssertEqual(asked, ["which", "make", "finish"], "ten mixed questions didn't ask all three")
    }

    // MARK: - The list

    /// A tap picks one puzzle in place of the last, and with *Mix* on, ticks another beside it (ADR 0417 D1). The bar
    /// says which it is. A mix isn't kept: the list opens on one puzzle again (D2).
    @MainActor
    func testATapPicksOnePuzzleAndMixTicksMore() {
        let app = launchApp()
        openQuizzes(app)
        let start = app.buttons[UITestHooks.quizStart]
        let note = app.buttons[UITestHooks.quizRow("nameTheNote")]
        let triads = app.buttons[UITestHooks.quizRow("triads")]
        XCTAssertTrue(waitForLabel("Start · 15 questions", on: start), "a launch didn't start with one puzzle")
        XCTAssertTrue(note.isSelected, "a launch didn't start from Name the note")
        choose("triads", in: app)
        XCTAssertFalse(note.isSelected, "the last one stayed picked")
        XCTAssertEqual(start.label, "Start · 15 questions")

        turnMix(true, in: app)
        XCTAssertTrue(triads.isSelected, "Mix didn't start from the puzzle picked")
        choose("nameTheNote", in: app)
        XCTAssertTrue(waitForLabel("Start · 15 questions, mixed", on: start), "two ticked didn't read as mixed")
        for quiz in ["nameTheNote", "triads"] { choose(quiz, in: app) }
        XCTAssertTrue(waitForLabel("Tick a puzzle to start", on: start), "none ticked can still start")
        XCTAssertFalse(start.isEnabled)
        choose("nameTheNote", in: app)
        turnMix(false, in: app)
        XCTAssertTrue(note.isSelected, "Mix off didn't leave the one still ticked")

        turnMix(true, in: app)
        choose("triads", in: app)
        app.navigationBars["Puzzles"].buttons.firstMatch.tap()
        XCTAssertTrue(waitForDisappearance(of: start), "the list didn't close")
        openQuizzes(app)
        XCTAssertTrue(waitForLabel("Start · 15 questions", on: start), "the mix was kept")
        XCTAssertTrue(note.isSelected, "it forgot the puzzle picked before the mix")
        XCTAssertFalse(triads.isSelected, "a puzzle ticked last time is in the round")
    }

    /// A puzzle's sheet sets what its row says (D3, 0258), and the list keeps it: Name the note's *Everything*
    /// preset (ADR 0379 D1). Set up, it's the one picked (ADR 0417 D3).
    @MainActor
    func testTheSheetSetsTheRowsValue() {
        let app = launchApp()
        openQuizzes(app)
        let row = app.buttons[UITestHooks.quizRow("nameTheNote")]
        XCTAssertEqual(row.value as? String, "Naturals, frets 0 to 5")
        choose("findTheNote", in: app)
        app.buttons[UITestHooks.quizOptions("nameTheNote")].tap()
        let everything = app.buttons[UITestHooks.quizPreset(3)]
        XCTAssertTrue(everything.waitForExistence(timeout: Self.uiTimeout), "the sheet didn't open")
        XCTAssertEqual(everything.label, "Everything: All twelve, whole neck")
        everything.tap()
        app.buttons[UITestHooks.quizSheetDone].tap()
        XCTAssertTrue(waitForValue("All twelve, whole neck", on: row), "the row didn't take the setting")
        XCTAssertTrue(row.isSelected, "setting it up didn't pick it")
        XCTAssertFalse(app.buttons[UITestHooks.quizRow("findTheNote")].isSelected, "the last one stayed picked")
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

    /// The rest draw the lock and read *Needs the plan*; a tap opens the wall titled with the quiz, and a
    /// tick there never reaches a round. Name the note stays free, and is picked where the one remembered needs the
    /// plan (ADR 0417 D2).
    @MainActor
    func testALockedQuizOpensItsWall() {
        let app = launchApp(extraArguments: [UITestHooks.planArgument, UITestHooks.planFree, "-quizTicks", "triads"])
        openQuizzes(app)
        XCTAssertTrue(app.buttons[UITestHooks.quizRow("nameTheNote")].isSelected,
                      "with a puzzle of the plan's remembered, none is picked")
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
    private func waitForValue(_ value: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }
}
