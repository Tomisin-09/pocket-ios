import XCTest

extension UITestCase {
    /// Leaves by `control`, a Cancel or a Back, and says *Leave* if it asks first (ADR 0343): for a test whose
    /// subject isn't the warning. Returns whether it asked.
    @MainActor @discardableResult
    func leave(by control: XCUIElement, in app: XCUIApplication) -> Bool {
        control.tap()
        let leave = app.buttons["Leave"]
        guard leave.waitForExistence(timeout: 2) else { return false }
        leave.tap()
        return true
    }
}
