import XCTest

/// **Count the notes**, on its own sheet from Active listening's Transcribe card (ADR 0374), driven for the
/// first time. The count's rules are `TapTally`'s and the card's words `TranscribeCard`'s, both unit-tested;
/// what only a driven run shows is the wiring: from the card to the sheet, a pass that outlasts Cancel, and
/// Save making it the piece and moving the card on.
///
/// The way in is the naming seed's song (`-seedNamingPiece`): its *Chorus bend* has no piece, and the seed
/// takes away what this test saves on the next launch.
final class CountTheNotesUITests: UITestCase {

    /// The player loads the song's audio before it shows; generous, as the naming tests' is.
    private let playerTimeout: TimeInterval = 90

    /// Before a piece the card says counting is next (D1, D2). A counted pass outlasts Cancel, and the card
    /// says so (D5). Save, with the loop playing, makes it the piece, stops the loop and moves the card on.
    @MainActor
    func testACountedPassOutlastsCancelAndSaveMakesItThePiece() {
        let app = openActiveListening(on: "Chorus bend")

        let steps = app.descendants(matching: .any)["transcribe.steps"]
        XCTAssertTrue(reveal(steps, in: app), "no steps on the Transcribe card")
        XCTAssertEqual(steps.label, "Count, next. Name, later. Tab, later.")
        let count = app.buttons["transcribe.count"]
        XCTAssertTrue(reveal(count, in: app), "no Count the notes on the card")
        XCTAssertFalse(app.descendants(matching: .any)["transcribe.passesSoFar"].exists,
                       "a pass counted before counting")
        attach(app, named: "transcribe-before-a-piece")

        // The sheet (D4): nothing to save until a pass is counted.
        count.tap()
        XCTAssertTrue(app.navigationBars["Count the notes"].waitForExistence(timeout: Self.uiTimeout),
                      "the count sheet didn't open")
        let save = app.buttons["count.save"]
        XCTAssertTrue(save.waitForExistence(timeout: Self.uiTimeout), "no Save in the count sheet's bar")
        XCTAssertFalse(save.isEnabled, "Save with nothing counted")
        countAPass(in: app)
        XCTAssertTrue(save.isEnabled, "a counted pass should be saveable")
        assertThePadReachesTheThumbs(in: app)
        attach(app, named: "count-sheet-a-pass")

        // Cancel keeps it for the visit (D5): the card says so, and it's there when the sheet opens again.
        app.buttons["count.cancel"].tap()
        let soFar = app.descendants(matching: .any)["transcribe.passesSoFar"]
        XCTAssertTrue(soFar.waitForExistence(timeout: Self.uiTimeout), "the card didn't say a pass was counted")
        XCTAssertTrue(soFar.label.contains("counted this visit"), "the line was: \(soFar.label)")
        attach(app, named: "transcribe-a-pass-this-visit")
        XCTAssertTrue(reveal(count, in: app), "Count the notes went")
        count.tap()
        XCTAssertTrue(save.waitForExistence(timeout: Self.uiTimeout), "the count sheet didn't open again")
        XCTAssertTrue(save.isEnabled, "Cancel lost the pass")
        XCTAssertTrue(app.staticTexts["count.saveKeeps"].exists, "no word on which pass Save keeps")

        // Save with the loop playing (D5): the pass is the piece, the loop stops, and the card moves on.
        let play = app.buttons["count.playLoop"]
        play.tap()
        XCTAssertTrue(waitForLabel("Stop the loop", on: play), "the loop didn't start")
        save.tap()
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["Count the notes"]), "Save didn't close the sheet")
        XCTAssertFalse(app.buttons["Stop the loop"].exists, "Save left the loop playing")
        let name = app.buttons["count.saved.name"]
        XCTAssertTrue(reveal(name, in: app), "no Name the notes once the pass was saved")
        XCTAssertTrue(app.buttons["transcribe.countAgain"].exists, "no Count again beside Name the notes")
        XCTAssertTrue(waitForLabel("Count, done. Name, next. Tab, later.", on: steps),
                      "the steps didn't move on: \(steps.label)")
        attach(app, named: "transcribe-saved")
    }

    // MARK: - A resized loop (ADR 0376)

    /// A loop grown since its piece was counted (the seed counts *Verse riff* over its first half): the card
    /// says so and puts counting next (D3), *Count the new part* opens the count on the part with its lead-in,
    /// and Save adds the pass to the piece, keeping the piece as it was (D4).
    @MainActor
    func testCountingTheNewPartAddsToThePiece() {
        let app = openActiveListening(on: "Verse riff", arguments: [UITestHooks.grownLoopArgument])

        let steps = app.descendants(matching: .any)["transcribe.steps"]
        XCTAssertTrue(reveal(steps, in: app), "no steps on the Transcribe card")
        XCTAssertEqual(steps.label, "Count, next. Name, later. Tab, later.", "a grown loop has counting next")
        let grown = app.staticTexts["transcribe.grown"]
        let countNewPart = app.buttons["transcribe.countNewPart"]
        XCTAssertTrue(reveal(countNewPart, in: app), "no Count the new part on the card")
        XCTAssertTrue(grown.label.hasSuffix("more at the end."), "the line was: \(grown.label)")
        attach(app, named: "transcribe-grown-loop")

        countNewPart.tap()
        XCTAssertTrue(app.navigationBars["Count the new part"].waitForExistence(timeout: Self.uiTimeout),
                      "the count didn't open on the new part")
        XCTAssertTrue(app.staticTexts["count.newPartLead"].exists, "no word on the shaded lead-in")
        XCTAssertTrue(app.buttons["count.noNewNotes"].exists, "no No new notes before a pass")
        let save = app.buttons["count.save"]
        XCTAssertFalse(save.isEnabled, "Save with nothing counted")

        // The lead-in and the part take about six seconds a pass at the loop's tempo: taps across one land
        // in the part, and the ones in the lead-in aren't counted.
        let play = app.buttons["count.playLoop"]
        play.tap()
        XCTAssertTrue(waitForLabel("Stop the loop", on: play), "the new part didn't start")
        let pad = app.descendants(matching: .any)["count.pad"]
        for _ in 0..<16 {
            pad.tap()
            Thread.sleep(forTimeInterval: 0.3)
        }
        attach(app, named: "count-new-part-playing")
        play.tap()
        XCTAssertTrue(waitForLabel("Play the loop", on: play), "the new part didn't stop")
        XCTAssertTrue(save.isEnabled, "no tap landed in the new part")
        XCTAssertFalse(app.buttons["count.noNewNotes"].exists, "No new notes beside a pass to save")
        attach(app, named: "count-new-part-a-pass")

        save.tap()
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["Count the new part"]),
                      "Save didn't close the sheet")
        XCTAssertTrue(waitForLabel("Count, done. Name, next. Tab, later.", on: steps),
                      "the steps didn't move on: \(steps.label)")
        XCTAssertFalse(app.buttons["transcribe.countNewPart"].exists, "the card still asks for the new part")
        let versions = app.buttons["versions.row"]
        XCTAssertTrue(reveal(versions, in: app), "no Versions row")
        XCTAssertEqual(versions.label, "Versions, 2", "the piece as it was isn't kept")
        attach(app, named: "transcribe-new-part-saved")
    }

    /// A loop shortened since its piece was counted (the seed puts two notes past *Verse riff*'s end): the card
    /// says how many, and *Take them out* takes them, saying where the whole piece is (D6).
    @MainActor
    func testTakingOutTheNotesPastTheEnd() {
        let app = openActiveListening(on: "Verse riff", arguments: [UITestHooks.overhangArgument])

        let trim = app.buttons["transcribe.trim"]
        XCTAssertTrue(reveal(trim, in: app), "no Take them out on the card")
        XCTAssertEqual(app.staticTexts["transcribe.outside"].label, "2 notes are past the loop's end now.")
        XCTAssertEqual(trim.label, "Take them out")
        attach(app, named: "transcribe-notes-outside")

        trim.tap()
        let trimmed = app.staticTexts["transcribe.trimmed"]
        XCTAssertTrue(trimmed.waitForExistence(timeout: Self.uiTimeout), "the card didn't say what came out")
        XCTAssertEqual(trimmed.label, "Took 2 notes out. The whole piece is in Versions.")
        XCTAssertFalse(app.buttons["transcribe.trim"].exists, "Take them out stayed")
        XCTAssertFalse(app.staticTexts["transcribe.outside"].exists, "the line stayed")
        let versions = app.buttons["versions.row"]
        XCTAssertTrue(reveal(versions, in: app), "no Versions row")
        XCTAssertEqual(versions.label, "Versions, 2", "the whole piece isn't kept")
        attach(app, named: "transcribe-notes-taken-out")
    }

    // MARK: - Helpers

    /// Play, tap the pad three times while it plays, and stop, so the pass is finished and Save has it. A
    /// pass is one the loop played through or stopped in: the one playing isn't Save's until then.
    @MainActor
    private func countAPass(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let play = app.buttons["count.playLoop"]
        XCTAssertTrue(play.waitForExistence(timeout: Self.uiTimeout), "no ▶ in the count sheet",
                      file: file, line: line)
        play.tap()
        XCTAssertTrue(waitForLabel("Stop the loop", on: play), "the loop didn't start", file: file, line: line)
        let pad = app.descendants(matching: .any)["count.pad"]
        XCTAssertTrue(pad.waitForExistence(timeout: Self.uiTimeout), "no pad in the count sheet",
                      file: file, line: line)
        for _ in 0..<3 { pad.tap() }
        play.tap()
        XCTAssertTrue(waitForLabel("Play the loop", on: play), "the loop didn't stop", file: file, line: line)
        XCTAssertTrue(app.staticTexts["count.saveKeeps"].waitForExistence(timeout: Self.uiTimeout),
                      "no pass to save after counting", file: file, line: line)
    }

    /// The pad reaches up to where the thumbs are, holding the phone in two hands (D4, from the phone pass):
    /// its top edge is at least 30% of the screen up from the bottom. At its least height, 118 points, its top
    /// was 160 points up the iPhone 17's 874 (18%).
    @MainActor
    private func assertThePadReachesTheThumbs(in app: XCUIApplication, file: StaticString = #filePath,
                                              line: UInt = #line) {
        let pad = app.descendants(matching: .any)["count.pad"]
        let screen = app.windows.firstMatch.frame
        let reach = screen.maxY - pad.frame.minY
        XCTAssertGreaterThanOrEqual(reach, screen.height * 0.3,
                                    "the pad's top is \(Int(reach)) points up a \(Int(screen.height))-point screen",
                                    file: file, line: line)
    }

    /// Song library ▸ the seeded song ▸ hold the loop ▸ *Active listening*. `arguments` say how the song is
    /// seeded: as it is, or with a resized loop (ADR 0376).
    @MainActor
    private func openActiveListening(on loopName: String,
                                     arguments: [String] = [UITestHooks.namingPieceArgument],
                                     file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = launchApp(extraArguments: arguments, file: file, line: line)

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

        let loop = app.buttons["Play \(loopName)"]
        XCTAssertTrue(loop.waitForExistence(timeout: Self.uiTimeout), "no \(loopName) row", file: file, line: line)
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

    /// Drag up until `element` is drawn and in reach. A Form draws its rows only as they come near the
    /// screen, and a sheet opens at half height, where `swipeUp()` lands on the sheet's top edge rather than
    /// its rows, so the drag starts low on the screen. Each drag holds at its end, so the Form stops where it
    /// was left instead of coasting on.
    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        _ = element.waitForExistence(timeout: 2)
        for attempt in 0..<12 {
            if tappable(element, in: app) { return true }
            let start = attempt.isMultiple(of: 2) ? 0.85 : 0.55
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start))
                .press(forDuration: 0.05,
                       thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start - 0.4)),
                       withVelocity: .default, thenHoldForDuration: 0.3)
        }
        return tappable(element, in: app)
    }

    /// `inReach`, judged at the element's middle, where a tap lands, rather than its foot. On a phone with a
    /// Home button a Form ends nearer the foot of the screen, and on the 375-point SE the card's *Count the
    /// notes* ends 1 point inside the strip `inReach` keeps clear for a home indicator the SE doesn't have,
    /// with nowhere left to scroll.
    @MainActor
    private func tappable(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        guard element.exists, element.isHittable else { return false }
        let window = app.windows.firstMatch.frame
        return element.frame.minY >= window.minY
            && element.frame.midY <= window.maxY - Self.homeIndicatorClearance
    }

    @MainActor
    private func attach(_ app: XCUIApplication, named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
