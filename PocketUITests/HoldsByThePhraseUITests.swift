import XCTest

/// **Holds go by the drill** (ADR 0367 D5, D6, D8), on a run screen: *Phrase test*, a drawn drill five bars
/// long (`-seedPhraseDrill`), stores the holds every new drill does, a 4-bar rung and a 16-bar command. The
/// screen reads them in whole times through the drill, 5 and 15, and the warm-up's hold steps from one time
/// through to two, 5 bars to 10. The reading and the stepping are `HoldsByThePhraseTests`'; this is the wiring
/// no unit test reaches: the screen reading its holds through the phrase of the meter it holds, the rows
/// stepping a phrase at a time, the value VoiceOver reads, and Save changes staying away until a hold is
/// stepped, though the stored holds aren't whole times through.
///
/// It leaves without saving, and the seed puts the drill back on every launch that asks for it, so the store
/// the simulator keeps between runs is as it was.
final class HoldsByThePhraseUITests: UITestCase {

    @MainActor
    func testADrawnFiveBarDrillsHoldStepsFromFiveToTen() throws {
        let app = launchApp(extraArguments: [UITestHooks.phraseDrillArgument])
        try openExercisesFromHome(in: app)
        let drill = app.cells.containing(.staticText, identifier: "Phrase test").firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded Phrase test")
        drill.tap()

        let row = app.buttons["Practice settings"]
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "no Practice Settings row")
        // Reading 16 stored bars as 15 isn't an edit (D6): only a step arms Save.
        let save = app.buttons["Save changes to this exercise"]
        XCTAssertFalse(save.exists, "opening the drill armed Save changes with nothing changed")
        let sheet = app.navigationBars["Practice Settings"]
        XCTAssertTrue(tap(row, until: sheet, in: app), "the row didn't open the sheet")

        // Command's row opens first. Its 16 stored bars are read as 3 times through the drill (D6).
        XCTAssertTrue(holdValue("15 bars, 3 times through", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "the command hold wasn't read in whole times through: \(holdValues(in: app))")

        let warmup = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Warm-up,")).firstMatch
        XCTAssertTrue(warmup.waitForExistence(timeout: Self.uiTimeout), "no Warm-up row")
        warmup.tap()
        XCTAssertTrue(holdValue("5 bars, once through", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "a 4-bar rung wasn't read as once through: \(holdValues(in: app))")

        let longer = app.buttons["Longer warm-up hold"]
        XCTAssertTrue(longer.waitForExistence(timeout: Self.uiTimeout), "Warm-up's row didn't open")
        longer.tap()
        XCTAssertTrue(holdValue("10 bars, twice through", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "the hold didn't step by the drill: \(holdValues(in: app))")

        // Out without saving: the edit belonged to the screen (ADR 0057).
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "Done didn't close the sheet")
        XCTAssertTrue(save.waitForExistence(timeout: Self.uiTimeout),
                      "a hold stepped in the sheet didn't arm Save changes")
        app.navigationBars["Phrase test"].buttons.element(boundBy: 0).tap()
    }

    // MARK: - Reading a hold

    /// A hold's value as VoiceOver reads it, whatever element type its combined label lands on.
    @MainActor
    private func holdValue(_ label: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    /// Every hold value on screen, for a failure message that says what was there instead.
    @MainActor
    private func holdValues(in app: XCUIApplication) -> [String] {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", " bars"))
            .allElementsBoundByIndex.map(\.label)
    }
}
