import XCTest

/// A routine as a link (ADR 0392), both ways: the address in `PracticeLinkFixture` opens on the same door a file does
/// and lands the same routine, and *Send this routine* offers **Link | File**.
extension RoutineSendUITests {

    @MainActor
    func testALinkLandsTheRoutineItHolds() throws {
        let app = launchApp(extraArguments: [UITestHooks.openPracticeLinkArgument, PracticeLinkFixture.routine])
        try receiveRoutine(in: app)
        try openReceivedRoutine(in: app)
        // One element, "<title>. <subtitle>": a bound loop block names its loop and its song.
        let riff = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Riff. Pack test")).firstMatch
        XCTAssertTrue(riff.waitForExistence(timeout: Self.uiTimeout), "the loop's block came without its loop")
    }

    /// A chat app that cut the end off: it says what happened and what to do, and lands nothing.
    @MainActor
    func testALinkThatWasCutSaysSo() throws {
        let cut = String(PracticeLinkFixture.routine.dropLast(40))
        let app = launchApp(extraArguments: [UITestHooks.openPracticeLinkArgument, cut])
        let alert = app.alerts["Couldn’t open that link"]
        XCTAssertTrue(alert.waitForExistence(timeout: 30), "nothing was said")
        XCTAssertTrue(alert.staticTexts["Part of this link is missing. Ask them to send it again."].exists)
        XCTAssertFalse(app.navigationBars["Add this routine?"].exists)
        alert.buttons["OK"].tap()
        XCTAssertTrue(waitForDisappearance(of: alert))
    }

    /// A routine that plays a song, with *Include the songs* on. The song has no audio here (it arrived without), and goes
    /// anyway: nothing sent needs it (ADR 0355 D3).
    @MainActor
    func testARoutineGoesAsALink() throws {
        let app = launchApp(extraArguments: [UITestHooks.receiveRoutinePackArgument])
        let screen = try openSendScreen(in: app)
        let link = app.buttons["Link"], file = app.buttons["File"]
        XCTAssertTrue(link.waitForExistence(timeout: Self.uiTimeout), "there's no choice of a link")
        XCTAssertTrue(link.isSelected, "Link isn't what's lit when it opens")
        XCTAssertFalse(file.isSelected)
        let said = NSPredicate(format: "label BEGINSWITH %@", "The routine is packed inside the link itself")
        XCTAssertTrue(app.staticTexts.matching(said).firstMatch.exists, "nothing says what a link is")
        keepShot("send-routine-link", of: app)
        let include = app.switches["Include the songs"]
        XCTAssertTrue(include.exists, "the send screen has no Include the songs")
        XCTAssertEqual(include.value as? String, "1", "Include the songs isn't on by default")
        XCTAssertTrue(findByScrolling(app.staticTexts["The songs’ audio files"], in: app),
                      "the send screen doesn't say the audio stays")
        screen.buttons["Send…"].tap()
        assertShareSheetOpens(showing: NSPredicate(format: "label CONTAINS %@", "Pack routine"), in: app)
    }

    @MainActor
    func testARoutineStillGoesAsAFile() throws {
        let app = launchApp(extraArguments: [UITestHooks.receiveRoutinePackArgument])
        let screen = try openSendScreen(in: app)
        let file = app.buttons["File"]
        XCTAssertTrue(file.waitForExistence(timeout: Self.uiTimeout), "there's no choice of a file")
        file.tap()
        XCTAssertTrue(file.isSelected, "File isn't lit once it's tapped")
        XCTAssertFalse(app.buttons["Link"].isSelected)
        keepShot("send-routine-file", of: app)
        screen.buttons["Send…"].tap()
        // Named for the routine, as every `.redmoonpractice` is.
        assertShareSheetOpens(showing: NSPredicate(format: "label == %@", "Pack-routine"), in: app)
    }

    // MARK: - Steps

    /// Receives *Pack routine*, opens it, and opens *Send this routine* on it.
    @MainActor
    private func openSendScreen(in app: XCUIApplication) throws -> XCUIElement {
        try receiveRoutine(in: app)
        try openReceivedRoutine(in: app)
        let send = app.navigationBars.buttons["Send this routine"]
        XCTAssertTrue(send.waitForExistence(timeout: Self.uiTimeout), "the routine has no Send this routine")
        let screen = app.navigationBars["Send this routine"]
        XCTAssertTrue(tap(send, until: screen, in: app), "the send screen didn't open")
        return screen
    }

    @MainActor
    private func keepShot(_ name: String, of app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
