import XCTest

/// **Hear on an exercise's own card** (ADR 0414 D3): beside *Edit shape*, on a fretboard's card and on a chord
/// exercise's, and not on a strumming one's. It stops for *Edit shape* and for *Start*. What it plays is
/// `FretboardOnePassTests` and `GuitarPhraseTests`; only the app can show that the card has it and what ends it.
///
/// The exercise is only looked at, so the store the simulator keeps between runs is unchanged.
final class HearOnTheCardUITests: UITestCase {

    /// The card's own. The editor's, over the sheet's board, is `fretboard.hear`.
    private static let onTheCard = "shapeCard.hear"

    @MainActor
    func testHearPlaysFromTheCardAndStopsForEditShapeAndStart() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        open("A Minor Pentatonic", in: app)
        let hear = app.buttons[Self.onTheCard]
        XCTAssertTrue(hear.waitForExistence(timeout: Self.uiTimeout), "no Hear on the fretboard's card")
        XCTAssertEqual(hear.label, "Hear the run")
        snapshot("card-hear", in: app)

        // Tapped to play, tapped to stop.
        hear.tap()
        XCTAssertTrue(waitForLabel("Stop", on: hear), "Hear didn't start")
        snapshot("card-hear-playing", in: app)
        hear.tap()
        XCTAssertTrue(waitForLabel("Hear the run", on: hear), "a second tap didn't stop it")

        // Edit shape's sheet has a Hear of its own, so the card's stops under it.
        hear.tap()
        XCTAssertTrue(waitForLabel("Stop", on: hear), "Hear didn't start again")
        let sheet = app.navigationBars["Edit shape"]
        XCTAssertTrue(tap(app.buttons["Edit the shape of this exercise"], until: sheet, in: app),
                      "Edit shape didn't open")
        sheet.buttons["Cancel"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "Edit shape didn't close")
        XCTAssertEqual(hear.label, "Hear the run", "Hear played on behind Edit shape")

        // Start, then Stop, back to the card: long before the pass would have ended by itself.
        hear.tap()
        XCTAssertTrue(waitForLabel("Stop", on: hear), "Hear didn't start a third time")
        let stop = app.buttons["Stop and reset"]
        XCTAssertTrue(tap(app.buttons["Start training routine"], until: stop, in: app), "the run didn't start")
        XCTAssertFalse(hear.exists, "the card's Hear is still there while the run plays")
        stop.tap()
        XCTAssertTrue(hear.waitForExistence(timeout: Self.uiTimeout), "stopped, the card has no Hear")
        XCTAssertEqual(hear.label, "Hear the run", "Hear played on under the run")
    }

    @MainActor
    func testAChordExerciseHasHearAndAStrummingOneDoesNot() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        open("Pop Changes — G · D · Em · C", in: app)
        let hear = app.buttons[Self.onTheCard]
        XCTAssertTrue(hear.waitForExistence(timeout: Self.uiTimeout), "no Hear on the chords' card")
        XCTAssertEqual(hear.label, "Hear the chords")
        hear.tap()
        XCTAssertTrue(waitForLabel("Stop", on: hear), "Hear didn't start")
        snapshot("card-hear-chords", in: app)
        // Four chords, 1.15 s apart, and the last ringing out: it ends by itself.
        XCTAssertTrue(waitForLabel("Hear the chords", on: hear, timeout: Self.uiTimeout),
                      "it didn't stop after the last chord")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(waitForDisappearance(of: hear), "Back didn't leave the exercise")
        open("Strumming — Down-Up Eighths", in: app)
        XCTAssertFalse(hear.exists, "a strumming pattern's card has a Hear")
    }

    // MARK: - Steps

    /// From the Exercises library, a seeded drill's own screen, once its card is drawn.
    @MainActor
    private func open(_ name: String, in app: XCUIApplication) {
        let drill = app.cells.containing(.staticText, identifier: name).firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded \(name)")
        XCTAssertTrue(tap(drill, until: app.buttons["Edit the shape of this exercise"], in: app),
                      "\(name) didn't open")
    }

    @MainActor
    private func snapshot(_ name: String, in app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
