import XCTest

/// **The Goals sheet** (ADR 0354 D3–D6): the wiring the pure tests in `SessionGoalUseTests` can't
/// reach.
///
/// What it covers:
/// - A goal added on the *Today* tab is named in the line under the question.
/// - *Use for this session* switched off takes it out of that line.
/// - **Make long-term** moves it off Today and onto the bottom of the ranked list.
///
/// **One goal, named with a per-run token**, because the simulator keeps its store and today's goals
/// from an earlier run today are still today's. The new goal is the newest, so it leads the Today
/// list and the line names it first, however many are left over. It ends on the long-term list and
/// is deleted there, so nothing is left behind.
final class SessionGoalsSheetUITests: UITestCase {

    @MainActor
    func testATodaysGoalShapesTheLineAndMakeLongTermMovesItToTheRanking() {
        let app = launchApp()
        let name = "Today \(Int.random(in: 100_000...999_999))"

        let practice = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Practice,")).firstMatch
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout), "no Practice card on Home")
        XCTAssertTrue(tap(practice, until: app.navigationBars["Practice"], in: app), "Practice never opened")
        keepScreenshot("practice-hub", of: app)
        openTodaysSession(in: app)
        keepScreenshot("todays-session-question", of: app)

        // 1. Add a goal for today, named.
        openGoalsSheet(in: app)
        addTodaysGoal(named: name, in: app)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "the new goal isn't on the Today tab")
        keepScreenshot("goals-today", of: app)
        closeGoalsSheet(in: app)

        // 2. The line under the question names it (D4).
        let edit = app.buttons["Edit goals"]
        XCTAssertTrue(waitForValue(of: edit, containing: name),
                      "the line doesn't name today's goal: \(edit.value as? String ?? "nil")")

        // 3. Switched off, it leaves the line: the switch decides, not the tab.
        openGoalsSheet(in: app)
        let use = app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", "Use for this session")).firstMatch
        XCTAssertTrue(use.waitForExistence(timeout: Self.uiTimeout), "no Use for this session switch")
        setSwitch(use, isOn: false)
        closeGoalsSheet(in: app)
        XCTAssertTrue(waitForValue(of: edit, notContaining: name),
                      "switched off, the line still names it: \(edit.value as? String ?? "nil")")

        // 4. Make long-term: off Today, onto the ranking (D6). Switched back on first, so the switch
        //    isn't left off for anything after this.
        openGoalsSheet(in: app)
        setSwitch(use, isOn: true)
        let make = app.buttons["Make \(name) long-term"]
        XCTAssertTrue(make.waitForExistence(timeout: Self.uiTimeout), "no Make long-term on the goal's row")
        XCTAssertTrue(make.isEnabled, "Make long-term is off: the long-term list on this simulator is full")
        make.tap()
        XCTAssertTrue(waitForDisappearance(of: row), "Make long-term left the goal on the Today tab")

        let longTermTab = app.segmentedControls.buttons
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Long-term")).firstMatch
        XCTAssertTrue(longTermTab.waitForExistence(timeout: Self.uiTimeout), "no Long-term tab")
        longTermTab.tap()
        let ranked = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(name), rank ")).firstMatch
        XCTAssertTrue(ranked.waitForExistence(timeout: Self.uiTimeout),
                      "the goal isn't on the long-term list after Make long-term")
        XCTAssertTrue(scrollIntoView(ranked, in: app), "the moved goal isn't reachable on the long-term list")
        keepScreenshot("goals-long-term", of: app)

        // 5. Put the simulator back.
        ranked.swipeLeft()
        let delete = app.buttons["Delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: Self.uiTimeout), "no Delete on the moved goal's row")
        delete.tap()
        XCTAssertTrue(waitForDisappearance(of: ranked), "the moved goal was left behind")
        closeGoalsSheet(in: app)
    }

    // MARK: - Steps

    /// The screens this redesign drew, kept with the result so a run can be looked at, not only read
    /// (memory `design-defects-need-eyes`).
    @MainActor
    private func keepScreenshot(_ name: String, of app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// *Add a goal for today* → *Build speed* → renamed → Save, back on the sheet.
    @MainActor
    private func addTodaysGoal(named name: String, in app: XCUIApplication) {
        let add = app.buttons["Add a goal for today"]
        XCTAssertTrue(add.waitForExistence(timeout: Self.uiTimeout), "no Add a goal for today")
        add.tap()
        let template = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Build speed")).firstMatch
        XCTAssertTrue(template.waitForExistence(timeout: Self.uiTimeout), "the template picker never opened")
        template.tap()
        let field = app.textFields["Goal name"]
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "the goal editor never opened")
        clear(field, called: "the goal name")
        field.typeText(name)
        let save = app.navigationBars["New goal"].buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: Self.uiTimeout), "no Save on the goal editor")
        save.tap()
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["New goal"]), "Save didn't close the editor")
    }

    @MainActor
    private func closeGoalsSheet(in app: XCUIApplication) {
        let done = app.navigationBars["Goals"].buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: Self.uiTimeout), "no Done on the Goals sheet")
        done.tap()
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["Goals"]), "Done didn't close the Goals sheet")
    }

    /// Set a SwiftUI switch in a list row. The element is the whole row, label and all, and a tap on
    /// the label doesn't flip it, so the tap goes to the trailing edge, where the switch is drawn.
    @MainActor
    private func setSwitch(_ toggle: XCUIElement, isOn: Bool) {
        let want = isOn ? "1" : "0"
        for _ in 0..<3 where toggle.value as? String != want {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
            _ = waitForValue(of: toggle, equalTo: want, timeout: 2)
        }
        XCTAssertEqual(toggle.value as? String, want, "Use for this session didn't switch \(isOn ? "on" : "off")")
    }

    @MainActor
    private func waitForValue(of element: XCUIElement, containing text: String) -> Bool {
        wait(for: NSPredicate(format: "value CONTAINS %@", text), on: element)
    }

    @MainActor
    private func waitForValue(of element: XCUIElement, notContaining text: String) -> Bool {
        wait(for: NSPredicate(format: "NOT (value CONTAINS %@)", text), on: element)
    }

    @MainActor
    private func waitForValue(of element: XCUIElement, equalTo text: String,
                              timeout: TimeInterval = UITestCase.uiTimeout) -> Bool {
        wait(for: NSPredicate(format: "value == %@", text), on: element, timeout: timeout)
    }

    @MainActor
    private func wait(for predicate: NSPredicate, on element: XCUIElement,
                      timeout: TimeInterval = UITestCase.uiTimeout) -> Bool {
        let settled = expectation(for: predicate, evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: timeout) == .completed
    }
}
