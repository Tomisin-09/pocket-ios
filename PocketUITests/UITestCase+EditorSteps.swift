import XCTest

extension UITestCase {
    /// The arrows either side of a value in an exercise's editor, which are one control to VoiceOver, named for what they set
    /// (ADR 0440 D8). A test can't swipe it up or down as VoiceOver does, so it's pressed at either end, on the arrow.
    @MainActor
    func editorStepper(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)["editor.step.\(name)"].firstMatch
    }

    @MainActor
    func press(_ arrow: EditorArrow, of stepper: XCUIElement) {
        stepper.coordinate(withNormalizedOffset: CGVector(dx: arrow == .back ? 0 : 1, dy: 0.5))
            .withOffset(CGVector(dx: arrow == .back ? 15 : -15, dy: 0)).tap()
    }

    enum EditorArrow { case back, forward }
}
