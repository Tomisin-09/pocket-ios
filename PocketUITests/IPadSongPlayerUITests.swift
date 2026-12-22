import XCTest

/// **The song player on an iPad** (ADR 0382 D4): two columns from 900 pt, the loops beside the waveform;
/// stacked below that, the loops under it; and the waveform in proportion to its width either way. On its
/// side every iPad has columns; upright, an 11-inch (CI's) or a mini stacks, and a 13-inch keeps them. The
/// `PocketiPad` plan runs this, in CI's `iPad smoke`. An iPhone keeps its own player, so there it skips.
///
/// With columns the transport sits straight under the overview, and markers and snags under it, side by side
/// (Tomisin, on the iPad, 2026-12-22). A marker dropped there opens its panel, which said *None*.
///
/// The layout rule itself, at every width, is `SongPlayerLayoutTests`. This holds the real screen to it on a
/// real iPad's window, both ways up.
final class IPadSongPlayerUITests: UITestCase {

    /// What the test reads on the player. On the main actor: CI's Xcode 16.4 holds `XCUIApplication`'s queries
    /// to it, and refused this struct without it (2026-12-22); Xcode 26.5 lets it through.
    @MainActor private struct Player {
        let app: XCUIApplication
        var waveform: XCUIElement { app.otherElements["Waveform"] }
        /// The panels' headers, whose labels go on with their state. Not the phone's drawer button.
        var loops: XCUIElement { header("Loops") }
        var markers: XCUIElement { header("Markers") }
        var snags: XCUIElement { header("Snags") }
        var play: XCUIElement { app.buttons["Play"] }

        private func header(_ title: String) -> XCUIElement {
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(title),")).firstMatch
        }
    }

    @MainActor private func keepScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// The first canvas's waveform, 262 pt for a 722 pt column (ADR 0382 D4), capped at 300 pt. Where the
    /// window is short, an iPad mini's on its side, it gives way to markers and snags: never more, never under
    /// the phone's 140 pt.
    @MainActor private func assertInProportion(_ waveform: XCUIElement, _ place: String, givesWay: Bool,
                                               file: StaticString = #filePath, line: UInt = #line) {
        let frame = waveform.frame
        let expected = min(300, frame.width * 262 / 722)
        if givesWay {
            XCTAssertLessThanOrEqual(frame.height, expected + 2, "\(place): taller than its proportion",
                                     file: file, line: line)
            XCTAssertGreaterThanOrEqual(frame.height, 140, "\(place): under the phone's", file: file, line: line)
        } else {
            XCTAssertEqual(frame.height, expected, accuracy: 2,
                           "\(place): a \(frame.width) pt waveform is \(frame.height) pt tall", file: file, line: line)
        }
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

        let player = Player(app: app)
        let waveform = player.waveform, loops = player.loops, markers = player.markers
        XCTAssertTrue(waveform.waitForExistence(timeout: Self.uiTimeout), "no waveform")
        XCTAssertTrue(loops.waitForExistence(timeout: Self.uiTimeout), "no loops panel: \(app.debugDescription)")
        XCTAssertTrue(settled(waveform), "the player kept moving")

        // On its side every iPad has columns; upright, an 11-inch or a mini stacks and a 13-inch keeps them.
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(settled(waveform), "the player kept moving after turning")
            let window = app.windows.firstMatch.frame
            let place = "\(Int(window.width)) pt wide"
            if window.width >= 900 {
                XCTAssertGreaterThanOrEqual(loops.frame.minX, waveform.frame.maxX, "\(place): not beside")
                assertUnderTheTransport(player, place)
                keepScreenshot("player-columns-\(Int(window.width))")
            } else {
                XCTAssertGreaterThanOrEqual(loops.frame.minY, waveform.frame.maxY, "\(place): not under")
                XCTAssertGreaterThan(markers.frame.minY, loops.frame.minY, "\(place): markers not in the list")
                XCTAssertEqual(markers.frame.minX, loops.frame.minX, accuracy: 1, "\(place): markers not in the list")
                // Its own fold: the marker dropped under the transport didn't open the list's panel.
                XCTAssertEqual(markers.label, "Markers, collapsed", "\(place): the list's panel opened")
                keepScreenshot("player-stacked-\(Int(window.width))")
            }
            XCTAssertFalse(app.buttons["Loops and markers"].exists, "\(place): the phone's drawer on an iPad")
            assertInProportion(waveform, place, givesWay: window.width >= 900 && window.height < 800)
        }
    }

    /// With columns: the transport straight under the overview, markers and snags side by side under it, on
    /// the left. Then a marker dropped from the transport shows there, its panel open.
    @MainActor private func assertUnderTheTransport(_ player: Player, _ place: String) {
        let waveform = player.waveform, loops = player.loops, markers = player.markers
        let snags = player.snags, play = player.play
        XCTAssertTrue(settled(markers), "\(place): markers kept moving")
        // The ruler, the overview and their gaps: about 120 pt. Pinned to the bottom it was 240 on an 11-inch.
        XCTAssertLessThan(play.frame.minY - waveform.frame.maxY, 160,
                          "\(place): the transport isn't under the overview")
        XCTAssertGreaterThan(markers.frame.minY, play.frame.maxY, "\(place): markers not under the transport")
        XCTAssertLessThan(markers.frame.maxX, loops.frame.minX, "\(place): markers not on the left")
        XCTAssertEqual(snags.frame.minY, markers.frame.minY, accuracy: 1, "\(place): snags not beside markers")
        XCTAssertGreaterThan(snags.frame.minX, markers.frame.maxX, "\(place): snags not beside markers")

        // A row more than before: upright, the one dropped on its side is there already. The player just
        // loaded or turned can take a tap and do nothing, as a freshly launched Home can (`tap(_:until:in:)`).
        let rows = player.app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Go to '"))
        let before = rows.count
        let row = rows.element(boundBy: before)
        XCTAssertTrue(tap(player.app.buttons["Marker"], until: row, in: player.app),
                      "\(place): no new marker row after Marker (\(before) before, \(rows.count) now)")
        XCTAssertEqual(markers.label, "Markers, expanded", "\(place): a marker didn't open its panel")
        XCTAssertGreaterThan(row.frame.minY, play.frame.maxY, "\(place): the marker isn't under the transport")
        XCTAssertLessThan(row.frame.maxX, loops.frame.minX, "\(place): the marker isn't on the left")
    }
}
