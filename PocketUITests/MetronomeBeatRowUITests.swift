import XCTest

/// **The metronome's beat dots are its beat row's editor** (ADR 0326). A tap cycles a beat Accent →
/// Beat → Ghost → Off; *Time & feel* fills the row with a pattern and regroups an odd meter. Each beat
/// reports its state as its accessibility value, which is what VoiceOver reads and what this checks.
final class MetronomeBeatRowUITests: UITestCase {

    @MainActor
    private func openMetronome(in app: XCUIApplication) {
        let card = app.buttons["Metronome, standalone click and tempo trainer"]
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout), "no Metronome tile on Home")
        XCTAssertTrue(scrollIntoView(card, in: app), "Metronome tile not reachable by scrolling")
        XCTAssertTrue(tap(card, until: app.buttons["Start"], in: app), "the metronome did not open")
    }

    @MainActor
    private func timeAndFeel(in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Time and feel.'")).firstMatch
    }

    @MainActor
    private func waitForValue(_ value: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }

    @MainActor
    func testATapCyclesABeatAndAPatternFillsTheRow() {
        let app = launchApp()
        openMetronome(in: app)

        let second = app.buttons["Beat 2 of 4"]
        XCTAssertTrue(second.waitForExistence(timeout: Self.uiTimeout), "the beats are not buttons")
        XCTAssertEqual(second.value as? String, "Beat")
        second.tap()
        XCTAssertTrue(waitForValue("Ghost", on: second), "a tap did not cycle the beat")
        XCTAssertTrue(timeAndFeel(in: app).label.contains("pattern Custom"),
                      "an edited row should read Custom: \(timeAndFeel(in: app).label)")

        timeAndFeel(in: app).tap()
        let downbeat = app.buttons["Downbeat"]
        XCTAssertTrue(downbeat.waitForExistence(timeout: Self.uiTimeout), "Time & feel did not open")
        downbeat.tap()
        app.buttons["Done"].tap()

        XCTAssertTrue(waitForValue("Off", on: second), "Downbeat did not fill the row")
        XCTAssertEqual(app.buttons["Beat 1 of 4"].value as? String, "Accent")
        XCTAssertEqual(app.buttons["Beat 4 of 4"].value as? String, "Off")
    }

    /// 7/8 keeps 4+3 (Tomisin, 2026-11-30); 2+2+3 moves the accents to each group's first beat.
    @MainActor
    func testAGroupingMovesTheAccents() {
        let app = launchApp()
        openMetronome(in: app)

        timeAndFeel(in: app).tap()
        let sevenEight = app.buttons["7/8"]
        XCTAssertTrue(sevenEight.waitForExistence(timeout: Self.uiTimeout), "Time & feel did not open")
        sevenEight.tap()
        let grouping = app.buttons["Group as 2+2+3"]
        XCTAssertTrue(grouping.waitForExistence(timeout: Self.uiTimeout), "7/8 offers no grouping")
        XCTAssertTrue(app.buttons["Group as 4+3"].isSelected, "4+3 is 7/8's own")
        grouping.tap()
        app.buttons["Done"].tap()

        let third = app.buttons["Beat 3 of 7"]
        XCTAssertTrue(third.waitForExistence(timeout: Self.uiTimeout), "the row did not become seven beats")
        XCTAssertTrue(waitForValue("Accent", on: third), "2+2+3 should accent beat 3")
        XCTAssertEqual(app.buttons["Beat 5 of 7"].value as? String, "Accent")
        XCTAssertEqual(app.buttons["Beat 4 of 7"].value as? String, "Beat")
    }
}
