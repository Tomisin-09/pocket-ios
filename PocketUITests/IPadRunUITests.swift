import XCTest

/// **A run on an iPad** (ADR 0382 D4). On its side it has two panes: the drill on the left, at half to two thirds of
/// the width, and beside it the notes, the takes and the settings, or in a routine its blocks. Upright it has one
/// column. The step chart is in proportion to its width either way, and only as tall as the room there is. The
/// `PocketiPad` plan runs this, in CI's `iPad smoke`. An iPhone keeps its own screen, so there it skips.
///
/// The rules themselves, at every size, are `RunPanesTests` and `RunScreenLayoutTests`. This holds the real screen to
/// them in a real iPad's window.
final class IPadRunUITests: UITestCase {

    @MainActor private func keepScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor private func launchOnIPad(extraArguments: [String] = []) throws -> XCUIApplication {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the iPad's")
        XCUIDevice.shared.orientation = .landscapeLeft
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        return launchApp(extraArguments: extraArguments)
    }

    /// Practice from the sidebar, which stands beside Home on its side, then the shelf's library.
    @MainActor private func openPractice(_ library: String, in app: XCUIApplication) {
        let practice = app.buttons[UITestHooks.sidebarRow("Practice")]
        XCTAssertTrue(practice.waitForExistence(timeout: Self.uiTimeout), "no sidebar beside Home")
        XCTAssertTrue(tap(practice, until: app.navigationBars["Practice"], in: app), "Practice didn't open")
        openPracticeLibrary(library, in: app)
    }

    /// Opens a seeded exercise's run on its side, and returns its Start button.
    @MainActor private func openExercise(_ name: String, in app: XCUIApplication) -> XCUIElement {
        openPractice("Exercises", in: app)
        let drill = app.cells.containing(.staticText, identifier: name).firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded \(name)")
        let start = app.buttons["Start training routine"]
        XCTAssertTrue(tap(drill, until: start, in: app), "the run didn't open")
        return start
    }

    /// Starts Morning Routine, with or without its question about tuning.
    @MainActor private func startRoutine(until arrival: XCUIElement, in app: XCUIApplication) {
        openPractice("Routines", in: app)
        let routine = app.cells.containing(.staticText, identifier: "Morning Routine").firstMatch
        XCTAssertTrue(findByScrolling(routine, in: app), "no seeded routine to tap")
        let start = app.buttons["Start routine"]
        XCTAssertTrue(tap(routine, until: start, in: app), "the routine didn't open")
        XCTAssertTrue(scrollIntoView(start, in: app), "Start routine isn't reachable")
        XCTAssertTrue(tap(start, until: arrival, in: app), "the routine didn't start")
    }

    @MainActor private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    @MainActor private func labelled(_ start: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }

    // MARK: - The step chart

    /// The bars' height against the rule: in proportion to the chart's width at the iPhone 17's 354 : 96, at most
    /// 300 pt and 30% of the screen, which is shorter than its window, and only the room there is over the transport.
    /// The chart's frame is its bars': the tallest is always the whole height, and the tempo's strip over them isn't
    /// in it (measured on iPadOS 26.5 and 18.5, 2026-12-22).
    @MainActor private func assertInProportion(_ chart: XCUIElement, over button: XCUIElement, in app: XCUIApplication,
                                               _ place: String, file: StaticString = #filePath, line: UInt = #line) {
        let window = app.windows.firstMatch.frame, bars = chart.frame.height
        let full = min(300, chart.frame.width * 96 / 354)
        XCTAssertLessThanOrEqual(bars, min(full, window.height * 0.3) + 2,
                                 "\(place): \(bars) pt bars, past their proportion or their share",
                                 file: file, line: line)
        let length = labelled("Run length", in: app)
        XCTAssertTrue(length.exists, "\(place): no run length under the chart", file: file, line: line)
        // XCUI gives the scroll view the whole window, so the room ends where the transport begins: 16 pt over its
        // button, its own padding and the inset's spacing (iPadOS 26.5 and 18.5, 2026-12-22).
        let spare = button.frame.minY - 16 - length.frame.maxY
        XCTAssertGreaterThanOrEqual(spare, -1, "\(place): \(bars) pt bars put the run's length under the transport",
                                    file: file, line: line)
        // Shorter than its proportion only where the room or the share of the height holds it. The screen is the
        // window less at most about 120 pt of status and navigation bar.
        if spare > 50 {
            XCTAssertGreaterThanOrEqual(bars, min(full, (window.height - 120) * 0.3) - 2,
                                        "\(place): \(bars) pt bars with \(spare) pt to spare", file: file, line: line)
        }
        XCTAssertGreaterThan(bars, 97, "\(place): \(bars) pt bars, the phone's", file: file, line: line)
    }

    @MainActor
    func testTheStepChartKeepsItsProportions() throws {
        let app = try launchOnIPad()
        continueAfterFailure = false
        let start = openExercise("Alternate Picking", in: app)
        let chart = app.otherElements[UITestHooks.runStairs]
        XCTAssertTrue(chart.waitForExistence(timeout: Self.uiTimeout), "no step chart on the run")
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(settled(chart), "the chart kept moving after turning")
            let window = app.windows.firstMatch.frame, place = "\(Int(window.width)) pt wide"
            assertInProportion(chart, over: start, in: app, place)
            let share = chart.frame.width / window.width
            if window.width > window.height {
                XCTAssertGreaterThan(share, 0.5, "\(place): the drill has under half the width")
                XCTAssertLessThan(share, 2.0 / 3, "\(place): the drill has over two thirds of the width")
            } else {
                XCTAssertGreaterThan(share, 0.85, "\(place): upright, one column")
            }
            keepScreenshot("run-\(Int(window.width))")
        }
    }

    // MARK: - Two panes

    /// On its side nothing moves on Start or Pause but what those buttons are for. The notes, the takes and the
    /// settings stand beside the drill, and stay where they are while it runs. Paused, the tempo stays put and the
    /// chart takes the takes' and the settings' place. Upright, all of it is one column again.
    @MainActor
    func testARunOnItsSideHasTwoPanesAndMovesNothing() throws {
        let app = try launchOnIPad()
        continueAfterFailure = false
        let start = openExercise("A Minor Pentatonic", in: app)
        let note = app.buttons["Write a quick journal note"], takes = labelled("Takes", in: app)
        let settings = app.buttons["Practice settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: Self.uiTimeout), "no Practice Settings beside the drill")
        XCTAssertTrue(settled(settings), "the pane kept moving")
        let beside = [note, takes, settings]
        for card in beside { XCTAssertGreaterThan(card.frame.minX, start.frame.maxX, "\(card) isn't beside") }
        let places = beside.map { $0.frame }
        keepScreenshot("panes-set-up")

        XCTAssertTrue(tap(start, until: app.buttons["Pause"], in: app), "the run didn't start")
        let tempo = element("Run tempo", in: app), marks = element("Run step marks", in: app)
        XCTAssertTrue(marks.waitForExistence(timeout: Self.uiTimeout), "no step marks while the run plays")
        XCTAssertEqual(beside.map { $0.frame }, places, "Start moved the cards beside the drill")
        XCTAssertTrue(note.isEnabled, "no note while the run plays")
        XCTAssertFalse(settings.isEnabled, "the settings can be opened while the run plays")
        XCTAssertGreaterThan(tempo.frame.minY, element("Run drill surface", in: app).frame.maxY, "not under the board")
        let playing = [tempo.frame, marks.frame]
        keepScreenshot("panes-playing")

        XCTAssertTrue(tap(app.buttons["Pause"], until: app.buttons["Resume"], in: app), "the run didn't pause")
        let chart = app.otherElements[UITestHooks.runStairs]
        XCTAssertTrue(chart.waitForExistence(timeout: Self.uiTimeout), "no step chart while paused")
        XCTAssertGreaterThan(chart.frame.minX, app.buttons["Resume"].frame.maxX, "the chart isn't beside the drill")
        XCTAssertEqual([tempo.frame, marks.frame], playing, "Pause moved the tempo or the marks")
        XCTAssertFalse(settings.exists, "the settings are still there behind the chart")
        keepScreenshot("panes-paused")

        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(settled(chart), "the chart kept moving after turning")
        XCTAssertGreaterThan(chart.frame.minY, tempo.frame.maxY, "upright, the chart isn't under the tempo")
        XCTAssertGreaterThan(chart.frame.width, app.windows.firstMatch.frame.width * 0.85, "upright, not one column")
        XCTAssertFalse(marks.exists, "upright, the marks stand beside the chart")
        assertInProportion(chart, over: app.buttons["Resume"], in: app, "paused, upright")
        keepScreenshot("panes-upright")
    }

    /// A loop has no Backing, so the cards its paused chart stands in for are shorter than the chart, and the notes
    /// give up the difference. The chart first ran over them and past the transport (2026-12-22).
    @MainActor
    func testALoopsPausedChartStaysInItsPane() throws {
        let app = try launchOnIPad(extraArguments: [UITestHooks.namingPieceArgument])
        continueAfterFailure = false
        openPractice("Loops", in: app)
        let loop = labelled("Verse riff, Naming test", in: app)
        XCTAssertTrue(findByScrolling(loop, in: app), "no seeded loop")
        let start = app.buttons["Start training routine"]
        XCTAssertTrue(tap(loop, until: start, in: app), "the loop's run didn't open")
        // A loop's audio has to load before Start does anything.
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: start)], timeout: 30)
        let resume = app.buttons["Resume"]
        XCTAssertTrue(tap(start, until: app.buttons["Pause"], in: app), "the run didn't start")
        XCTAssertTrue(tap(app.buttons["Pause"], until: resume, in: app), "the run didn't pause")

        let title = app.staticTexts["This run"], length = labelled("Run length", in: app)
        XCTAssertTrue(title.waitForExistence(timeout: Self.uiTimeout), "no chart beside the paused loop")
        XCTAssertTrue(settled(title), "the pane kept moving")
        XCTAssertGreaterThan(title.frame.minX, resume.frame.maxX, "the chart isn't beside the tempo")
        XCTAssertGreaterThan(title.frame.minY, app.buttons["Write a quick journal note"].frame.maxY, "over the notes")
        XCTAssertLessThan(length.frame.maxY, resume.frame.maxY, "the chart runs past the transport")
        keepScreenshot("loop-paused")
    }

    // MARK: - A routine

    /// The question before block 1, in a column rather than across the window. Asked for at launch, since an earlier
    /// run may have answered *Don't ask again* (`RoutineLibraryUITests`).
    @MainActor
    func testTheRoutinePlayerKeepsAReadableColumn() throws {
        let app = try launchOnIPad(extraArguments: ["-routineTunerOffer", "YES"])
        continueAfterFailure = false
        let tuneUp = app.buttons["Tune up"]
        startRoutine(until: tuneUp, in: app)
        XCTAssertTrue(settled(tuneUp), "the question kept moving")

        let window = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(tuneUp.frame.width, 700, "Tune up is \(tuneUp.frame.width) pt across")
        XCTAssertEqual(tuneUp.frame.midX, window.midX, accuracy: 2, "the column isn't in the middle")
        XCTAssertFalse(labelled("Block 1,", in: app).exists, "the blocks are beside the question")
        keepScreenshot("tune-up")
        // Tapped until the routine starts: on the 13-inch the simulator once lost the tap (2026-12-22).
        XCTAssertTrue(tap(app.buttons["Not now"], until: app.buttons["Skip to next block"], in: app),
                      "Not now didn't start the routine")
    }

    /// The routine's blocks beside the one that's playing. A tap on one goes there, and *Previous* comes back.
    @MainActor
    func testARoutinesBlocksStandBesideTheRun() throws {
        let app = try launchOnIPad(extraArguments: ["-routineTunerOffer", "NO"])
        continueAfterFailure = false
        let first = labelled("Block 1,", in: app), fourth = labelled("Block 4,", in: app)
        startRoutine(until: first, in: app)
        XCTAssertTrue(settled(first), "the list kept moving")
        let button = app.buttons["Stop and reset"].exists ? app.buttons["Pause"] : app.buttons["Start training routine"]
        XCTAssertGreaterThan(first.frame.minX, button.frame.maxX, "the blocks aren't beside the drill")
        XCTAssertTrue(first.isSelected, "block 1 isn't marked")
        XCTAssertFalse(app.buttons["Previous block"].isEnabled, "something before block 1")
        keepScreenshot("routine-block-1")

        let marked = NSPredicate(format: "isSelected == true")
        fourth.tap()
        wait(for: [expectation(for: marked, evaluatedWith: fourth)], timeout: Self.uiTimeout)
        XCTAssertFalse(first.isSelected, "two blocks are marked")
        XCTAssertTrue(app.staticTexts["Block 4 of 6"].exists, "the list still counts from where it was")
        keepScreenshot("routine-block-4")

        app.buttons["Previous block"].tap()
        let third = labelled("Block 3,", in: app)
        wait(for: [expectation(for: marked, evaluatedWith: third)], timeout: Self.uiTimeout)

        // Upright there's no list: the strip is back, with the same two buttons.
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(waitForDisappearance(of: fourth), "the list is still there upright")
        XCTAssertTrue(app.buttons["Skip to next block"].exists, "nothing to skip with upright")
        keepScreenshot("routine-upright")
    }
}
