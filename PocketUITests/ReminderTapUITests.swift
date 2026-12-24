import XCTest

/// **A reminder tapped with something already open** (ADR 0186 D6, ADR 0387). Its routine opens in place of
/// what's there, unless that would lose something: then it asks, in the words that screen's own way out uses.
///
/// Each return from the background is a tapped reminder (`-tapReminderOnReturn`): *Morning Routine*'s first, and
/// *Puzzles routine*'s every time after.
final class ReminderTapUITests: UITestCase {

    static let first = "Morning Routine"
    static let second = "Puzzles routine"

    @MainActor
    func launchWithReminders(and more: String...) -> XCUIApplication {
        launchApp(extraArguments: [UITestHooks.tapReminderOnReturnArgument, UITestHooks.puzzlesRoutineArgument] + more)
    }

    @MainActor
    func tapReminder(in app: XCUIApplication) {
        XCUIDevice.shared.press(.home)
        app.activate()
    }

    /// The first reminder's routine, opened from Home.
    @MainActor
    func launchOnFirstRoutine() -> XCUIApplication {
        let app = launchWithReminders()
        tapReminder(in: app)
        XCTAssertTrue(app.navigationBars[Self.first].waitForExistence(timeout: Self.uiTimeout),
                      "the first reminder's routine didn't open")
        return app
    }

    @MainActor
    func assertSecondRoutineOpens(in app: XCUIApplication, _ message: String,
                                  file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.navigationBars[Self.second].waitForExistence(timeout: Self.uiTimeout), message,
                      file: file, line: line)
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars[Self.first]),
                      "the first routine is still open", file: file, line: line)
    }

    /// The first routine, opened the way most people open one: Practice, Routines, its row. What's open there is
    /// on Home's path, which a reminder clears.
    @MainActor
    func openRoutineLibrary(in app: XCUIApplication) {
        let practice = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout), "no Practice on Home")
        XCTAssertTrue(tap(practice, until: app.navigationBars["Practice"], in: app), "Practice didn't open")
        openPracticeLibrary("Routines", in: app)
    }

    @MainActor
    func openFirstRoutineFromLibrary(in app: XCUIApplication) {
        openRoutineLibrary(in: app)
        let name = app.staticTexts[Self.first].firstMatch
        XCTAssertTrue(findByScrolling(name, in: app), "no seeded routine to open")
        XCTAssertTrue(tap(name, until: app.navigationBars[Self.first].buttons["Edit"], in: app),
                      "the routine didn't open")
    }

    /// Its own reminder comes while you're in it: nothing asks, and nothing moves.
    @MainActor
    func assertItsOwnReminderChangesNothing(_ still: XCUIElement, in app: XCUIApplication,
                                            file: StaticString = #filePath, line: UInt = #line) {
        tapReminder(in: app)
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 2), "its own reminder asked to leave it",
                       file: file, line: line)
        XCTAssertTrue(still.exists, "its own reminder closed it", file: file, line: line)
    }

    // MARK: - Nothing to lose

    @MainActor
    func testASecondReminderOpensItsOwnRoutine() {
        let app = launchOnFirstRoutine()
        tapReminder(in: app)
        assertSecondRoutineOpens(in: app, "the second reminder left the first one's routine open")
        // One step from Home, as the first was.
        app.navigationBars[Self.second].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["Red Moon"].waitForExistence(timeout: Self.uiTimeout),
                      "Back from the second routine didn't go Home")
    }

    /// With one of the first routine's blocks open on top of it.
    @MainActor
    func testASecondReminderOpensOverABlockOfTheFirst() {
        let app = launchOnFirstRoutine()
        let block = app.cells.containing(.staticText, identifier: "Alternate Picking").firstMatch
        XCTAssertTrue(findByScrolling(block, in: app), "no block to open")
        block.tap()
        XCTAssertTrue(app.navigationBars["Alternate Picking"].waitForExistence(timeout: Self.uiTimeout),
                      "the block didn't open")
        tapReminder(in: app)
        assertSecondRoutineOpens(in: app, "the second reminder didn't open over a block")
        XCTAssertFalse(app.navigationBars["Alternate Picking"].exists, "the first routine's block is still open")

        // Its own reminder again, with one of its blocks open: back to the routine.
        let own = app.cells.containing(.staticText, identifier: "Puzzles test").firstMatch
        XCTAssertTrue(findByScrolling(own, in: app), "the second routine has no block to open")
        own.tap()
        XCTAssertTrue(app.navigationBars["Puzzles test"].waitForExistence(timeout: Self.uiTimeout),
                      "the second routine's block didn't open")
        tapReminder(in: app)
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["Puzzles test"]),
                      "its own reminder left a block over the routine")
        XCTAssertTrue(app.navigationBars[Self.second].exists, "its own reminder didn't come back to it")
    }

    /// And with a sheet up over that block.
    @MainActor
    func testASecondReminderOpensOverASheetOnABlock() {
        let app = launchOnFirstRoutine()
        let block = app.cells.containing(.staticText, identifier: "Alternate Picking").firstMatch
        XCTAssertTrue(findByScrolling(block, in: app), "no block to open")
        block.tap()
        let details = app.navigationBars["Alternate Picking"].buttons["Exercise details"]
        XCTAssertTrue(details.waitForExistence(timeout: Self.uiTimeout), "the block didn't open")
        details.tap()
        let sheet = app.navigationBars["Exercise details"]
        XCTAssertTrue(sheet.waitForExistence(timeout: Self.uiTimeout), "no details over the block")
        keepScreenshot("details-over-a-block")
        tapReminder(in: app)
        assertSecondRoutineOpens(in: app, "the second reminder didn't open over a sheet on a block")
        XCTAssertTrue(waitForDisappearance(of: sheet), "the block's sheet is still up")
        XCTAssertTrue(app.navigationBars[Self.second].buttons["Edit"].isHittable, "something is over the routine")
        keepScreenshot("second-routine-after-a-sheet")
    }

    // MARK: - Something to lose

    @MainActor
    func testAReminderAsksBeforeItDropsAnEdit() {
        let app = launchWithReminders()
        openFirstRoutineFromLibrary(in: app)
        app.navigationBars[Self.first].buttons["Edit"].tap()
        let field = app.descendants(matching: .any)
            .matching(identifier: UITestHooks.routineDescriptionField).firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "no Description field in edit mode")
        field.tap()
        let words = "kept\(Int.random(in: 100_000...999_999))"
        field.typeText(words)
        assertItsOwnReminderChangesNothing(app.navigationBars[Self.first].buttons["Save"], in: app)

        tapReminder(in: app)
        let question = app.alerts["Leave without saving?"]
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "the reminder didn't ask")
        XCTAssertTrue(question.staticTexts["Your changes won’t be kept."].exists, "it doesn't say what's lost")
        question.buttons["Keep editing"].tap()
        XCTAssertTrue(waitForDisappearance(of: question), "the question didn't go")
        XCTAssertTrue(app.navigationBars[Self.first].buttons["Save"].exists, "staying left edit mode")
        XCTAssertTrue((field.value as? String ?? "").contains(words), "staying lost what was typed")

        tapReminder(in: app)
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "it didn't ask again")
        question.buttons["Leave"].tap()
        assertSecondRoutineOpens(in: app, "Leave didn't open the second reminder's routine")
    }

    /// A sheet is over the edit, so the question has to stand over the sheet.
    @MainActor
    func testAReminderAsksOverASheet() {
        let app = launchOnFirstRoutine()
        app.navigationBars[Self.first].buttons["Edit"].tap()
        let add = app.buttons["Add exercise, loop or song"]
        XCTAssertTrue(findByScrolling(add, in: app), "no way to add a block")
        add.tap()
        let picker = app.navigationBars["Add to routine"]
        XCTAssertTrue(picker.waitForExistence(timeout: Self.uiTimeout), "the picker didn't open")

        tapReminder(in: app)
        let question = app.alerts["Leave without saving?"]
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "nothing asked over the picker")
        keepScreenshot("reminder-asks-over-a-sheet")
        question.buttons["Leave"].tap()
        assertSecondRoutineOpens(in: app, "Leave didn't open the second reminder's routine")
        XCTAssertFalse(picker.exists, "the first routine's picker is still up")
    }

    /// A sheet with work of its own, over a drill that's running: a reminder comes at the time you practise.
    @MainActor
    func testAReminderAsksBeforeItDropsANote() throws {
        let app = launchWithReminders()
        try openExercisesFromHome(in: app)
        let drill = app.cells.containing(.staticText, identifier: "Alternate Picking").firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded exercise to write over")
        drill.tap()
        let start = app.buttons["Start training routine"]
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "no Start on the run screen")
        start.tap()
        let quickNote = app.buttons["Write a quick journal note"]
        XCTAssertTrue(quickNote.waitForExistence(timeout: Self.uiTimeout), "no quick note on the running screen")
        quickNote.tap()
        let field = composerField(in: app)
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "the note has no field")
        field.tap()
        field.typeText("Under a reminder")

        tapReminder(in: app)
        let question = app.alerts["Leave without saving?"]
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "the reminder dropped the note")
        XCTAssertTrue(question.staticTexts["What you’ve written won’t be kept."].exists, "it doesn't say what's lost")
        keepScreenshot("reminder-asks-over-a-note")
        question.buttons["Leave"].tap()
        XCTAssertTrue(app.navigationBars[Self.first].waitForExistence(timeout: Self.uiTimeout),
                      "Leave didn't open the reminder's routine")
        XCTAssertFalse(app.navigationBars["Quick note"].exists, "the note is still up")

        // The note went, and so did its question.
        tapReminder(in: app)
        assertSecondRoutineOpens(in: app, "the note left behind still holds the next reminder")
    }

    /// The tab writer, reached from Home: the reminder is the first one, and nothing about routines is open.
    @MainActor
    func testAReminderAsksBeforeItDropsATab() {
        let app = launchWithReminders()
        let toolkit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Toolkit")).firstMatch
        let myTabs = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "My tabs")).firstMatch
        XCTAssertTrue(tap(toolkit, until: myTabs, in: app), "Toolkit didn't open")
        XCTAssertTrue(tap(myTabs, until: app.navigationBars["My tabs"], in: app), "My tabs didn't open")
        let writer = app.navigationBars["New tab"]
        XCTAssertTrue(tap(app.navigationBars["My tabs"].buttons["New tab"], until: writer, in: app),
                      "the writer didn't open")
        let title = app.textFields["tab.title"]
        title.tap()
        title.typeText("Under a reminder")

        tapReminder(in: app)
        let question = app.alerts["Leave without saving?"]
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "the reminder dropped the tab")
        XCTAssertTrue(question.staticTexts["This tab won’t be kept."].exists, "it doesn't say what's lost")
        question.buttons["Keep editing"].tap()
        XCTAssertTrue(waitForDisappearance(of: question), "the question didn't go")
        XCTAssertEqual(title.value as? String, "Under a reminder", "staying lost the tab")
    }

    /// A routine being played asks what its own ✕ asks (ADR 0272).
    @MainActor
    func testAReminderAsksBeforeItEndsARoutine() {
        let app = launchWithReminders()
        openFirstRoutineFromLibrary(in: app)
        app.buttons["Start routine"].tap()
        let notNow = app.buttons["Not now"]
        if notNow.waitForExistence(timeout: 3) { notNow.tap() }
        let skip = app.buttons["Skip to next block"]
        XCTAssertTrue(skip.waitForExistence(timeout: Self.uiTimeout), "the routine player never opened")
        assertItsOwnReminderChangesNothing(skip, in: app)

        tapReminder(in: app)
        let question = app.alerts["Leave this routine?"]
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "the reminder ended the routine")
        keepScreenshot("reminder-asks-over-a-routine")
        question.buttons["Keep practising"].tap()
        XCTAssertTrue(waitForDisappearance(of: question), "the question didn't go")
        XCTAssertTrue(skip.exists, "staying ended the routine")

        // With a note open over it, the question is about both.
        app.buttons["Write a quick journal note"].tap()
        let field = composerField(in: app)
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "the note has no field")
        field.tap()
        field.typeText("Under a reminder")
        tapReminder(in: app)
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "the question didn't say the routine ends")
        for loss in ["What you’ve written won’t be kept.", "stay in your practice log."] {
            let said = question.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", loss)).firstMatch
            XCTAssertTrue(said.exists, "the question doesn't say: \(loss)")
        }
        keepScreenshot("reminder-asks-over-a-note-in-a-routine")
        question.buttons["Leave"].tap()
        XCTAssertTrue(waitForDisappearance(of: skip), "Leave didn't close the player")
        assertSecondRoutineOpens(in: app, "Leave didn't open the second reminder's routine")
    }
}
