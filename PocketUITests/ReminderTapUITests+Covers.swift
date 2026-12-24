import XCTest

/// **A reminder over what isn't in Home's stack** (ADR 0387): a phone's Metronome, a song shared from another app,
/// a page inside a sheet, and the routine player before its first block. Each was a way for the tap to show nothing,
/// or to drop work, that the first tests didn't reach.
extension ReminderTapUITests {

    @MainActor
    private func openMetronome(in app: XCUIApplication) {
        let tile = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(scrollIntoView(tile, in: app), "no Metronome on Home")
        XCTAssertTrue(tap(tile, until: app.buttons["Start"], in: app), "the Metronome didn't open")
    }

    /// The first routine, with nothing over it.
    @MainActor
    private func assertFirstRoutineIsInFront(in app: XCUIApplication, _ message: String,
                                             file: StaticString = #filePath, line: UInt = #line) {
        let edit = app.navigationBars[Self.first].buttons["Edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: Self.uiTimeout), message, file: file, line: line)
        XCTAssertTrue(settled(edit) && edit.isHittable, "\(message): something is over it", file: file, line: line)
    }

    /// The Metronome is a cover over Home, so the routine used to open under it, out of sight.
    @MainActor
    func testAReminderClosesTheMetronome() {
        let app = launchWithReminders()
        openMetronome(in: app)
        tapReminder(in: app)
        assertFirstRoutineIsInFront(in: app, "the reminder's routine didn't come up over the Metronome")
        XCTAssertTrue(waitForDisappearance(of: app.buttons["Start"]), "the Metronome is still up")
    }

    /// With an exercise being made in it: the question, and *Leave* leaves.
    @MainActor
    func testAReminderAsksOverTheMetronome() {
        let app = launchWithReminders()
        openMetronome(in: app)
        XCTAssertTrue(tap(app.buttons["Presets"], until: app.navigationBars["Presets"], in: app),
                      "Presets didn't open")
        app.buttons["Save as exercise…"].tap()
        // The last type in the list, so it isn't drawn until it's scrolled to.
        let freeform = app.buttons["template.freeform"]
        XCTAssertTrue(findByScrolling(freeform, in: app), "Your own practice isn't in the template list")
        freeform.tap()
        let placeholder = NSPredicate(format: "placeholderValue == %@", "What are you practising?")
        let words = app.descendants(matching: .any).matching(placeholder).firstMatch
        XCTAssertTrue(words.waitForExistence(timeout: Self.uiTimeout), "nowhere to write the exercise")
        words.tap()
        words.typeText("Under a reminder")

        tapReminder(in: app)
        let question = app.alerts["Leave without saving?"]
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "nothing asked over the Metronome")
        XCTAssertTrue(question.staticTexts["This exercise won’t be kept."].exists, "it doesn't say what's lost")
        question.buttons["Leave"].tap()
        assertFirstRoutineIsInFront(in: app, "Leave didn't open the reminder's routine")
        XCTAssertFalse(words.exists, "the exercise is still being made")
    }

    /// Edit loop opens pages of its own. The edit is still there while one is up, and so is the question.
    @MainActor
    func testAReminderAsksFromAPageInsideASheet() {
        let app = launchWithReminders(and: UITestHooks.namingPieceArgument)
        openSeededSong(in: app)
        let sheet = app.navigationBars["Edit loop"]
        let loop = app.buttons["Play Verse riff"]
        XCTAssertTrue(loop.waitForExistence(timeout: Self.uiTimeout), "no Verse riff row")
        XCTAssertTrue(hold(loop, opening: sheet), "holding the loop didn't open Edit loop")
        let name = app.textFields["Loop name"]
        name.tap()
        name.typeText(" two")
        dismissKeyboard(in: app)
        let colour = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Colour")).firstMatch
        XCTAssertTrue(scrollIntoReach(colour, in: app), "no Colour row")
        let page = app.navigationBars["Colour"]
        XCTAssertTrue(tap(colour, until: page, in: app), "Colour didn't open")

        // The sheet's swipe is held there too (ADR 0343 D3).
        page.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)),
                   withVelocity: .fast, thenHoldForDuration: 0)
        XCTAssertFalse(waitForDisappearance(of: page, timeout: 2), "a swipe on Colour dropped the edit")

        tapReminder(in: app)
        let question = app.alerts["Leave without saving?"]
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "nothing asked from a page in the sheet")
        XCTAssertTrue(question.staticTexts["Your changes won’t be kept."].exists, "it doesn't say what's lost")
        question.buttons["Keep editing"].tap()
        XCTAssertTrue(waitForDisappearance(of: question), "the question didn't go")

        // And after going back to the page the edit was made on.
        page.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: Self.uiTimeout), "Back didn't go to Edit loop")
        tapReminder(in: app)
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "nothing asked once back from the page")
        question.buttons["Leave"].tap()
        XCTAssertTrue(app.navigationBars[Self.second].waitForExistence(timeout: Self.uiTimeout),
                      "Leave didn't open the reminder's routine")
    }

    /// Just after starting it is a likely moment for the routine's own reminder, and nothing has begun to ask
    /// about. It used to close the player.
    @MainActor
    func testItsOwnReminderLeavesTheTuneUpQuestionUp() {
        let app = launchWithReminders()
        openRoutineLibrary(in: app)
        // From the row's own button: started from its page, the page beneath says which routine it is too.
        let play = app.buttons["Play \(Self.first)"].firstMatch
        XCTAssertTrue(findByScrolling(play, in: app), "no button to play the first routine")
        let notNow = app.buttons["Not now"]
        XCTAssertTrue(tap(play, until: notNow, in: app), "the routine didn't ask about tuning")
        assertItsOwnReminderChangesNothing(notNow, in: app)
    }

    /// A shared song, opened from its *Added* alert, stands over everything, Home included (ADR 0273 D3).
    @MainActor
    func testAReminderClosesASharedSong() {
        let app = launchWithReminders(and: UITestHooks.receiveSharedAudioOnReturnArgument)
        leaveHome(in: app)
        // The first return brings a song from another app as well as the first reminder.
        tapReminder(in: app)
        let added = app.alerts["Added"]
        XCTAssertTrue(added.waitForExistence(timeout: 30), "the shared song said nothing")
        let song = app.buttons["Back to library"]
        XCTAssertTrue(tap(added.buttons["Open"], until: song, in: app), "Open didn't show the song")

        tapReminder(in: app)
        assertSecondRoutineOpens(in: app, "the second reminder's routine didn't open")
        XCTAssertTrue(waitForDisappearance(of: song), "the shared song is still over the routine")
        XCTAssertTrue(app.navigationBars[Self.second].buttons["Edit"].isHittable, "something is over the routine")
    }

    /// Off Home, so that the song lands with an alert and doesn't open by itself.
    @MainActor
    private func leaveHome(in app: XCUIApplication) {
        let practice = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(tap(practice, until: app.navigationBars["Practice"], in: app), "Practice didn't open")
    }
}
