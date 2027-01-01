import XCTest

/// **The puzzles' guides**, driven (ADR 0418): opened from a puzzle's settings and from an answer, tapped to hear, and
/// closed to where each was opened from.
final class QuizGuideUITests: UITestCase {

    /// Two notes' guide from its settings: another interval, and another string for the root, each say what the neck
    /// shows. The sheet opens to its full height for it, and going back leaves the settings as they were.
    @MainActor
    func testAGuideOpensFromAPuzzlesSettingsAndGoesBackToThem() {
        let app = launchApp()
        openQuizzes(app)
        app.buttons[UITestHooks.quizOptions("twoNotes")].tap()
        let bar = app.navigationBars["Two notes"]
        XCTAssertTrue(bar.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(settled(bar))
        let top = bar.frame.minY
        let caption = openGuide(app)
        XCTAssertTrue(waitForLabel(caption, toBegin: "Major 6th"), "it opens on '\(caption.label)'")
        XCTAssertTrue(comes(bar) { $0 < top - 100 }, "the guide has half a screen")
        XCTAssertTrue(reads(caption).contains("On the A string: 4 frets up."), caption.label)

        let fifth = app.buttons[UITestHooks.quizGuideChoice("7")]
        XCTAssertTrue(findByScrolling(fifth, in: app), "no 5th to tap")
        fifth.tap()
        XCTAssertTrue(waitForLabel(caption, toBegin: "5th"), "it still reads '\(caption.label)'")
        XCTAssertTrue(fifth.isSelected)
        XCTAssertFalse(app.buttons[UITestHooks.quizGuideChoice("9")].isSelected)

        let string = app.buttons[UITestHooks.quizGuideChoice("string.4")]
        for _ in 0..<3 where !string.isHittable { app.swipeDown() }
        XCTAssertTrue(pick(string), "a tap on the string didn't pick it")
        XCTAssertTrue(waitForLabel(caption, toBegin: "5th"))
        XCTAssertTrue(reads(caption).contains("On the D string: 2 frets up."), caption.label)

        for _ in 0..<6 where !app.otherElements[UITestHooks.quizGuideWhy].isHittable { app.swipeUp() }
        XCTAssertTrue(app.otherElements[UITestHooks.quizGuideWhy].exists, "it never says why it works")
        bar.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizSheetDone].waitForExistence(timeout: Self.uiTimeout),
                      "going back isn't to the settings")
        XCTAssertTrue(caption.waitForNonExistence(timeout: Self.uiTimeout), "the guide is still up")
        XCTAssertTrue(comes(bar) { abs($0 - top) < 2 }, "the settings aren't as tall as they were")
        app.buttons[UITestHooks.quizSheetDone].tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizSheetDone].waitForNonExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(app.buttons[UITestHooks.quizRow("nameTheNote")].isSelected, "reading a guide picked its puzzle")
    }

    /// Make the mode's guide opens on what the puzzle starts from (ADR 0422 D1), shows the other start too, and leaves the
    /// puzzle's own as it was.
    @MainActor
    func testMakeTheModesGuideStartsWhereThePuzzleDoes() {
        let app = launchApp()
        openQuizzes(app)
        openSettings(of: "makeTheMode", in: app)
        let major = app.buttons["Major, for every mode"].firstMatch
        XCTAssertTrue(major.waitForExistence(timeout: Self.uiTimeout), "Make the mode has no Start from")
        XCTAssertTrue(pick(major), "a tap on Major didn't pick it")
        app.buttons[UITestHooks.quizGuideInSettings].tap()
        let caption = app.descendants(matching: .any)[UITestHooks.quizGuideCaption].firstMatch
        XCTAssertTrue(caption.waitForExistence(timeout: Self.uiTimeout), "the guide didn't open")
        XCTAssertTrue(reads(caption).contains("C♯ and G♯ each go down a fret, and Major becomes Dorian."),
                      "it reads '\(caption.label)'")

        let fromMajor = app.buttons[UITestHooks.quizGuideChoice("start.major")]
        let fromNearest = app.buttons[UITestHooks.quizGuideChoice("start.nearest")]
        let minor = app.buttons[UITestHooks.quizGuideChoice("scale.naturalMinor")]
        XCTAssertTrue(findByScrolling(minor, in: app), "from Major it doesn't make natural minor")
        XCTAssertTrue(fromMajor.isSelected)
        minor.tap()
        XCTAssertTrue(waitForLabel(caption, toBegin: "A Major"), "it reads '\(caption.label)'")
        // The notes move on a clock of their own, and on a busy Mac one look at the caption can take seven seconds.
        XCTAssertTrue(waitForLabel(caption, toBegin: "A Natural Minor", timeout: 30), "the notes never moved")
        XCTAssertTrue(pick(fromNearest), "a tap on Nearest scale didn't pick it")
        XCTAssertTrue(waitForLabel(caption, toBegin: "A Dorian"), "it reads '\(caption.label)'")
        XCTAssertTrue(reads(caption).contains("F goes up a fret to F♯"), caption.label)
        XCTAssertFalse(minor.exists, "natural minor is what it starts as")

        // VoiceOver reads the neck by its Labels.
        XCTAssertTrue(noteOnTheNeck("6th, where it goes", in: app).exists, "it isn't marked by interval")
        let names = app.buttons[UITestHooks.quizGuideChoice("labels.note")]
        XCTAssertTrue(findByScrolling(names, in: app), "the guide has no Labels")
        XCTAssertTrue(pick(names), "a tap on Note didn't pick it")
        XCTAssertTrue(noteOnTheNeck("F♯, where it goes", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "it isn't marked by name")

        app.navigationBars["Make the mode"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons[UITestHooks.quizSheetDone].waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(major.isSelected, "the guide changed what the puzzle starts from")
    }

    /// Name the note's, from an answer and without the plan. The round waits under it: *Done* comes back to the same
    /// answer, and *Next* goes on from there.
    @MainActor
    func testAGuideOpensOverAnAnswerAndTheRoundWaits() {
        let app = launchApp(extraArguments: [UITestHooks.planArgument, UITestHooks.planFree])
        openQuizzes(app)
        startRound(app)
        let chip = app.buttons[UITestHooks.quizChip(0)], guide = app.buttons[UITestHooks.quizGuideOnAnswer]
        XCTAssertTrue(chip.waitForExistence(timeout: Self.uiTimeout))
        XCTAssertFalse(guide.exists, "it's offered before the question is answered")
        chip.tap()
        XCTAssertTrue(guide.waitForExistence(timeout: Self.uiTimeout), "the answer has no guide")
        XCTAssertEqual(guide.label, "Guide to Name the note")
        XCTAssertGreaterThanOrEqual(min(guide.frame.width, guide.frame.height), 43.9)
        let answered = app.staticTexts[UITestHooks.quizCounter].label
        guide.tap()

        let done = app.buttons[UITestHooks.quizGuideDone]
        XCTAssertTrue(done.waitForExistence(timeout: Self.uiTimeout), "the guide didn't open, or the wall did")
        let note = app.buttons[UITestHooks.quizGuideChoice("note.1")]
        XCTAssertTrue(findByScrolling(note, in: app))
        note.tap()
        let caption = app.descendants(matching: .any)[UITestHooks.quizGuideCaption].firstMatch
        XCTAssertTrue(waitForLabel(caption, toBegin: "C♯ or D♭"), "it reads '\(caption.label)'")
        done.tap()

        XCTAssertTrue(done.waitForNonExistence(timeout: Self.uiTimeout), "Done left the guide up")
        XCTAssertEqual(app.staticTexts[UITestHooks.quizCounter].label, answered)
        XCTAssertTrue(guide.exists, "the answer has gone")
        next(app, after: 1)
        XCTAssertTrue(waitForLabel("Question 2 of 15", on: app.staticTexts[UITestHooks.quizCounter]))
    }

    /// The guide from Two notes' settings, returning the words under its neck.
    @MainActor
    private func openGuide(_ app: XCUIApplication) -> XCUIElement {
        let info = app.buttons[UITestHooks.quizGuideInSettings]
        XCTAssertTrue(info.waitForExistence(timeout: Self.uiTimeout), "Two notes' settings have no guide")
        XCTAssertEqual(info.label, "Guide to Two notes")
        info.tap()
        let caption = app.descendants(matching: .any)[UITestHooks.quizGuideCaption].firstMatch
        XCTAssertTrue(caption.waitForExistence(timeout: Self.uiTimeout), "the guide didn't open")
        return caption
    }

    /// Whether the sheet's bar comes to where `isThere` says, as the sheet grows or shrinks.
    @MainActor
    private func comes(_ bar: XCUIElement, to isThere: (CGFloat) -> Bool) -> Bool {
        for _ in 0..<20 {
            if isThere(bar.frame.minY) { return true }
            usleep(200_000)
        }
        return false
    }

    /// Its words with plain spaces: a number is tied to what it counts, so no line breaks between them.
    @MainActor
    private func reads(_ element: XCUIElement) -> String {
        element.label.replacingOccurrences(of: "\u{00A0}", with: " ")
    }

    @MainActor
    private func waitForLabel(_ element: XCUIElement, toBegin words: String,
                              timeout: TimeInterval = uiTimeout) -> Bool {
        let begins = expectation(for: NSPredicate(format: "label BEGINSWITH %@", words), evaluatedWith: element)
        return XCTWaiter().wait(for: [begins], timeout: timeout) == .completed
    }
}
