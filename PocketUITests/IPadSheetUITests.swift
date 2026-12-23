import XCTest

/// **A sheet with a lot to show takes a page on an iPad** (ADR 0382 D4). The `PocketiPad` plan runs this, in CI's
/// `iPad smoke`. A phone's sheet is as wide as its window whatever it asks for, so there it skips.
final class IPadSheetUITests: UITestCase {

    /// A form sheet is 580 pt wide. *New exercise* is a page, and so is the chord picker over it, with six shapes to
    /// a row where the form had three.
    @MainActor
    func testTheChordPickerIsAPageWithSixShapesToARow() throws {
        try onIPad()
        continueAfterFailure = false
        let app = launchApp()
        openNewExerciseSheet(in: app)
        let sheet = app.navigationBars["New exercise"], picker = app.navigationBars["Add a chord"]
        XCTAssertTrue(settled(sheet))
        XCTAssertGreaterThan(sheet.frame.width, 650, "New exercise is a small form")
        keepScreenshot("new-exercise")

        chooseTemplate("chords", in: app)
        let add = app.buttons["Add chord"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: Self.uiTimeout), "Add chord missing from the editor")
        XCTAssertTrue(scrollIntoView(add, in: app), "Add chord not reachable by scrolling")
        XCTAssertTrue(tap(add, until: picker, in: app), "the chord picker didn't open")
        XCTAssertTrue(settled(picker))
        XCTAssertGreaterThan(picker.frame.width, 650, "the chord picker is a small form")

        XCTAssertTrue(app.buttons["chordPicker.page.movable"].waitForExistence(timeout: Self.uiTimeout))
        app.buttons["chordPicker.page.movable"].tap()
        let shapes = app.buttons.matching(NSPredicate(format: "label ENDSWITH ', choose a root'"))
        XCTAssertTrue(shapes.firstMatch.waitForExistence(timeout: Self.uiTimeout), "no movable shapes")
        XCTAssertTrue(settled(shapes.firstMatch))
        keepScreenshot("chord-picker")
        // In reading order, so the seventh starts the second row.
        let frames = (0..<7).map { shapes.element(boundBy: $0).frame }
        let firstRow = frames.prefix { abs($0.minY - frames[0].minY) < 2 }
        XCTAssertEqual(firstRow.count, 6, "shapes in the first row")
    }
}
