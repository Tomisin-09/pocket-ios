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

    /// The way in from a song: hold a loop, and *Edit loop* is a small sheet. *Improvise* and *Active listening* over it,
    /// and *Name the notes* over that, are pages all the same. A sheet that set a height of its own came up as small as
    /// the one under it (ADR 0413 D10).
    @MainActor
    func testALoopsBigSheetsArePagesOverEditLoop() throws {
        try onIPad()
        continueAfterFailure = false
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument])
        let library = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Song library,'")).firstMatch
        XCTAssertTrue(library.waitForExistence(timeout: Self.uiTimeout), "no Song library on Home")
        XCTAssertTrue(tap(library, until: app.navigationBars["Library"], in: app), "the library didn't open")
        let song = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Naming test'")).firstMatch
        XCTAssertTrue(song.waitForExistence(timeout: Self.uiTimeout), "the seeded song isn't in the library")
        XCTAssertTrue(scrollIntoView(song, in: app), "the seeded song isn't reachable")
        song.tap()
        XCTAssertTrue(songPlayerIsReady(in: app), "the song player never opened")

        let loop = app.buttons["Play Verse riff"], edit = app.navigationBars["Edit loop"]
        XCTAssertTrue(loop.waitForExistence(timeout: Self.uiTimeout), "no Verse riff row")
        loop.press(forDuration: 1.0)
        XCTAssertTrue(edit.waitForExistence(timeout: Self.uiTimeout), "holding the loop didn't open Edit loop")
        XCTAssertTrue(settled(edit))
        XCTAssertLessThan(edit.frame.width, 650, "Edit loop isn't the small sheet this is about")

        let improvise = openPage("Improvise", from: app.buttons["Improvise over this loop"], in: app)
        improvise.buttons["Done"].tap()
        XCTAssertTrue(improvise.waitForNonExistence(timeout: Self.uiTimeout), "Improvise didn't close")
        openPage("Active listening", from: app.buttons["Active listening on this loop"], in: app)
        openPage("Name the notes", from: app.buttons["count.saved.name"], in: app)
    }

    /// Opens the sheet called `title` by its `door`, and checks that it's a page. Returns its bar.
    @MainActor @discardableResult
    private func openPage(_ title: String, from door: XCUIElement, in app: XCUIApplication) -> XCUIElement {
        let bar = app.navigationBars[title]
        XCTAssertTrue(drag(to: door, in: app), "the way into \(title) is out of reach")
        XCTAssertTrue(tap(door, until: bar, in: app), "\(title) didn't open")
        XCTAssertTrue(settled(bar))
        XCTAssertGreaterThan(bar.frame.width, 650, "\(title) is a small form")
        keepScreenshot(title)
        return bar
    }

    /// Drags a sheet's rows up until `element` is drawn and in reach. The drag stays in the middle of the screen, inside a
    /// small sheet as well as a page.
    @MainActor
    private func drag(to element: XCUIElement, in app: XCUIApplication) -> Bool {
        _ = element.waitForExistence(timeout: 2)
        for _ in 0..<12 where !(element.exists && element.isHittable) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)),
                       withVelocity: .default, thenHoldForDuration: 0.3)
        }
        return element.exists && element.isHittable
    }
}
