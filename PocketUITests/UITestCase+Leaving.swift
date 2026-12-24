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

    /// The whole question, for a test whose subject it is: `control` asks and says what goes, staying stays, and *Leave*
    /// leaves.
    @MainActor
    func leaves(by control: XCUIElement, losing: String, in app: XCUIApplication,
                file: StaticString = #filePath, line: UInt = #line) {
        asks(when: control, losing: losing, in: app, file: file, line: line)
        stay(in: app, file: file, line: line)
        XCTAssertTrue(control.waitForExistence(timeout: Self.uiTimeout), "staying left", file: file, line: line)
        asks(when: control, losing: losing, in: app, file: file, line: line)
        app.buttons["Leave"].tap()
    }

    @MainActor
    func asks(when control: XCUIElement, losing: String, in app: XCUIApplication,
              file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(control.waitForExistence(timeout: Self.uiTimeout), "no way out", file: file, line: line)
        control.tap()
        XCTAssertTrue(app.buttons["Leave"].waitForExistence(timeout: Self.uiTimeout), "it didn't ask first",
                      file: file, line: line)
        XCTAssertTrue(app.staticTexts[losing].exists, "it doesn't say what goes", file: file, line: line)
        // Where it hangs is for eyes: it points at the button that asked.
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Leave without saving?"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// *Keep editing*. On iOS 26 the question is a popover without one, and a tap beside it stays: in the left margin,
    /// since the bar it hangs from lets taps through.
    @MainActor
    func stay(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let stay = app.buttons["Keep editing"]
        if stay.exists { stay.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.45)).tap() }
        XCTAssertTrue(waitForDisappearance(of: app.buttons["Leave"]), "the question didn't go", file: file, line: line)
    }

    /// A sheet with something to lose doesn't swipe away. Let the swipe play out, then ask that it's there.
    @MainActor
    func swipeDoesNothing(to sheet: XCUIElement, in app: XCUIApplication,
                          file: StaticString = #filePath, line: UInt = #line) {
        swipeSheetDown(in: app)
        _ = XCTWaiter().wait(for: [XCTestExpectation(description: "the swipe plays out")], timeout: 2)
        XCTAssertTrue(sheet.waitForExistence(timeout: Self.uiTimeout), "the sheet swiped away with the words",
                      file: file, line: line)
    }

    /// Out to the Home Screen and back, as a tapped widget or reminder brings you, and on once Red Moon fills its
    /// window again. It grows out of its icon for 0.7 s, from a third of its size. That's the Home Screen's doing and
    /// the app is idle, so XCTest doesn't wait for it: a button tapped meanwhile is pressed in one place and let go in
    /// another, and does nothing.
    @MainActor
    func leaveAndComeBack(to app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let window = app.windows.firstMatch, whole = window.frame
        XCUIDevice.shared.press(.home)
        app.activate()
        let deadline = Date().addingTimeInterval(Self.uiTimeout)
        while window.frame != whole, Date() < deadline { usleep(50_000) }
        XCTAssertEqual(window.frame, whole, "Red Moon never filled its window again", file: file, line: line)
    }

    /// Drags a sheet down from its bar, the way a person closes it.
    @MainActor
    func swipeSheetDown(in app: XCUIApplication) {
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.09))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)),
                  withVelocity: .fast, thenHoldForDuration: 0)
    }
}
