import XCTest

/// ADR 0216 slice 1 — the goal editor's skill rows: each says what it would pull from the library,
/// and each has an ⓘ that explains the skill **without toggling it**.
///
/// The second half is the one that could break silently. The ⓘ and the keep/drop toggle sit side by
/// side in one list row; nested, a tap on the ⓘ would also drop the skill, and nothing on screen
/// would say so until the goal scheduled less than it should.
///
/// Nothing here is saved — the editor is cancelled — so the test leaves the simulator's store exactly
/// as it found it (the store persists between runs; a saved goal would change the next run's planner).
final class GoalSkillReachUITests: UITestCase {

    @MainActor
    func testSkillRowsSayWhatTheyReachAndTheInfoButtonDoesNotToggle() {
        let app = launchApp()
        // Title *and* blurb: a saved goal from the same template is listed behind the picker as
        // "Build speed, 3 skills, NORMAL", and the store outlives the run, so the title alone can
        // match that row instead of the template.
        openNewGoalEditor(from: "Build speed, Push picking", in: app)

        let skill = app.buttons["Alternate picking"]
        XCTAssertTrue(skill.waitForExistence(timeout: Self.uiTimeout), "no Alternate picking row")
        // A reach line is always present — a count, or "Nothing in your library yet". Which one
        // depends on what this simulator's store holds, so only its presence is asserted.
        XCTAssertFalse((skill.value as? String ?? "").isEmpty, "the skill row carries no reach line")
        XCTAssertTrue(skill.isSelected, "a template's skills start kept")

        let info = app.buttons["About Alternate picking"]
        XCTAssertTrue(info.exists, "no ⓘ beside the skill")
        info.tap()
        let explanation = app.staticTexts
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Strict down")).firstMatch
        XCTAssertTrue(explanation.waitForExistence(timeout: Self.uiTimeout), "the ⓘ opened nothing")

        let dismiss = app.otherElements["PopoverDismissRegion"]
        if dismiss.exists { dismiss.tap() }
        XCTAssertTrue(waitForDisappearance(of: explanation), "the explanation didn't close")
        XCTAssertTrue(skill.isSelected, "tapping the ⓘ dropped the skill — the two taps are nested")

        leave(by: app.buttons["Cancel"], in: app)
    }

    /// ADR 0380 D6: under a knowledge skill that nothing reaches, the fix is a saved round of puzzles, not a
    /// freeform block. *Intervals*, in *Learn the fretboard*, reaches nothing here: the saved-puzzles tests save
    /// Name the note and Find the note, whose skill is note names, and nothing else states it. Its fix opens New
    /// puzzles on Two notes, and Cancel leaves the store as it found it.
    @MainActor
    func testANoteNamesGoalsIntervalsOfferNewPuzzlesOnTwoNotes() {
        let app = launchApp()
        openNewGoalEditor(from: "Learn the fretboard, Know what note", in: app, keepingTheQuestion: true)

        let skill = app.buttons["Intervals"]
        XCTAssertTrue(skill.waitForExistence(timeout: Self.uiTimeout), "no Intervals row")
        let fix = app.buttons[UITestHooks.goalSkillFix("know.intervals")]
        XCTAssertTrue(fix.waitForExistence(timeout: Self.uiTimeout),
                      "Intervals shows no fix, so it reaches '\(skill.value as? String ?? "")' in this store")
        XCTAssertEqual(fix.label, "New Puzzles exercise")
        XCTAssertTrue(scrollIntoReach(fix, in: app), "the fix never came into reach")
        keep(app, "Learn the fretboard")
        fix.tap()

        let name = app.textFields[UITestHooks.exerciseNameField]
        XCTAssertTrue(name.waitForExistence(timeout: Self.uiTimeout), "the fix didn't open New puzzles")
        XCTAssertTrue((name.value as? String ?? "").hasPrefix("Two notes"), "named \(String(describing: name.value))")
        XCTAssertTrue(app.buttons[UITestHooks.newPuzzlesRow("twoNotes")].exists, "it isn't on Two notes")
        XCTAssertFalse(app.buttons[UITestHooks.newPuzzlesRow("hearTheGap")].exists, "a second puzzle came with it")
        keep(app, "New puzzles from a goal")

        app.navigationBars["New puzzles"].buttons["Cancel"].tap()
        XCTAssertTrue(fix.waitForExistence(timeout: Self.uiTimeout), "Cancel didn't go back to the goal")
        leave(by: app.buttons["Cancel"], in: app)
    }

    // MARK: - Steps

    /// Home → Practice → Start today's session → Edit goals → Add a goal for today → the named
    /// template, stopping on the editor.
    /// `keepingTheQuestion` keeps a screenshot of the question screen on the way, for its away switch's line.
    @MainActor
    private func openNewGoalEditor(from template: String, in app: XCUIApplication, keepingTheQuestion: Bool = false) {
        let practice = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Practice,")).firstMatch
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout), "no Practice card on Home")
        XCTAssertTrue(tap(practice, until: app.navigationBars["Practice"], in: app), "the Practice tap never landed")
        openTodaysSession(in: app)
        if keepingTheQuestion { keep(app, "Today's session") }
        openGoalsSheet(in: app)

        let add = app.buttons["Add a goal for today"]
        XCTAssertTrue(add.waitForExistence(timeout: Self.uiTimeout), "no Add a goal for today on the Goals sheet")
        add.tap()

        // Template rows combine title and blurb into one label, so they are matched by prefix.
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", template)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "the template picker never opened")
        row.tap()
        XCTAssertTrue(app.buttons["Normal"].waitForExistence(timeout: Self.uiTimeout),
                      "the goal editor never opened")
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
