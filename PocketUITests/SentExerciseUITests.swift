import XCTest

/// An exercise somebody sent on its own, **without the plan** (ADR 0399): it's read before it's added, kept, read again
/// and thrown away, and playing it is what the plan is for. The rules are `SentExerciseTests`, and buying the plan under
/// an open page is `SentRoutineGateTests`. `SentRoutineUITests` drives the same for a routine.
///
/// `-receiveExercise` writes *Pack drill* at launch.
final class SentExerciseUITests: UITestCase {

    @MainActor
    func testAnExerciseSentToYouCanBeReadWithoutThePlan() throws {
        let app = launchApp(extraArguments: [UITestHooks.receiveExerciseArgument,
                                             UITestHooks.planArgument, UITestHooks.planFree])
        let wall = app.staticTexts[UITestHooks.planWallHeadline]
        try addTheExercise(in: app, then: "Open")

        let page = app.navigationBars["Pack drill"]
        XCTAssertTrue(page.waitForExistence(timeout: Self.uiTimeout), "Open didn't open the exercise")
        XCTAssertFalse(wall.exists, "it met the wall")
        XCTAssertTrue(text(beginning: "Sent to you · added", in: app).exists, "nothing says it was sent")
        XCTAssertTrue(text(beginning: "80 → ", in: app).exists, "it doesn't give the tempo it came with")
        XCTAssertFalse(page.buttons["Exercise details"].exists, "its details, where it's changed, are open")

        // Start says what it needs, and Not now comes back here.
        let start = app.buttons["Start exercise"]
        XCTAssertEqual(start.value as? String, "Needs the plan")
        XCTAssertTrue(tap(start, until: wall, in: app), "Start showed no wall")
        app.buttons["Not now"].tap()
        XCTAssertTrue(waitForDisappearance(of: wall), "the wall didn't close")
        XCTAssertTrue(page.exists, "Not now left the exercise")
    }

    @MainActor
    func testItsKeptInPracticeAndCanBeDeleted() throws {
        let app = launchApp(extraArguments: [UITestHooks.receiveExerciseArgument,
                                             UITestHooks.planArgument, UITestHooks.planFree])
        try addTheExercise(in: app, then: "OK")

        let practice = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout))
        let wall = app.staticTexts[UITestHooks.planWallHeadline]
        XCTAssertTrue(tap(practice, until: wall, in: app), "Practice opened without the plan")
        XCTAssertTrue(app.staticTexts["Sent to you"].exists, "Practice's wall doesn't list what was sent")
        let kept = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Pack drill, Exercise"))
        XCTAssertEqual(kept.count, 1, "the exercise isn't above the wall, once")

        XCTAssertTrue(tap(kept.firstMatch, until: app.navigationBars["Pack drill"], in: app), "it didn't open")
        let delete = app.buttons["Delete exercise"]
        XCTAssertTrue(findByScrolling(delete, in: app), "there's no way to throw it away")
        let sure = app.buttons.matching(NSPredicate(format: "label == %@", "Delete")).firstMatch
        XCTAssertTrue(tap(delete, until: sure, in: app), "it doesn't ask first")
        sure.tap()
        XCTAssertTrue(wall.waitForExistence(timeout: Self.uiTimeout), "deleting it didn't come back to Practice")
        let gone = expectation(for: NSPredicate { _, _ in !kept.firstMatch.exists }, evaluatedWith: nil)
        wait(for: [gone], timeout: Self.uiTimeout)
    }

    /// One that arrives while a routine is open takes the routine's place, and Back goes Home.
    @MainActor
    func testOpenTakesTheRoutinesPlace() throws {
        let app = launchApp(extraArguments: [UITestHooks.receiveRoutinePackArgument,
                                             UITestHooks.receiveExerciseOnReturnArgument,
                                             UITestHooks.planArgument, UITestHooks.planFree])
        try add(from: "Add this routine?", in: app, then: "Open")
        let routine = app.navigationBars["Pack routine"]
        XCTAssertTrue(routine.waitForExistence(timeout: Self.uiTimeout), "the routine didn't open")

        XCUIDevice.shared.press(.home)
        app.activate()
        try addTheExercise(in: app, then: "Open")
        XCTAssertTrue(app.navigationBars["Pack drill"].waitForExistence(timeout: Self.uiTimeout),
                      "Open didn't open the exercise over a routine")
        XCTAssertTrue(app.buttons["Start exercise"].waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(waitForDisappearance(of: routine), "the routine is still up")
        XCTAssertTrue(tap(app.navigationBars["Pack drill"].buttons.firstMatch, until: app.navigationBars["Red Moon"],
                          in: app), "Back didn't go Home")
    }

    // MARK: - Steps

    @MainActor
    private func addTheExercise(in app: XCUIApplication, then button: String) throws {
        try add(from: "Add this exercise?", in: app, then: button)
    }

    /// Reads the preview, adds what was sent and answers the message with `button`.
    @MainActor
    private func add(from title: String, in app: XCUIApplication, then button: String) throws {
        let preview = app.navigationBars[title]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the file didn't open, or met the wall")
        XCTAssertFalse(app.staticTexts[UITestHooks.planWallHeadline].exists)
        let added = app.alerts["Added"]
        XCTAssertTrue(tap(preview.buttons["Add"], until: added, in: app) || added.waitForExistence(timeout: 30),
                      "it never landed")
        let said = added.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "under Sent to you")).firstMatch
        XCTAssertTrue(said.exists, "it doesn't say where it is")
        for _ in 0..<3 where added.exists {
            added.buttons[button].tap()
            if waitForDisappearance(of: added, timeout: 3) { break }
        }
        XCTAssertFalse(added.exists, "the message never closed")
    }

    @MainActor
    private func text(beginning words: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
    }
}
