import XCTest

/// **Two chords in a bar** (ADR 0372 D3): *Split this bar* gives a bar a second chord from beat 3, the
/// picker's chips choose which chord the roots change, the second moves a beat later, and *Join* makes
/// the bar one chord again. Each step is read off the strip's bar, which says both chords.
extension MetronomeChordsUITests {

    @MainActor
    func testABarSplitsTakesASecondChordAndJoins() {
        let app = launchApp()
        openChords(in: app)
        fillTheStartingBarsInA(in: app)

        XCTAssertTrue(tap(app.buttons["Bar 2, E"], until: app.buttons["chordsSplitBar"], in: app), "no picker")
        XCTAssertTrue(tap(app.buttons["chordsSplitBar"], until: app.buttons["Bar 2, E, then E from beat 3"],
                          in: app), "Split this bar should copy the chord into beats 3 and 4")
        // Split leaves the picker on the second chord: a root now changes beats 3 and 4 only.
        app.buttons["Root B"].tap()
        XCTAssertTrue(app.buttons["Bar 2, E, then B from beat 3"].waitForExistence(timeout: Self.uiTimeout),
                      "the root should change the second chord")
        snapshot("chords-split", in: app)

        app.buttons["Second chord a beat later"].tap()
        XCTAssertTrue(app.buttons["Bar 2, E, then B from beat 4"].waitForExistence(timeout: Self.uiTimeout),
                      "the second chord should move to beat 4")
        let first = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'First chord'")).firstMatch
        first.tap()
        app.buttons["Root D"].tap()
        XCTAssertTrue(app.buttons["Bar 2, D, then B from beat 4"].waitForExistence(timeout: Self.uiTimeout),
                      "the first chip should send the root to beats 1 to 3")

        XCTAssertTrue(tap(app.buttons["chordsJoinBar"], until: app.buttons["Bar 2, D"], in: app),
                      "Join should leave the first chord alone")
        app.buttons["chordsPickerDone"].tap()
    }
}
