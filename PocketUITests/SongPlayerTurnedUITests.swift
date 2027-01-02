import XCTest

/// **The song player on a phone on its side** (ADR 0437): Back, the loops' button, and the transport are wholly on the
/// screen, whatever it's doing. They had gone off both ends of it with a loop playing, and on a first song's guide Back,
/// Play, Marker and Loop weren't there to press at all.
///
/// `SongPlayerRailTests` asks the same of every iPhone's size, without turning one. This turns one, with the camera's end
/// and the home indicator where they are. It leaves nothing behind: it saves no loop, and the seed puts its song back.
///
/// Two more need a real screen: the drawer shuts for a loop's ends, and the player stays as it is over a keyboard
/// (ADR 0438).
final class SongPlayerTurnedUITests: UITestCase {

    @MainActor
    func testALoopPlayingLeavesBackAndPlayOnTheScreen() {
        let app = openTurnedPlayer()
        assertOnTheScreen(["Back to library", "Loops and markers", "Play", "Marker", "Loop"], in: app, "as it opens")

        // From the drawer, as a player does it on its side. Playing, the speed bar has the command's row too.
        app.buttons["Loops and markers"].tap()
        let riff = app.buttons["Play Verse riff"]
        XCTAssertTrue(riff.waitForExistence(timeout: Self.uiTimeout), "no Verse riff in the drawer")
        riff.tap()
        // Stop the playhead: a screen redrawing every frame makes every query after this wait on it.
        let pause = app.buttons["Pause Verse riff"]
        if pause.waitForExistence(timeout: 2) { pause.tap() }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).tap()
        XCTAssertTrue(waitForDisappearance(of: riff), "a tap beside the drawer didn't shut it")
        XCTAssertTrue(app.buttons["speed-bar-set-command"].exists, "no command row with a loop on")
        assertOnTheScreen(["Back to library", "Loops and markers", "Play", "Snag", "Deactivate loop",
                           "speed-bar-set-command"], in: app, "with a loop on")

        // And the first tap of a new one, whose bar is beside the song's name. The song plays from here.
        app.buttons["Deactivate loop"].tap()
        app.buttons["Loop"].tap()
        XCTAssertTrue(app.buttons["Clear loop"].waitForExistence(timeout: Self.uiTimeout), "Loop didn't begin one")
        assertOnTheScreen(["Back to library", "Clear loop", "Pause", "Marker", "Loop"], in: app, "half way to a loop")
        app.buttons["Clear loop"].tap()
    }

    @MainActor
    func testTheFirstSongsGuideLeavesThemOnTheScreen() {
        let app = openTurnedPlayer(extraArguments: [UITestHooks.walkthroughArgument])
        let close = app.buttons["Close the guide"]
        XCTAssertTrue(close.waitForExistence(timeout: Self.uiTimeout), "the guide isn't there on its side")
        assertOnTheScreen(["Back to library", "Loops and markers", "Play", "Marker", "Loop", "Close the guide"],
                          in: app, "with the guide")

        // And at the next step, with a loop to save: its bar is beside the song's name by then.
        app.buttons["Play"].tap()
        app.buttons["Loop"].tap()
        XCTAssertTrue(app.buttons["Clear loop"].waitForExistence(timeout: Self.uiTimeout), "Loop didn't begin one")
        Thread.sleep(forTimeInterval: 2)    // a loop wider than the half-second floor (ADR 0199)
        app.buttons["Loop"].tap()
        let slowIt = app.staticTexts["Slow it down"]
        XCTAssertTrue(slowIt.waitForExistence(timeout: Self.uiTimeout), "closing the loop didn't move the guide on")
        app.buttons["Pause"].firstMatch.tap()
        assertOnTheScreen(["Back to library", "Play", "Marker", "Loop", "Save loop", "Close the guide"], in: app,
                          "at the guide's second step")
        app.buttons["Clear loop"].tap()
        close.tap()
        XCTAssertTrue(waitForDisappearance(of: close), "✕ did not close the guide")
    }

    /// The slider that moves a loop's ends is on its row in the drawer, and its A and B are on the waveform the drawer
    /// covers. It stayed open once, so there was nothing to drag until you shut it (ADR 0438).
    @MainActor
    func testMovingALoopsEndsShutsTheDrawer() {
        let app = openTurnedPlayer()
        app.buttons["Loops and markers"].tap()
        let slider = app.buttons["Adjust range for Verse riff"]
        XCTAssertTrue(slider.waitForExistence(timeout: Self.uiTimeout), "no Verse riff in the drawer")
        XCTAssertTrue(settled(slider), "the drawer is still sliding in")    // a tap too soon lands on the *A* beside it
        slider.tap()
        XCTAssertTrue(waitForDisappearance(of: slider), "the drawer is still over the waveform")
        let pause = app.buttons["Pause preview"]    // it plays as you move them, and every query would wait on that
        XCTAssertTrue(pause.waitForExistence(timeout: Self.uiTimeout), "the slider didn't bring A and B back")
        pause.tap()
        assertOnTheScreen(["Back to library", "Play preview", "Save loop changes", "Clear loop", "Play", "Snag",
                           "speed-bar-set-command"], in: app, "moving a loop's ends")

        let named = NSPredicate(format: "label BEGINSWITH %@", "Verse riff, ")
        let strip = app.descendants(matching: .any).matching(named).firstMatch
        XCTAssertTrue(strip.waitForExistence(timeout: Self.uiTimeout), "the strip doesn't say whose ends they are")
        let before = strip.label
        let waveform = app.descendants(matching: .any)["Waveform"].firstMatch
        let end = waveform.coordinate(withNormalizedOffset: CGVector(dx: Self.riffEnds, dy: 0.5))
        end.press(forDuration: 0.05, thenDragTo: waveform.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
        XCTAssertNotEqual(strip.label, before, "B didn't move")
        app.buttons["Clear loop"].tap()             // and the loop is as it was
    }

    /// Typing a speed brings a keyboard up, and the player goes by its own height. Were the keyboard to take some of it, the
    /// player would change its layout, and the field you're typing in would go with the old one (ADR 0438).
    @MainActor
    func testASpeedCanBeTypedEitherWayUp() {
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument])
        openSeededSong(in: app)
        typeASpeed("0.50", in: app, "upright")
        turn(app)
        typeASpeed("1.00", in: app, "on its side")
    }

    @MainActor
    private func typeASpeed(_ speed: String, in app: XCUIApplication, _ way: String) {
        let readout = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Playback speed ")).firstMatch
        let loop = app.buttons["Loop"].firstMatch, was = loop.frame
        readout.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "nowhere to type a speed, \(way)")
        // There's none if a Mac's own keyboard is joined to the simulator.
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        XCTAssertTrue(settled(field), "the field is still moving, \(way)")
        XCTAssertEqual(loop.frame, was, "the keyboard moved the player, \(way)")
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4) + speed)
        app.buttons["Set"].firstMatch.tap()
        XCTAssertTrue(waitForLabel("Playback speed \(speed) times", on: readout), "it's \(readout.label), \(way)")
    }

    // MARK: -

    /// Where the seeded riff ends, as a part of the song.
    private static let riffEnds = 0.47

    /// The seeded song, open, and the phone turned.
    @MainActor
    private func openTurnedPlayer(extraArguments: [String] = [], file: StaticString = #filePath,
                                  line: UInt = #line) -> XCUIApplication {
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument] + extraArguments, file: file, line: line)
        openSeededSong(in: app, file: file, line: line)
        turn(app, file: file, line: line)
        return app
    }

    @MainActor
    private func turn(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["Loops and markers"].waitForExistence(timeout: Self.uiTimeout),
                      "the song player didn't turn", file: file, line: line)
        // Until it has finished turning, everything on it is somewhere on the way.
        XCTAssertTrue(settled(app.windows.firstMatch), "the screen is still turning", file: file, line: line)
    }

    @MainActor
    private func assertOnTheScreen(_ buttons: [String], in app: XCUIApplication, _ doing: String,
                                   file: StaticString = #filePath, line: UInt = #line) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "turned, \(doing)"
        add(shot)
        let screen = app.windows.firstMatch.frame
        XCTAssertGreaterThan(screen.width, screen.height, "the phone isn't on its side", file: file, line: line)
        for name in buttons {
            let button = app.buttons[name].firstMatch
            guard button.waitForExistence(timeout: 2) else {
                XCTFail("no \(name), \(doing)", file: file, line: line)
                continue
            }
            XCTAssertTrue(screen.contains(button.frame),
                          "\(name) is off the screen, \(doing): \(button.frame) in \(screen)", file: file, line: line)
        }
    }
}
