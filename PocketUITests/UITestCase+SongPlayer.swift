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
}
