import XCTest

/// **Sequence in the run editors** (ADRs 0427, 0428): the row offers what the run can play, by the name that's true there,
/// says the notes under it, and keeps what's chosen through the run's other settings. Each editor makes its run afresh on
/// every edit, and has to hand the choice on, which no unit test can see. The notes and their names are
/// `SequencedRunTests`'. Nothing is created: each form is left unsaved.
final class SequenceUITests: UITestCase {

    /// Arpeggios have it too, and a rhythm change keeps it.
    @MainActor
    func testAnArpeggioIsPlayedInASequenceAndKeepsIt() {
        let app = openAdvanced(in: "arpeggios")
        let sequence = app.buttons["Sequence"], line = app.staticTexts["editor.sequenceLine"]
        XCTAssertTrue(findByScrolling(sequence, in: app), "an arpeggio has no Sequence under Advanced")
        XCTAssertEqual(sequence.value as? String, "Straight")
        XCTAssertFalse(line.exists, "Straight has notes to say")

        let offered = ["Straight", "Skip one", "Skip two", "Groups of 3", "Groups of 4"]
        XCTAssertEqual(choices(of: sequence, in: app), offered)
        choose("Groups of 3", from: sequence, in: app)
        XCTAssertTrue(waitForLabel("A C E, C E G, E G A and so on, up and back.", on: line), "it reads '\(line.label)'")

        let rhythm = app.buttons["Arpeggio rhythm"]
        XCTAssertTrue(findByScrolling(rhythm, in: app), "no Rhythm row under Advanced")
        choose(rhythm.value as? String == "Eighths" ? "Triplets" : "Eighths", from: rhythm, in: app)
        XCTAssertTrue(waitForValue("Groups of 3", on: sequence), "a rhythm change put the run back to straight")
    }

    /// The same choice is *Skip one* in a pentatonic and *In 3rds* in Major. An octave is too short for 6ths, so the run goes
    /// straight there, and two octaves bring them back.
    @MainActor
    func testASequenceGoesByItsScaleAndComesBackWithTheOctaves() {
        let app = openAdvanced(in: "scales")
        let sequence = app.buttons["Sequence"], line = app.staticTexts["editor.sequenceLine"]
        XCTAssertTrue(findByScrolling(sequence, in: app), "no Sequence under Advanced")
        choose("Skip one", from: sequence, in: app)
        XCTAssertTrue(waitForLabel("A D, C E, D G and so on, up and back.", on: line), "it reads '\(line.label)'")

        // The scale is at the top of the form, over the board.
        let scale = app.buttons["Scale, Minor Pentatonic"], major = app.buttons["Major"]
        for _ in 0..<5 where !scale.isHittable { drag(app, from: 0.45, to: 0.75) }
        scale.tap()
        XCTAssertTrue(major.waitForExistence(timeout: Self.uiTimeout), "no Major among the scales")
        major.tap()
        XCTAssertTrue(app.buttons["Scale, Major"].waitForExistence(timeout: Self.uiTimeout), "the scale didn't change")
        XCTAssertTrue(findByScrolling(sequence, in: app), "no Sequence under Advanced")
        XCTAssertTrue(waitForValue("In 3rds", on: sequence), "it's \(sequence.value ?? "nothing") in Major")

        choose("In 6ths", from: sequence, in: app)
        XCTAssertTrue(waitForLabel("A F♯, B G♯, C♯ A and so on, up and back.", on: line), "it reads '\(line.label)'")
        let octaves = app.segmentedControls["editor.octaves"]
        XCTAssertTrue(scrollIntoReach(octaves, in: app), "Octaves not reachable by scrolling")
        octaves.buttons["1"].tap()
        XCTAssertTrue(waitForValue("Straight", on: sequence), "an octave in 6ths")
        XCTAssertTrue(line.waitForNonExistence(timeout: Self.uiTimeout), "the 6ths' notes are still said")
        octaves.buttons["2"].tap()
        XCTAssertTrue(waitForValue("In 6ths", on: sequence), "the choice was lost")
    }

    // MARK: - Steps

    /// Everything a menu row offers, in order. It's left open.
    @MainActor
    private func choices(of menu: XCUIElement, in app: XCUIApplication) -> [String] {
        XCTAssertTrue(scrollIntoView(menu, in: app), "\(menu.label) is out of reach")
        menu.tap()
        let names = ["Straight", "In 3rds", "Skip one", "In 4ths", "Skip two", "In 6ths", "In triads", "Groups of 3",
                     "Groups of 4"]
        XCTAssertTrue(app.buttons["Groups of 3"].waitForExistence(timeout: Self.uiTimeout), "the menu didn't open")
        return names.filter { app.buttons[$0].exists }
    }

    /// Pick `option` from a menu row, opening it first unless it's open, then wait for the row to say it.
    @MainActor
    private func choose(_ option: String, from menu: XCUIElement, in app: XCUIApplication) {
        let item = app.buttons[option]
        if !item.exists {
            XCTAssertTrue(scrollIntoView(menu, in: app), "\(menu.label) is out of reach")
            menu.tap()
        }
        XCTAssertTrue(item.waitForExistence(timeout: Self.uiTimeout), "\(option) isn't in \(menu.label)'s menu")
        item.tap()
        XCTAssertTrue(waitForValue(option, on: menu), "\(menu.label) doesn't say \(option)")
    }

    @MainActor
    private func waitForValue(_ value: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }
}
