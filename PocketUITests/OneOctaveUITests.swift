import XCTest

/// ADR 0338: one octave of a box can be its **Lower** or **Upper**. The notes each plays are unit-tested
/// (`BoxOctaveTests`); this holds the editor's wiring, which no unit test reaches: *Which octave* appears
/// only at one octave, and Upper takes *Start from the lowest root note* away, since it plays no part
/// there. Nothing is created: the form is left unsaved.
final class OneOctaveUITests: UITestCase {
    @MainActor
    func testWhichOctaveAppearsAtOneOctaveAndUpperHidesTheRootStart() {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        chooseTemplate("scales", in: app)

        // Swiped for, not waited for: where the form fills the screen exactly (iOS 26 on an iPhone 17), the
        // Advanced row sits a fraction of a point past the fold, so it isn't built until something scrolls.
        let advanced = app.buttons["Advanced"]
        XCTAssertTrue(findByScrolling(advanced, in: app), "New scales has no Advanced")
        XCTAssertTrue(scrollIntoReach(advanced, in: app), "Advanced not reachable by scrolling")
        advanced.tap()

        let octaves = app.segmentedControls["editor.octaves"]
        XCTAssertTrue(octaves.waitForExistence(timeout: Self.uiTimeout), "Advanced has no Octaves")
        XCTAssertTrue(scrollIntoReach(octaves, in: app), "Octaves not reachable by scrolling")
        let which = app.segmentedControls["editor.oneOctave"]
        XCTAssertFalse(which.exists, "Which octave shows at two octaves")

        octaves.buttons["1"].tap()
        XCTAssertTrue(which.waitForExistence(timeout: Self.uiTimeout), "one octave didn't offer Which octave")
        XCTAssertTrue(which.buttons["Lower"].isSelected, "a run doesn't open on the lower octave")

        // Present before Upper, so its absence after means Upper took it, not that it scrolled away.
        let rootStart = app.switches["Start from the lowest root note"]
        let upAndBack = app.switches["Up and back"]
        XCTAssertTrue(scrollIntoReach(rootStart, in: app), "the root start isn't there under Lower")
        which.buttons["Upper"].tap()
        XCTAssertTrue(upAndBack.waitForExistence(timeout: Self.uiTimeout), "Up and back went with it")
        XCTAssertTrue(rootStart.waitForNonExistence(timeout: Self.uiTimeout), "Upper kept the root start")

        XCTAssertTrue(scrollIntoReach(octaves, in: app), "Octaves not reachable by scrolling")
        octaves.buttons["2"].tap()
        XCTAssertTrue(which.waitForNonExistence(timeout: Self.uiTimeout), "Which octave stayed at two octaves")
    }

    /// A bass arpeggio plays its two octaves whatever this said, so it isn't asked (ADR 0414 D5).
    @MainActor
    func testABassArpeggioHasNoOctavesToChoose() {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        let bass = app.buttons["Bass"].firstMatch
        XCTAssertTrue(bass.waitForExistence(timeout: Self.uiTimeout), "Guitar/Bass control missing")
        bass.tap()
        chooseTemplate("arpeggios", in: app)
        let advanced = app.buttons["Advanced"]
        XCTAssertTrue(findByScrolling(advanced, in: app), "New arpeggios has no Advanced")
        XCTAssertTrue(scrollIntoReach(advanced, in: app), "Advanced not reachable by scrolling")
        advanced.tap()

        // The rows on both sides of where it would be are built, so it isn't only waiting to be scrolled to.
        let upAndBack = app.switches["Up and back"]
        XCTAssertTrue(upAndBack.waitForExistence(timeout: Self.uiTimeout), "Advanced didn't open")
        XCTAssertTrue(scrollIntoReach(upAndBack, in: app), "Up and back not reachable by scrolling")
        XCTAssertTrue(app.buttons["Arpeggio rhythm"].exists, "Rhythm has scrolled away, so this proves nothing")
        XCTAssertFalse(app.segmentedControls["editor.octaves"].exists, "a bass arpeggio is asked for its octaves")
    }
}
