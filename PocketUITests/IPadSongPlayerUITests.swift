import XCTest

/// **The song player on an iPad** (ADR 0382 D4): two columns from 900 pt, the loops beside the waveform;
/// stacked below that, the loops under it; and the waveform in proportion to its width either way. On its
/// side every iPad has columns; upright, an 11-inch (CI's) or a mini stacks, and a 13-inch keeps them. The
/// `PocketiPad` plan runs this, in CI's `iPad smoke`. An iPhone keeps its own player, so there it skips.
///
/// The layout rule itself, at every width, is `SongPlayerLayoutTests`. This holds the real screen to it on a
/// real iPad's window, both ways up.
final class IPadSongPlayerUITests: UITestCase {

    @MainActor private func keepScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// The first canvas's waveform, 262 pt for a 722 pt column (ADR 0382 D4), capped at 300 pt.
    @MainActor private func assertInProportion(_ waveform: XCUIElement, _ place: String,
                                               file: StaticString = #filePath, line: UInt = #line) {
        let frame = waveform.frame
        let expected = min(300, frame.width * 262 / 722)
        XCTAssertEqual(frame.height, expected, accuracy: 2,
                       "\(place): a \(frame.width) pt waveform is \(frame.height) pt tall", file: file, line: line)
    }

    @MainActor
    func testItHasColumnsWhenWideAndStacksWhenNot() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the columns are the iPad's")
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        // Not `launchApp`: the song opens over Home and takes the seeding marker with it (`SharedAudioUITests`).
        app.launchArguments += [UITestHooks.launchArgument, UITestHooks.receiveSharedAudioArgument]
        app.launch()
        XCTAssertTrue(songPlayerIsReady(in: app), "the song never loaded")

        let waveform = app.otherElements["Waveform"]
        // The Loops panel's header, whose label goes on with its summary. Not the phone's drawer button.
        let header = NSPredicate(format: "label BEGINSWITH 'Loops' AND label != 'Loops and markers'")
        let loops = app.buttons.matching(header).firstMatch
        XCTAssertTrue(waveform.waitForExistence(timeout: Self.uiTimeout), "no waveform")
        XCTAssertTrue(loops.waitForExistence(timeout: Self.uiTimeout), "no loops panel: \(app.debugDescription)")
        XCTAssertTrue(settled(waveform), "the player kept moving")

        // On its side every iPad has columns; upright, an 11-inch or a mini stacks and a 13-inch keeps them.
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(settled(waveform), "the player kept moving after turning")
            let width = app.windows.firstMatch.frame.width
            let place = "\(Int(width)) pt wide"
            if width >= 900 {
                XCTAssertGreaterThanOrEqual(loops.frame.minX, waveform.frame.maxX, "\(place): not beside")
                keepScreenshot("player-columns-\(Int(width))")
            } else {
                XCTAssertGreaterThanOrEqual(loops.frame.minY, waveform.frame.maxY, "\(place): not under")
                keepScreenshot("player-stacked-\(Int(width))")
            }
            XCTAssertFalse(app.buttons["Loops and markers"].exists, "\(place): the phone's drawer on an iPad")
            assertInProportion(waveform, place)
        }
    }
}
