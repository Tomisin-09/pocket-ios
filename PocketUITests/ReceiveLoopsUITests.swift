import XCTest

/// Loops somebody sends for a song the player already has (ADR 0395), driven from the file landing to the song in the
/// library. `-receiveSongPack` writes *Pack test* and opens it as a tapped file arrives, and `-receiveLoopsForMySong`
/// puts the player's own *Pack test* in first.
final class ReceiveLoopsUITests: UITestCase {

    /// Their recording is 8 seconds and the player's is 10, so the loops are checked by ear first. **Undo** takes back
    /// what landed and nothing else.
    @MainActor
    func testSentLoopsGoOnMySongAndCanBeTakenBack() throws {
        let app = arrive(UITestHooks.loopsForMySongArgument)
        XCTAssertTrue(says("You already have this song.", in: app), "it isn't recognised as the player's song")
        let lineUp = app.navigationBars["Check they line up"]
        XCTAssertTrue(tap(app.navigationBars["Add these loops?"].buttons["Next"], until: lineUp, in: app),
                      "Next didn't open the line-up")
        XCTAssertTrue(says("Tester’s recording is 0:08 long and yours is 0:10", in: app), "it doesn't say why")

        app.buttons["Later"].tap()
        XCTAssertTrue(app.staticTexts["0.1 seconds later"].waitForExistence(timeout: Self.uiTimeout),
                      "Later didn't move them")
        app.buttons["Later"].press(forDuration: 1.2)
        let moved = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", "seconds later")).firstMatch.label
        XCTAssertGreaterThan(Double(moved.prefix { $0 != " " }) ?? 0, 0.2, "holding it moved them no further: \(moved)")
        app.buttons["Play Riff"].tap()
        XCTAssertTrue(app.buttons["Stop"].waitForExistence(timeout: 15), "the player's recording never played")
        app.buttons["Stop"].tap()
        XCTAssertTrue(app.buttons["Play Riff"].waitForExistence(timeout: Self.uiTimeout), "it never stopped")

        let added = app.alerts["Added"]
        XCTAssertTrue(tap(lineUp.buttons["Add"], until: added, in: app) || added.waitForExistence(timeout: 30),
                      "the loops never landed")
        XCTAssertTrue(added.staticTexts["1 loop and 1 marker are on your Pack test."].exists, "it doesn't say where")
        close(added, with: "Undo")

        XCTAssertEqual(packTests(in: app), ["1 loop"], "Undo left something behind, or took the player's own")
    }

    /// One length, so there's nothing to check: they go straight on.
    @MainActor
    func testTheyGoStraightOnWhenTheLengthsMatch() throws {
        let app = arrive(UITestHooks.loopsForMySongSameLengthArgument)
        let bar = app.navigationBars["Add these loops?"]
        XCTAssertFalse(bar.buttons["Next"].exists, "there's nothing to line up")
        let added = app.alerts["Added"]
        XCTAssertTrue(tap(bar.buttons["Add"], until: added, in: app) || added.waitForExistence(timeout: 30),
                      "the loops never landed")
        close(added, with: "OK")
        XCTAssertEqual(packTests(in: app), ["2 loops · 1 marker"], "they aren't on the player's own song")
    }

    /// A save that fails says so, and the one that works after it still says *Added* and can be undone.
    @MainActor
    func testASaveTriedAgainCanStillBeTakenBack() throws {
        let app = launchApp(extraArguments: [UITestHooks.receivePackArgument,
                                             UITestHooks.loopsForMySongSameLengthArgument,
                                             UITestHooks.failSaveInArgument, "Pocket/PracticeReceiveHost.swift"])
        let bar = app.navigationBars["Add these loops?"], failed = app.alerts["Couldn’t save"]
        XCTAssertTrue(bar.waitForExistence(timeout: 30), "the song never arrived")
        XCTAssertTrue(tap(bar.buttons["Add"], until: failed, in: app) || failed.waitForExistence(timeout: 30),
                      "the save was meant to fail")
        let added = app.alerts["Added"]
        XCTAssertTrue(tap(failed.buttons["Try again"], until: added, in: app) || added.waitForExistence(timeout: 10),
                      "trying again said nothing")
        close(added, with: "Undo")
        XCTAssertEqual(packTests(in: app), ["1 loop"], "Undo left something behind, or took the player's own")
    }

    @MainActor
    func testASeparateSongIsStillOffered() throws {
        let app = arrive(UITestHooks.loopsForMySongArgument)
        let separate = button("Add as a separate song", in: app)
        XCTAssertTrue(separate.exists, "a separate song isn't offered")
        separate.tap()
        let add = app.navigationBars["Add these loops?"].buttons["Add"]
        XCTAssertTrue(add.waitForExistence(timeout: Self.uiTimeout), "a separate song has nothing to line up")
        let added = app.alerts["Added"]
        XCTAssertTrue(tap(add, until: added, in: app) || added.waitForExistence(timeout: 30), "the song never landed")
        XCTAssertFalse(added.buttons["Undo"].exists, "Undo is for loops on the player's own song")
        close(added, with: "OK")
        openLibrary(in: app)
        XCTAssertTrue(button("Pack test - Tester copy", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "the separate song isn't in the library")
    }

    /// **Open**, for anything that landed over a song that's playing: here a recording shared from another app. The new
    /// player covers the old one, which has to have stopped, or it's heard under a screen that can't stop it.
    @MainActor
    func testOpenPausesTheSongThatWasPlaying() {
        let app = launchApp(extraArguments: [UITestHooks.receiveSharedAudioOnReturnArgument,
                                             UITestHooks.namingPieceArgument])
        openSeededSong(in: app)
        app.buttons["Play"].firstMatch.tap()
        let pause = app.buttons["Pause"].firstMatch
        XCTAssertTrue(pause.waitForExistence(timeout: Self.uiTimeout), "the song didn't play")
        XCUIDevice.shared.press(.home)
        app.activate()

        let added = app.alerts["Added"]
        XCTAssertTrue(added.waitForExistence(timeout: 30), "a recording shared over a song said nothing")
        XCTAssertTrue(pause.exists, "a recording landing is no reason to stop the song")
        added.buttons["Open"].tap()
        XCTAssertTrue(waitForDisappearance(of: added), "Open left the message up")
        XCTAssertTrue(app.buttons["Play"].firstMatch.waitForExistence(timeout: Self.uiTimeout), "no song player")
        XCTAssertFalse(pause.waitForExistence(timeout: 1), "the first song plays on under the second")
        let back = app.buttons["Back to library"].firstMatch
        for _ in 0..<3 where !app.staticTexts["Naming test"].exists { back.tap(); sleep(1) }
        XCTAssertFalse(pause.exists, "the first song was playing all along")
    }

    // MARK: - Steps

    @MainActor
    private func button(_ start: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }

    @MainActor
    private func arrive(_ argument: String) -> XCUIApplication {
        let app = launchApp(extraArguments: [UITestHooks.receivePackArgument, argument])
        XCTAssertTrue(app.navigationBars["Add these loops?"].waitForExistence(timeout: 30),
                      "the song didn't open on the receive door as one the player has")
        return app
    }

    @MainActor
    private func says(_ words: String, in app: XCUIApplication) -> Bool {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
            .waitForExistence(timeout: Self.uiTimeout)
    }

    /// Tapped until the alert has gone: a tap during its appear animation is dropped, and the alert then sits over
    /// Home.
    @MainActor
    private func close(_ alert: XCUIElement, with button: String) {
        for _ in 0..<3 where alert.exists {
            alert.buttons[button].tap()
            if waitForDisappearance(of: alert, timeout: 3) { break }
        }
        XCTAssertFalse(alert.exists, "the confirmation never closed")
    }

    @MainActor
    private func openLibrary(in app: XCUIApplication) {
        let library = button("Song library,", in: app)
        XCTAssertTrue(library.waitForExistence(timeout: Self.uiTimeout), "no Song library on Home")
        XCTAssertTrue(tap(library, until: app.navigationBars["Library"], in: app), "the library didn't open")
    }

    /// What each *Pack test* in the library says it has: *1 loop*, *2 loops · 1 marker*.
    @MainActor
    private func packTests(in app: XCUIApplication) -> [String] {
        openLibrary(in: app)
        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Pack test"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: Self.uiTimeout), "the song isn't in the library")
        return rows.allElementsBoundByIndex.map(\.label).map { label in
            label.components(separatedBy: ", ").first { $0.contains("loop") } ?? label
        }
    }
}
