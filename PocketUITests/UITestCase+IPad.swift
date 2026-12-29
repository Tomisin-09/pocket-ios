import XCTest

/// What the iPad's tests share (ADR 0382 D8).
extension UITestCase {

    /// Skips on an iPhone. On an iPad, turns it before the app opens, and stands it up again when the test is over.
    @MainActor func onIPad(_ orientation: UIDeviceOrientation = .landscapeLeft) throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the iPad's own screens")
        turnWithNothingOpen(orientation)
        addTeardownBlock { @MainActor in turnWithNothingOpen(.portrait) }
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

/// An app closed while the iPad is still turning is opened again by iPadOS, to finish the turn. The next test's launch closed the
/// last one's copy just then, and now and then XCTest took hold of the one iPadOS had opened and failed the test. So Red Moon is
/// closed first, before a test's turn and before the turn back.
@MainActor private func turnWithNothingOpen(_ orientation: UIDeviceOrientation) {
    XCUIApplication().terminate()
    XCUIDevice.shared.orientation = orientation
}
