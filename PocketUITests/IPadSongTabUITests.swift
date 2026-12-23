import XCTest

/// **The song's tab beside an iPad's player** (ADR 0386). With two columns it stands under the loops, follows the
/// song, and a tap on a line goes there. A song with no notes worked out has a folded row that says where they come
/// from. The `PocketiPad` plan runs this, in CI's `iPad smoke`. An iPhone has no such column, so there it skips.
///
/// What it marks, when it moves and what a tap does in a loop are `SongTabFollowTests` and `SongTabPanelTests`. This
/// holds the real screen to them.
final class IPadSongTabUITests: UITestCase {

    /// What the tests read on the player. On the main actor, as CI's Xcode 16.4 wants (`IPadSongPlayerUITests`).
    @MainActor private struct Player {
        let app: XCUIApplication
        var loops: XCUIElement { header("Loops") }
        var tab: XCUIElement { header("Tab") }
        var lines: XCUIElement { app.scrollViews["player.tab"] }

        /// A panel's header, whose label goes on with its state.
        func header(_ title: String) -> XCUIElement { button(startingWith: "\(title),", in: app) }

        /// A line of the tab, by the stretch it covers: *0:08 to 0:16*.
        func line(_ span: String) -> XCUIElement { button(startingWith: span, in: lines) }

        private func button(startingWith start: String, in place: XCUIElement) -> XCUIElement {
            place.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
        }
    }

    @MainActor private func keepScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor private func onItsSide() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the columns are the iPad's")
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
    }

    @MainActor private func waitForValue(_ value: String, on element: XCUIElement) -> Bool {
        let settled = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
        return XCTWaiter().wait(for: [settled], timeout: Self.uiTimeout) == .completed
    }

    /// The seeded song is half a minute with no grid, so its lines are 8 seconds: the riff's notes are on the
    /// second. Two loops, so the tab has more than half the column.
    @MainActor
    func testItStandsUnderTheLoopsAndFollowsTheSong() throws {
        try onItsSide()
        let app = launchApp(extraArguments: [UITestHooks.watchPieceArgument])
        let library = app.buttons[UITestHooks.sidebarRow("Song library")]
        XCTAssertTrue(library.waitForExistence(timeout: Self.uiTimeout), "no sidebar beside Home")
        XCTAssertTrue(tap(library, until: app.navigationBars["Library"], in: app), "the library didn't open")
        let song = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test")).firstMatch
        XCTAssertTrue(findByScrolling(song, in: app), "the seeded song isn't in the library")
        song.tap()
        XCTAssertTrue(songPlayerIsReady(in: app), "the song player never opened")

        let player = Player(app: app)
        XCTAssertTrue(player.tab.waitForExistence(timeout: Self.uiTimeout), "no tab: \(app.debugDescription)")
        XCTAssertTrue(settled(player.tab), "the player kept moving")
        XCTAssertEqual(player.tab.label, "Tab, expanded", "a song with notes opens with its tab showing")
        XCTAssertEqual(player.tab.frame.minX, player.loops.frame.minX, accuracy: 1, "not in the loops' column")
        let lastLoop = app.buttons["Play Chorus bend"]
        XCTAssertGreaterThan(player.tab.frame.minY, lastLoop.frame.maxY, "not under the loops")
        XCTAssertLessThan(player.tab.frame.minY - lastLoop.frame.maxY, 80, "a gap under the last loop")
        XCTAssertLessThanOrEqual(player.tab.frame.minY, app.windows.firstMatch.frame.midY + 60, "under half the column")

        // At the start, the first line is marked. A tap on another goes there, and doesn't start the song.
        XCTAssertTrue(waitForValue("Playing", on: player.line("0:00 to 0:08")), "the song's first line isn't marked")
        keepScreenshot("tab-first-line")
        let third = player.line("0:16 to 0:24")
        XCTAssertTrue(third.isHittable, "the third line is off the panel")
        third.tap()
        XCTAssertTrue(waitForValue("Playing", on: third), "the tap didn't go to the line")
        XCTAssertNotEqual(player.line("0:00 to 0:08").value as? String, "Playing", "two lines are marked")
        XCTAssertTrue(app.buttons["Play"].exists, "the tap started the song")

        // A loop going round: its own line is the one marked.
        app.buttons["Play Verse riff"].tap()
        XCTAssertTrue(waitForValue("Playing", on: player.line("0:08 to 0:16")), "the riff's line isn't marked")
        keepScreenshot("tab-in-a-loop")
        if app.buttons["Pause"].exists { app.buttons["Pause"].tap() }

        player.tab.tap()
        XCTAssertTrue(waitForDisappearance(of: player.lines), "folding the tab left its lines")
        XCTAssertEqual(player.tab.label, "Tab, collapsed")
    }

    /// A song that just came in has a folded *Tab* under its loops, which says where notes come from. Upright an
    /// 11-inch or a mini stacks, and there's no tab there: no corner for it (ADR 0382 D4).
    @MainActor
    func testASongWithNoNotesSaysWhereTheyComeFrom() throws {
        try onItsSide()
        let app = XCUIApplication()
        // Not `launchApp`: the song opens over Home and takes the seeding marker with it (`SharedAudioUITests`).
        app.launchArguments += [UITestHooks.launchArgument, UITestHooks.receiveSharedAudioArgument]
        app.launch()
        XCTAssertTrue(songPlayerIsReady(in: app), "the song never loaded")

        let player = Player(app: app)
        XCTAssertTrue(player.tab.waitForExistence(timeout: Self.uiTimeout), "no tab: \(app.debugDescription)")
        XCTAssertTrue(settled(player.tab), "the player kept moving")
        XCTAssertEqual(player.tab.label, "Tab, collapsed", "with no notes it's folded")
        XCTAssertGreaterThan(player.tab.frame.minY, player.loops.frame.minY, "not under the loops")
        let words = app.staticTexts["Notes you work out in Active listening show here as tab."]
        XCTAssertFalse(words.exists, "folded, it says it anyway")
        XCTAssertTrue(tap(player.tab, until: words, in: app), "opened, it doesn't say where notes come from")
        let listen = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Active listening on'")).firstMatch
        XCTAssertFalse(listen.exists, "Active listening is offered with no loop")
        keepScreenshot("tab-none")

        // With a loop armed it's offered on that loop.
        app.buttons["Play"].tap()
        app.buttons["Loop"].tap()
        sleep(2)    // a loop wider than the half-second floor (ADR 0199)
        app.buttons["Loop"].tap()
        XCTAssertTrue(app.buttons["Save loop"].waitForExistence(timeout: Self.uiTimeout), "no span to save")
        app.buttons["Save loop"].tap()
        XCTAssertTrue(listen.waitForExistence(timeout: Self.uiTimeout), "a loop is armed, and nothing offers it")
        keepScreenshot("tab-none-with-a-loop")
        listen.tap()
        let sheet = app.navigationBars["Active listening"]
        XCTAssertTrue(sheet.waitForExistence(timeout: Self.uiTimeout), "Active listening didn't open")
        sheet.buttons["Done"].tap()
        XCTAssertTrue(waitForDisappearance(of: sheet), "Active listening didn't close")

        // The turn takes a moment to start, so wait for the window and not only for the screen to hold still.
        XCUIDevice.shared.orientation = .portrait
        let window = app.windows.firstMatch
        for _ in 0..<20 where window.frame.width > window.frame.height { usleep(200_000) }
        XCTAssertLessThan(window.frame.width, window.frame.height, "the iPad never stood up")
        XCTAssertTrue(settled(player.loops), "the player kept moving after turning")
        XCTAssertEqual(player.tab.waitForExistence(timeout: 1), window.frame.width >= 900,
                       "the tab is for two columns only")
    }
}
