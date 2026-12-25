import XCTest

/// **A widget tapped** (ADR 0396 D4): each opens its own place in place of whatever was there, asks first when that
/// would lose something, and leaves alone what's already open.
///
/// Each return from the background is a tapped widget (`-tapWidgetOnReturn`). The tuner's isn't tapped here: it asks
/// for the microphone, and the prompt would outlive the test.
final class WidgetTapUITests: UITestCase {

    @MainActor
    private func tapWidget(in app: XCUIApplication) { leaveAndComeBack(to: app) }

    @MainActor
    private func launch(tapping widget: String, and more: String...) -> XCUIApplication {
        launchApp(extraArguments: [UITestHooks.tapWidgetOnReturnArgument, widget] + more)
    }

    @MainActor
    private func openMetronome(in app: XCUIApplication) {
        let card = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(scrollIntoView(card, in: app), "Metronome tile not reachable by scrolling")
        XCTAssertTrue(tap(card, until: app.buttons["Start"], in: app), "the metronome didn't open")
    }

    /// The tempo as the playing metronome says it, whatever the marking after it.
    @MainActor
    private func plays(_ bpm: Int, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "\(bpm) beats per minute")).firstMatch
    }

    /// Set to 93, played and left: the widget brings back 93, clicking, where Home's tile would open at 90, stopped.
    @MainActor
    func testTheMetronomesWidgetStartsTheClickItLastPlayed() {
        let app = launch(tapping: "metronome")
        openMetronome(in: app)
        for _ in 0..<3 { app.buttons["Increase tempo"].tap() }
        app.buttons["Start"].tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.uiTimeout), "the click didn't start")

        // Already there and playing: nothing starts again, and nothing stops.
        tapWidget(in: app)
        XCTAssertFalse(app.buttons["Start"].waitForExistence(timeout: 1), "the widget opened another metronome")
        XCTAssertTrue(app.buttons["Pause"].exists, "the widget stopped the click")

        app.buttons["Back"].tap()
        let home = app.navigationBars["Red Moon"]
        XCTAssertTrue(home.waitForExistence(timeout: Self.uiTimeout), "Back didn't go Home")
        tapWidget(in: app)
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.uiTimeout), "the click isn't going")
        XCTAssertTrue(plays(93, in: app).exists, "it isn't at the tempo last played")
    }

    /// Over a sheet with something typed in it, on another of Home's places. The sheet has to be gone before the
    /// Metronome can come up over Home, or iOS drops it.
    @MainActor
    func testAWidgetAsksBeforeItDropsWhatsBeingWritten() {
        let app = launch(tapping: "metronome")
        openNewExerciseSheet(in: app)
        let freeform = app.buttons["template.freeform"]
        XCTAssertTrue(findByScrolling(freeform, in: app), "Your own practice isn't in the template list")
        freeform.tap()
        let placeholder = NSPredicate(format: "placeholderValue == %@", "What are you practising?")
        let words = app.descendants(matching: .any).matching(placeholder).firstMatch
        XCTAssertTrue(words.waitForExistence(timeout: Self.uiTimeout), "nowhere to write the exercise")
        words.tap()
        words.typeText("Under a widget")

        tapWidget(in: app)
        let question = app.alerts["Leave without saving?"]
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "nothing asked")
        question.buttons["Keep editing"].tap()
        XCTAssertTrue(waitForDisappearance(of: question), "the question didn't go")
        // By its words: a field stops answering to its placeholder once it holds some.
        let written = NSPredicate(format: "value == %@", "Under a widget")
        XCTAssertTrue(app.descendants(matching: .any).matching(written).firstMatch
            .waitForExistence(timeout: Self.uiTimeout), "staying lost what was written")

        tapWidget(in: app)
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "nothing asked the second time")
        question.buttons["Leave"].tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.uiTimeout), "the click isn't going")
        XCTAssertTrue(app.buttons["Back"].isHittable, "something is over the metronome")
        app.buttons["Back"].tap()
        XCTAssertTrue(app.navigationBars["Red Moon"].waitForExistence(timeout: Self.uiTimeout),
                      "Home isn't under the metronome")
    }

    /// A sheet of Red Moon's own is waiting for an answer. It stays, and the tap is spent: no click starts behind it, or by
    /// itself once it has gone. Home's tile still opens the metronome.
    @MainActor
    func testAWidgetLeavesAQuestionOfRedMoonsOwnAlone() {
        let app = launch(tapping: "metronome", and: UITestHooks.receiveToolkitArgument, "chord")
        let preview = app.navigationBars["Add this chord?"]
        XCTAssertTrue(preview.waitForExistence(timeout: Self.seedingTimeout), "the chord never arrived")
        tapWidget(in: app)
        XCTAssertTrue(preview.waitForExistence(timeout: Self.uiTimeout), "the widget closed the question")
        preview.buttons["Cancel"].tap()     // at once: a tap waits some seconds for Home to be clear
        XCTAssertTrue(waitForDisappearance(of: preview), "it didn't close")
        XCTAssertFalse(app.buttons["Pause"].waitForExistence(timeout: 6), "a click started by itself")
        openMetronome(in: app)
    }

    /// The song practised last. Playing already, it plays on; left, it opens again.
    @MainActor
    func testTheSongsWidgetOpensTheSongAndLeavesItPlaying() {
        let app = launch(tapping: "song", and: UITestHooks.namingPieceArgument)
        openSeededSong(in: app)
        app.buttons["Play"].firstMatch.tap()
        let pause = app.buttons["Pause"].firstMatch
        XCTAssertTrue(pause.waitForExistence(timeout: Self.uiTimeout), "the song didn't play")
        tapWidget(in: app)
        XCTAssertTrue(pause.waitForExistence(timeout: Self.uiTimeout), "the widget stopped the song it opens")
        XCTAssertFalse(app.buttons["Play"].waitForExistence(timeout: 1), "the widget opened the song again")

        // Under a metronome opened from its tempo, it comes forward.
        let tempo = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label ENDSWITH %@", " beats per minute")).firstMatch
        XCTAssertTrue(tempo.waitForExistence(timeout: Self.uiTimeout), "the song shows no tempo")
        tempo.press(forDuration: 0.8)
        let carry = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", "to the metronome")).firstMatch
        XCTAssertTrue(carry.waitForExistence(timeout: Self.uiTimeout), "holding the tempo offered nothing")
        let increase = app.buttons["Increase tempo"]
        XCTAssertTrue(tap(carry, until: increase, in: app), "the metronome didn't open")
        tapWidget(in: app)
        XCTAssertTrue(waitForDisappearance(of: increase), "the metronome stayed over the song")
        XCTAssertTrue(songPlayerIsReady(in: app), "the song isn't there")

        app.buttons["Back to library"].tap()
        XCTAssertTrue(app.navigationBars["Library"].waitForExistence(timeout: Self.uiTimeout), "Back didn't go")
        tapWidget(in: app)
        XCTAssertTrue(songPlayerIsReady(in: app), "the widget didn't open the song")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test")).firstMatch.exists,
                      "it opened another song")
    }

    // MARK: - The next reminder (ADR 0406)

    /// Its Start plays the routine over Home, and leaves it alone once it's going. Its page is the rest of the widget.
    @MainActor
    func testTheRemindersStartPlaysItsRoutine() {
        let app = launch(tapping: "start")
        tapWidget(in: app)
        // The tune-up question is only there if this simulator still asks it.
        let notNow = app.buttons["Not now"], skip = app.buttons["Skip to next block"]
        if notNow.waitForExistence(timeout: Self.uiTimeout) { notNow.tap() }
        XCTAssertTrue(skip.waitForExistence(timeout: Self.uiTimeout), "the routine isn't playing")
        tapWidget(in: app)
        let question = app.alerts["Leave this routine?"]
        XCTAssertFalse(question.waitForExistence(timeout: 2), "its own Start asked to leave it")
        XCTAssertTrue(skip.exists, "its own Start began it again")

        app.buttons["Close player"].tap()
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "✕ left without asking")
        question.buttons["Leave"].tap()
        XCTAssertTrue(waitForDisappearance(of: skip), "Leave didn't close the player")
        XCTAssertTrue(app.navigationBars["Red Moon"].waitForExistence(timeout: Self.uiTimeout), "Home isn't under it")
    }

    @MainActor
    func testTheRemindersWidgetOpensItsRoutine() {
        let app = launch(tapping: "routine")
        tapWidget(in: app)
        XCTAssertTrue(app.navigationBars["Morning Routine"].buttons["Edit"].waitForExistence(timeout: Self.uiTimeout),
                      "the routine's page didn't open")
        tapWidget(in: app)      // already there
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 1), "it asked about a page being read")
        XCTAssertTrue(app.navigationBars["Morning Routine"].exists, "it closed the page it opens")
    }

    /// With none set, it opens Practice. A routine played from its card there is over Practice already, and has to go first.
    @MainActor
    func testTheRemindersWidgetWithNoneSetOpensPractice() {
        let app = launch(tapping: "practice")
        tapWidget(in: app)
        let practice = app.navigationBars["Practice"], play = app.buttons["Play Morning Routine"]
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout), "Practice didn't open")
        XCTAssertTrue(scrollIntoView(play, in: app), "the starter routine's card isn't there")
        play.tap()
        let notNow = app.buttons["Not now"], skip = app.buttons["Skip to next block"]
        if notNow.waitForExistence(timeout: 3) { notNow.tap() }
        XCTAssertTrue(skip.waitForExistence(timeout: Self.uiTimeout), "the routine isn't playing")

        tapWidget(in: app)
        let question = app.alerts["Leave this routine?"]
        XCTAssertTrue(question.waitForExistence(timeout: Self.uiTimeout), "nothing asked")
        question.buttons["Leave"].tap()
        XCTAssertTrue(waitForDisappearance(of: skip), "the routine is still playing over Practice")
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout), "Practice isn't there")
        XCTAssertTrue(play.waitForExistence(timeout: Self.uiTimeout) && play.isHittable, "something is over Practice")
    }

    /// The widget can have been drawn before the plan ended, so Start meets the wall here too.
    @MainActor
    func testWithoutThePlanStartMeetsTheWall() {
        let app = launch(tapping: "start", and: UITestHooks.planArgument, UITestHooks.planFree)
        tapWidget(in: app)
        let wall = app.staticTexts[UITestHooks.planWallHeadline]
        XCTAssertTrue(wall.waitForExistence(timeout: Self.uiTimeout), "no wall")
        XCTAssertFalse(app.buttons["Skip to next block"].exists, "the routine played without the plan")
        app.buttons["Not now"].tap()
        XCTAssertTrue(waitForDisappearance(of: wall), "Not now didn't close the wall")
        XCTAssertTrue(app.navigationBars["Red Moon"].waitForExistence(timeout: Self.uiTimeout), "Home isn't under it")
    }

    // MARK: - The click started outside (ADR 0405)

    /// Pressed on the Home Screen, with Red Moon left at its own Home: the Metronome comes up with it, going. Left on
    /// another screen, that screen stays, and the Metronome has it when it's opened.
    @MainActor
    func testAClickStartedOutsideIsOnTheMetronomeWhenRedMoonOpens() {
        let app = launchApp(extraArguments: [UITestHooks.startClickOutsideArgument, "leaving"])
        leaveAndComeBack(to: app)
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.uiTimeout), "nothing shows the click")
        app.buttons["Back"].tap()
        XCTAssertTrue(app.navigationBars["Red Moon"].waitForExistence(timeout: Self.uiTimeout), "Back didn't go Home")
        openMetronome(in: app)
        XCTAssertTrue(app.buttons["Start"].exists, "Back left the click going")
        app.buttons["Back"].tap()

        let toolkit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Toolkit,")).firstMatch
        XCTAssertTrue(scrollIntoView(toolkit, in: app), "Toolkit tile not reachable by scrolling")
        XCTAssertTrue(tap(toolkit, until: app.navigationBars["Toolkit"], in: app), "the Toolkit didn't open")
        leaveAndComeBack(to: app)
        XCTAssertFalse(app.buttons["Pause"].waitForExistence(timeout: 2), "the Metronome took the Toolkit's place")
        XCTAssertTrue(app.navigationBars["Toolkit"].exists, "the Toolkit has gone")
        app.navigationBars["Toolkit"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Red Moon"].waitForExistence(timeout: Self.uiTimeout), "Back didn't go Home")
        let card = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(scrollIntoView(card, in: app), "Metronome tile not reachable by scrolling")
        XCTAssertTrue(tap(card, until: app.buttons["Pause"], in: app), "it opened without the click that's going")
    }

    /// Red Moon was closed when it was pressed, and had no screen until now.
    @MainActor
    func testAClickThatStartedRedMoonIsOnTheMetronomeWhenItOpens() {
        // Not `launchApp`: it waits for a marker on Home, which the Metronome covers.
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += [UITestHooks.launchArgument, UITestHooks.startClickOutsideArgument, "launch"]
        app.launch()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.seedingTimeout), "nothing shows the click")
    }

    /// A cold launch: the tap comes before there's a screen to act on it.
    @MainActor
    func testAWidgetTappedWithTheAppClosedOpensItsPlace() {
        // Not `launchApp`: it waits for a marker on Home, which the Metronome covers.
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += [UITestHooks.launchArgument, UITestHooks.tapWidgetArgument, "metronome"]
        app.launch()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.seedingTimeout), "the click isn't going")
    }
}
