import XCTest

extension UITestCase {

    /// Do `step` until `isDone`, or `most` times, and say whether it is. **Not** `for _ in 0..<most where !isDone`: that goes on
    /// asking for every time it has left, and on a screen full of things one such question takes a second. Already in reach, a
    /// control in the fretboard's editor cost forty.
    @MainActor @discardableResult
    func until(_ isDone: @autoclosure () -> Bool, atMost most: Int, _ step: () -> Void) -> Bool {
        for _ in 0..<most {
            if isDone() { return true }
            step()
        }
        return isDone()
    }

    // MARK: - Scrolling the other way: down is `scrollIntoView`'s, and these bring back what went past

    /// Whether a swipe carried the whole of `element` past the middle, from the lower half where `frame` was.
    /// A List lets go of a row some way off screen, so a row that has gone counts too.
    @MainActor
    func flungPast(_ element: XCUIElement, from frame: CGRect, in app: XCUIApplication) -> Bool {
        let middle = app.windows.firstMatch.frame.midY
        guard frame.midY > middle else { return false }
        return !element.exists || element.frame.maxY < middle
    }

    /// Pull the content down until `element` is in reach.
    ///
    /// A swipe is a fling, and how far it goes depends on how busy the machine is. *Alternate Picking* stood at
    /// the foot of the Exercises list on CI, under a drill another test had made, and one swipe took it past
    /// the top. Swiping on only took it further, and the test said the drill wasn't in the library.
    @MainActor
    func pullBack(to element: XCUIElement, in app: XCUIApplication) -> Bool {
        until(inReach(element, in: app), atMost: 6) { pullDown(from: 0.5, in: app) }
    }

    /// Scroll back up until `element` is clear of `bar`. Content scrolled up slides under a floating bar,
    /// where `inReach` still passes but a tap lands on the bar. On a 375-point phone, placing notes in
    /// Name the notes scrolls the neck into view and the strip under the bar. The drag starts in the
    /// margin, since a drag that starts on a control never scrolls.
    @MainActor
    func backUp(to element: XCUIElement, under bar: XCUIElement, in app: XCUIApplication) -> Bool {
        until(element.frame.minY >= bar.frame.maxY, atMost: 6) { pullDown(from: 0.02, in: app) }
            && inReach(element, in: app)
    }

    /// Pull the content down by two fifths of the screen, held at the end so it stops where it's let go.
    @MainActor
    private func pullDown(from across: CGFloat, in app: XCUIApplication) {
        let below = app.coordinate(withNormalizedOffset: CGVector(dx: across, dy: 0.75))
        app.coordinate(withNormalizedOffset: CGVector(dx: across, dy: 0.35))
            .press(forDuration: 0.05, thenDragTo: below, withVelocity: .default, thenHoldForDuration: 0.3)
    }
}
