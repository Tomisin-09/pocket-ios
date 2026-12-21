import XCTest

extension XCUIElement {

    /// `waitForExistence(timeout:)`, looking **at once** (ADR 0385). Every UI test's wait goes through this:
    /// a method declared in this target is chosen over XCTest's of the same name, so no call site says so.
    ///
    /// XCTest's own waits a second before its first look, whatever is already on screen. On CI's full run of
    /// 2026-12-21, 1,965 of 2,026 waits were met on that first look, and 35 of the suite's 94 minutes went on
    /// the second before it. A look itself takes under a tenth of a second.
    ///
    /// So this looks four times in the first 0.6 s, then hands over to XCTest's for the rest of the timeout.
    /// A long wait keeps XCTest's pace, and one that runs out still leaves the app's whole element tree in the
    /// result bundle, which is what a flake gets diagnosed from.
    ///
    /// **That second was also a rest**, and a test may have been leaning on it without saying so: a value
    /// read the moment its control appears, a row asserted gone while it is still leaving. Such a test should
    /// wait for what it needs, with `waitForLabel`, `waitForDisappearance` or a `value` wait. Those keep
    /// XCTest's pace on purpose. They ask about something that is changing, and an early look can be right
    /// for the wrong reason: a banner that hasn't come up yet is as absent as one that has gone.
    ///
    /// **The same goes for an absence checked straight after this.** `XCTAssertFalse(thing.exists)` will do
    /// for a thing that would have been drawn with the screen. One that would come late if it came at all, an
    /// alert or the Undo banner, wants `XCTAssertFalse(thing.waitForExistence(timeout: 1))`. Looked for too
    /// soon it doesn't fail, it passes, and guards nothing.
    @MainActor
    func waitForExistence(timeout: TimeInterval) -> Bool {
        Self.waitsThatLookAtOnce += 1
        let start = Date()
        for pause in [0.1, 0.2, 0.3] {
            if exists { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(pause))
        }
        if exists { return true }
        let left = max(timeout - Date().timeIntervalSince(start), 0)
        // `AnyObject` finds Objective-C methods only, so this is XCTest's own and never this one again.
        return (self as AnyObject).waitForExistence?(timeout: left) ?? false
    }

    /// How many waits went through the one above. `PocketLaunchUITests.testAppLaunches` reads it, because a
    /// compiler that went back to choosing XCTest's would leave every test passing and the suite half an
    /// hour longer.
    @MainActor
    static var waitsThatLookAtOnce = 0
}
