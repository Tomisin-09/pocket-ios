import XCTest

/// **What's made in the song player is saved as it's made** (ADR 0318 D9), so an app closed straight after opens on
/// it, and what's deleted there stays deleted.
///
/// `SavedAsItsMadeTests` asks the store, one change at a time. This asks the app, closed and opened again, on the
/// iOS it runs on: a delete saved at once takes the thing away while the screen still shows it, which is when a
/// view that reads a deleted model brings the app down.
final class SongPlayerSavedUITests: UITestCase {

    @MainActor
    func testWhatsMadeOutlivesAnAppClosedStraightAwayAndWhatsDeletedStaysGone() {
        // The seed starts it with the demo's two loops and two markers and no snags. Three more things in a few
        // seconds, then the app closes: SwiftData's own autosave took over five. Each is waited for as it's made,
        // so what's missing afterwards was lost and not a tap that never landed.
        let first = launchApp(extraArguments: [UITestHooks.namingPieceArgument])
        openSeededSong(in: first)
        XCTAssertTrue(tap(first.buttons["Marker"], until: first.staticTexts["3 markers"], in: first), "no marker")
        let loopButton = first.buttons["Loop"], save = first.buttons["Save loop"], snag = first.buttons["Snag"]
        XCTAssertTrue(tap(loopButton, until: first.staticTexts["Tap Loop again to set the end"], in: first),
                      "Loop didn't start a span")
        Thread.sleep(forTimeInterval: 1)    // a loop wider than the half-second floor (ADR 0199)
        XCTAssertTrue(tap(loopButton, until: save, in: first), "no Save as loop")
        XCTAssertTrue(tap(save, until: snag, in: first), "no Snag button with the loop running")
        XCTAssertTrue(tap(snag, until: first.staticTexts["1 snag"], in: first), "no snag")

        let second = launchApp(extraArguments: [UITestHooks.keepSeededSongArgument])    // closes the first
        openSeededSong(in: second)
        let loop = second.buttons["Play Loop 1"]
        XCTAssertTrue(loop.waitForExistence(timeout: Self.uiTimeout), "the loop wasn't saved")
        let marker = second.buttons["Go to M1"]
        XCTAssertTrue(openPanel("Markers", showing: marker, in: second), "the marker wasn't saved")
        let mark = second.buttons["Remove this snag"]
        XCTAssertTrue(openPanel("Snags", showing: mark, in: second), "the snag wasn't saved")

        XCTAssertTrue(revealInPanels(mark, in: second), "the snag isn't in reach")
        XCTAssertTrue(tapUntilGone(mark), "the snag wasn't removed")
        delete(marker, on: "Edit marker", with: "Delete marker", in: second)
        delete(loop, on: "Edit loop", with: "Delete loop", in: second)
        // Leaving ends the Undo, and the loop goes for good.
        XCTAssertTrue(tap(second.buttons["Back to library"], until: second.navigationBars["Library"], in: second),
                      "the player didn't go back to the library")

        let third = launchApp(extraArguments: [UITestHooks.keepSeededSongArgument])
        openSeededSong(in: third)
        XCTAssertTrue(third.buttons["Play Verse riff"].waitForExistence(timeout: Self.uiTimeout), "no loops at all")
        XCTAssertFalse(third.buttons["Play Loop 1"].exists, "the deleted loop came back")
        XCTAssertTrue(openPanel("Markers", showing: third.buttons["Go to Tricky bend"], in: third), "no markers at all")
        XCTAssertFalse(third.buttons["Go to M1"].exists, "the deleted marker came back")
        XCTAssertTrue(openPanel("Snags", showing: third.staticTexts["No snags yet"], in: third),
                      "the removed snag came back")
    }

    /// Opens a panel that starts folded, and waits for what it should hold.
    @MainActor
    private func openPanel(_ title: String, showing element: XCUIElement, in app: XCUIApplication) -> Bool {
        let header = app.buttons["\(title), collapsed"]
        XCTAssertTrue(revealInPanels(header, in: app), "no \(title) panel")
        XCTAssertTrue(tap(header, until: app.buttons["\(title), expanded"], in: app),
                      "the \(title) panel didn't open")
        return element.waitForExistence(timeout: Self.uiTimeout)
    }

    /// Holds a row for its sheet and deletes it from there. Delete is the sheet's last row, under the medium
    /// detent's fold for a loop; a drag inside the rows raises the sheet.
    @MainActor
    private func delete(_ row: XCUIElement, on title: String, with button: String, in app: XCUIApplication) {
        XCTAssertTrue(revealInPanels(row, in: app), "\(row) isn't in reach")
        XCTAssertTrue(hold(row, opening: app.navigationBars[title]), "holding the row didn't open \(title)")
        let delete = app.buttons[button]
        for _ in 0..<4 where !(delete.exists && delete.isHittable) { app.collectionViews.firstMatch.swipeUp() }
        XCTAssertTrue(tapUntilGone(delete), "\(button) didn't close the sheet")
        XCTAssertTrue(waitForDisappearance(of: row), "\(button) left the row")
    }

    /// Taps a button that takes itself away. Again if it's still there after 3 seconds: a simulator can lose a tap.
    @MainActor
    private func tapUntilGone(_ button: XCUIElement) -> Bool {
        for _ in 0..<3 where button.exists {
            button.tap()
            if waitForDisappearance(of: button, timeout: 3) { return true }
        }
        return !button.exists
    }
}
