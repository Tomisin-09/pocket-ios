import XCTest

extension UITestCase {

    /// The song player is open and its song has loaded, so a touch will land. Ask before the first one.
    ///
    /// The player draws its controls first, under a *Loading song* overlay that takes every touch until the
    /// audio is open (`AudioLoadingOverlay`). A loop held as soon as its row exists opens nothing. XCTest's
    /// slow waits used to cover the load by accident (ADR 0385).
    ///
    /// `waitForDisappearance` first looks a second on, which is what makes "not there" mean loaded, and not
    /// "hasn't come up yet". The timeout is long because CI's simulator has taken most of a minute to open
    /// the player.
    @MainActor
    func songPlayerIsReady(in app: XCUIApplication, timeout: TimeInterval = 90) -> Bool {
        app.buttons["Back to library"].waitForExistence(timeout: timeout)
            && waitForDisappearance(of: app.otherElements["Loading song"], timeout: timeout)
    }

    /// Song library ▸ the seeded song (`-seedNamingPiece`), open and loaded.
    ///
    /// Looked for by scrolling: a simulator that has run the shoot holds more songs, and the list draws only the
    /// rows on screen. Tapped with `tap(_:until:in:)`, not a bare tap: on a simulator's first launch the library
    /// can take the touch and stay put (seen 2026-10-03).
    @MainActor
    func openSeededSong(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let library = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Song library,")).firstMatch
        XCTAssertTrue(library.waitForExistence(timeout: Self.uiTimeout), "no Song library on Home",
                      file: file, line: line)
        XCTAssertTrue(tap(library, until: app.navigationBars["Library"], in: app), "the library didn't open",
                      file: file, line: line)
        let song = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test")).firstMatch
        XCTAssertTrue(findByScrolling(song, in: app), "the seeded song isn't in the library", file: file, line: line)
        _ = tap(song, until: app.buttons["Back to library"], in: app)
        XCTAssertTrue(songPlayerIsReady(in: app), "the song player never opened", file: file, line: line)
    }

    /// Hold `row` until `sheet` opens: once more if the first press opened nothing and the row is still
    /// there to press. Seen 2026-10-03 on the loop just saved, playing: one 1.5 s press opened nothing,
    /// and the same press on the next run did. A press that opened something else covers the row, and
    /// then this stops rather than pressing blind.
    @MainActor
    func hold(_ row: XCUIElement, opening sheet: XCUIElement) -> Bool {
        for _ in 0..<2 {
            row.press(forDuration: 1.5)
            if sheet.waitForExistence(timeout: 8) { return true }
            guard row.exists, row.isHittable else { return false }
        }
        return false
    }

    /// Drag the panels until `element` is drawn and in reach: down for one that has gone up under the player, up
    /// for any other. Both drags start in the panels' own scroll view, which is the bottom third of a phone. One
    /// that starts higher starts on the player, which doesn't scroll, or on the waveform, which scrubs. And they
    /// stay in the margin beside the panels: on a busy machine a drag that started on a loop's row was read as a
    /// hold, which opens *Edit loop* (2026-12-23).
    @MainActor
    func revealInPanels(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        _ = element.waitForExistence(timeout: 2)
        let panelsTop = 0.72
        func margin(_ height: Double) -> XCUICoordinate {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: height))
        }
        for _ in 0..<8 {
            if inReach(element, in: app) { return true }
            let isAbove = element.exists && element.frame.midY < app.frame.height * panelsTop
            margin(isAbove ? panelsTop : 0.85)
                .press(forDuration: 0.05, thenDragTo: margin(isAbove ? 0.95 : 0.6),
                       withVelocity: .default, thenHoldForDuration: 0.3)
        }
        return inReach(element, in: app)
    }
}
