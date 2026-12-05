import XCTest

/// A drill renamed from its details sheet (ADR 0339): the name row holds its name, Done keeps a new one,
/// and the run screen behind the sheet takes it.
///
/// It renames a drill it makes itself, never a seeded one: `Alternate Picking` and the rest are what
/// other classes find their rows by. The drill stays behind (the simulator keeps its store, and the
/// library's delete waits for SwiftData's autosave, which a test ends before), so the classes that look
/// for a seeded drill swipe to it rather than expect it on the first screen.
final class ExerciseRenameUITests: UITestCase {

    @MainActor
    func testADrillIsRenamedOnDone() throws {
        let app = launchApp()
        let stamp = String(UUID().uuidString.prefix(4))
        let before = "Rename me \(stamp)"
        let after = "Renamed \(stamp)"

        openNewExerciseSheet(in: app)
        chooseTemplate("basic", in: app)
        let field = app.textFields[UITestHooks.exerciseNameField]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "the configure step has no name field")
        field.tap()
        field.typeText(before)
        app.navigationBars.buttons["Create"].tap()

        let info = app.buttons["Exercise details"]
        XCTAssertTrue(info.waitForExistence(timeout: Self.uiTimeout), "the new drill's run screen didn't open")
        info.tap()
        let bar = app.navigationBars["Exercise details"]
        XCTAssertTrue(bar.waitForExistence(timeout: Self.uiTimeout), "the details sheet didn't open")

        let name = app.textFields["Exercise name"]
        XCTAssertTrue(name.waitForExistence(timeout: Self.uiTimeout), "About has no name field")
        XCTAssertEqual(name.value as? String, before)
        // Wait for the ✕ to go before typing: a tap lost to a busy simulator otherwise reads as a rename
        // that kept the old text, "Rename me 7425Renamed 7425".
        let clear = app.buttons["Clear text"]
        clear.tap()
        XCTAssertTrue(waitForDisappearance(of: clear), "the ✕ didn't clear the name")
        name.tap()
        name.typeText(after)
        bar.buttons["Done"].tap()

        let runScreen = app.navigationBars[after]
        XCTAssertTrue(runScreen.waitForExistence(timeout: Self.uiTimeout),
                      "the run screen still shows the old name after Done")

        // The library lists it under the new name.
        runScreen.buttons.element(boundBy: 0).tap()
        let row = app.cells.containing(.staticText, identifier: after).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "the library doesn't list the new name")
    }
}
