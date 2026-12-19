import XCTest

/// **‹Month›, in full** (ADR 0351 D1, D2): a finished month's row under *More about* opens its recap,
/// which switches between its two pictures, and *Share this picture* opens the share sheet on the
/// picture with *Save Image* on it.
///
/// Save Image is the regression this guards: the picture first went to the sheet as a PNG file, which
/// WhatsApp opened blank and which offered no Save Image, and Save Image also needs the add-only
/// Photos key in Info.plist. Ends on the sheet, as the other share tests do.
///
/// The card that leads the log is shown only in a month's first week, so it is pinned by the unit
/// tests (`MonthRecapTests`), not here. Launched with `-seedLastMonth`, which makes sure last month has
/// practice and a new tempo whatever the store holds, so the row exists and the recap opens on Tempos
/// however earlier tests and the date left the simulator (`LastMonthSeedTests`).
final class MonthRecapUITests: UITestCase {

    @MainActor
    func testAFinishedMonthsRowOpensItsRecap() {
        let app = launchApp(extraArguments: ["-seedHistory", "-seedLastMonth"])

        let door = app.buttons[UITestHooks.practiceLogDoor]
        XCTAssertTrue(door.waitForExistence(timeout: Self.uiTimeout), "no This week strip on Home")
        let log = app.navigationBars["Practice log"]
        XCTAssertTrue(tapItem(door, revealing: log), "the This week strip opened no Practice log")

        // The month section opens on this month, which isn't over and has no recap row: step back one.
        let earlier = app.buttons["Earlier month"]
        XCTAssertTrue(findByScrolling(earlier, in: app), "no Earlier month button on the month section")
        earlier.tap()

        let row = app.buttons[UITestHooks.practiceLogRecap]
        XCTAssertTrue(findByScrolling(row, in: app), "last month has no recap row under More about")
        XCTAssertTrue(row.label.contains(", in full"), "the row reads \(row.label)")
        let screen = app.navigationBars.matching(NSPredicate(format: "identifier ENDSWITH %@", ", in full"))
            .firstMatch
        XCTAssertTrue(tapItem(row, revealing: screen), "the row opened no recap")

        let share = app.buttons[UITestHooks.monthRecapShare]
        XCTAssertTrue(share.waitForExistence(timeout: Self.uiTimeout), "no Share this picture")
        XCTAssertTrue(share.label.contains("Share this picture"), "the share button reads \(share.label)")

        let switcher = app.segmentedControls[UITestHooks.monthRecapPicture]
        XCTAssertTrue(switcher.exists, "no Tempos / Month switch")
        XCTAssertTrue(switcher.buttons["Tempos"].isSelected, "the recap doesn't open on Tempos")
        // The grid's key is the Month picture's alone; absent here, so finding it below means something.
        XCTAssertFalse(app.staticTexts["Less"].exists, "a grid key is on screen before Month is chosen")
        switcher.buttons["Month"].tap()
        XCTAssertTrue(switcher.buttons["Month"].isSelected, "Month didn't take")
        XCTAssertTrue(app.staticTexts["Less"].waitForExistence(timeout: Self.uiTimeout),
                      "the Month picture shows no grid key")

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "month-recap"
        shot.lifetime = .keepAlways
        add(shot)

        share.tap()
        assertShareSheetOpens(showing: NSPredicate(format: "label ENDSWITH %@", ", in full"), in: app)
        let sheet = app.otherElements["ActivityListView"]
        let saveImage = sheet.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Save Image"))
        if !saveImage.firstMatch.waitForExistence(timeout: Self.uiTimeout) {
            let said = sheet.descendants(matching: .any).allElementsBoundByIndex.map(\.label).filter { !$0.isEmpty }
            XCTFail("the share sheet offers no Save Image: it says \(said)")
        }
    }
}
