import XCTest

/// **Settings ▸ Your data ▸ Restore**, from the tap to the line that says what came back (ADR 0188 S3).
///
/// Nothing opened it in a test before pocket-582, and it had never worked: *Restore this copy?* closed itself
/// about a second after it opened. So this checks that what opens **stays**. The files come from
/// `RestoreCopySeed`, one that isn't an archive and then a copy for each restore here, so asking once too often
/// can't turn a sheet that closed itself into a pass.
final class RestoreUITests: UITestCase {

    @MainActor
    func testRestoreBringsACopyBackAndSaysWhenItCant() {
        // The first restore's save fails (ADR 0318), and the second's works.
        let app = launchApp(extraArguments: [UITestHooks.restoreCopyArgument,
                                             UITestHooks.failSaveInArgument, "Pocket/RestoreCoordinator.swift"])
        let gear = app.buttons["Settings"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: Self.uiTimeout), "no Settings gear on Home")
        XCTAssertTrue(tap(gear, until: app.navigationBars["Settings"], in: app), "Settings didn't open")
        let row = element("Your data", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: Self.uiTimeout), "no Your data row")
        XCTAssertTrue(tap(row, until: app.navigationBars["Your data"], in: app), "Your data didn't open")

        let choose = app.buttons["Restore from a copy…"]
        XCTAssertTrue(choose.waitForExistence(timeout: Self.uiTimeout), "no Restore from a copy…")
        let refused = app.alerts["Couldn’t open that archive"]
        XCTAssertTrue(tap(choose, until: refused, in: app), "a file that isn't an archive wasn't refused")
        refused.buttons["OK"].tap()
        XCTAssertTrue(waitForDisappearance(of: refused), "the alert stayed after OK")

        // It comes up while the sheet is still on its way down.
        let failed = app.alerts["Couldn’t restore"]
        XCTAssertTrue(tap(restoreButton(after: choose, in: app), until: failed, in: app), "the failure said nothing")
        failed.buttons["OK"].tap()
        XCTAssertTrue(waitForDisappearance(of: failed), "the alert stayed after OK")

        let sizes = ["Size, ", "Recordings, "].map { element($0, in: app) }
        XCTAssertTrue(sizes.allSatisfy(\.exists), "the page isn't showing its sizes")
        let before = sizes.map(\.label)
        let added = app.staticTexts["Added 2 items, and 1 recording."]
        XCTAssertTrue(tap(restoreButton(after: choose, in: app), until: added, in: app), "it never said it was done")
        XCTAssertTrue(waitForDisappearance(of: app.navigationBars["Restore this copy?"]), "the sheet is still up")
        for (size, was) in zip(sizes, before) {
            let measured = expectation(for: NSPredicate(format: "label != %@", was), evaluatedWith: size)
            XCTAssertEqual(XCTWaiter().wait(for: [measured], timeout: Self.uiTimeout), .completed,
                           "with a recording back, the page still says “\(was)”")
        }
    }

    /// Choose a copy, see that *Restore this copy?* opens and stays, and hand back its **Restore**.
    @MainActor
    private func restoreButton(after choose: XCUIElement, in app: XCUIApplication) -> XCUIElement {
        let sheet = app.navigationBars["Restore this copy?"]
        XCTAssertTrue(tap(choose, until: sheet, in: app), "Restore this copy? didn't open, or closed at once")
        XCTAssertFalse(waitForDisappearance(of: sheet, timeout: 3), "Restore this copy? closed itself")
        return sheet.buttons["Restore"]
    }

    @MainActor
    private func element(_ start: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }
}
