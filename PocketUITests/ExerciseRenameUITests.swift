import XCTest

/// A drill renamed from its details sheet (ADR 0339): the name row holds its name, Done keeps a new one,
/// and the run screen behind the sheet takes it.
///
/// It renames a drill it makes itself, never a seeded one: `Alternate Picking` and the rest are what
/// other classes find their rows by. Then it deletes it, and relaunches to find it gone: the library's
/// delete is saved as the undo window closes, not left to autosave, which an app closed straight after
/// never ran. Before that, this drill stayed behind in every run and pushed the seeded drills down.
final class ExerciseRenameUITests: UITestCase {

    @MainActor
    func testADrillIsRenamedOnDone() throws {
        let app = launchApp()
        let stamp = String(UUID().uuidString.prefix(4))
        let before = "Rename me \(stamp)"
        let after = "Renamed \(stamp)"
        let bar = openDetails(ofANewDrill: before, in: app)
        rename(before, to: after, in: app)
        bar.buttons["Done"].tap()

        let runScreen = app.navigationBars[after]
        XCTAssertTrue(runScreen.waitForExistence(timeout: Self.uiTimeout),
                      "the run screen still shows the old name after Done")

        // The library lists it under the new name. Delete it and leave at once, which closes the undo window, then close
        // the app: the delete holds.
        runScreen.buttons.element(boundBy: 0).tap()
        delete(after, in: app)

        let relaunched = launchApp()
        try openExercisesFromHome(in: relaunched)
        let search = relaunched.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: Self.uiTimeout), "the library has no search")
        search.tap()
        search.typeText(after)
        let noMatch = relaunched.staticTexts["No exercises match “\(after)”."]
        XCTAssertTrue(noMatch.waitForExistence(timeout: Self.uiTimeout),
                      "the deleted drill came back when the app was closed straight after")
    }

    /// A linked song opens in the player, which closes the sheet with no Done. It keeps what Done would (ADR 0400 D3).
    @MainActor
    func testARenameIsKeptWhenALinkedSongOpens() {
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument])
        let stamp = String(UUID().uuidString.prefix(4))
        let before = "Link me \(stamp)", after = "Linked \(stamp)"
        openDetails(ofANewDrill: before, in: app)
        let songs = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Songs")).firstMatch
        let list = app.navigationBars["Songs"], picker = app.navigationBars["Link songs"]
        XCTAssertTrue(scrollIntoReach(songs, in: app), "no Songs row")
        XCTAssertTrue(tap(songs, until: list, in: app), "Songs didn't open")
        XCTAssertTrue(tap(app.buttons["Link songs"], until: picker, in: app), "no songs to link")
        let song = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test")).firstMatch
        XCTAssertTrue(findByScrolling(song, in: app), "the seeded song isn't in the picker")
        song.tap()
        picker.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: picker), "the picker didn't close")
        list.buttons.firstMatch.tap()
        XCTAssertTrue(waitForDisappearance(of: list), "Songs didn't go back")

        rename(before, to: after, in: app)
        dismissKeyboard(in: app)
        XCTAssertTrue(scrollIntoReach(songs, in: app))
        XCTAssertTrue(tap(songs, until: list, in: app), "Songs didn't open again")
        song.tap()
        XCTAssertTrue(songPlayerIsReady(in: app), "the linked song didn't open")
        app.buttons["Back to library"].tap()
        let runScreen = app.navigationBars[after]
        XCTAssertTrue(runScreen.waitForExistence(timeout: Self.uiTimeout), "the new name went with the sheet")
        runScreen.buttons.element(boundBy: 0).tap()
        delete(after, in: app)
    }
}

// MARK: - Steps

private extension ExerciseRenameUITests {

    /// Makes a drill, which opens its run screen, and opens its details.
    @MainActor @discardableResult
    func openDetails(ofANewDrill name: String, in app: XCUIApplication) -> XCUIElement {
        openNewExerciseSheet(in: app)
        chooseTemplate("basic", in: app)
        let field = app.textFields[UITestHooks.exerciseNameField]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "the configure step has no name field")
        field.tap()
        field.typeText(name)
        app.navigationBars.buttons["Create"].tap()

        let info = app.buttons["Exercise details"]
        XCTAssertTrue(info.waitForExistence(timeout: Self.uiTimeout), "the new drill's run screen didn't open")
        info.tap()
        let bar = app.navigationBars["Exercise details"]
        XCTAssertTrue(bar.waitForExistence(timeout: Self.uiTimeout), "the details sheet didn't open")
        return bar
    }

    @MainActor
    func rename(_ before: String, to after: String, in app: XCUIApplication) {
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
    }

    /// Deletes a drill from the library, and leaves it for Practice.
    @MainActor
    func delete(_ drill: String, in app: XCUIApplication) {
        let row = app.cells.containing(.staticText, identifier: drill).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "the library doesn't list the new name")
        XCTAssertTrue(scrollIntoView(row, in: app), "the renamed drill isn't in reach")
        row.swipeLeft()
        let delete = app.buttons["Delete \(drill)"]
        XCTAssertTrue(delete.waitForExistence(timeout: Self.uiTimeout), "the trailing swipe offered no Delete")
        delete.tap()
        app.navigationBars["Exercises"].buttons["Practice"].tap()
        XCTAssertTrue(app.navigationBars["Practice"].waitForExistence(timeout: Self.uiTimeout),
                      "leaving the library didn't go back to Practice")
    }
}
