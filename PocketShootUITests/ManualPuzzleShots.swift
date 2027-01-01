import XCTest

/// The manual's **Puzzles** figures (`docs/manual/puzzles.md`): the list, a puzzle's settings and its guide, a question
/// answered, a round's end, and a round being kept as an exercise.
///
/// A `-uiTesting` launch puts the list back as a first launch finds it (`AppSettings.resetQuizChoices`): *Name the note*
/// picked, *Mix* off, 15 questions. A round that reaches its end goes in the practice log, so these are in a pass with no
/// figure of the log (`extras`, in `scripts/shoot-manual.sh`).
final class ManualPuzzleShots: ManualShotCase {

    /// `puzzles/list`: as it opens.
    @MainActor
    func testTheList() {
        let app = launchForShoot()
        openQuizzes(app)
        XCTAssertTrue(app.buttons[UITestHooks.quizRow("nameTheNote")].isSelected,
                      "Name the note isn't picked.\n\(stepLog)")
        capture(app, slug: "puzzles/list", assertingOnScreen: "Puzzles",
                alsoRequiring: ["Name the note", UITestHooks.quizMix, "Start · 15 questions"])
    }

    /// `puzzles/settings`: *Fill the gaps*, whose sheet has both kinds of row the page describes.
    @MainActor
    func testAPuzzlesSettings() {
        let app = launchForShoot()
        openQuizzes(app)
        openSettings(of: "fillTheGaps", in: app)
        XCTAssertTrue(settled(app.navigationBars["Fill the gaps"]), "its sheet kept moving.\n\(stepLog)")
        capture(app, slug: "puzzles/settings", assertingOnScreen: "Fill the gaps",
                alsoRequiring: ["Done", "Chords", "Hide"])
    }

    /// `puzzles/guide`: *Two notes*' guide, down to its twelve intervals. It opens on a major 6th, and nothing's tapped.
    @MainActor
    func testAGuide() {
        let app = launchForShoot()
        openQuizzes(app)
        openSettings(of: "twoNotes", in: app)
        let caption = app.descendants(matching: .any)[UITestHooks.quizGuideCaption].firstMatch
        tap(app.buttons[UITestHooks.quizGuideInSettings], labelled: "Guide to Two notes",
            revealing: caption, called: "the guide")
        XCTAssertTrue(caption.label.hasPrefix("Major 6th"), "it opens on '\(caption.label)'.\n\(stepLog)")
        scrollIntoFrame(app.buttons[UITestHooks.quizGuideChoice("12")], called: "the octave, the last of them", in: app)
        capture(app, slug: "puzzles/guide", assertingOnScreen: "Two notes",
                alsoRequiring: [UITestHooks.quizGuideCaption, UITestHooks.quizGuideChoice("1"),
                                UITestHooks.quizGuideChoice("12")])
    }

    /// `puzzles/answer`: the first question of a round, answered wrongly, so the card has the note it was and the way to it.
    @MainActor
    func testAnAnswer() throws {
        let app = launchForShoot()
        openQuizzes(app)
        startRound(app)
        try nameTheNote(in: app, rightly: false)
        let next = app.buttons[UITestHooks.quizNext]
        XCTAssertTrue(next.waitForExistence(timeout: Self.shootTimeout), "no answer came up.\n\(stepLog)")
        XCTAssertTrue(headline(app).hasPrefix("Wrong, "), "it says '\(headline(app))'.\n\(stepLog)")
        XCTAssertTrue(settled(next), "the answer's card kept moving.\n\(stepLog)")
        captureChromeless(app, slug: "puzzles/answer", screen: "Name the note, answered wrongly",
                          ownedBy: [UITestHooks.quizCounter, UITestHooks.quizHearIt, UITestHooks.quizNext])
    }

    /// `puzzles/end`: ten questions, the third and the eighth missed.
    @MainActor
    func testTheEndOfARound() throws {
        let app = launchForShoot()
        openQuizzes(app)
        startTen(app)
        for question in 1...10 {
            try nameTheNote(in: app, rightly: ![3, 8].contains(question))
            next(app, after: question)
        }
        XCTAssertTrue(settled(app.buttons[UITestHooks.quizAnotherRound]), "the end kept moving.\n\(stepLog)")
        captureChromeless(app, slug: "puzzles/end", screen: "The end of a round",
                          ownedBy: [UITestHooks.quizScore, UITestHooks.quizTryMissed],
                          alsoRequiring: ["The ones you missed", "Try these 2", "Another round",
                                          "Red Moon keeps which questions you missed, not your score."])
    }

    /// `puzzles/new-puzzles`: *Save as exercise* with *Two notes* picked, named for it.
    @MainActor
    func testNewPuzzles() {
        let app = launchForShoot()
        openQuizzes(app)
        choose("twoNotes", in: app)
        tap(app.buttons[UITestHooks.quizSaveAsExercise], labelled: "Save as exercise",
            revealing: app.navigationBars["New puzzles"], called: "New puzzles")
        let name = app.textFields[UITestHooks.exerciseNameField]
        XCTAssertTrue(name.waitForExistence(timeout: Self.shootTimeout), "it has no name.\n\(stepLog)")
        XCTAssertEqual(name.value as? String, "Two notes", stepLog)
        capture(app, slug: "puzzles/new-puzzles", assertingOnScreen: "New puzzles",
                alsoRequiring: [UITestHooks.newPuzzlesRow("twoNotes"), UITestHooks.newPuzzlesChange,
                                "Questions", "Works on"])
    }

    // MARK: - Answering

    /// Names the note the neck asks about, or gives the next one up instead.
    @MainActor
    private func nameTheNote(in app: XCUIApplication, rightly: Bool) throws {
        let asked = noteOnTheNeck("name this note", in: app)
        XCTAssertTrue(asked.waitForExistence(timeout: Self.shootTimeout), "no note to name.\n\(stepLog)")
        let place = asked.label
        let note = try XCTUnwrap(pitch(atPlaceIn: place), "can't tell what '\(place)' is.\n\(stepLog)") % 12
        // The list starts on the open position's seven naturals.
        let naturals = [0, 2, 4, 5, 7, 9, 11]
        let index = try XCTUnwrap(naturals.firstIndex(of: note), "'\(place)' isn't a natural.\n\(stepLog)")
        app.buttons[UITestHooks.quizChip(rightly ? note : naturals[(index + 1) % naturals.count])].tap()
        self.note("answered '\(place)' \(rightly ? "rightly" : "wrongly")")
    }
}
