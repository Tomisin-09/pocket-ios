import XCTest

/// **The iPad's sidebar** (ADR 0382 D3), on an iPad: the `PocketiPad` plan runs this, in CI's `iPad smoke`.
/// An iPhone has no sidebar, so there every test here skips.
///
/// Sideways, an 11-inch window is wide enough for the sidebar to stand beside the screen; upright, it opens
/// over it. A 13-inch is wide enough both ways (1032 pt upright), so its upright test only checks that.
/// No test can put the app in Split View, so a window crossing into the phone's width is `RootShellTests`' job.
final class IPadSidebarUITests: UITestCase {

    @MainActor
    private func launchOnIPad(_ orientation: UIDeviceOrientation, extraArguments: [String] = []) throws
        -> XCUIApplication {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the sidebar is the iPad's")
        XCUIDevice.shared.orientation = orientation
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        return launchApp(extraArguments: extraArguments)
    }

    @MainActor private func row(_ title: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons[UITestHooks.sidebarRow(title)]
    }

    /// Opens the sidebar from its button, and waits for `row` to stop moving before anything taps it. On iPadOS
    /// 18.5 a row tapped while the sidebar was still sliding in did nothing (2026-12-22): upright over a seeded
    /// Home, which slows the slide, 7 runs of 7 failed, slice 2's own build among them; with this wait, none.
    @MainActor private func showSidebar(_ show: XCUIElement, until row: XCUIElement, in app: XCUIApplication) -> Bool {
        tap(show, until: row, in: app) && settled(row)
    }

    @MainActor private func keepScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// The nav bar title each row leads to. The sidebar says *Song library*; the screen has always said *Library*.
    private let places = [("Practice", "Practice"), ("Song library", "Library"), ("Journal", "Journal"),
                          ("Toolkit", "Toolkit"), ("Puzzles", "Puzzles"), ("Settings", "Settings")]

    @MainActor
    func testEveryRowOpensItsScreen() throws {
        let app = try launchOnIPad(.landscapeLeft)
        XCTAssertTrue(row("Home", in: app).waitForExistence(timeout: Self.uiTimeout), "no sidebar beside Home")
        XCTAssertTrue(row("Home", in: app).isSelected, "Home isn't the marked row at launch")
        keepScreenshot("sidebar-home")

        for (title, bar) in places {
            row(title, in: app).tap()
            XCTAssertTrue(app.navigationBars[bar].waitForExistence(timeout: Self.uiTimeout), "\(title) didn't open")
            XCTAssertTrue(row(title, in: app).isSelected, "\(title) isn't marked")
            // A second, since the bar can be found while it is still sliding in (ADR 0385).
            XCTAssertFalse(app.navigationBars[bar].buttons["Red Moon"].waitForExistence(timeout: 1),
                           "\(title) has a Back beside the sidebar")
            keepScreenshot("sidebar-\(title)")
        }

        // A cover until its own slice (ADR 0382 D7): it opens over Settings and leaves Settings there.
        row("Metronome", in: app).tap()
        let presets = app.buttons["Presets"]
        XCTAssertTrue(presets.waitForExistence(timeout: Self.uiTimeout), "the Metronome didn't open")
        keepScreenshot("metronome")
        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(waitForDisappearance(of: presets), "the Metronome didn't close")
        XCTAssertTrue(row("Settings", in: app).isSelected, "the Metronome moved the screen under it")

        row("Home", in: app).tap()
        XCTAssertTrue(app.staticTexts["Ready to practice?"].waitForExistence(timeout: Self.uiTimeout))
    }

    @MainActor
    func testUprightItOpensOverTheScreenAndClosesOnAPick() throws {
        let app = try launchOnIPad(.portrait)
        // From 1000 pt (`WindowLayout.sidebarFromWidth`) the sidebar stays beside, and a 13-inch is 1032 pt
        // upright: there it has nothing to open over (ADR 0382 D3).
        let width = app.windows.firstMatch.frame.width
        if width >= 1000 {
            XCTAssertTrue(row("Home", in: app).waitForExistence(timeout: Self.uiTimeout),
                          "\(Int(width)) pt upright: the sidebar isn't beside the screen")
            throw XCTSkip("\(Int(width)) pt upright keeps the sidebar beside; it opens over the screen under 1000 pt")
        }
        let show = app.buttons[UITestHooks.showSidebar]
        XCTAssertTrue(show.waitForExistence(timeout: Self.uiTimeout), "no sidebar button upright")
        XCTAssertFalse(row("Home", in: app).waitForExistence(timeout: 1), "the sidebar is open without being asked")
        keepScreenshot("upright-home")

        XCTAssertTrue(showSidebar(show, until: row("Song library", in: app), in: app),
                      "the button didn't open the sidebar")
        keepScreenshot("upright-sidebar-open")
        row("Song library", in: app).tap()
        XCTAssertTrue(app.navigationBars["Library"].waitForExistence(timeout: Self.uiTimeout))
        XCTAssertTrue(waitForDisappearance(of: row("Song library", in: app)), "picking a row left it open")
        keepScreenshot("upright-library")

        // Tapping outside closes it and goes nowhere.
        XCTAssertTrue(showSidebar(show, until: row("Home", in: app), in: app))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.6)).tap()
        XCTAssertTrue(waitForDisappearance(of: row("Home", in: app)), "a tap outside didn't close it")
        XCTAssertTrue(app.navigationBars["Library"].exists)
    }

    /// A song opened from Home: the sidebar goes, the button brings it back, turning the iPad keeps the song,
    /// and *Home* in the sidebar leaves it. The song is one Home pushes itself, outside the stack's path,
    /// which is how a tapped reminder and *Jump back in* open too.
    @MainActor
    func testASongHidesTheSidebarAndSurvivesTurning() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the sidebar is the iPad's")
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        // Not `launchApp`: the song opens over Home and takes the seeding marker with it (`SharedAudioUITests`).
        app.launchArguments += [UITestHooks.launchArgument, UITestHooks.receiveSharedAudioArgument]
        app.launch()

        let back = app.buttons["Back to library"]
        XCTAssertTrue(back.waitForExistence(timeout: 30), "the song didn't open")
        XCTAssertTrue(songPlayerIsReady(in: app), "the song never loaded")
        let show = app.buttons[UITestHooks.showSidebar]
        XCTAssertTrue(show.waitForExistence(timeout: Self.uiTimeout), "the song has no way to the sidebar")
        XCTAssertFalse(row("Home", in: app).waitForExistence(timeout: 1), "the sidebar stayed beside the song")
        keepScreenshot("song-sideways")

        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(settled(back), "the song kept moving")
            XCTAssertTrue(back.exists, "turning the iPad lost the song")
            keepScreenshot("song-turned-\(orientation.rawValue)")
        }

        XCTAssertTrue(showSidebar(show, until: row("Home", in: app), in: app),
                      "the button didn't bring the sidebar back")
        XCTAssertTrue(back.exists, "the sidebar replaced the song")
        keepScreenshot("song-with-sidebar")
        row("Home", in: app).tap()
        XCTAssertTrue(app.staticTexts["Ready to practice?"].waitForExistence(timeout: Self.uiTimeout),
                      "Home in the sidebar didn't leave the song")
        XCTAssertTrue(row("Home", in: app).waitForExistence(timeout: Self.uiTimeout),
                      "the sidebar didn't come back after the song")
    }

    /// A run opened from a library, with a sheet that saves over it, then that library's own row: back to the
    /// list, as it was left.
    @MainActor
    func testARunHidesTheSidebarAndItsRowGoesBack() throws {
        let app = try launchOnIPad(.landscapeLeft)
        XCTAssertTrue(row("Practice", in: app).waitForExistence(timeout: Self.uiTimeout))
        row("Practice", in: app).tap()
        XCTAssertTrue(app.navigationBars["Practice"].waitForExistence(timeout: Self.uiTimeout))
        openPracticeLibrary("Exercises", in: app)
        let drill = app.cells.containing(.staticText, identifier: "Alternate Picking").firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded exercise to tap")
        drill.tap()
        XCTAssertTrue(app.buttons["Start training routine"].waitForExistence(timeout: Self.uiTimeout),
                      "the run didn't open")
        XCTAssertTrue(waitForDisappearance(of: row("Practice", in: app)), "the sidebar stayed beside the run")
        keepScreenshot("run")

        // It runs, and a sheet saves over it.
        app.buttons["Start training routine"].tap()
        let quickNote = app.buttons["Write a quick journal note"]
        XCTAssertTrue(quickNote.waitForExistence(timeout: Self.uiTimeout), "the run didn't start")
        quickNote.tap()
        let field = composerField(in: app)
        XCTAssertTrue(field.waitForExistence(timeout: Self.uiTimeout), "the note sheet has no field")
        field.tap()
        let note = "On the iPad \(UUID().uuidString.prefix(6))"
        field.typeText(note)
        keepScreenshot("run-note")
        app.buttons["Save"].tap()
        XCTAssertTrue(waitForDisappearance(of: field), "Save didn't close the note")
        let stop = app.buttons["Stop and reset"]
        XCTAssertTrue(stop.waitForExistence(timeout: Self.uiTimeout), "no Stop on the run")
        stop.tap()

        let show = app.buttons[UITestHooks.showSidebar]
        XCTAssertTrue(showSidebar(show, until: row("Practice", in: app), in: app),
                      "no way back to the sidebar from a run")
        row("Practice", in: app).tap()
        XCTAssertTrue(app.navigationBars["Practice"].waitForExistence(timeout: Self.uiTimeout),
                      "the marked row didn't go back to its screen")
        XCTAssertTrue(waitForDisappearance(of: app.buttons["Start training routine"]), "the run is still open")

        row("Journal", in: app).tap()
        let kept = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", note)).firstMatch
        XCTAssertTrue(kept.waitForExistence(timeout: Self.uiTimeout), "the note wasn't kept")
    }

    /// The two ways onto Home's stack that aren't a row or a tile (ADR 0382 D3): *Jump back in*, and a tapped
    /// reminder, which arrives over whatever is open. Then a row from each, since neither is on the path.
    @MainActor
    func testJumpBackInAndAReminderLandWithTheSidebar() throws {
        let app = try launchOnIPad(.landscapeLeft, extraArguments: ["-seedScreenshots", "-seedHistory",
                                                                    UITestHooks.tapReminderOnReturnArgument])
        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "JUMP BACK IN")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: Self.uiTimeout), "no Jump back in on a seeded Home")
        card.tap()
        let show = app.buttons[UITestHooks.showSidebar]
        XCTAssertTrue(show.waitForExistence(timeout: Self.uiTimeout), "Jump back in didn't open what it offered")
        // The sidebar slides away over the button that brings it back: asked for it before it had gone, the button
        // had no point to tap, and the test failed there (an 11-inch, 2026-12-22).
        XCTAssertTrue(waitForDisappearance(of: row("Home", in: app)), "the sidebar stayed beside what it opened")
        XCTAssertTrue(showSidebar(show, until: row("Song library", in: app), in: app))
        row("Song library", in: app).tap()
        XCTAssertTrue(app.navigationBars["Library"].waitForExistence(timeout: Self.uiTimeout),
                      "a row didn't replace what Jump back in opened")

        XCUIDevice.shared.press(.home)
        app.activate()
        let routine = app.navigationBars["Morning Routine"]
        XCTAssertTrue(routine.waitForExistence(timeout: Self.uiTimeout), "the reminder's routine didn't open")
        XCTAssertTrue(row("Home", in: app).isSelected, "the routine is one step from Home, and Home isn't marked")
        keepScreenshot("reminder")
        row("Song library", in: app).tap()
        XCTAssertTrue(app.navigationBars["Library"].waitForExistence(timeout: Self.uiTimeout),
                      "a row didn't replace the reminder's routine")
        XCTAssertTrue(waitForDisappearance(of: routine), "a row left the reminder's routine open")
    }

    /// The sidebar is a second way out of every screen, so it asks what Back asks (ADR 0343).
    @MainActor
    func testARowAsksBeforeLosingWork() throws {
        let app = try launchOnIPad(.landscapeLeft)
        XCTAssertTrue(row("Toolkit", in: app).waitForExistence(timeout: Self.uiTimeout))
        // A tap that should open something is tried again if it's lost: now and then the simulator drops a touch's
        // lift (backboardd logs `skipping event`, 2026-12-22), and a lost tap on Toolkit left no My tabs to find.
        let myTabs = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "My tabs")).firstMatch
        XCTAssertTrue(tap(row("Toolkit", in: app), until: myTabs, in: app), "Toolkit didn't open")
        XCTAssertTrue(tap(myTabs, until: app.navigationBars["My tabs"], in: app), "My tabs didn't open")
        let writer = app.navigationBars["New tab"]
        XCTAssertTrue(tap(app.navigationBars["My tabs"].buttons["New tab"], until: writer, in: app),
                      "the writer didn't open")
        // Typed into once it holds the keyboard, which a lost tap leaves it without (a 13-inch, 2026-12-22).
        let title = app.textFields["tab.title"]
        let focused = app.textFields.matching(NSPredicate(format: "hasKeyboardFocus == 1")).firstMatch
        XCTAssertTrue(tap(title, until: focused, in: app), "the tab's title never took the keyboard")
        title.typeText("Left by the sidebar")
        XCTAssertTrue(writer.buttons["Back"].waitForExistence(timeout: Self.uiTimeout), "nothing to lose yet")

        // Practice: on a mini on its side the keyboard squeezes the sidebar to Home, Practice and Settings.
        let away = row("Practice", in: app)
        let leave = app.buttons["Leave"]
        XCTAssertTrue(tap(away, until: leave, in: app), "the sidebar dropped the tab without asking")
        keepScreenshot("row-asks")
        // The dialog is a popover here with no Keep editing: a tap outside it stays. On the writer's title, which
        // does nothing: a fixed point lower down landed on the tab's Rhythm row on a mini (2026-12-22), and its
        // sheet then covered the sidebar.
        let stay = app.buttons["Keep editing"]
        if stay.exists {
            stay.tap()
        } else {
            writer.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        XCTAssertTrue(waitForDisappearance(of: leave), "the question didn't go")
        XCTAssertTrue(writer.exists, "staying left the writer")

        XCTAssertTrue(tap(away, until: leave, in: app), "the row didn't ask again")
        XCTAssertTrue(tap(leave, until: app.navigationBars["Practice"], in: app), "Leave didn't leave")
        // Tapped again if it's lost: straight after Leave, Practice is still arriving, and on iPadOS 18.5 a row
        // tapped then could do nothing (2026-12-22). Asking again would show Leave, which no tap gets past.
        XCTAssertTrue(tap(row("Toolkit", in: app), until: app.navigationBars["Toolkit"], in: app),
                      "Toolkit didn't open after the work was gone")
        XCTAssertFalse(leave.exists, "the row asked again after the work was gone")
    }
}
