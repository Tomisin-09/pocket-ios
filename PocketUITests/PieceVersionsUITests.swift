import XCTest

/// **Versions are other ways to play it** (ADR 0375), driven. Where a version sits, how it relates and the
/// pills' words are `PieceVersionLinesTests`', and naming in place and keeping a copy are `PieceVersionsTests`'.
/// What only a driven run shows is the way through: the card's Versions row with one piece (D7), *Play it
/// another way* opening Name the notes on a copy that Cancel takes away and Done keeps (D5), the kept copy
/// saying how it relates (D3), and Watch opened on it, switched to the one in use while it plays (D6).
///
/// The way in is the naming seed with its six notes placed on the neck (`-seedWatchPiece`): Song library ▸ the
/// song ▸ hold *Verse riff* ▸ Edit loop ▸ *Active listening*. The seed takes the copy away on the next launch.
final class PieceVersionsUITests: UITestCase {

    /// The player loads the song's audio before it shows; generous, as the shoot's is.
    private let playerTimeout: TimeInterval = 90
    /// The loop's own audio loads on the first play.
    private let audioTimeout: TimeInterval = 30
    /// Watch's title, which its navigation bar is found by: the UI test target can't see the app's.
    private let watchTitle = "Watch it on the neck"

    @MainActor
    func testACopyPlayedAnotherWayIsKeptOnDoneAndWatchSwitchesFromIt() {
        let app = openActiveListening()
        let row = app.buttons["versions.row"]
        XCTAssertTrue(reveal(row, in: app), "no Versions row with only the piece in use (D7)")
        XCTAssertEqual(row.label, "Versions, 1")
        row.tap()
        XCTAssertTrue(app.navigationBars["Versions"].waitForExistence(timeout: Self.uiTimeout), "Versions didn't open")
        XCTAssertEqual(app.staticTexts["versions.where.inUse"].label, "Frets 5–8 · G to B strings")

        // Cancel takes the copy away (D5).
        let another = app.buttons["versions.another.inUse"]
        XCTAssertTrue(scrollIntoView(another, in: app), "no Play it another way on the card")
        another.tap()
        let line = app.staticTexts["naming.version.line"]
        XCTAssertTrue(line.waitForExistence(timeout: Self.uiTimeout), "Name the notes didn't say it's a copy")
        XCTAssertTrue(line.label.hasPrefix("A copy to play another way"), "the line was: \(line.label)")
        XCTAssertFalse(leave(by: app.navigationBars["Name the notes"].buttons["Cancel"], in: app),
                       "Cancel asked with nothing changed")
        XCTAssertTrue(app.navigationBars["Versions"].waitForExistence(timeout: Self.uiTimeout))
        XCTAssertFalse(app.staticTexts["versions.relation.kept0"].waitForExistence(timeout: 2), "Cancel left a copy")

        // Done keeps it (D5): the first note moved from G string 5 to B string 1, the same C (D3).
        XCTAssertTrue(scrollIntoView(another, in: app), "Play it another way went")
        another.tap()
        let spot = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "B string, fret 1,")).firstMatch
        XCTAssertTrue(spot.waitForExistence(timeout: Self.uiTimeout), "no B string, fret 1 on the neck")
        spot.tap()
        let first = app.descendants(matching: .any)["naming.chip.0"]
        XCTAssertTrue(waitForLabel("Note 1, B1", on: first), "placing didn't move the first note: \(first.label)")
        app.navigationBars["Name the notes"].buttons["Done"].tap()
        let relation = app.staticTexts["versions.relation.kept0"]
        XCTAssertTrue(relation.waitForExistence(timeout: Self.uiTimeout), "Done didn't keep the copy")
        XCTAssertEqual(relation.label, "Same notes, played another way")
        XCTAssertEqual(app.staticTexts["versions.where.kept0"].label, "Frets 1–8 · G to B strings")
        attach(app, named: "versions-with-a-copy")
        watchTheCopyThenTheOneInUse(in: app)
    }

    /// Watch opened on the copy from its card, then switched to the one in use while the loop plays (D6).
    @MainActor
    private func watchTheCopyThenTheOneInUse(in app: XCUIApplication) {
        let watch = app.buttons["versions.watch.kept0"]
        XCTAssertTrue(scrollIntoView(watch, in: app), "no Watch on the copy's card")
        watch.tap()
        XCTAssertTrue(app.navigationBars[watchTitle].waitForExistence(timeout: Self.uiTimeout), "Watch didn't open")
        let watched = app.staticTexts["watch.version.line"]
        XCTAssertTrue(watched.waitForExistence(timeout: Self.uiTimeout), "Watch doesn't say which version")
        XCTAssertTrue(watched.label.hasPrefix("Same notes, played another way"), "it said: \(watched.label)")
        XCTAssertTrue(app.buttons["watch.version.kept0"].isSelected, "the copy's pill isn't the one picked")
        XCTAssertTrue(firstChip(saying: "B1", in: app).exists, "Watch isn't drawing the copy")
        let inUse = app.buttons["watch.version.inUse"]
        XCTAssertTrue(inUse.exists, "no pill for the one in use")

        let play = app.buttons["watch.play"]
        XCTAssertTrue(play.waitForExistence(timeout: Self.uiTimeout), "no play button")
        play.tap()
        XCTAssertTrue(waitForLabel("Stop the loop", on: play, timeout: audioTimeout),
                      "the loop never started: \(play.label)")
        inUse.tap()
        XCTAssertTrue(waitForLabel("✓ In use · Frets 5–8 · G to B strings", on: watched),
                      "the pill didn't switch to the one in use: \(watched.label)")
        // What's drawn switches too, not only the line: note 1 is back on the G string.
        XCTAssertTrue(firstChip(saying: "G5", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "the neck didn't switch to the one in use")
        XCTAssertFalse(firstChip(saying: "B1", in: app).exists, "the copy's notes are still drawn")
        XCTAssertEqual(play.label, "Stop the loop", "switching stopped the loop")
        attach(app, named: "watch-switched")
        play.tap()
        XCTAssertTrue(waitForLabel("Play the loop", on: play), "the loop didn't stop: \(play.label)")
        app.navigationBars[watchTitle].buttons["Done"].tap()
    }

    /// Watch's chip for note 1, by what it says (*Note 1, G5*): its chips have no identifier of their own.
    @MainActor
    private func firstChip(saying text: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Note 1, \(text)")).firstMatch
    }

    // MARK: - The way in

    @MainActor
    private func openActiveListening(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = launchApp(extraArguments: [UITestHooks.watchPieceArgument], file: file, line: line)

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

        let loop = app.buttons["Play Verse riff"]
        XCTAssertTrue(loop.waitForExistence(timeout: Self.uiTimeout), "no Verse riff row", file: file, line: line)
        loop.press(forDuration: 1.0)
        XCTAssertTrue(app.navigationBars["Edit loop"].waitForExistence(timeout: Self.uiTimeout),
                      "holding the loop didn't open Edit loop", file: file, line: line)

        let train = app.buttons["Active listening on this loop"]
        XCTAssertTrue(reveal(train, in: app), "no Active listening in Edit loop", file: file, line: line)
        train.tap()
        XCTAssertTrue(app.navigationBars["Active listening"].waitForExistence(timeout: Self.uiTimeout),
                      "Active listening didn't open", file: file, line: line)
        return app
    }

    /// Drag up until `element` is drawn and in reach, as the other Active listening tests do: a Form draws its
    /// rows only as they come near the screen, and a sheet opens at half height, where `swipeUp()` lands on
    /// its top edge. Each drag holds at its end, so the Form stops where it was left.
    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        _ = element.waitForExistence(timeout: 2)
        for attempt in 0..<12 {
            if inReach(element, in: app) { return true }
            let start = attempt.isMultiple(of: 2) ? 0.85 : 0.55
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start))
                .press(forDuration: 0.05,
                       thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start - 0.4)),
                       withVelocity: .default, thenHoldForDuration: 0.3)
        }
        return inReach(element, in: app)
    }

    @MainActor
    private func attach(_ app: XCUIApplication, named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
