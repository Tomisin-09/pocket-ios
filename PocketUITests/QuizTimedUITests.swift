import XCTest

/// **A round against the clock** (ADR 0435), driven: the stopwatch on the list, the clock in the round, and what the end and the
/// list say after it. The simulator keeps its store between runs, so an earlier run's time may still be the quickest: what's
/// checked is that the quickest is never slower than the round just played.
final class QuizTimedUITests: UITestCase {

    /// Ten of Name the note answered with C, so most are missed. The clock runs while a question waits and stands still while its
    /// answer is read, and the end says its time and what the misses came to.
    @MainActor
    func testARoundIsTimedAndItsQuickestIsKept() throws {
        let app = launchApp()
        openQuizzes(app)
        let start = lengthTen(app), toBeat = app.staticTexts[UITestHooks.quizToBeat]
        XCTAssertTrue(waitForLabel("Start · 10 questions", on: start), "a round is timed before anybody asks")
        XCTAssertFalse(toBeat.exists)
        turnStopwatch(on: true, in: app)
        XCTAssertTrue(waitForLabel("Start · 10 questions, timed", on: start), "it reads '\(start.label)'")
        XCTAssertTrue(toBeat.exists, "nothing over Start says what there is to beat")
        startRound(app)

        let clock = app.descendants(matching: .any)[UITestHooks.quizClock].firstMatch
        XCTAssertTrue(clock.waitForExistence(timeout: Self.uiTimeout), "the round has no clock")
        let began = try seconds(in: clock.label)
        let runs = expectation(for: NSPredicate { _, _ in ((try? self.seconds(in: clock.label)) ?? 0) > began },
                               evaluatedWith: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [runs], timeout: Self.uiTimeout), .completed, "the clock doesn't run")

        for question in 1...10 {
            let chip = app.buttons[UITestHooks.quizChip(0)]
            XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout), "question \(question) has no C")
            chip.tap()
            if question == 1 {
                XCTAssertTrue(app.buttons[UITestHooks.quizNext].waitForExistence(timeout: Self.uiTimeout))
                let stopped = clock.label
                keep(app, "A timed round, an answer being read")
                usleep(2_200_000)
                XCTAssertEqual(clock.label, stopped, "it ran on while the answer was read")
            }
            next(app, after: question)
        }

        let time = app.descendants(matching: .any)[UITestHooks.quizTime].firstMatch
        XCTAssertTrue(time.waitForExistence(timeout: Self.uiTimeout), "the end doesn't say its time")
        let missed = try XCTUnwrap(Int(app.buttons[UITestHooks.quizTryMissed].label.filter(\.isNumber)), "none missed")
        let says = time.label.replacingOccurrences(of: "\u{a0}", with: " ")
        XCTAssertTrue(says.hasSuffix("\(missed * 5) seconds of it is for \(missed) misses."), says)
        XCTAssertTrue(says.lowercased().contains("quickest"), says)
        let took = try seconds(in: String(time.label.prefix { $0 != "." }))
        XCTAssertGreaterThan(took, missed * 5, "it took no time at all")
        let kept = "Red Moon keeps your quickest time and which questions you missed, not your score."
        XCTAssertTrue(app.staticTexts[kept].exists, "it doesn't say what's kept")
        keep(app, "The end of a timed round")

        // The missed again aren't timed, and the list has the time to beat.
        app.buttons[UITestHooks.quizTryMissed].tap()
        XCTAssertTrue(waitForLabel("Question 1 of \(missed)", on: app.staticTexts[UITestHooks.quizCounter]))
        XCTAssertFalse(clock.exists, "trying the missed again is timed")
        app.buttons[UITestHooks.quizEndRound].tap()
        XCTAssertTrue(toBeat.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(toBeat.label.hasPrefix("Quickest so far, "), "over Start it says '\(toBeat.label)'")
        XCTAssertLessThanOrEqual(try seconds(in: toBeat.label), took)
        keep(app, "The list, with a time to beat")
    }

    /// Hear the gap's time would be the sound's, so with it ticked there's nothing to turn on, and the line over Start says why. The
    /// button is as it was left once it goes. It's remembered with the length.
    @MainActor
    func testAPuzzleByEarCantBeTimed() {
        let app = launchApp()
        openQuizzes(app)
        turnStopwatch(on: true, in: app)
        turnMix(true, in: app)
        choose("hearTheGap", in: app)
        let watch = app.descendants(matching: .any)[UITestHooks.quizTimeTheRound].firstMatch
        let why = app.staticTexts["Puzzles by ear and Numbers in a key can't be timed."]
        XCTAssertFalse(watch.isEnabled, "a round of sounds can be timed")
        XCTAssertTrue(why.waitForExistence(timeout: Self.uiTimeout), "it's grey, and nothing says why")
        XCTAssertTrue(waitForLabel("Start · 15 questions, mixed", on: app.buttons[UITestHooks.quizStart]))
        XCTAssertFalse(app.staticTexts[UITestHooks.quizToBeat].exists)
        choose("hearTheGap", in: app)
        XCTAssertTrue(waitForLabel("Start · 15 questions, timed", on: app.buttons[UITestHooks.quizStart]),
                      "it isn't as it was left")
        XCTAssertTrue(watch.isEnabled)
        XCTAssertFalse(why.exists, "it still says it can't be")
    }

    /// Saved from the list with the stopwatch on, an exercise's rounds are timed as well: New puzzles has it on, and so have its
    /// Start and its rounds.
    @MainActor
    func testASavedRoundIsTimedToo() {
        let app = launchApp()
        openQuizzes(app)
        _ = lengthTen(app)
        turnStopwatch(on: true, in: app)
        app.buttons[UITestHooks.quizSaveAsExercise].tap()
        let create = app.buttons[UITestHooks.newPuzzlesCreate]
        XCTAssertTrue(create.waitForExistence(timeout: Self.uiTimeout), "Save didn't open New puzzles")
        let timed = app.switches[UITestHooks.newPuzzlesTimed].firstMatch
        XCTAssertTrue(findByScrolling(timed, in: app), "New puzzles has nothing to time its rounds with")
        XCTAssertEqual(timed.value as? String, "1", "it isn't on, as the list's was")
        create.tap()

        let start = app.buttons[UITestHooks.savedPuzzlesStart]
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "Create didn't open the saved exercise")
        XCTAssertEqual(app.staticTexts[UITestHooks.savedPuzzlesRound].label, "Each round · 10 questions, timed")
        XCTAssertEqual(start.label, "Start · 10 questions, timed")
        XCTAssertTrue(app.staticTexts[UITestHooks.quizToBeat].exists, "nothing over its Start says what to beat")
        start.tap()
        XCTAssertTrue(app.descendants(matching: .any)[UITestHooks.quizClock].firstMatch
            .waitForExistence(timeout: Self.uiTimeout), "its round has no clock")
    }

    // MARK: - Steps

    /// Tap the stopwatch, and wait for it to say so.
    @MainActor
    private func turnStopwatch(on isOn: Bool, in app: XCUIApplication) {
        let watch = app.descendants(matching: .any)[UITestHooks.quizTimeTheRound].firstMatch
        let state = isOn ? "On" : "Off"
        XCTAssertTrue(watch.waitForExistence(timeout: Self.uiTimeout), "the list has no stopwatch")
        XCTAssertNotEqual(watch.value as? String, state, "it was \(state) already")
        watch.tap()
        let turned = expectation(for: NSPredicate(format: "value == %@", state), evaluatedWith: watch)
        XCTAssertEqual(XCTWaiter().wait(for: [turned], timeout: Self.uiTimeout), .completed, "it isn't \(state)")
    }

    /// "Time, 1 minute 24 seconds" as 84.
    private func seconds(in words: String) throws -> Int {
        func count(before unit: String) -> Int {
            guard let end = words.range(of: " \(unit)") else { return 0 }
            return Int(words[..<end.lowerBound].split(separator: " ").last ?? "") ?? 0
        }
        XCTAssertTrue(words.contains("second") || words.contains("minute"), "'\(words)' isn't a time")
        return count(before: "minute") * 60 + count(before: "second")
    }

    /// A screenshot kept with the result, to look at.
    @MainActor
    private func keep(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
