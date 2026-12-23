import XCTest

/// **A run on an iPad** (ADR 0382 D4): the step chart in proportion to its width, both ways up, and only as
/// tall as the room the screen has left; and the routine player's own screens in a readable column. The
/// `PocketiPad` plan runs this, in CI's `iPad smoke`. An iPhone keeps its 96 pt chart, so there it skips.
///
/// The rule itself, at every size, is `RunScreenLayoutTests`. This holds the real screen to it in a real iPad's
/// window.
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

    /// The bars' height against the rule: in proportion to the chart's width at the iPhone 17's 354 : 96, at most
    /// 300 pt and 30% of the screen, which is shorter than its window. Where the width sets it, upright, exactly;
    /// on its side, the share of the height. The chart's frame is its bars': the tallest is always the whole
    /// height, and the tempo's strip over them isn't in it (measured on iPadOS 26.5 and 18.5, 2026-12-22).
    @MainActor private func assertInProportion(_ chart: XCUIElement, in window: CGRect, _ place: String,
                                               file: StaticString = #filePath, line: UInt = #line) {
        let bars = chart.frame.height
        let proportional = min(300, chart.frame.width * 96 / 354)
        XCTAssertLessThanOrEqual(bars, min(proportional, window.height * 0.3) + 2,
                                 "\(place): \(bars) pt bars, past their proportion or their share",
                                 file: file, line: line)
        XCTAssertGreaterThan(bars, 140, "\(place): \(bars) pt bars, near the phone's 96", file: file, line: line)
        // The screen is the window less at most about 120 pt of status and navigation bar: where the proportion
        // is under the share even of that, the width sets the height.
        if proportional < (window.height - 120) * 0.3 {
            XCTAssertEqual(bars, proportional, accuracy: 2,
                           "\(place): a \(chart.frame.width) pt chart has \(bars) pt bars", file: file, line: line)
        }
    }

    @MainActor
    func testTheStepChartKeepsItsProportions() throws {
        let app = try launchOnIPad()
        continueAfterFailure = false
        openPractice("Exercises", in: app)
        let drill = app.cells.containing(.staticText, identifier: "Alternate Picking").firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded exercise to tap")
        XCTAssertTrue(tap(drill, until: app.buttons["Start training routine"], in: app), "the run didn't open")

        let chart = app.otherElements[UITestHooks.runStairs]
        XCTAssertTrue(chart.waitForExistence(timeout: Self.uiTimeout), "no step chart on the run")
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(settled(chart), "the chart kept moving after turning")
            let window = app.windows.firstMatch.frame
            assertInProportion(chart, in: window, "\(Int(window.width)) pt wide")
            keepScreenshot("run-\(Int(window.width))")
        }
    }

    /// Paused, a drill's board and its tempo stand over the chart, so on its side the screen has less room than the
    /// chart's share of its height: the chart takes what is left above the transport, and no less. Before the room
    /// was counted, the chart took its share: on an 11-inch the run's length went under the transport, and on a mini
    /// the bars did. A first try at the room took the window's insets off twice and stayed at 96 pt with 112 spare
    /// (2026-12-22).
    @MainActor
    func testAPausedChartTakesOnlyTheRoomLeft() throws {
        let app = try launchOnIPad()
        continueAfterFailure = false
        openPractice("Exercises", in: app)
        let drill = app.cells.containing(.staticText, identifier: "A Minor Pentatonic").firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded drill with a board")
        let start = app.buttons["Start training routine"]
        XCTAssertTrue(tap(drill, until: start, in: app), "the run didn't open")
        XCTAssertTrue(tap(start, until: app.buttons["Pause"], in: app), "the run didn't start")
        let resume = app.buttons["Resume"]
        XCTAssertTrue(tap(app.buttons["Pause"], until: resume, in: app), "the run didn't pause")

        let chart = app.otherElements[UITestHooks.runStairs]
        XCTAssertTrue(chart.waitForExistence(timeout: Self.uiTimeout), "no step chart while paused")
        XCTAssertTrue(settled(chart), "the chart kept moving")
        let length = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Run length")).firstMatch
        XCTAssertTrue(length.exists, "no run length under the chart")
        // XCUI gives the scroll view the whole window, so the room ends where the transport begins: Resume's top
        // less the transport's 8 pt of padding and the inset's 8 of spacing. The screen's 24 pt of padding is under
        // the length (iPadOS 26.5 and 18.5, 2026-12-22).
        let spare = resume.frame.minY - 16 - 24 - length.frame.maxY
        let bars = chart.frame.height, window = app.windows.firstMatch.frame
        if bars > 97 {   // grown past the phone's 96, so only into room there was
            XCTAssertGreaterThanOrEqual(spare, -1,
                                        "\(bars) pt bars put the run's length \(-spare) pt under the transport")
        }
        if spare > 2 {   // room left over, so the chart is as tall as it goes (`assertInProportion`)
            let full = min(300, chart.frame.width * 96 / 354, (window.height - 120) * 0.3)
            XCTAssertGreaterThanOrEqual(bars, full - 2, "\(bars) pt bars with \(spare) pt spare over the transport")
        }
        keepScreenshot("paused-\(Int(window.width))")
    }

    /// The routine player's question before block 1, in a column rather than across the window. Asked for at
    /// launch, since an earlier run may have answered *Don't ask again* (`RoutineLibraryUITests`).
    @MainActor
    func testTheRoutinePlayerKeepsAReadableColumn() throws {
        let app = try launchOnIPad(extraArguments: ["-routineTunerOffer", "YES"])
        continueAfterFailure = false
        openPractice("Routines", in: app)
        let routine = app.cells.containing(.staticText, identifier: "Morning Routine").firstMatch
        XCTAssertTrue(findByScrolling(routine, in: app), "no seeded routine to tap")
        XCTAssertTrue(tap(routine, until: app.buttons["Start routine"], in: app), "the routine didn't open")
        let start = app.buttons["Start routine"]
        XCTAssertTrue(scrollIntoView(start, in: app), "Start routine isn't reachable")
        let tuneUp = app.buttons["Tune up"]
        XCTAssertTrue(tap(start, until: tuneUp, in: app), "the player didn't ask about tuning")
        XCTAssertTrue(settled(tuneUp), "the question kept moving")

        let window = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(tuneUp.frame.width, 700, "Tune up is \(tuneUp.frame.width) pt across")
        XCTAssertEqual(tuneUp.frame.midX, window.midX, accuracy: 2, "the column isn't in the middle")
        keepScreenshot("tune-up")
        // Tapped until the routine starts: on the 13-inch the simulator once lost the tap (2026-12-22).
        XCTAssertTrue(tap(app.buttons["Not now"], until: app.buttons["Skip to next block"], in: app),
                      "Not now didn't start the routine")
    }
}
