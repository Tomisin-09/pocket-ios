import XCTest

/// **♯ | ♭ is wherever you pick names** (ADR 0433): the puzzles' Notes page, the chord picker, a custom chord, Draw your
/// own, and the tuner while it's Chromatic. On each, a tap renames what's on screen there and then, and it's one setting:
/// what one screen says, the next opens on.
final class AccidentalSwitchUITests: UITestCase {

    /// The puzzles' Notes page: the row that lists the five says them the other way, and so does the puzzle's own row.
    @MainActor
    func testThePuzzlesNotesPageSwitches() {
        let app = launchApp()
        openQuizzes(app)
        openNotes(of: "nameTheNote", in: app)
        let sharps = app.buttons["Only sharps and flats, C♯ D♯ F♯ G♯ A♯"]
        XCTAssertTrue(sharps.waitForExistence(timeout: Self.uiTimeout), "the page doesn't list the five sharps")
        // Find the note's page has the mixing switch once the five are picked. This one never does.
        sharps.tap()
        XCTAssertFalse(app.switches[UITestHooks.quizMixNames].waitForExistence(timeout: 1),
                       "Name the note shows both names already")
        flip(to: "Flats", in: app)
        XCTAssertTrue(app.buttons["Only sharps and flats, D♭ E♭ G♭ A♭ B♭"].waitForExistence(timeout: Self.uiTimeout),
                      "the page still lists sharps")
        keep(app, "The puzzles' Notes page, in flats")
        flip(to: "Sharps", in: app)
        XCTAssertTrue(sharps.waitForExistence(timeout: Self.uiTimeout), "it didn't switch back")
    }

    /// *Mix sharps and flats* is there once there are names to mix. With it on the puzzle's row says so, a round's first
    /// two questions are one of each, and the answer says the note's other name (ADR 0433 D4).
    @MainActor
    func testFindTheNoteAsksByBothNames() {
        let app = launchApp()
        openQuizzes(app)
        openNotes(of: "findTheNote", in: app)
        let mix = app.switches[UITestHooks.quizMixNames]
        XCTAssertFalse(mix.exists, "naturals have one name each")
        app.buttons["Only sharps and flats, C♯ D♯ F♯ G♯ A♯"].tap()
        XCTAssertTrue(mix.waitForExistence(timeout: Self.uiTimeout), "nothing to mix them with")
        XCTAssertTrue(scrollIntoView(mix, in: app), "the switch isn't reachable")
        XCTAssertTrue(turnOn(mix, in: app), "it didn't turn on")
        keep(app, "Find the note's Notes page, mixing")
        app.navigationBars["Notes"].buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Notes, Sharps and flats, mixed"].waitForExistence(timeout: Self.uiTimeout),
                      "the puzzle's settings don't say they're mixed")
        app.buttons[UITestHooks.quizSheetDone].tap()
        let row = app.buttons[UITestHooks.quizRow("findTheNote")]
        let value = "One string, sharps and flats, mixed, frets 0 to 5"
        let mixed = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: row)
        XCTAssertEqual(XCTWaiter().wait(for: [mixed], timeout: Self.uiTimeout), .completed,
                       "the list says \(row.value as? String ?? "nothing")")
        startRound(app)
        var signs: [String] = []
        for question in 1...2 {
            let title = app.staticTexts[UITestHooks.quizTitle].label
            signs.append(title.hasSuffix("♭") ? "flat" : title.hasSuffix("♯") ? "sharp" : title)
            XCTAssertTrue(tapAFret(named: app.staticTexts[UITestHooks.quizHint].label, in: app), "no fret answered")
            let other = NSPredicate(format: "label CONTAINS ' and ' AND label CONTAINS 'are the same note'")
            XCTAssertTrue(app.descendants(matching: .any).matching(other).firstMatch.exists,
                          "\(title)'s answer doesn't say its other name")
            keep(app, "Find the note, by both names: \(title)")
            next(app, after: question)
        }
        XCTAssertEqual(Set(signs), ["sharp", "flat"], "asked \(signs)")
    }

    /// The chord picker's roots, and what it inserts. The next *Add* opens as it was left, and so does Build a chord,
    /// where the switch is beside Display and renames what the shape looks like.
    @MainActor
    func testTheChordPickerAndACustomChordSwitch() {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        chooseTemplate("chords", in: app)
        let add = app.buttons["Add chord"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: Self.uiTimeout), "Add chord missing from the editor")
        XCTAssertTrue(scrollIntoView(add, in: app), "Add chord isn't reachable by scrolling")
        add.tap()
        let root = app.buttons["chordPicker.root.1"]
        XCTAssertTrue(root.waitForExistence(timeout: Self.uiTimeout), "the picker has no second root")
        XCTAssertEqual(root.label, "Root C♯")
        flip(to: "Flats", in: app)
        XCTAssertTrue(waitForLabel("Root D♭", on: root), "the root still says \(root.label)")
        keep(app, "The chord picker, in flats")

        app.segmentedControls.buttons["Build a chord"].tap()
        XCTAssertTrue(app.navigationBars["Custom chord"].waitForExistence(timeout: Self.uiTimeout), "no placer")
        // Both of these are on the five frets that show. Below them, iOS 18's tap lands under the board instead.
        app.buttons["A fret 4"].tap()
        app.buttons["G fret 1"].tap()
        let flat = app.buttons["Name this chord D♭5"], sharp = app.buttons["Name this chord C♯5"]
        XCTAssertTrue(flat.waitForExistence(timeout: Self.uiTimeout), "the placer didn't open in flats")
        keep(app, "A custom chord, in flats")
        flip(to: "Sharps", in: app)
        XCTAssertTrue(sharp.waitForExistence(timeout: Self.uiTimeout), "the shape is still named in flats")
        XCTAssertFalse(flat.exists)
    }

    /// Draw your own's neck, beside *Names*: a spot that said C♯ says D♭, and the row's switch is in reach as the
    /// editor opens.
    @MainActor
    func testDrawYourOwnsNeckSwitches() {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        chooseTemplate("scales", in: app)
        let draw = app.segmentedControls.buttons["Draw your own"]
        XCTAssertTrue(draw.waitForExistence(timeout: Self.uiTimeout), "New exercise has no Draw your own")
        draw.tap()
        let sharp = app.buttons["A string, fret 4, C♯"], flat = app.buttons["A string, fret 4, D♭"]
        XCTAssertTrue(sharp.waitForExistence(timeout: Self.uiTimeout), "the neck has no C♯")
        flip(to: "Flats", in: app)
        XCTAssertTrue(flat.waitForExistence(timeout: Self.uiTimeout), "the neck still says C♯")
        XCTAssertFalse(sharp.exists)
        keep(app, "Draw your own, in flats")
    }

    /// Chromatic, the tuner names a note you play as you've chosen. Guided, it names your strings by their tuning, and a note
    /// as the string it's for, so there's nothing to switch.
    @MainActor
    func testTheTunerHasItWhileItsChromatic() {
        let guided = openTuner(mode: "guided")
        XCTAssertFalse(guided.switches[UITestHooks.accidentalSwitch].waitForExistence(timeout: 1),
                       "Guided has a switch that changes nothing")
        // The page keeps room for everything it can say over the note, and VoiceOver mustn't find the rest of it.
        XCTAssertTrue(guided.staticTexts["Listening…"].exists, "it doesn't say it's listening")
        XCTAssertFalse(guided.staticTexts["Too flat, tune up"].exists, "it says what it hasn't heard")
        guided.terminate()
        let chromatic = openTuner(mode: "chromatic")
        flip(to: "Flats", in: chromatic)
        keep(chromatic, "The tuner, chromatic, in flats")
        XCTAssertTrue(chromatic.buttons["Tune settings"].isHittable, "the switch took the settings' place")
    }

    // MARK: - Steps

    /// Tap the switch, which says one, and wait for it to say `other`. It's the one in reach: a custom chord covers the
    /// chord picker, whose own is still in the tree beneath it.
    @MainActor
    private func flip(to other: String, in app: XCUIApplication) {
        let all = app.descendants(matching: .any).matching(identifier: UITestHooks.accidentalSwitch)
        XCTAssertTrue(all.firstMatch.waitForExistence(timeout: Self.uiTimeout), "no ♯ | ♭ here")
        guard let control = all.allElementsBoundByIndex.last(where: \.isHittable) else {
            return XCTFail("♯ | ♭ isn't in reach")
        }
        XCTAssertNotEqual(control.value as? String, other, "it says \(other) already")
        control.tap()
        let flipped = expectation(for: NSPredicate(format: "value == %@", other), evaluatedWith: control)
        XCTAssertEqual(XCTWaiter().wait(for: [flipped], timeout: Self.uiTimeout), .completed,
                       "it says \(control.value as? String ?? "nothing"), not \(other)")
    }

    @MainActor
    private func openNotes(of quiz: String, in app: XCUIApplication) {
        openSettings(of: quiz, in: app)
        let notes = app.buttons[UITestHooks.quizOptionsPage("notes")]
        XCTAssertTrue(notes.waitForExistence(timeout: Self.uiTimeout), "no Notes row")
        XCTAssertTrue(scrollIntoView(notes, in: app), "the Notes row isn't reachable")
        notes.tap()
        XCTAssertTrue(app.navigationBars["Notes"].waitForExistence(timeout: Self.uiTimeout), "Notes didn't open")
    }

    @MainActor
    private func openTuner(mode: String) -> XCUIApplication {
        let app = launchApp(extraArguments: ["-tunerMode", mode])
        let toolkit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Toolkit, '")).firstMatch
        XCTAssertTrue(toolkit.waitForExistence(timeout: Self.uiTimeout), "no Toolkit on Home")
        XCTAssertTrue(tap(toolkit, until: app.navigationBars["Toolkit"], in: app), "the Toolkit didn't open")
        let tuner = app.buttons["Tuner, tune by ear or mic"]
        XCTAssertTrue(tap(tuner, until: app.buttons["Tune settings"], in: app), "the tuner didn't open")
        return app
    }

    /// A screenshot kept with the result, to look at.
    @MainActor
    private func keep(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
