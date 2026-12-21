import XCTest

/// **Repeats in a run editor** (ADR 0367 D1, D8): the row sets the value, the line under it says what the
/// rest comes to, its ⓘ says what each value does, and an edit to another of the run's settings keeps it.
/// The scale editor rebuilds its run through `ScaleRun.init` on every edit, which puts a run back to
/// straight on unless the value is carried across: wiring no unit test can see. What the rest plays is
/// `RunRepeatsExpansionTests`'.
///
/// It leaves through Cancel, so the store the simulator keeps between runs is unchanged.
final class RunRepeatsUITests: UITestCase {

    @MainActor
    func testRepeatsSaysWhatTheRestComesToAndOutlivesARhythmChange() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        let drill = app.cells.containing(.staticText, identifier: "A Minor Pentatonic").firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded A Minor Pentatonic")
        drill.tap()

        let edit = app.buttons["Edit the shape of this exercise"]
        XCTAssertTrue(edit.waitForExistence(timeout: Self.uiTimeout), "no Edit shape on the run screen")
        let sheet = app.navigationBars["Edit shape"]
        XCTAssertTrue(tap(edit, until: sheet, in: app), "Edit shape didn't open")

        let advanced = app.buttons["Advanced"]
        XCTAssertTrue(findByScrolling(advanced, in: app), "no Advanced in the scale editor")
        advanced.tap()

        let repeats = app.buttons["Repeats"]
        XCTAssertTrue(findByScrolling(repeats, in: app), "no Repeats row under Advanced")
        XCTAssertEqual(repeats.value as? String, "Straight on", "the seeded scale doesn't go straight on")

        // Its ⓘ says what each value does, and opens on its own, not the menu beside it.
        let explanation = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@",
                                                               "How the run comes round")).firstMatch
        XCTAssertTrue(tap(app.buttons["About Repeats"], until: explanation, in: app),
                      "Repeats has no ⓘ saying what it does")
        XCTAssertFalse(app.buttons["After a bar's rest"].waitForExistence(timeout: 1),
                       "the ⓘ opened the Repeats menu as well")
        // A popover, tapped away; at the accessibility text sizes a sheet, which has several dismiss
        // regions and may need swiping down. Only a sheet still up after the whole wait is swiped: on a
        // slow runner a look at the screen took seconds, a 3 s wait ran out before one showed the popover
        // gone, and the swipe then found nothing to swipe.
        let dismiss = app.otherElements["PopoverDismissRegion"].firstMatch
        if dismiss.exists { dismiss.tap() }
        if !waitForDisappearance(of: explanation, timeout: Self.uiTimeout), explanation.exists {
            explanation.swipeDown()
        }
        XCTAssertTrue(waitForDisappearance(of: explanation), "the ⓘ's explanation didn't close")

        choose("On beat 1", from: repeats, in: app)
        let line = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "starts again on beat 1"))
            .firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: Self.uiTimeout), "no line under Repeats saying the rest")
        print("REPEATS LINE: \(line.label)")

        // A rhythm change goes through the run's init, and has to bring Repeats with it.
        let rhythm = app.buttons["Scale rhythm"]
        XCTAssertTrue(findByScrolling(rhythm, in: app), "no Rhythm row under Advanced")
        choose(rhythm.value as? String == "Eighths" ? "Triplets" : "Eighths", from: rhythm, in: app)
        XCTAssertTrue(waitForValue("On beat 1", on: repeats), "a rhythm change put the run back to straight on")

        // Out without keeping any of it.
        sheet.buttons["Cancel"].tap()
        let leave = app.buttons["Leave"]
        XCTAssertTrue(leave.waitForExistence(timeout: Self.uiTimeout), "Cancel didn't ask about the changes")
        leave.tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "Leave didn't close the sheet")
    }

    // MARK: - Steps

    /// Open a menu row and pick `option`, then wait for the row to say it.
    @MainActor
    private func choose(_ option: String, from menu: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(scrollIntoView(menu, in: app), "\(menu.label) is out of reach")
        menu.tap()
        let item = app.buttons[option]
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
