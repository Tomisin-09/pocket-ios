import XCTest

/// What the iPad's tests share (ADR 0382 D8).
extension UITestCase {

    /// Skips on an iPhone. On an iPad, turns it before the app opens, and stands it up again when the test is over.
    @MainActor func onIPad(_ orientation: UIDeviceOrientation = .landscapeLeft) throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the iPad's own screens")
        XCUIDevice.shared.orientation = orientation
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
    }

    /// Turns the iPad with the app open, and gives the window it turned to. The window itself is waited for: its
    /// frame keeps the old shape for a moment, and a test that read it then measured the wrong layout.
    @MainActor func turn(_ app: XCUIApplication, _ orientation: UIDeviceOrientation) -> CGRect {
        XCUIDevice.shared.orientation = orientation
        let window = app.windows.firstMatch, isUpright = orientation.isPortrait
        for _ in 0..<40 where (window.frame.width < window.frame.height) != isUpright { usleep(100_000) }
        XCTAssertEqual(window.frame.width < window.frame.height, isUpright, "the iPad never turned")
        return window.frame
    }

    /// Kept whether the test passes or not: a layout is judged by looking at it.
    @MainActor func keepScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
