import XCTest

/// **Another scale, root or layout opens on its most common shape** (ADR 0429), whatever shape the run was on. Which shape
/// that is has unit tests (`MostCommonShapeTests`); this holds the editors' menus to it. Nothing is created: each form is
/// left unsaved.
final class MostCommonShapeUITests: UITestCase {

    /// Each change is made from a shape that isn't the most common one, so the badge coming back is the change's doing.
    @MainActor
    func testAnotherScaleRootOrLayoutOpensOnItsMostCommonShape() {
        let app = newExercise(from: "scales")
        let badge = app.staticTexts["Most common position"]
        stepAway(from: badge, in: app)
        choose("Major", from: "Scale, Minor Pentatonic", in: app)
        XCTAssertTrue(badge.waitForExistence(timeout: Self.uiTimeout), "another scale kept the shape's number")

        stepAway(from: badge, in: app)
        choose("C", from: "Root note, A", in: app)
        XCTAssertTrue(badge.waitForExistence(timeout: Self.uiTimeout), "another root kept the shape's number")

        stepAway(from: badge, in: app)
        choose("3 Notes / String", from: "Layout, Box", in: app)
        let first = app.staticTexts["Pattern 1"]
        XCTAssertTrue(first.waitForExistence(timeout: Self.uiTimeout), "three per string kept the box's number")
        stepAway(from: first, in: app)
        choose("Box", from: "Layout, 3 Notes / String", in: app)
        XCTAssertTrue(badge.waitForExistence(timeout: Self.uiTimeout), "back on the box, it kept the pattern's number")
    }

    /// An arpeggio does the same when its chord or its root changes.
    @MainActor
    func testAnotherChordOrRootOpensOnItsMostCommonShape() {
        let app = newExercise(from: "arpeggios")
        let badge = app.staticTexts["Most common position"]
        stepAway(from: badge, in: app)
        choose("Major 7", from: "Arpeggio quality, Minor 7", in: app)
        XCTAssertTrue(badge.waitForExistence(timeout: Self.uiTimeout), "another chord kept the shape's number")

        stepAway(from: badge, in: app)
        choose("C", from: "Root note, A", in: app)
        XCTAssertTrue(badge.waitForExistence(timeout: Self.uiTimeout), "another root kept the shape's number")
    }

    // MARK: - Steps

    /// A new exercise from one of the templates, with its shape on screen.
    @MainActor
    private func newExercise(from template: String) -> XCUIApplication {
        let app = launchApp()
        openNewExerciseSheet(in: app)
        chooseTemplate(template, in: app)
        XCTAssertTrue(findByScrolling(app.staticTexts["Most common position"], in: app),
                      "a new exercise isn't on its most common shape")
        return app
    }

    /// To the shape before the one it's on, or to the next where it's on the first. Neither is the most common, so what says
    /// it is goes.
    @MainActor
    private func stepAway(from badge: XCUIElement, in app: XCUIApplication) {
        let position = editorStepper("Position", in: app)
        XCTAssertTrue(scrollIntoReach(position, in: app), "Position not reachable by scrolling")
        press(.back, of: position)
        if !badge.waitForNonExistence(timeout: 2) { press(.forward, of: position) }
        XCTAssertTrue(badge.waitForNonExistence(timeout: Self.uiTimeout), "the shape beside it is the most common too")
    }

    /// Pick `option` from the menu that reads `label`. It's over Position, so stepping that can leave it scrolled under the
    /// title bar, where it still counts as hittable and a tap hits the bar.
    @MainActor
    private func choose(_ option: String, from label: String, in app: XCUIApplication) {
        let menu = app.buttons[label], item = app.buttons[option]
        _ = menu.waitForExistence(timeout: 2)
        let clearOfTheBar = app.frame.height / 5
        until(menu.exists && menu.frame.minY >= clearOfTheBar, atMost: 5) { drag(app, from: 0.4, to: 0.6) }
        XCTAssertTrue(menu.exists, "nothing reads '\(label)'")
        XCTAssertTrue(tap(menu, until: item, in: app), "no \(option) under \(label)")
        item.tap()
    }
}
