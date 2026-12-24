import XCTest

/// A routine with its songs (ADR 0236 D6), both ways, as wiring. The songs travel without their audio
/// (ADR 0355 D3). `RoutineSongsShareTests` covers which
/// blocks keep their ids and how they bind; neither can say whether the routine's share button opens the
/// send screen, or whether a received routine's loop block plays the loop that came with it once it's in
/// the store, where SwiftData, not the test, keeps the relationships.
///
/// `-receiveRoutinePack` writes *Pack routine* at launch, *Pack drill*, a block on *Pack test*'s loop *Riff* and a
/// block playing the song, sent by *Tester*, and opens it on the receive door as a tapped file arrives.
final class RoutineSendUITests: UITestCase {

    /// The preview names who sent it and the song coming with it; **Add** lands both, and the loop block
    /// reads as its loop rather than as a placeholder, though the song has no audio yet.
    @MainActor
    func testARoutineSentWithItsSongLandsPlayingIt() throws {
        let app = launchApp(extraArguments: [UITestHooks.receiveRoutinePackArgument])
        try receiveRoutine(in: app)
        try openReceivedRoutine(in: app)

        // A block row reads as one element, "<title>. <subtitle>": a bound loop block names its loop and
        // its song, and a placeholder says it was skipped.
        let blocks = app.descendants(matching: .any)
        let riff = blocks.matching(NSPredicate(format: "label BEGINSWITH %@", "Riff. Pack test")).firstMatch
        XCTAssertTrue(riff.waitForExistence(timeout: Self.uiTimeout),
                      "the loop block isn't bound to the loop and song that came with the routine")
        let skipped = blocks.matching(NSPredicate(format: "label CONTAINS %@", "not on this device")).firstMatch
        XCTAssertFalse(skipped.exists, "a block arrived as a placeholder")
    }

    /// A routine that plays a song opens **Send this routine** before the share sheet, with *Include the
    /// songs* on, and **Send…** opens the share sheet on the file. The song it plays has no audio here
    /// (it arrived without), and goes anyway: nothing sent needs it (ADR 0355 D3).
    @MainActor
    func testARoutineThatPlaysASongSendsFromItsSendScreen() throws {
        let app = launchApp(extraArguments: [UITestHooks.receiveRoutinePackArgument])
        try receiveRoutine(in: app)
        try openReceivedRoutine(in: app)

        let share = app.navigationBars.buttons["Send this routine"]
        XCTAssertTrue(share.waitForExistence(timeout: Self.uiTimeout), "the routine has no Send this routine")
        let screen = app.navigationBars["Send this routine"]
        XCTAssertTrue(tap(share, until: screen, in: app), "the send screen didn't open")
        let include = app.switches["Include the songs"]
        XCTAssertTrue(include.waitForExistence(timeout: Self.uiTimeout), "the send screen has no Include the songs")
        XCTAssertEqual(include.value as? String, "1", "Include the songs isn't on by default")

        XCTAssertTrue(app.staticTexts["The songs’ audio files"].exists, "the send screen doesn't say the audio stays")
        screen.buttons["Send…"].tap()
        // Named for the routine, as every `.redmoonpractice` is.
        assertShareSheetOpens(showing: NSPredicate(format: "label == %@", "Pack-routine"), in: app)
    }

    // MARK: - Steps

    /// The receive preview, then **Add**, then the confirmation.
    @MainActor
    func receiveRoutine(in app: XCUIApplication) throws {
        let preview = app.navigationBars["Add this routine?"]
        XCTAssertTrue(preview.waitForExistence(timeout: 30), "the pack didn't open on the receive door")
        // The name as the file gives it, said as the sender's word (ADR 0356 D4).
        let riff = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Riff. Pack test")).firstMatch
        XCTAssertTrue(riff.exists, "the preview doesn't list the loop's block with the song coming with it")
        let sentBy = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "their name as Tester"))
            .firstMatch
        XCTAssertTrue(findByScrolling(sentBy, in: app), "the preview doesn't give the name the sender gave")

        // Tapped until it takes: on a cold iOS 18.5 simulator a tap the moment the sheet appears lands and
        // does nothing. Once Add has gone, reading the song's audio is only slow.
        let added = app.alerts["Added"]
        XCTAssertTrue(tap(preview.buttons["Add"], until: added, in: app) || added.waitForExistence(timeout: 30),
                      "the routine never landed")
        let said = added.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "“Pack routine”")).firstMatch
        XCTAssertTrue(said.exists, "the confirmation doesn't name the routine")
        // Tapped until the alert has gone: a tap during its appear animation is dropped, and the alert
        // then sits over Home, where every card is found and none is hittable.
        for _ in 0..<3 where added.exists {
            added.buttons["OK"].tap()
            if waitForDisappearance(of: added, timeout: 3) { break }
        }
        XCTAssertFalse(added.exists, "the confirmation never closed")
    }

    /// Home → Practice → Routines → *Pack routine*.
    @MainActor
    func openReceivedRoutine(in app: XCUIApplication) throws {
        let practice = app.buttons["Practice, your exercises and training runs"]
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout), "no Practice card on Home")
        XCTAssertTrue(scrollIntoView(practice, in: app), "the Practice card isn't reachable")
        practice.tap()

        XCTAssertTrue(app.navigationBars["Practice"].waitForExistence(timeout: Self.uiTimeout),
                      "Practice hub did not open from Home")
        openPracticeLibrary("Routines", in: app)

        let row = app.cells.containing(.staticText, identifier: "Pack routine").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "the received routine isn't in the library")
        XCTAssertTrue(scrollIntoView(row, in: app), "the received routine isn't reachable")
        XCTAssertTrue(tap(row, until: app.navigationBars["Pack routine"], in: app), "the routine didn't open")
    }
}
