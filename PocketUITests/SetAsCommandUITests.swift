import XCTest

/// **Set as command** on the song player (ADR 0359 D3, D4). Which way a command moves, what the toast says
/// and what Undo puts back are unit-tested (`SetAsCommandTests`), and the line's look was checked by eye.
/// What only a driven run shows is the wiring: that the line is there once a loop runs, that its capsule
/// writes the playing speed through the model, and that the toast's **Undo** puts the old command back on
/// the same screen.
///
/// The way in is the naming seed (`-seedNamingPiece`). Its *Verse riff* comes back with the demo's tempos
/// on every launch, so it starts with no command and arms at full speed.
final class SetAsCommandUITests: UITestCase {

    /// The player loads the song's audio before it shows; generous, as the shoot's is.
    private let playerTimeout: TimeInterval = 90

    @MainActor
    func testSetAsCommandWritesThePlayingSpeedAndUndoPutsItBack() {
        let app = openVerseRiff()

        // The chip's one label: the command in words, or that there isn't one.
        let command = app.descendants(matching: .any).matching(NSPredicate(
            format: "label == %@ OR label MATCHES %@", "No command yet", "Command [0-9]+ percent")).firstMatch
        XCTAssertTrue(command.waitForExistence(timeout: Self.uiTimeout), "no command line with a loop running")
        XCTAssertEqual(command.label, "No command yet", "the seed's Verse riff arrived with a command")
        let set = app.buttons["speed-bar-set-command"]   // `SpeedBar.setCommandID`
        XCTAssertTrue(waitForLabel("Set 100% as command", on: set), "a loop with no command arms at full speed")

        // Half speed, and that's the command: the toast says it was the first, and the line is at it.
        app.buttons["0.50×"].tap()
        XCTAssertTrue(waitForLabel("Set 50% as command", on: set), "the capsule didn't follow the speed")
        set.tap()
        let toast = app.staticTexts["Command set to 50%"]
        XCTAssertTrue(toast.waitForExistence(timeout: Self.uiTimeout), "no toast after setting the command")
        XCTAssertTrue(app.staticTexts["Verse riff · first command"].exists, "the toast didn't say it was the first")
        XCTAssertTrue(waitForLabel("Command 50 percent", on: command), "the line didn't take the new command")
        let atCommand = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "At command"))
        XCTAssertTrue(atCommand.firstMatch.exists, "the line didn't say it was at the command")
        // Gone for VoiceOver too, which doesn't hit-test: the unseen copy holding the row's height is no
        // element at all, of any type.
        XCTAssertFalse(set.exists, "the capsule stayed once the speed was the command")
        let offer = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Set 50% as command"))
        XCTAssertFalse(offer.firstMatch.exists, "the capsule's unseen copy is in the accessibility tree")
        attach(app, named: "set-as-command-at-command")
        // Let it go, so the next Undo is the next toast's.
        XCTAssertTrue(waitForDisappearance(of: toast), "the toast never left")

        // Three-quarter speed, set it, and take it back. Undo first: the toast is on a clock.
        app.buttons["0.75×"].tap()
        XCTAssertTrue(waitForLabel("Set 75% as command", on: set), "the capsule didn't follow the speed")
        set.tap()
        let undo = app.buttons["Undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: Self.uiTimeout), "no Undo after setting the command")
        undo.tap()
        XCTAssertTrue(waitForLabel("Command 50 percent", on: command), "Undo didn't put the old command back")
        XCTAssertTrue(waitForLabel("Set 75% as command", on: set), "the capsule didn't come back with the undo")
    }

    // MARK: - The way in

    /// Song library ▸ the seeded song ▸ play *Verse riff* ▸ pause.
    @MainActor
    private func openVerseRiff(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument], file: file, line: line)

        let library = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Song library,")).firstMatch
        XCTAssertTrue(library.waitForExistence(timeout: Self.uiTimeout), "no Song library on Home",
                      file: file, line: line)
        XCTAssertTrue(tap(library, until: app.navigationBars["Library"], in: app), "the library didn't open",
                      file: file, line: line)

        let song = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test")).firstMatch
        XCTAssertTrue(song.waitForExistence(timeout: Self.uiTimeout), "the seeded song isn't in the library",
                      file: file, line: line)
        XCTAssertTrue(scrollIntoView(song, in: app), "the seeded song isn't reachable", file: file, line: line)
        song.tap()
        XCTAssertTrue(app.buttons["Back to library"].waitForExistence(timeout: playerTimeout),
                      "the song player never opened", file: file, line: line)

        let play = app.buttons["Play Verse riff"]
        XCTAssertTrue(play.waitForExistence(timeout: Self.uiTimeout), "no Verse riff row", file: file, line: line)
        play.tap()
        // Stop the playhead: a screen redrawing every frame makes every query after this wait on it.
        let pause = app.buttons["Pause Verse riff"]
        if pause.waitForExistence(timeout: 2) { pause.tap() }
        return app
    }

    @MainActor
    private func attach(_ app: XCUIApplication, named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
