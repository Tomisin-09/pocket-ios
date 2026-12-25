import XCTest

/// **The puzzle's widget, gone on with in Red Moon** (ADR 0407 D4). Answering on the widget itself is iOS's to press, so that's
/// in `PuzzleAnswersTests` and looked at by hand.
final class WidgetPuzzleUITests: UITestCase {

    /// The round it opens starts with the question the widget had up, and is left alone while it's asking.
    @MainActor
    func testThePuzzlesWidgetGoesOnWithItsQuestion() {
        let app = launch(tapping: "puzzle")
        tapWidget(in: app)
        let counter = app.staticTexts[UITestHooks.quizCounter]
        XCTAssertTrue(counter.waitForExistence(timeout: Self.uiTimeout), "no round")
        let first = counter.label, second = first.replacingOccurrences(of: "Question 1 of", with: "Question 2 of")
        XCTAssertNotEqual(first, second, "it didn't start at the first question")
        app.buttons[UITestHooks.quizChip(7)].tap()
        let next = app.buttons[UITestHooks.quizNext]
        XCTAssertTrue(next.waitForExistence(timeout: Self.uiTimeout), "G didn't answer it")
        XCTAssertTrue(app.staticTexts["Fret 3 on the low E string."].exists, "it asked another question")
        XCTAssertTrue(scrollIntoView(next, in: app), "Next isn't reachable")
        next.tap()
        XCTAssertTrue(waitForLabel(second, on: counter), "Next didn't go on")

        tapWidget(in: app)
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 1), "it asked about a round it leaves alone")
        XCTAssertEqual(counter.label, second, "it began another round")
        app.buttons[UITestHooks.quizEndRound].tap()
        XCTAssertTrue(app.navigationBars["Red Moon"].waitForExistence(timeout: Self.uiTimeout), "Home isn't under it")
    }

    /// The tap that starts Red Moon comes before the App Store has said there's a plan. The widget only asks a puzzle on the
    /// plan of somebody who had one when they left, so the question comes up, and not the list.
    @MainActor
    func testAPuzzleOnThePlanOpensBeforeTheAppStoreAnswers() {
        let app = launch(tapping: "planPuzzle", and: UITestHooks.planArgument, UITestHooks.planUnanswered)
        tapWidget(in: app)
        XCTAssertTrue(app.staticTexts[UITestHooks.quizCounter].waitForExistence(timeout: Self.uiTimeout), "no round")
        XCTAssertFalse(app.navigationBars["Puzzles"].exists, "it opened the list")
    }

    /// The plan has ended since the widget was drawn. The list opens, where the puzzle has its lock.
    @MainActor
    func testAPuzzleWhosePlanHasEndedOpensTheList() {
        let app = launch(tapping: "planPuzzle", and: UITestHooks.planArgument, UITestHooks.planFree)
        tapWidget(in: app)
        XCTAssertTrue(app.navigationBars["Puzzles"].waitForExistence(timeout: Self.uiTimeout), "it isn't the list")
        XCTAssertFalse(app.staticTexts[UITestHooks.quizCounter].exists, "it asked a puzzle on the plan")
    }

    /// The click goes on under a round, whose notes play over it (ADR 0405 D4). When the round closes there has to be
    /// something to stop it by.
    @MainActor
    func testAClickLeftGoingUnderARoundIsOnTheMetronomeAfterIt() {
        let app = launch(tapping: "puzzle", and: UITestHooks.startClickOutsideArgument, "leaving")
        tapWidget(in: app)
        XCTAssertTrue(app.staticTexts[UITestHooks.quizCounter].waitForExistence(timeout: Self.uiTimeout), "no round")
        app.buttons[UITestHooks.quizEndRound].tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.uiTimeout), "nothing shows the click")
    }
}
