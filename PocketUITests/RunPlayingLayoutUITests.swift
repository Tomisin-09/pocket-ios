import XCTest

/// **A run's playing screen** (ADR 0371 D5, D7): while a run plays, the tempo sits under the board at the
/// metronome's size, with the line and the step marks under it; paused, the staircase takes the marks' place
/// and the tempo doesn't move; stopped, the setup is back. On an exercise and on a loop. Wiring no unit test
/// can see: which marks are filled is `RunStepMarksTests`'.
final class RunPlayingLayoutUITests: UITestCase {

    /// A loop's audio has to load before Start does anything.
    private let audioTimeout: TimeInterval = 30

    @MainActor
    func testAnExerciseRunHasItsTempoUnderTheBoardAndMarksItsSteps() throws {
        let app = launchApp()
        try openExercisesFromHome(in: app)
        let drill = app.cells.containing(.staticText, identifier: "A Minor Pentatonic").firstMatch
        XCTAssertTrue(findByScrolling(drill, in: app), "no seeded A Minor Pentatonic")
        drill.tap()
        let start = app.buttons["Start training routine"]
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "the run screen didn't open")
        snapshot("run-exercise-stopped", in: app)

        start.tap()
        let tempo = assertPlaysWithMarks(in: app)
        let board = element("Run drill surface", in: app)
        XCTAssertTrue(board.exists, "no board while the run plays")
        XCTAssertGreaterThanOrEqual(tempo.frame.minY, board.frame.maxY, "the tempo isn't under the board")
        snapshot("run-exercise-playing", in: app)

        assertPausingBringsTheStaircaseBack(under: tempo, in: app)
        snapshot("run-exercise-paused", in: app)
        stop(in: app)
    }

    @MainActor
    func testALoopRunHasItsTempoLargeAndMarksItsSteps() {
        let app = launchApp(extraArguments: [UITestHooks.namingPieceArgument])
        openVerseRiffsTrainer(in: app)
        let start = app.buttons["Start training routine"]
        XCTAssertTrue(start.waitForExistence(timeout: Self.uiTimeout), "the loop's run screen didn't open")
        let loaded = expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: start)
        wait(for: [loaded], timeout: audioTimeout)
        snapshot("run-loop-stopped", in: app)

        start.tap()
        let tempo = assertPlaysWithMarks(in: app)
        XCTAssertTrue(tempo.label.hasSuffix("%"), "the loop's tempo reads \(tempo.label)")
        snapshot("run-loop-playing", in: app)

        assertPausingBringsTheStaircaseBack(under: tempo, in: app)
        snapshot("run-loop-paused", in: app)
        stop(in: app)
    }

    // MARK: - Helpers

    /// Past the count-in, the tempo with the step marks under it and no staircase. Returns the tempo.
    @MainActor
    private func assertPlaysWithMarks(in app: XCUIApplication) -> XCUIElement {
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: Self.uiTimeout), "the run isn't playing")
        let marks = element("Run step marks", in: app)
        XCTAssertTrue(marks.waitForExistence(timeout: Self.uiTimeout), "no step marks while the run plays")
        XCTAssertTrue(NSPredicate(format: "label MATCHES %@", "Step [0-9]+ of [0-9]+").evaluate(with: marks),
                      "the marks read \(marks.label)")
        let tempo = element("Run tempo", in: app)
        XCTAssertTrue(tempo.exists, "no tempo while the run plays")
        XCTAssertLessThan(tempo.frame.maxY, marks.frame.minY, "the marks aren't under the tempo")
        XCTAssertFalse(runLength(in: app).exists, "the staircase shows while the run plays")
        return tempo
    }

    /// Pause: the staircase comes back under the tempo, the marks go, and the tempo stays where it was.
    @MainActor
    private func assertPausingBringsTheStaircaseBack(under tempo: XCUIElement, in app: XCUIApplication) {
        let playingTop = tempo.frame.minY
        app.buttons["Pause"].tap()
        XCTAssertTrue(app.buttons["Resume"].waitForExistence(timeout: Self.uiTimeout), "Pause didn't pause")
        let length = runLength(in: app)
        XCTAssertTrue(length.waitForExistence(timeout: Self.uiTimeout), "no staircase while the run is paused")
        XCTAssertTrue(waitForDisappearance(of: element("Run step marks", in: app)),
                      "the step marks stayed beside the staircase")
        XCTAssertEqual(tempo.frame.minY, playingTop, accuracy: 1, "the tempo moved when the run paused")
        XCTAssertGreaterThan(length.frame.minY, tempo.frame.maxY, "the staircase isn't under the tempo")
    }

    @MainActor
    private func stop(in app: XCUIApplication) {
        app.buttons["Stop and reset"].tap()
        XCTAssertTrue(app.buttons["Start training routine"].waitForExistence(timeout: Self.uiTimeout),
                      "Stop didn't stop the run")
        XCTAssertFalse(element("Run tempo", in: app).exists, "the run's tempo stayed after Stop")
    }

    /// The staircase's length line, `Run length ≈ 1 min 40 s · 36 bars`: there only while a staircase is.
    @MainActor
    private func runLength(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Run length"))
            .firstMatch
    }

    @MainActor
    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    /// The seeded *Naming test* song's *Verse riff*, a real loop of real audio, opened in its trainer from
    /// *Practice now* in its edit sheet.
    @MainActor
    private func openVerseRiffsTrainer(in app: XCUIApplication) {
        let library = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Song library,")).firstMatch
        XCTAssertTrue(library.waitForExistence(timeout: Self.uiTimeout), "no Song library on Home")
        XCTAssertTrue(tap(library, until: app.navigationBars["Library"], in: app), "the library didn't open")
        let song = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Naming test")).firstMatch
        XCTAssertTrue(song.waitForExistence(timeout: Self.uiTimeout), "the seeded song isn't in the library")
        XCTAssertTrue(scrollIntoView(song, in: app), "the seeded song isn't reachable")
        song.tap()
        XCTAssertTrue(songPlayerIsReady(in: app), "the song player never opened")
        let loop = app.buttons["Play Verse riff"]
        XCTAssertTrue(loop.waitForExistence(timeout: Self.uiTimeout), "no Verse riff row")
        loop.press(forDuration: 1.0)
        XCTAssertTrue(app.navigationBars["Edit loop"].waitForExistence(timeout: Self.uiTimeout),
                      "holding the loop didn't open Edit loop")
        let practise = app.buttons["Practice this loop now"]
        XCTAssertTrue(dragUntilInReach(practise, in: app), "no Practice now in Edit loop")
        practise.tap()
    }

    /// Drag a half-height sheet's Form up until `element` is whole on screen and clear of the home indicator,
    /// where iOS 18 calls a sliver of a button hittable and gives the tap to the system (`InterruptionUITests`').
    @MainActor
    private func dragUntilInReach(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        func inReach() -> Bool {
            guard element.exists, element.isHittable else { return false }
            return element.frame.maxY <= app.windows.firstMatch.frame.maxY - 40
        }
        _ = element.waitForExistence(timeout: 2)
        for _ in 0..<12 where !inReach() {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
                .press(forDuration: 0.05,
                       thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)),
                       withVelocity: .default, thenHoldForDuration: 0.3)
        }
        return inReach()
    }

    @MainActor
    private func snapshot(_ name: String, in app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
