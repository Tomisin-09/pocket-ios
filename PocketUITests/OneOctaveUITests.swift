import XCTest

/// What a box's run plays, in **Advanced**: from root to root (ADR 0421), and which octave (ADR 0338). The notes are
/// unit-tested (`RootToRootTests`, `BoxOctaveTests`); this holds the editors' wiring, which no unit test reaches. Nothing
/// is created: each form is left unsaved.
final class OneOctaveUITests: UITestCase {

    /// *Which octave* appears only at one octave, and Upper takes *Start from the lowest root note* away, since it plays no
    /// part there.
    @MainActor
    func testWhichOctaveAppearsAtOneOctaveAndUpperHidesTheRootStart() {
        let app = openAdvanced(in: "scales")
        // Root to root starts on the root whatever that says, so with it on there's no start to choose.
        XCTAssertTrue(turnOff(app.switches["Root to root"], in: app), "Root to root didn't turn off")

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

    /// A new scale in its most common shape goes from root to root, and says so. The next shape holds one octave of that,
    /// so there a new scale runs over the whole shape, and turned on it leaves no octaves to choose.
    @MainActor
    func testANewScaleGoesRootToRootWhereItsShapeHoldsTwoOctaves() {
        let app = openAdvanced(in: "scales")
        let between = app.switches["Root to root"], line = app.staticTexts["editor.rootToRootLine"]
        let octaves = app.segmentedControls["editor.octaves"]
        XCTAssertTrue(scrollIntoReach(line, in: app), "Advanced has no Root to root")
        XCTAssertEqual(between.value as? String, "1", "a new scale isn't root to root")
        XCTAssertTrue(waitForLabel("Two octaves, A up to A and back.", on: line), "it reads '\(line.label)'")

        // Two shapes back, from the 5th to the 3rd. The shape's row is over Advanced, which may have scrolled it away.
        let position = editorStepper("Position", in: app)
        for _ in 0..<3 where !position.isHittable { drag(app, from: 0.45, to: 0.65) }
        for _ in 0..<2 { press(.back, of: position) }
        XCTAssertTrue(waitForLabel("A up to G and back.", on: line), "it reads '\(line.label)'")
        XCTAssertEqual(between.value as? String, "0", "half this shape would go")
        XCTAssertTrue(scrollIntoReach(octaves, in: app), "the whole shape has octaves to choose")

        XCTAssertTrue(turnOn(between, in: app), "Root to root didn't turn on")
        XCTAssertTrue(waitForLabel("One octave, A up to A and back. It's all this shape holds.", on: line),
                      "it reads '\(line.label)'")
        XCTAssertTrue(octaves.waitForNonExistence(timeout: Self.uiTimeout), "there's one octave, and it asks which")
        XCTAssertTrue(app.switches["Up and back"].exists, "the rows have scrolled away, so that proves nothing")
    }

    /// An arpeggio has the same switch.
    @MainActor
    func testANewArpeggioGoesRootToRootAndCanRunOverItsShape() {
        let app = openAdvanced(in: "arpeggios")
        let between = app.switches["Root to root"], line = app.staticTexts["editor.rootToRootLine"]
        XCTAssertTrue(scrollIntoReach(line, in: app), "Advanced has no Root to root")
        XCTAssertEqual(between.value as? String, "1", "a new arpeggio isn't root to root")
        XCTAssertTrue(waitForLabel("Two octaves, A up to A and back.", on: line), "it reads '\(line.label)'")
        XCTAssertTrue(turnOff(between, in: app), "Root to root didn't turn off")
        XCTAssertTrue(waitForLabel("A up to C and back.", on: line), "it reads '\(line.label)'")
    }

    /// A bass arpeggio plays its two octaves whatever this said, so it isn't asked (ADR 0414 D5), and it runs from root to
    /// root already.
    @MainActor
    func testABassArpeggioHasNoOctavesToChoose() {
        let app = openAdvanced(in: "arpeggios", onBass: true)
        // The rows on both sides of where it would be are built, so it isn't only waiting to be scrolled to.
        let upAndBack = app.switches["Up and back"]
        XCTAssertTrue(findByScrolling(upAndBack, in: app), "Advanced didn't open")
        XCTAssertTrue(scrollIntoReach(upAndBack, in: app), "Up and back not reachable by scrolling")
        XCTAssertTrue(app.buttons["Arpeggio rhythm"].exists, "Rhythm has scrolled away, so this proves nothing")
        XCTAssertFalse(app.segmentedControls["editor.octaves"].exists, "a bass arpeggio is asked for its octaves")
        XCTAssertFalse(app.switches["Root to root"].exists, "a bass arpeggio is asked to go root to root")
    }
}

// MARK: - A new exercise's Advanced, shared with `SequenceUITests`

extension UITestCase {
    /// A new exercise from one of the templates, with its *Advanced* open.
    @MainActor
    func openAdvanced(in template: String, onBass: Bool = false) -> XCUIApplication {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        if onBass {
            let bass = app.buttons["Bass"].firstMatch
            XCTAssertTrue(bass.waitForExistence(timeout: Self.uiTimeout), "Guitar/Bass control missing")
            bass.tap()
        }
        chooseTemplate(template, in: app)
        // Swiped for, not waited for: where the form fills the screen exactly (iOS 26 on an iPhone 17), the
        // Advanced row sits a fraction of a point past the fold, so it isn't built until something scrolls.
        let advanced = app.buttons["Advanced"]
        XCTAssertTrue(findByScrolling(advanced, in: app), "New \(template) has no Advanced")
        XCTAssertTrue(scrollIntoReach(advanced, in: app), "Advanced not reachable by scrolling")
        advanced.tap()
        return app
    }

    /// A short drag, so the form scrolls and the sheet it's in stays where it is.
    @MainActor
    func drag(_ app: XCUIApplication, from start: CGFloat, to end: CGFloat) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: end)),
                   withVelocity: .default, thenHoldForDuration: 0.3)
    }
}
