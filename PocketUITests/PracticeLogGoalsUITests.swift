import XCTest

/// **Goals** (ADR 0351 D6, D7): the row beside *When you play* opens the Goals screen, which lists the
/// goals with their time, opens a row onto what its time went on, shows *Time most days* and the
/// footnote, and Back returns to the Practice log.
///
/// Launched with `-seedHistory` and `-seedGoals`: the first gives the current month practice when the
/// store is empty, the second writes the seed's two goals even when earlier tests have already
/// logged runs and `-seedHistory` wrote nothing. Rows are found by identifier: their labels carry the
/// month's minutes, which move with the seed's dates and with whatever earlier tests logged.
final class PracticeLogGoalsUITests: UITestCase {

    @MainActor
    func testTheGoalsRowOpensTheGoalsWithTheirTime() {
        let app = launchApp(extraArguments: ["-seedHistory", "-seedGoals"])

        let door = app.buttons[UITestHooks.practiceLogDoor]
        XCTAssertTrue(door.waitForExistence(timeout: Self.uiTimeout), "no This week strip on Home")
        let log = app.navigationBars["Practice log"]
        XCTAssertTrue(tapItem(door, revealing: log), "the This week strip opened no Practice log")

        let row = app.buttons[UITestHooks.practiceLogGoals]
        XCTAssertTrue(findByScrolling(row, in: app), "no Goals row under the month")
        XCTAssertTrue(row.label.hasPrefix("Goals"), "the row reads \(row.label)")
        XCTAssertTrue(row.label.contains("on goals") || row.label.contains("free play"),
                      "the row doesn't say where the month's time went: \(row.label)")
        let screen = app.navigationBars["Goals"]
        XCTAssertTrue(tapItem(row, revealing: screen), "the row opened nothing")

        // The seed's first-ranked goal is listed: set 48 days before the seed, so before some of this
        // month's practice even when it had no time.
        let goals = app.descendants(matching: .any).matching(identifier: UITestHooks.practiceGoalsRow)
        let first = goals.matching(NSPredicate(format: "label BEGINSWITH %@",
                                               "1, Improvise over a blues without thinking about it, ")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: Self.uiTimeout),
                      "no first-ranked goal; rows: \(goals.allElementsBoundByIndex.map(\.label))")

        // A row with time opens onto what it went on, in place.
        let opening = app.buttons.matching(identifier: UITestHooks.practiceGoalsRow).firstMatch
        XCTAssertTrue(opening.exists, "no goal row has anything to open")
        opening.tap()
        XCTAssertEqual(opening.value as? String, "Open", "the row \(opening.label) didn't open")

        let middleDay = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "A middle day you played, ")).firstMatch
        XCTAssertTrue(findByScrolling(middleDay, in: app), "Time most days shows no middle day")
        let footnote = app.staticTexts.containing(NSPredicate(
            format: "label CONTAINS %@", "change your goals in Practice ▸ Start today's session ▸ Edit goals"))
        XCTAssertTrue(footnote.firstMatch.exists, "no footnote saying where goals are changed")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "practice-log-goals"
        shot.lifetime = .keepAlways
        add(shot)

        screen.buttons["Practice log"].tap()
        XCTAssertTrue(log.waitForExistence(timeout: Self.uiTimeout), "Back didn't return to the Practice log")
    }
}
