import XCTest

extension UITestCase {
    /// Rest a finger on `control` for `rest` seconds, then scroll the page with it by `distance`.
    ///
    /// In a sheet, iOS presses the button the finger began on as it lifts: on iOS 18 whatever the rest, and since iOS 26
    /// after about a fifth of a second (ADR 0432). What the press would have done is the caller's to check, and so is that
    /// the page moved.
    @MainActor
    func scroll(from control: XCUIElement, resting rest: TimeInterval, up distance: CGFloat) {
        let finger = control.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        finger.press(forDuration: rest, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: -distance)),
                     withVelocity: .slow, thenHoldForDuration: 0)
    }
}
