import XCTest

/// **A new exercise is saved as it's made** (ADR 0318 D9). It used to wait for SwiftData's autosave, so an app that
/// closed in the seconds after *Create* came back without it. Each test deletes what it makes, so no leftover pushes
/// the seeded exercises down for another class.
final class NewExerciseSavedUITests: UITestCase {

    /// The first save fails on purpose: the sheet stays up and says so, and *Try again* saves the exercise and opens
    /// it. Closing the app at that moment leaves one of it. Then the same for a copy made with *Duplicate*.
    @MainActor
    func testAnExerciseAndItsCopyOutliveAnAppClosedStraightAway() throws {
        let name = "Kept \(Int.random(in: 1000...9999))"
        let app = createWithAFailedSave(name)
        app.alerts["Couldn’t save"].buttons["Try again"].tap()
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: Self.uiTimeout),
                      "Try again didn't open the new exercise")

        let second = launchApp()   // closes the first, with the new exercise a moment old
        let row = try find(name, count: 1, in: second)
        row.press(forDuration: 1.2)
        let duplicate = second.buttons["Duplicate"]
        XCTAssertTrue(duplicate.waitForExistence(timeout: Self.uiTimeout), "the row's menu has no Duplicate")
        duplicate.tap()
        XCTAssertTrue(waitForDisappearance(of: duplicate), "the row's menu stayed open")

        let third = launchApp()
        _ = try find(name, count: 2, in: third)
        deleteAll(named: name, in: third)
    }

    /// *Cancel* doesn't lose it, and doesn't leave a sheet that would make a second: the exercise opens.
    @MainActor
    func testCancelOpensTheExerciseItCouldNotSave() throws {
        let name = "Unsaved \(Int.random(in: 1000...9999))"
        let app = createWithAFailedSave(name)
        app.alerts["Couldn’t save"].buttons["Cancel"].tap()
        let screen = app.navigationBars[name]
        XCTAssertTrue(screen.waitForExistence(timeout: Self.uiTimeout), "Cancel didn't open the new exercise")
        screen.buttons.element(boundBy: 0).tap()
        _ = try find(name, count: 1, in: app, fromHome: false)
        deleteAll(named: name, in: app)
    }

    // MARK: - Steps

    /// Fills in New basic and taps Create, with the save from the sheet's file failing once.
    @MainActor
    private func createWithAFailedSave(_ name: String) -> XCUIApplication {
        let app = launchApp(extraArguments: [UITestHooks.failSaveInArgument, "Pocket/NewExerciseSheet.swift"])
        openNewExerciseSheet(in: app)
        chooseTemplate("basic", in: app)
        let field = app.textFields[UITestHooks.exerciseNameField]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "New basic has no name field")
        field.tap()
        field.typeText(name)
        let create = app.navigationBars.buttons["Create"]
        create.tap()
        XCTAssertTrue(app.alerts["Couldn’t save"].waitForExistence(timeout: Self.uiTimeout),
                      "a new exercise that couldn't be saved said nothing")
        XCTAssertTrue(create.exists, "the sheet closed on an exercise that wasn't saved")
        return app
    }

    /// The library searched for `name`: `count` rows hold it. Returns the first.
    @MainActor
    private func find(_ name: String, count: Int, in app: XCUIApplication,
                      fromHome: Bool = true) throws -> XCUIElement {
        if fromHome { try openExercisesFromHome(in: app) }
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: Self.uiTimeout), "the library has no search")
        search.tap()
        search.typeText(name)
        let found = rows(of: name, in: app)
        let all = expectation(for: NSPredicate(format: "count == \(count)"), evaluatedWith: found)
        XCTAssertEqual(XCTWaiter().wait(for: [all], timeout: Self.uiTimeout), .completed,
                       "the library has \(found.count) of \(name), not \(count)")
        return found.firstMatch
    }

    @MainActor
    private func rows(of name: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.cells.containing(NSPredicate(format: "label BEGINSWITH %@", name))
    }

    /// Deletes every row the search left, then leaves the app, which closes the last one's Undo and saves.
    @MainActor
    private func deleteAll(named name: String, in app: XCUIApplication) {
        while rows(of: name, in: app).firstMatch.exists {
            let before = rows(of: name, in: app).count
            rows(of: name, in: app).firstMatch.swipeLeft()
            let delete = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Delete \(name)")).firstMatch
            XCTAssertTrue(delete.waitForExistence(timeout: Self.uiTimeout), "the trailing swipe offered no Delete")
            delete.tap()
            let fewer = expectation(for: NSPredicate(format: "count < \(before)"),
                                    evaluatedWith: rows(of: name, in: app))
            XCTAssertEqual(XCTWaiter().wait(for: [fewer], timeout: Self.uiTimeout), .completed, "Delete left the row")
        }
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: Self.uiTimeout), "the app never left the screen")
    }
}
