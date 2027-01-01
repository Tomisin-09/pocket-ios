import XCTest

/// **The song player on a phone on its side** (ADR 0437): Back, the loops' button, and the transport are wholly on the
/// screen, whatever it's doing. They had gone off both ends of it with a loop playing, and on a first song's guide Back,
/// Play, Marker and Loop weren't there to press at all.
///
/// `SongPlayerRailTests` asks the same of every iPhone's size, without turning one. This turns one, with the camera's end
/// and the home indicator where they are. It leaves nothing behind: it saves no loop, and the seed puts its song back.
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

    // MARK: -

    /// The seeded song, open, and the phone turned.
    @MainActor
    private func openTurnedPlayer(extraArguments: [String] = [], file: StaticString = #filePath,
                                  line: UInt = #line) -> XCUIApplication {
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument] + extraArguments, file: file, line: line)
        openSeededSong(in: app, file: file, line: line)
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["Loops and markers"].waitForExistence(timeout: Self.uiTimeout),
                      "the song player didn't turn", file: file, line: line)
        // Until it has finished turning, everything on it is somewhere on the way.
        XCTAssertTrue(settled(app.windows.firstMatch), "the screen is still turning", file: file, line: line)
        return app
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
