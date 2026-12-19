import XCTest

/// **Save as exercise**, driven (ADR 0380 D2). A `-uiTesting` launch resets the Puzzles list to Name the note
/// and 15 questions, but the simulator keeps its library, so a name an earlier run saved may already be taken:
/// the tests read the name the form suggests rather than expect one.
final class SavePuzzlesUITests: UITestCase {

    /// Saved from the list: New puzzles opens named from the ticks, *Change puzzles* ticks another and the name
    /// follows, and Create opens the new exercise.
    @MainActor
    func testSavingFromTheListNamesItFromItsPuzzles() {
        let app = launchApp()
        openPuzzles(app)
        toggle("findTheNote", in: app)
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
        let gap = app.buttons[UITestHooks.puzzleChoiceRow("hearTheGap")]
        XCTAssertTrue(gap.waitForExistence(timeout: Self.uiTimeout), "Change puzzles didn't open the ticks")
        XCTAssertTrue(app.buttons[UITestHooks.puzzleChoiceRow("findTheNote")].isSelected, "its ticks aren't shown")
        keep(app, "3 · Change puzzles")
        gap.tap()
        app.navigationBars["Change puzzles"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["New puzzles"].waitForExistence(timeout: Self.uiTimeout),
                      "Back didn't return to New puzzles")
        XCTAssertTrue(reads(name, startingWith: "Mixed puzzles"), "the name didn't follow the ticks")
        keep(app, "4 · New puzzles, mixed")

        let saved = name.value as? String ?? ""
        app.buttons[UITestHooks.newPuzzlesCreate].tap()
        XCTAssertTrue(app.navigationBars[saved].waitForExistence(timeout: Self.uiTimeout),
                      "Create didn't open \(saved)")
        keep(app, "5 · the saved exercise")
    }

    /// Saved from a round's end: the round closes, and New puzzles opens on that round, named from its puzzle.
    /// Cancel with nothing changed leaves at once, back on the list.
    @MainActor
    func testSavingFromARoundsEndOpensNewPuzzlesOnThatRound() {
        let app = launchApp()
        openPuzzles(app)
        app.buttons[UITestHooks.quizLength(10)].tap()
        app.buttons[UITestHooks.quizStart].tap()
        for question in 1...10 {
            let chip = app.buttons[UITestHooks.quizChip(0)]
            XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout), "question \(question) has no C")
            chip.tap()
            let next = app.buttons[UITestHooks.quizNext]
            XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "question \(question) wasn't answered")
            XCTAssertTrue(scrollIntoView(next, in: app), "question \(question)'s Next isn't reachable")
            next.tap()
        }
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
        XCTAssertFalse(app.staticTexts[UITestHooks.quizCounter].exists, "the round came back")
    }

    // MARK: - Helpers

    @MainActor
    private func openPuzzles(_ app: XCUIApplication) {
        let tile = app.buttons[UITestHooks.quizzesTile]
        XCTAssertTrue(tile.waitForExistence(timeout: Self.uiTimeout), "no Puzzles tile on Home")
        XCTAssertTrue(tap(tile, until: app.buttons[UITestHooks.quizStart], in: app), "the Puzzles didn't open")
    }

    /// Tick or untick a puzzle on the list, and wait for its tick to change, so a lost tap fails here.
    @MainActor
    private func toggle(_ quiz: String, in app: XCUIApplication) {
        let row = app.buttons[UITestHooks.quizRow(quiz)]
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "no \(quiz) row")
        let wasTicked = row.isSelected
        row.tap()
        let changed = expectation(for: NSPredicate(format: "isSelected == %@", NSNumber(value: !wasTicked)),
                                  evaluatedWith: row)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: Self.uiTimeout), .completed,
                       "\(quiz) didn't \(wasTicked ? "untick" : "tick")")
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
