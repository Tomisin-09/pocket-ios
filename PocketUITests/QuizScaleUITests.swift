import XCTest

/// **The scale puzzles' own settings**, driven to an answer (ADR 0422). A round of all three as they start is
/// `QuizzesUITests`'.
final class QuizScaleUITests: UITestCase {

    /// Make the mode from Major (ADR 0422 D1, D2), set up on its sheet with the notes marked by interval, so which three
    /// make natural minor is there to read. One that stays is struck and the question goes on. Each that moves is counted
    /// once, at whichever of its places it's tapped, and the last one answers. The next question is given up.
    @MainActor
    func testFromMajorEachNoteThatMovesIsFound() {
        let app = launchApp()
        openQuizzes(app)
        openSettings(of: "makeTheMode", in: app)
        let major = app.buttons["Major, for every mode"]
        XCTAssertTrue(major.waitForExistence(timeout: Self.uiTimeout), "Make the mode has no Start from")
        XCTAssertFalse(app.buttons[UITestHooks.quizScalePick("naturalMinor")].exists, "it's one of the nearest scales")
        XCTAssertTrue(pick(major), "a tap on Major didn't pick it")
        for mode in ["dorian", "phrygian", "lydian", "mixolydian"] {
            let chip = app.buttons[UITestHooks.quizScalePick(mode)]
            XCTAssertTrue(scrollIntoView(chip, in: app), "no \(mode) chip")
            chip.tap()
        }
        let intervals = app.buttons["What each note is to the root"]
        XCTAssertTrue(scrollIntoView(intervals, in: app), "Make the mode has no Labels")
        intervals.tap()
        app.buttons[UITestHooks.quizSheetDone].tap()
        let row = app.buttons[UITestHooks.quizRow("makeTheMode")]
        let says = NSPredicate(format: "value == %@", "Minor from Major, most common shape")
        XCTAssertEqual(XCTWaiter().wait(for: [expectation(for: says, evaluatedWith: row)], timeout: Self.uiTimeout),
                       .completed, "its row says \(row.value ?? "nothing")")
        XCTAssertTrue(row.isSelected, "setting it up didn't pick it")
        startRound(app)

        let found = app.staticTexts[UITestHooks.quizFound], next = app.buttons[UITestHooks.quizNext]
        XCTAssertTrue(waitForLabel("Found 0 of 3", on: found), "it counts '\(found.label)'")
        noteOnTheNeck("4th", in: app).tap()
        XCTAssertTrue(noteOnTheNeck("4th, doesn't change", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "it isn't struck")
        XCTAssertEqual(found.label, "Found 0 of 3")
        noteOnTheNeck("3rd", in: app).tap()
        XCTAssertTrue(waitForLabel("Found 1 of 3", on: found), "it counts '\(found.label)'")
        XCTAssertTrue(noteOnTheNeck("♭3rd, where it goes", in: app).exists, "the 3rd hasn't moved")
        XCTAssertFalse(noteOnTheNeck("3rd", in: app).exists, "nor everywhere it is")
        noteOnTheNeck("7th", in: app).tap()
        XCTAssertTrue(waitForLabel("Found 2 of 3", on: found), "it counts '\(found.label)'")
        noteOnTheNeck("6th", in: app).tap()
        XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "the last one didn't answer")
        // The ✗ and the words are one thing to VoiceOver, with the words again inside it.
        XCTAssertEqual(app.staticTexts.matching(identifier: UITestHooks.quizHeadline).firstMatch.label,
                       "Wrong, It's the 3rd, 6th and 7th", "one was struck")
        self.next(app, after: 1)

        app.buttons[UITestHooks.quizShowTheRest].tap()
        XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "Show the rest didn't answer")
        let guide = app.buttons[UITestHooks.quizGuideOnAnswer]
        XCTAssertTrue(scrollIntoView(guide, in: app), "the answer has no guide")
        guide.tap()
        let fromMajor = app.buttons[UITestHooks.quizGuideChoice("start.major")]
        XCTAssertTrue(fromMajor.waitForExistence(timeout: Self.uiTimeout), "the guide didn't open")
        XCTAssertTrue(fromMajor.isSelected, "over a round from Major, it starts from the nearest scale")
    }
}
