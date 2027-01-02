import XCTest

/// **Save as exercise**, driven (ADR 0380 D2), and the saved exercise run, on its own and in a routine (D5). A
/// `-uiTesting` launch resets the Puzzles list to Name the note and 15 questions, but the simulator keeps its
/// library, so a name an earlier run saved may already be taken: the tests read the name the form suggests
/// rather than expect one.
final class SavePuzzlesUITests: UITestCase {

    /// Saved from the list, two mixed: New puzzles opens named from them, *Change puzzles* ticks another and the name
    /// follows, and Create opens the new exercise.
    @MainActor
    func testSavingFromTheListNamesItFromItsPuzzles() {
        let app = launchApp()
        openQuizzes(app)
        turnMix(true, in: app)
        choose("findTheNote", in: app)
        keep(app, "1 · the list, two fretboard puzzles ticked")
        app.buttons[UITestHooks.quizSaveAsExercise].tap()

        let name = app.textFields[UITestHooks.exerciseNameField]
        XCTAssertTrue(name.waitForExistence(timeout: Self.uiTimeout), "Save didn't open New puzzles")
        XCTAssertTrue(app.navigationBars["New puzzles"].exists, "the form isn't New puzzles")
        XCTAssertTrue(reads(name, startingWith: "Fretboard puzzles"), "named \(String(describing: name.value))")
        XCTAssertTrue(app.buttons[UITestHooks.newPuzzlesRow("nameTheNote")].exists)
        XCTAssertTrue(app.buttons[UITestHooks.newPuzzlesRow("findTheNote")].exists)
        keep(app, "2 · New puzzles")

        app.buttons[UITestHooks.newPuzzlesChange].tap()
        // Not Two notes or Hear the gap: the simulator keeps what's saved, and `GoalSkillReachUITests` needs a library
        // with nothing in it for intervals.
        let third = app.buttons[UITestHooks.puzzleChoiceRow("chordTones")]
        XCTAssertTrue(third.waitForExistence(timeout: Self.uiTimeout), "Change puzzles didn't open the ticks")
        XCTAssertTrue(app.buttons[UITestHooks.puzzleChoiceRow("findTheNote")].isSelected, "its ticks aren't shown")
        keep(app, "3 · Change puzzles")
        third.tap()
        app.navigationBars["Change puzzles"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["New puzzles"].waitForExistence(timeout: Self.uiTimeout),
                      "Back didn't return to New puzzles")
        XCTAssertTrue(reads(name, startingWith: "Mixed puzzles"), "the name didn't follow the ticks")
        keep(app, "4 · New puzzles, mixed")

        let saved = name.value as? String ?? ""
        app.buttons[UITestHooks.newPuzzlesCreate].tap()
        XCTAssertTrue(app.navigationBars[saved].waitForExistence(timeout: Self.uiTimeout),
                      "Create didn't open \(saved)")
        XCTAssertEqual(app.staticTexts[UITestHooks.savedPuzzlesRound].label, "Each round · 15 questions, mixed")
        for quiz in ["nameTheNote", "findTheNote", "chordTones"] {
            XCTAssertTrue(element(UITestHooks.savedPuzzlesRow(quiz), in: app).exists, "\(quiz) isn't on it")
        }
        keep(app, "5 · the saved exercise")
    }

    /// A saved exercise runs as rounds (ADR 0380 D5): its screen says what a round asks, Start opens one, and its
    /// end's Done goes on to the exercise's own Done screen, the rating the player's, then back to it.
    @MainActor
    func testASavedExerciseRunsARoundThenItsOwnDoneScreen() {
        let app = launchApp()
        openQuizzes(app)
        app.buttons[UITestHooks.quizLength(10)].tap()
        app.buttons[UITestHooks.quizSaveAsExercise].tap()
        let create = app.buttons[UITestHooks.newPuzzlesCreate]
        XCTAssertTrue(create.waitForExistence(timeout: Self.uiTimeout), "Save didn't open New puzzles")
        create.tap()

        let start = app.buttons[UITestHooks.savedPuzzlesStart]
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "Create didn't open the saved exercise")
        XCTAssertEqual(app.staticTexts[UITestHooks.savedPuzzlesRound].label, "Each round · 10 questions")
        XCTAssertTrue(element(UITestHooks.savedPuzzlesRow("nameTheNote"), in: app).exists)
        XCTAssertEqual(start.label, "Start · 10 questions")
        keep(app, "7 · a saved exercise")
        start.tap()

        answerEvery(10, in: app)
        let done = app.buttons[UITestHooks.quizDone]
        XCTAssertTrue(done.waitForExistence(timeout: Self.uiTimeout), "the round didn't end")
        XCTAssertTrue(app.buttons[UITestHooks.quizAnotherRound].exists, "no Another round on its own")
        XCTAssertFalse(app.buttons[UITestHooks.quizEndSave].exists, "a saved exercise's round offered to save it")
        keep(app, "8 · a saved round's end")
        done.tap()

        // The rating's five dots are one control: a tap on its middle is the third.
        let rate = app.descendants(matching: .any)[UITestHooks.masteryRating].firstMatch
        XCTAssertTrue(rate.waitForExistence(timeout: Self.uiTimeout), "Done didn't go on to its Done screen")
        keep(app, "9 · its Done screen")
        XCTAssertEqual(rate.value as? String, "Unrated")
        rate.tap()
        XCTAssertEqual(rate.value as? String, "3 of 5", "a tap on the third dot didn't set it")
        app.buttons["Finish"].tap()
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "Finish didn't go back to the exercise")
        XCTAssertFalse(app.staticTexts[UITestHooks.quizCounter].waitForExistence(timeout: 1), "the round came back")
        keep(app, "10 · back on it")

        // Its details (D3): no Feel & skills, and Progress counts the round without promising a tempo line.
        app.buttons["Exercise details"].tap()
        let progress = row(startingWith: "Progress", in: app)
        XCTAssertTrue(progress.waitForExistence(timeout: Self.uiTimeout), "Exercise details didn't open")
        XCTAssertTrue(row(startingWith: "Folders", in: app).exists, "the details' rows aren't all there")
        XCTAssertFalse(row(startingWith: "Feel & skills", in: app).exists, "a Puzzles exercise has Feel & skills")
        keep(app, "10a · its details")
        XCTAssertTrue(tap(progress, until: app.navigationBars["Progress"], in: app), "Progress didn't open")
        XCTAssertTrue(app.staticTexts["Practised once."].waitForExistence(timeout: Self.uiTimeout),
                      "Progress didn't count the round as it is")
        keep(app, "10b · its progress")
    }

    /// A double tap at the end of a saved round, with the moment a player has: on the last *See the round* it doesn't
    /// close the end it brings, and on *Done* it doesn't press the *Finish* that comes up there, which would leave the
    /// exercise unrated.
    @MainActor
    func testADoubleTapAtTheEndStillAsksHowItWent() {
        let app = launchApp(extraArguments: [UITestHooks.quizTapPauseArgument])
        openQuizzes(app)
        app.buttons[UITestHooks.quizLength(10)].tap()
        app.buttons[UITestHooks.quizSaveAsExercise].tap()
        let create = app.buttons[UITestHooks.newPuzzlesCreate]
        XCTAssertTrue(create.waitForExistence(timeout: Self.uiTimeout), "Save didn't open New puzzles")
        create.tap()
        let start = app.buttons[UITestHooks.savedPuzzlesStart]
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "Create didn't open the saved exercise")
        start.tap()

        answerEvery(9, in: app, pausing: true)
        letThePausePass()
        app.buttons[UITestHooks.quizChip(0)].tap()
        let next = app.buttons[UITestHooks.quizNext]
        XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "the last question wasn't answered")
        // Near its foot, where *Another round* comes up.
        next.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).doubleTap()
        let done = app.buttons[UITestHooks.quizDone]
        XCTAssertTrue(done.waitForExistence(timeout: Self.uiTimeout), "the round's end isn't there to read")
        letThePausePass()
        done.doubleTap()
        let rate = app.descendants(matching: .any)[UITestHooks.masteryRating].firstMatch
        XCTAssertTrue(rate.waitForExistence(timeout: Self.uiTimeout), "the second tap finished it, unrated")
        letThePausePass()
        app.buttons["Finish"].tap()
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "Finish didn't go back to the exercise")
    }

    /// *Edit puzzles* (ADR 0380 D3), from the saved exercise: the list's rows, ticking its puzzle. Tick another
    /// and pick 20, and Done changes its round and what it works on, and never its name.
    @MainActor
    func testEditPuzzlesChangesItsRoundAndKeepsItsName() {
        let app = launchApp()
        openQuizzes(app)
        app.buttons[UITestHooks.quizSaveAsExercise].tap()
        let field = app.textFields[UITestHooks.exerciseNameField]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "Save didn't open New puzzles")
        XCTAssertTrue(reads(field, startingWith: "Name the note"), "named \(String(describing: field.value))")
        let name = field.value as? String ?? ""
        app.buttons[UITestHooks.newPuzzlesCreate].tap()

        let edit = app.buttons[UITestHooks.editPuzzles]
        XCTAssertTrue(edit.waitForExistence(timeout: Self.uiTimeout), "the saved exercise has no Edit puzzles")
        edit.tap()
        let find = app.buttons[UITestHooks.puzzleChoiceRow("findTheNote")]
        XCTAssertTrue(find.waitForExistence(timeout: Self.uiTimeout), "Edit puzzles didn't open on the puzzles")
        XCTAssertTrue(app.buttons[UITestHooks.puzzleChoiceRow("nameTheNote")].isSelected, "its puzzle isn't ticked")
        XCTAssertFalse(find.isSelected, "a puzzle it doesn't ask is ticked")
        find.tap()
        app.buttons[UITestHooks.editPuzzlesLength(20)].tap()
        let worksOn = app.staticTexts[UITestHooks.editPuzzlesWorksOn]
        XCTAssertEqual(worksOn.label, "Works on Note names across the fretboard")
        XCTAssertTrue(app.staticTexts["Its name stays \(name). Rename it in Exercise details."].exists,
                      "the sheet doesn't say the name stays")
        keep(app, "13 · Edit puzzles")
        app.buttons[UITestHooks.editPuzzlesDone].tap()

        let round = app.staticTexts[UITestHooks.savedPuzzlesRound]
        let edited = expectation(for: NSPredicate(format: "label == %@", "Each round · 20 questions, mixed"),
                                 evaluatedWith: round)
        XCTAssertEqual(XCTWaiter().wait(for: [edited], timeout: Self.uiTimeout), .completed,
                       "the round reads '\(round.label)'")
        XCTAssertTrue(element(UITestHooks.savedPuzzlesRow("findTheNote"), in: app).exists, "the new puzzle isn't on it")
        XCTAssertEqual(app.buttons[UITestHooks.savedPuzzlesStart].label, "Start · 20 questions, mixed")
        XCTAssertTrue(app.navigationBars[name].exists, "its name changed with its puzzles")
        keep(app, "14 · edited")
    }

    /// Saved from a round's end: the round closes, and New puzzles opens on that round, named from its puzzle.
    /// Cancel with nothing changed leaves at once, back on the list.
    @MainActor
    func testSavingFromARoundsEndOpensNewPuzzlesOnThatRound() {
        let app = launchApp()
        openQuizzes(app)
        app.buttons[UITestHooks.quizLength(10)].tap()
        app.buttons[UITestHooks.quizStart].tap()
        answerEvery(10, in: app)
        let save = app.buttons[UITestHooks.quizEndSave]
        XCTAssertTrue(save.waitForExistence(timeout: Self.uiTimeout), "the end has no Save as exercise")
        keep(app, "6 · a round's end")
        save.tap()

        let name = app.textFields[UITestHooks.exerciseNameField]
        XCTAssertTrue(name.waitForExistence(timeout: Self.uiTimeout), "Save didn't open New puzzles")
        XCTAssertTrue(reads(name, startingWith: "Name the note"), "named \(String(describing: name.value))")
        XCTAssertTrue(app.buttons[UITestHooks.newPuzzlesRow("nameTheNote")].exists)
        XCTAssertFalse(app.buttons[UITestHooks.newPuzzlesRow("findTheNote")].exists, "a puzzle the round didn't ask")
        XCTAssertTrue(app.buttons["10"].isSelected, "the round's length didn't come with it")
        app.navigationBars["New puzzles"].buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizStart].waitForExistence(timeout: Self.uiTimeout),
                      "Cancel didn't go back to the list")
        XCTAssertFalse(app.staticTexts[UITestHooks.quizCounter].waitForExistence(timeout: 1), "the round came back")
    }

    /// In a routine a Puzzles block is a round a rep (ADR 0380 D5): the end has one button, the block's, and no
    /// Another round. The seeded block has two reps, so two rounds, then the routine's own Done screen, which
    /// has no tempo to offer, then the routine's finish.
    @MainActor
    func testInARoutineABlockIsARoundARepThenTheRoutinesDoneScreen() {
        let app = launchApp(extraArguments: [UITestHooks.puzzlesRoutineArgument])
        openRoutine("Puzzles routine", in: app)
        let startRoutine = app.buttons["Start routine"]
        XCTAssertTrue(startRoutine.waitForExistence(timeout: Self.uiTimeout), "the routine has no Start")
        startRoutine.tap()
        // ADR 0195 asks first, by default.
        let notNow = app.buttons["Not now"]
        if notNow.waitForExistence(timeout: Self.uiTimeout) { notNow.tap() }

        for rep in 1...2 {
            openTheRound(in: app, rep: rep)
            answerEvery(10, in: app)
            let finish = app.buttons[UITestHooks.quizDone]
            XCTAssertTrue(finish.waitForExistence(timeout: Self.uiTimeout), "rep \(rep)'s round didn't end")
            XCTAssertEqual(finish.label, "Finish", "the end's button isn't the block's")
            XCTAssertFalse(app.buttons[UITestHooks.quizAnotherRound].exists, "a routine's round offered another")
            keep(app, "11 · rep \(rep)'s end, in a routine")
            finish.tap()
        }

        let rate = app.descendants(matching: .any)[UITestHooks.masteryRating].firstMatch
        XCTAssertTrue(rate.waitForExistence(timeout: Self.uiTimeout), "no Done screen after the last rep")
        XCTAssertTrue(app.staticTexts["Optional — an honest low rating brings it back sooner."].exists,
                      "the Done screen offers a tempo a round hasn't got")
        keep(app, "12 · the routine's Done screen")
        rate.tap()
        app.buttons["Finish"].tap()
        XCTAssertTrue(app.staticTexts["Session complete"].waitForExistence(timeout: Self.uiTimeout),
                      "the routine never reached its finish")
    }

    // MARK: - Helpers

    /// Home → Practice → Routines → the routine.
    @MainActor
    private func openRoutine(_ name: String, in app: XCUIApplication) {
        let practice = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Practice,")).firstMatch
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout), "no Practice card on Home")
        XCTAssertTrue(scrollIntoView(practice, in: app), "the Practice card isn't reachable")
        XCTAssertTrue(tap(practice, until: app.navigationBars["Practice"], in: app), "Practice never opened")
        openPracticeLibrary("Routines", in: app)
        let row = app.cells.containing(.staticText, identifier: name).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "\(name) isn't in the library")
        XCTAssertTrue(scrollIntoView(row, in: app), "\(name) isn't reachable")
        XCTAssertTrue(tap(row, until: app.navigationBars[name], in: app), "\(name) didn't open")
    }

    /// A block's round, opened by its Start. It never opens on its own, though blocks start themselves by default
    /// (Settings): until Start, the routine's controls are in reach, and skip is what a planner session's test taps.
    @MainActor
    private func openTheRound(in app: XCUIApplication, rep: Int) {
        let start = app.buttons[UITestHooks.savedPuzzlesStart]
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "rep \(rep) has no Start")
        let counter = app.staticTexts[UITestHooks.quizCounter]
        XCTAssertFalse(counter.waitForExistence(timeout: 2), "rep \(rep)'s round opened on its own")
        XCTAssertTrue(app.buttons["Skip to next block"].isHittable, "the routine's skip is out of reach on rep \(rep)")
        XCTAssertFalse(app.buttons[UITestHooks.editPuzzles].exists, "a routine's block offered Edit puzzles")
        start.tap()
        XCTAssertTrue(counter.waitForExistence(timeout: Self.uiTimeout), "rep \(rep)'s round didn't open")
    }

    /// A Name the note round, every question answered C, right or not, and moved on from. `pausing` lets the moment
    /// after each question shows go by, where the round was launched with it.
    @MainActor
    private func answerEvery(_ count: Int, in app: XCUIApplication, pausing: Bool = false) {
        for question in 1...count {
            let chip = app.buttons[UITestHooks.quizChip(0)]
            XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout), "question \(question) has no C")
            if pausing { letThePausePass() }
            chip.tap()
            let next = app.buttons[UITestHooks.quizNext]
            XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "question \(question) wasn't answered")
            XCTAssertTrue(scrollIntoView(next, in: app), "question \(question)'s Next isn't reachable")
            next.tap()
        }
    }

    /// A row of Exercise details, whose label starts with its title and goes on to say its value.
    @MainActor
    private func row(startingWith title: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
    }

    /// An element by its identifier, whatever it's exposed as: a row whose words are combined.
    @MainActor
    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func reads(_ field: XCUIElement, startingWith prefix: String) -> Bool {
        let named = expectation(for: NSPredicate(format: "value BEGINSWITH %@", prefix), evaluatedWith: field)
        return XCTWaiter().wait(for: [named], timeout: Self.uiTimeout) == .completed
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
