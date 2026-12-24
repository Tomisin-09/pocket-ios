import XCTest

/// A routine somebody sent, **without the plan** (ADR 0393): it's read before it's added, kept, read again and thrown
/// away, and playing it is what the plan is for. The rules are `SentRoutineTests`, and buying the plan under an open
/// page is `SentRoutineGateTests`. What only a driven run shows is that the way to it is open: from the file, from the
/// *Added* message, and from Practice's own wall.
///
/// `-receiveRoutinePack` writes *Pack routine* at launch, sent by *Tester*: *Pack drill*, a loop of *Pack test*, and
/// the whole song.
final class SentRoutineUITests: UITestCase {

    @MainActor
    func testARoutineSentToYouCanBeReadWithoutThePlan() throws {
        let app = launchSent()
        let wall = app.staticTexts[UITestHooks.planWallHeadline]
        try addTheRoutine(in: app, then: "Open")

        // The page: who sent it, no Edit, a song that still needs its recording.
        let page = app.navigationBars["Pack routine"]
        XCTAssertTrue(page.waitForExistence(timeout: Self.uiTimeout), "Open didn't open the routine")
        XCTAssertTrue(text(beginning: "From Tester", in: app).exists, "nothing says who sent it")
        XCTAssertFalse(page.buttons["Edit"].exists, "a sent routine can be changed without the plan")
        // *Pack test - Tester copy* when an earlier test left a *Pack test*, so the name isn't pinned.
        let waiting = NSPredicate(format: "label BEGINSWITH %@ AND label ENDSWITH %@", "Riff. Pack test",
                                  " · add your recording")
        XCTAssertTrue(app.descendants(matching: .any).matching(waiting).firstMatch.waitForExistence(timeout: 1),
                      "the loop doesn't say its song needs a recording")

        // Start says what it needs, and Not now comes back here.
        let start = app.buttons["Start routine"]
        XCTAssertEqual(start.value as? String, "Needs the plan")
        XCTAssertTrue(tap(start, until: wall, in: app), "Start showed no wall")
        app.buttons["Not now"].tap()
        XCTAssertTrue(waitForDisappearance(of: wall), "the wall didn't close")
        XCTAssertTrue(page.exists, "Not now left the routine")

        // A loop opens its song, where the recording is chosen. That screen is free. Its notice covers the whole
        // player, Back included, until it's answered.
        let riff = row("Riff. Pack test", in: app)
        let find = app.buttons["Find the file"]
        XCTAssertTrue(tap(riff, until: find, in: app), "a loop's row didn't open its song")
        app.buttons["Not now"].tap()
        XCTAssertTrue(waitForDisappearance(of: find), "the notice didn't close")
        let drill = row("Pack drill. Target", in: app)
        XCTAssertTrue(tap(app.buttons["Back to library"], until: drill, in: app), "Back didn't show the routine")

        // A drill is looked at, and has nothing to press.
        XCTAssertTrue(tap(drill, until: app.navigationBars["Pack drill"], in: app), "a drill's row didn't open it")
        XCTAssertFalse(wall.waitForExistence(timeout: 1), "looking at a drill met the wall")
        XCTAssertFalse(app.buttons["Start"].exists)
    }

    @MainActor
    func testItsKeptInPracticeAndCanBeDeleted() throws {
        let app = launchSent()
        try addTheRoutine(in: app, then: "OK")

        let practice = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout))
        let wall = app.staticTexts[UITestHooks.planWallHeadline]
        XCTAssertTrue(tap(practice, until: wall, in: app), "Practice opened without the plan")
        XCTAssertTrue(app.staticTexts["Sent to you"].exists, "Practice's wall doesn't list what was sent")
        // Counted, since the simulator keeps its store and an earlier test may have left one.
        let kept = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Pack routine"))
        let before = kept.count
        XCTAssertGreaterThan(before, 0, "the routine isn't above the wall")

        XCTAssertTrue(tap(kept.firstMatch, until: app.navigationBars["Pack routine"], in: app), "it didn't open")
        let delete = app.buttons["Delete routine"]
        XCTAssertTrue(findByScrolling(delete, in: app), "there's no way to throw it away")
        let sure = app.buttons.matching(NSPredicate(format: "label == %@", "Delete")).firstMatch
        XCTAssertTrue(tap(delete, until: sure, in: app), "it doesn't ask first")
        sure.tap()
        XCTAssertTrue(wall.waitForExistence(timeout: Self.uiTimeout), "deleting it didn't come back to Practice")
        let fewer = expectation(for: NSPredicate { _, _ in kept.count == before - 1 }, evaluatedWith: nil)
        wait(for: [fewer], timeout: Self.uiTimeout)
    }

    // MARK: - Steps

    @MainActor
    private func launchSent() -> XCUIApplication {
        launchApp(extraArguments: [UITestHooks.receiveRoutinePackArgument,
                                   UITestHooks.planArgument, UITestHooks.planFree])
    }

    /// Reads the preview, adds the routine and answers the message with `button`.
    @MainActor
    private func addTheRoutine(in app: XCUIApplication, then button: String) throws {
        let preview = app.navigationBars["Add this routine?"]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the file didn't open, or met the wall")
        XCTAssertFalse(app.staticTexts[UITestHooks.planWallHeadline].exists)
        // The word and not the number: `ReceivedRoutineHydrationTests` holds the tempo it goes with (ADR 0398).
        XCTAssertTrue(row("Pack drill. Target", in: app).waitForExistence(timeout: 1), "the drill isn't listed")
        XCTAssertTrue(row("Riff. Pack test", in: app).exists, "the loop isn't listed with its song")

        let added = app.alerts["Added"]
        XCTAssertTrue(tap(preview.buttons["Add"], until: added, in: app) || added.waitForExistence(timeout: 30),
                      "the routine never landed")
        let said = added.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "under Sent to you")).firstMatch
        XCTAssertTrue(said.exists, "it doesn't say where the routine is")
        for _ in 0..<3 where added.exists {
            added.buttons[button].tap()
            if waitForDisappearance(of: added, timeout: 3) { break }
        }
        XCTAssertFalse(added.exists, "the message never closed")
    }

    /// A block is one element, *<title>. <line under it>*, whether or not it's a button.
    @MainActor
    private func row(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
    }

    @MainActor
    private func text(beginning words: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
    }
}
