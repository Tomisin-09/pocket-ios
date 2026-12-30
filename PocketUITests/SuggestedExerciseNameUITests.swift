import XCTest

/// ADR 0334: the New exercise form's name follows its options until it's typed over. The rules are
/// unit-tested (`SuggestedExerciseNameTests`); this holds the wiring, the `onChange` that carries a new
/// suggestion into the field, which no unit test reaches. Nothing is created: the form is left unsaved.
final class SuggestedExerciseNameUITests: UITestCase {
    /// Scales opens named for the box it shows. *Draw your own* leaves nothing to name, so the name goes
    /// and comes back with *Generate*. Another scale names it again, for its most common shape (ADR 0429), from a menu
    /// that keeps its scales in named groups (ADR 0328 D8, 0414 D4). A typed name stays through the switch.
    @MainActor
    func testTheNameFollowsTheOptionsUntilItIsTypedOver() {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        chooseTemplate("scales", in: app)
        let field = app.textFields[UITestHooks.exerciseNameField]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "New scales has no name field")
        XCTAssertEqual(text(of: field), "A minor pentatonic · fret 5", "the form didn't open named for its box")

        let draw = app.segmentedControls.buttons["Draw your own"]
        let generate = app.segmentedControls.buttons["Generate"]
        draw.tap()
        XCTAssertTrue(waitForText("", in: field), "Draw your own kept the scale's name: “\(text(of: field))”")
        generate.tap()
        XCTAssertTrue(waitForText("A minor pentatonic · fret 5", in: field),
                      "Generate didn't bring the name back: “\(text(of: field))”")

        let scale = app.buttons["Scale, Minor Pentatonic"]
        XCTAssertTrue(scrollIntoReach(scale, in: app), "no Scale menu within reach")
        scale.tap()
        XCTAssertTrue(app.staticTexts["Major and its modes"].waitForExistence(timeout: Self.uiTimeout),
                      "the menu's groups have no names")
        app.buttons["Dorian"].tap()
        XCTAssertTrue(waitForText("A Dorian · fret 5", in: field),
                      "another scale didn't name it again: “\(text(of: field))”")

        focus(field)
        // Not a tap at the end and a burst of deletes: on iOS 18 that tap doesn't move the caret, which
        // the focusing tap had left in front of "fret 5", and the name read "My boxfret 5".
        clear(field, called: "the name field")
        field.typeText("My box")
        draw.tap()
        // Give a wrong follow its chance to land before reading the field.
        XCTAssertFalse(waitForText("", in: field, timeout: 2), "a typed name was replaced")
        XCTAssertEqual(text(of: field), "My box", "the typed name didn't survive Draw your own")
    }

    // MARK: - Steps

    /// What the field holds. XCUI reports an empty field's placeholder as its value, so that reads as "".
    @MainActor
    private func text(of field: XCUIElement) -> String {
        let value = field.value as? String ?? ""
        return value == field.placeholderValue ? "" : value
    }

    @MainActor
    private func waitForText(_ expected: String, in field: XCUIElement, timeout: TimeInterval? = nil) -> Bool {
        let deadline = Date().addingTimeInterval(timeout ?? Self.uiTimeout)
        repeat {
            if text(of: field) == expected { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        } while Date() < deadline
        return text(of: field) == expected
    }

    /// A tap doesn't always give a field focus, and typing without it fails outright, so tap until it has.
    @MainActor
    private func focus(_ field: XCUIElement) {
        let focused = NSPredicate(format: "hasKeyboardFocus == true")
        for _ in 1...3 {
            field.tap()
            let wait = expectation(for: focused, evaluatedWith: field)
            if XCTWaiter().wait(for: [wait], timeout: 2) == .completed { return }
        }
    }
}
