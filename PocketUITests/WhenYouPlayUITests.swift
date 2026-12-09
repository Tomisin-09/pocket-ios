import XCTest

/// **When you play** (ADR 0351 D5): the row under the month opens its screen, each answer of the switch
/// shows its rows, and Back returns to the Practice log.
///
/// Launched with `-seedHistory`, which writes only into a store with no runs and always practises
/// today, so the current month has practice and the *More about* section is there. The row and the
/// switch are found by identifier: the row's label is its answer, which moves with the hour and the
/// seed's dates.
final class WhenYouPlayUITests: UITestCase {

    @MainActor
    func testTheRowOpensWhenYouPlayAndEachAnswerShowsItsRows() {
        let app = launchApp(extraArguments: ["-seedHistory"])

        let door = app.buttons[UITestHooks.practiceLogDoor]
        XCTAssertTrue(door.waitForExistence(timeout: Self.uiTimeout), "no This week strip on Home")
        let log = app.navigationBars["Practice log"]
        XCTAssertTrue(tapItem(door, revealing: log), "the This week strip opened no Practice log")

        let row = app.buttons[UITestHooks.practiceLogWhenYouPlay]
        XCTAssertTrue(findByScrolling(row, in: app), "no When you play row under the month")
        XCTAssertTrue(row.label.hasPrefix("When you play"), "the row reads \(row.label)")
        let screen = app.navigationBars["When you play"]
        XCTAssertTrue(tapItem(row, revealing: screen), "the row opened nothing")

        // Time of day is what it opens on: the four parts, each with its hours.
        XCTAssertTrue(element(labelled: "Evening, 5–10pm, ", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "Time of day shows no Evening row")
        XCTAssertTrue(element(labelled: "Late, after 10pm, ", in: app).exists, "Time of day shows no Late row")

        let answers = app.segmentedControls[UITestHooks.whenYouPlayAnswer]
        XCTAssertTrue(answers.exists, "no switch on When you play")

        answers.buttons["Day"].tap()
        XCTAssertTrue(element(labelled: "Monday, ", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "Day shows no Monday row")
        XCTAssertTrue(element(labelled: "Sunday, ", in: app).exists, "Day shows no Sunday row")

        answers.buttons["Length"].tap()
        let footnote = app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS %@", "A sitting is practice with no gap longer than 30 minutes"))
        XCTAssertTrue(footnote.firstMatch.waitForExistence(timeout: Self.uiTimeout), "Length has no footnote")
        XCTAssertFalse(footnote.firstMatch.label.hasPrefix("0 sittings"),
                       "a month the section was shown for counts no sittings: \(footnote.firstMatch.label)")
        XCTAssertTrue(element(labelled: "Under 10 min, ", in: app).exists, "Length shows no Under 10 min row")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "when-you-play-length"
        shot.lifetime = .keepAlways
        add(shot)

        screen.buttons["Practice log"].tap()
        XCTAssertTrue(log.waitForExistence(timeout: Self.uiTimeout), "Back didn't return to the Practice log")
    }

    /// A row of the screen, by the start of its spoken label (*Evening, 5–10pm, 40 minutes*): the
    /// figure at its end changes with the seed.
    @MainActor
    private func element(labelled prefix: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }
}
