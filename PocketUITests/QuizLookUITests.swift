import XCTest

/// **Quick look** (ADR 0439), driven: turned on in a puzzle's settings, a question waits for *Show it*, its notes go, and a right
/// answer after another look says it comes back.
final class QuizLookUITests: UITestCase {

    @MainActor
    func testAQuestionIsAnsweredFromMemoryAndAnotherLookBringsItBack() {
        let app = launchApp()
        openQuizzes(app)
        XCTAssertTrue(waitForLabel("Start · 15 questions", on: app.buttons[UITestHooks.quizStart]))
        turnOn("halfSecond", for: "nameTheNote", in: app)
        keep(app, "1 the list")
        startRound(app)
        let look = app.buttons[UITestHooks.quizLook], note = noteDot(app), next = app.buttons[UITestHooks.quizNext]
        XCTAssertTrue(look.waitForExistence(timeout: Self.uiTimeout), "nothing to show the note with")
        XCTAssertEqual(look.label, "Show it")
        XCTAssertFalse(note.exists, "the note's there before it's asked for")
        keep(app, "2 waiting")
        look.tap()
        XCTAssertTrue(waitForLabel("Look again", on: look))
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: note)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: Self.uiTimeout), .completed, "the note stays")
        keep(app, "3 hidden")
        look.tap()
        for pitchClass in [0, 2, 4, 5, 7, 9, 11] where !next.exists {
            app.buttons[UITestHooks.quizChip(pitchClass)].tap()
            XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "a chip didn't answer")
        }
        XCTAssertFalse(look.exists, "there's nothing left to look at")
        keep(app, "4 answered")
    }

    /// The other three. Two notes and Triads also ask on the neck, where there's no look, so a round is begun again until its first
    /// question has one.
    @MainActor
    func testTheOtherThreeHaveItToo() {
        for quiz in ["twoNotes", "triads", "chordTones"] {
            let app = launchApp(extraArguments: ["-quizTicks", quiz])
            openQuizzes(app)
            turnOn("halfSecond", for: quiz, in: app)
            startRound(app)
            let look = app.buttons[UITestHooks.quizLook]
            for _ in 0..<20 where !look.waitForExistence(timeout: 1) {
                app.buttons[UITestHooks.quizEndRound].tap()
                XCTAssertTrue(app.buttons[UITestHooks.quizStart].waitForExistence(timeout: Self.uiTimeout))
                startRound(app)
            }
            XCTAssertTrue(look.exists, "no question of \(quiz) had a look")
            keep(app, "\(quiz) waiting")
            look.tap()
            XCTAssertTrue(waitForLabel("Look again", on: look), quiz)
            keep(app, "\(quiz) looked at")
            app.terminate()
        }
    }

    /// With the largest text the page scrolls, and a look has to find the neck on the screen and not above it.
    @MainActor
    func testShowItBringsTheNeckOnScreenWithTheLargestText() {
        let app = launchApp(extraArguments: ["-UIPreferredContentSizeCategoryName",
                                             "UICTContentSizeCategoryAccessibilityXXXL", "-quizTicks", "chordTones"])
        openQuizzes(app)
        turnOn("twoSeconds", for: "chordTones", in: app)
        startRound(app)
        let look = app.buttons[UITestHooks.quizLook]
        XCTAssertTrue(look.waitForExistence(timeout: Self.uiTimeout))
        for _ in 0..<4 where !look.isHittable { app.swipeUp() }
        keep(app, "largest text, waiting")
        look.tap()
        let notes = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'note of the chord'"))
        XCTAssertTrue(notes.firstMatch.waitForExistence(timeout: 1.5), "no notes showed")
        keep(app, "largest text, looking")
        let screen = app.frame
        for note in notes.allElementsBoundByIndex where note.exists {
            XCTAssertTrue(screen.contains(note.frame), "\(note.label) is off the screen, at \(note.frame)")
        }
    }

    @MainActor
    func testOnItsSideShowItIsOverTheAnswers() {
        let app = launchApp()
        openQuizzes(app)
        turnOn("twoSeconds", for: "nameTheNote", in: app)
        startRound(app)
        let look = app.buttons[UITestHooks.quizLook], chip = app.buttons[UITestHooks.quizChip(0)]
        XCTAssertTrue(look.waitForExistence(timeout: Self.uiTimeout))
        app.buttons[UITestHooks.quizFullScreen].tap()
        defer { app.buttons[UITestHooks.quizFullScreen].tap() }
        let turned = expectation(for: NSPredicate { _, _ in app.frame.width > app.frame.height && look.isHittable },
                                 evaluatedWith: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [turned], timeout: Self.uiTimeout), .completed, "it's out of reach")
        print("SNAP sideways-waiting")
        usleep(1_500_000)
        look.tap()
        XCTAssertTrue(noteDot(app).waitForExistence(timeout: 1.5))
        XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertLessThanOrEqual(look.frame.maxY, chip.frame.minY)
    }

    @MainActor
    private func noteDot(_ app: XCUIApplication) -> XCUIElement {
        app.images.matching(NSPredicate(format: "label CONTAINS 'name this note'")).firstMatch
    }

    /// From the puzzle's arrow, to the end of its sheet.
    @MainActor
    private func turnOn(_ length: String, for quiz: String, in app: XCUIApplication) {
        let options = app.buttons[UITestHooks.quizOptions(quiz)]
        XCTAssertTrue(findByScrolling(options, in: app), "\(quiz) has no arrow")
        options.tap()
        let pick = app.buttons[UITestHooks.quizLookPick(length)]
        XCTAssertTrue(app.buttons[UITestHooks.quizSheetDone].waitForExistence(timeout: Self.uiTimeout))
        for _ in 0..<6 where !(pick.exists && pick.isHittable) { app.swipeUp() }
        pick.tap()
        keep(app, "\(quiz) sheet")
        app.buttons[UITestHooks.quizSheetDone].tap()
    }

    @MainActor
    private func keep(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
