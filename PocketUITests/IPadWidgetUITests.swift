import XCTest

/// **A widget tapped on an iPad** (ADR 0413): the Metronome is one of the sidebar's places there, where a phone has a
/// cover over Home. The `PocketiPad` plan runs this, in CI's `iPad smoke`. What a tap does whatever the device is
/// `WidgetTapUITests`'.
final class IPadWidgetUITests: UITestCase {

    @MainActor private func row(_ title: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons[UITestHooks.sidebarRow(title)]
    }

    /// From another of the sidebar's places. The click goes on the Metronome beside it, a second tap starts nothing, and
    /// with no Back there, another row is what leaves it and stops the click.
    @MainActor
    func testTheMetronomesWidgetOpensItsPlaceBesideTheSidebar() throws {
        try onIPad(.landscapeLeft)
        continueAfterFailure = false
        let app = launch(tapping: "metronome")
        let toolkit = app.navigationBars["Toolkit"], pause = app.buttons["Pause"]
        XCTAssertTrue(tap(row("Toolkit", in: app), until: toolkit, in: app), "Toolkit didn't open")

        tapWidget(in: app)
        XCTAssertTrue(pause.waitForExistence(timeout: Self.uiTimeout), "the click isn't going")
        XCTAssertTrue(row("Metronome", in: app).isSelected, "the Metronome isn't the marked row")
        keepScreenshot("metronome-from-its-widget")

        tapWidget(in: app)
        XCTAssertFalse(app.buttons["Start"].waitForExistence(timeout: 1), "the second tap opened another metronome")
        XCTAssertTrue(pause.exists, "the second tap stopped the click")

        XCTAssertTrue(tap(row("Toolkit", in: app), until: toolkit, in: app), "a row didn't leave it")
        XCTAssertTrue(tap(row("Metronome", in: app), until: app.buttons["Start"], in: app),
                      "leaving it left the click going")
    }
}
