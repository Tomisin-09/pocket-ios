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
