import XCTest

/// A widget tapped with Red Moon behind another app: each return from the background is a tap (`-tapWidgetOnReturn`).
extension UITestCase {
    @MainActor
    func launch(tapping widget: String, and more: String...) -> XCUIApplication {
        launchApp(extraArguments: [UITestHooks.tapWidgetOnReturnArgument, widget] + more)
    }

    @MainActor
    func tapWidget(in app: XCUIApplication) { leaveAndComeBack(to: app) }
}
