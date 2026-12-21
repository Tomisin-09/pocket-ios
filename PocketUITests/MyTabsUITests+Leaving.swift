import XCTest

/// **Leaving the writer** (ADR 0342 D2): it keeps a tab only on *Done*. *Back* with nothing written just goes;
/// with a note or a title it asks first, staying keeps everything, and *Leave* goes and keeps nothing.
extension MyTabsUITests {

    @MainActor
    func testBackAsksBeforeLosingATabAndLeavingKeepsNothing() {
        let app = launchApp()
        openMyTabs(in: app)
        let newTab = app.navigationBars["My tabs"].buttons["New tab"]
        let writer = app.navigationBars["New tab"]

        // Nothing written: Back goes without asking.
        newTab.tap()
        XCTAssertTrue(writer.waitForExistence(timeout: Self.uiTimeout), "the writer didn't open")
        writer.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["My tabs"].waitForExistence(timeout: Self.uiTimeout),
                      "Back didn't go straight back with nothing written")

        // A note and a title: Back asks.
        newTab.tap()
        XCTAssertTrue(writer.waitForExistence(timeout: Self.uiTimeout))
        let title = "Left \(Int(Date().timeIntervalSince1970))"
        let field = app.textFields["tab.title"]
        field.tap()
        field.typeText(title)
        write("G string, fret 2,", as: "Note 1, G2", at: 0, in: app)
        let back = writer.buttons["Back"]
        XCTAssertTrue(back.waitForExistence(timeout: Self.uiTimeout), "no Back that asks, with a note written")
        back.tap()
        let leave = app.buttons["Leave"]
        XCTAssertTrue(leave.waitForExistence(timeout: Self.uiTimeout), "Back didn't ask before losing the tab")
        XCTAssertTrue(app.staticTexts["This tab won’t be kept."].exists, "the warning doesn't say what's lost")
        attach(app, named: "tab-leave-warning")

        // Staying keeps it all. On iOS 26 the dialog is a popover with no Keep editing, and a tap outside it
        // stays: in the left margin, since the bar it hangs from lets taps through.
        let stay = app.buttons["Keep editing"]
        if stay.exists { stay.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.45)).tap() }
        XCTAssertTrue(waitForDisappearance(of: leave), "the warning didn't go")
        XCTAssertTrue(writer.exists, "staying left the writer")
        XCTAssertTrue(chip(0, in: app).exists, "staying lost the note")

        // Leaving keeps nothing: a kept tab would be My tabs' top row, newest first.
        back.tap()
        XCTAssertTrue(leave.waitForExistence(timeout: Self.uiTimeout))
        leave.tap()
        XCTAssertTrue(app.navigationBars["My tabs"].waitForExistence(timeout: Self.uiTimeout), "Leave didn't leave")
        let kept = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", title))
        XCTAssertFalse(kept.firstMatch.waitForExistence(timeout: 1), "the tab left without saving was kept")
        app.navigationBars["My tabs"].buttons.element(boundBy: 0).tap()
    }
}
