import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// The click started and stopped from outside Red Moon (ADR 0405): with no screen, on the Metronome's, and passing from one
/// to the other. The button itself is iOS's, so these begin where its press arrives.
@MainActor
final class LoneClickTests: LoneClickTestCase {

    /// Three-four at 93, as the Metronome would keep it.
    private func lastPlayed93() throws {
        let engine = StandaloneMetronomeEngine(band: .metronome)
        engine.setBPM(93)
        engine.setTimeSignature(try XCTUnwrap(TimeSignature.presets.first { $0.name == "3/4" }))
        LastPlayedClick(engine.presetSetting).keep(in: defaults)
    }

    // MARK: - With no screen

    func testItStartsAsTheMetronomeLastPlayedAndTheWidgetsSaySo() throws {
        try lastPlayed93()
        let click = makeClick(), made = StandaloneMetronomeEngine.madeSoFar
        click.turn(on: true)
        defer { click.end() }
        XCTAssertTrue(click.isGoingAlone)
        let engine = try XCTUnwrap(StandaloneMetronomeEngine.lastMade)
        XCTAssertEqual(engine.bpm, 93)
        XCTAssertEqual(engine.timeSignature.name, "3/4")
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Metronome", "the lock screen has it")
        XCTAssertEqual(said, .init(bpm: 93, marking: "Andante", meter: "3/4", isOn: true))
        XCTAssertEqual(redrawn, 1)

        click.turn(on: true)        // pressed twice: the same click goes on, and nothing is drawn again
        XCTAssertEqual(StandaloneMetronomeEngine.madeSoFar, made + 1)
        XCTAssertTrue(engine.isPlaying)
        XCTAssertEqual(redrawn, 1)
    }

    func testStoppingItLogsTheTimeItSounded() async throws {
        let click = makeClick(), before = Date.now
        click.turn(on: true)
        let engine = try XCTUnwrap(StandaloneMetronomeEngine.lastMade)
        try await Task.sleep(for: .milliseconds(300))
        click.turn(on: false)
        XCTAssertEqual(engine.transport, .stopped)
        XCTAssertFalse(click.isGoing)
        XCTAssertNil(said?.isOn)
        XCTAssertEqual(said?.bpm, 90, "it still says what a press would start")
        let time = try XCTUnwrap(logged.first)
        XCTAssertGreaterThanOrEqual(time.start, before)
        XCTAssertGreaterThan(time.duration, 0.1)
        XCTAssertLessThan(time.duration, 5)
        click.turn(on: false)       // a button that was drawn before it stopped
        XCTAssertEqual(logged.count, 1)
    }

    // MARK: - One thing at a time

    func testWhateverWasPlayingIsPausedForIt() {
        let song = NowPlayingController(), click = makeClick()
        var pauses = 0
        song.activate(onPlay: {}, onPause: { pauses += 1 }, onToggle: {})
        song.update(state("Binta", isPlaying: true))
        click.turn(on: true)
        XCTAssertEqual(pauses, 1)
        XCTAssertTrue(click.isGoingAlone)
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Metronome")

        // Moved along while paused, it isn't playing. Played again, it is, with no new claim to say so.
        song.update(state("Binta", isPlaying: false))
        XCTAssertTrue(click.isGoingAlone)
        song.update(state("Binta", isPlaying: true))
        XCTAssertFalse(click.isGoing, "a song and a click with no screen, both sounding")
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Binta")
        XCTAssertEqual(logged.count, 1)
        song.teardown()
    }

    func testAnExerciseStartingEndsIt() {
        let click = makeClick(), run = StandaloneMetronomeEngine(band: .exercise)
        click.turn(on: true)
        run.nameOnLockScreen("Spider Walk")
        run.start()
        defer { run.stop() }
        XCTAssertFalse(click.isGoing)
        XCTAssertTrue(run.isPlaying)
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Spider Walk")
    }

    // MARK: - With the Metronome open

    func testWithTheMetronomeOpenItsTheMetronomes() {
        let click = makeClick(), engine = StandaloneMetronomeEngine(band: .metronome)
        engine.setBPM(120)
        click.opened(engine)
        let made = StandaloneMetronomeEngine.madeSoFar
        click.turn(on: true)
        XCTAssertTrue(engine.isPlaying)
        XCTAssertFalse(click.isGoingAlone)
        XCTAssertEqual(StandaloneMetronomeEngine.madeSoFar, made, "a second click under the first")
        XCTAssertEqual(said?.bpm, 120)
        click.turn(on: true)
        XCTAssertTrue(engine.isPlaying, "a button drawn before it started paused it")
        click.turn(on: false)
        XCTAssertEqual(engine.transport, .paused, "as the lock screen's button leaves it, with its place kept")
        XCTAssertTrue(logged.isEmpty, "its screen logs it")
        engine.stop()
        click.closed(engine)
        click.turn(on: true)
        XCTAssertTrue(click.isGoingAlone, "closed, it has no more say")
        click.end()
    }

    /// Pressed on its own screen, where no button out here had a part in it.
    func testWhatsPressedOnTheMetronomeReachesTheWidgets() async {
        let click = makeClick(), engine = StandaloneMetronomeEngine(band: .metronome)
        click.opened(engine)
        for (press, isOn) in [(engine.start, true), (engine.pause, nil), (engine.resume, true), (engine.stop, nil)]
            as [(@MainActor () -> Void, Bool?)] {
            press()
            await until { said?.isOn == isOn }
            XCTAssertEqual(said?.isOn, isOn)
        }
        XCTAssertEqual(redrawn, 4)
        click.closed(engine)
    }

    /// On an iPad one opened from a song can stand over the one opened from Home, and closing it leaves that one.
    func testOfTwoOpenItsTheNewestAndThenTheOneThatsLeft() {
        let click = makeClick(), made = StandaloneMetronomeEngine.madeSoFar
        let first = StandaloneMetronomeEngine(band: .metronome), second = StandaloneMetronomeEngine(band: .metronome)
        click.opened(first)
        click.opened(second)
        click.turn(on: true)
        XCTAssertEqual([first, second].map(\.isPlaying), [false, true])
        second.stop()
        click.closed(second)
        click.turn(on: true)
        XCTAssertEqual([first, second].map(\.isPlaying), [true, false])
        XCTAssertEqual(StandaloneMetronomeEngine.madeSoFar, made + 2, "a click with no screen under an open Metronome")
        first.stop()
        click.closed(first)
    }

    /// A ramp moves the tempo with nobody pressing anything, and the widget says the tempo (ADR 0405 D9).
    func testARampsTempoReachesTheWidgets() async throws {
        let click = makeClick(), engine = StandaloneMetronomeEngine(band: .metronome)
        click.opened(engine)
        engine.run(ramp: CommandRamp(working: 240, command: 260, target: 280, warmupSteps: 1, intervalCount: 1,
                                     unit: .bars, dwellIntervals: 1, includeBackoff: false))
        await until { said?.bpm == 240 }
        XCTAssertEqual(said?.bpm, 240)
        await until { engine.bpm > 240 }        // a bar counted in, and a bar of the first tempo
        XCTAssertGreaterThan(engine.bpm, 240)
        await until { said?.bpm == engine.bpm }
        XCTAssertEqual(said?.bpm, engine.bpm)

        engine.pause()
        await until { said?.isOn == nil }
        XCTAssertNil(said?.isOn)
        XCTAssertGreaterThan(engine.bpm, 240)
        XCTAssertEqual(said?.bpm, engine.bpm, "▶ goes on at the tempo it was paused at")
        engine.stop()
        await until { said?.bpm == 90 }
        XCTAssertEqual(said?.bpm, 90, "stopped, ▶ starts it as it last played")
        click.closed(engine)
    }

    /// Opened from a song, at the song's tempo: nothing is taken over.
    func testAMetronomeWithATempoOfItsOwnEndsTheOneThatWasGoing() {
        let click = makeClick()
        click.turn(on: true)
        click.opened(StandaloneMetronomeEngine(band: .metronome))
        XCTAssertFalse(click.isGoing)
        XCTAssertEqual(logged.count, 1)
    }

    func testTheMetronomeTakesItOverWithTheBeatStillGoing() async throws {
        let click = LoneClick.shared
        click.turn(on: true)
        let engine = try XCTUnwrap(StandaloneMetronomeEngine.lastMade), started = try XCTUnwrap(engine.startedAt)
        let made = StandaloneMetronomeEngine.madeSoFar
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: MetronomeView().modelContainer(container))
        window.isHidden = false
        await until { !click.isGoingAlone }
        XCTAssertFalse(click.isGoingAlone, "it never got a screen")
        XCTAssertTrue(click.isGoing)
        XCTAssertTrue(engine.isPlaying)
        XCTAssertEqual(engine.startedAt, started, "it stopped and started again")
        XCTAssertEqual(StandaloneMetronomeEngine.madeSoFar, made, "the Metronome made another")

        window.rootViewController = nil
        window.isHidden = true
        await until { engine.transport == .stopped }
        XCTAssertEqual(engine.transport, .stopped, "closing the Metronome ends its click, wherever it was started")
    }

    // MARK: - What's left behind

    /// Ended from the app switcher, Red Moon may have no chance to say the click stopped. The next launch does.
    func testALaunchTakesBackAClickThatNeverSaidItStopped() throws {
        var told = WidgetSnapshot.example
        told.click.isOn = true
        XCTAssertTrue(try told.write(to: folder))
        makeClick().tellWidgets()
        XCTAssertNil(said?.isOn)
        XCTAssertEqual(WidgetSnapshot.read(from: folder)?.song, told.song, "the rest of the file is as it was")
        XCTAssertEqual(redrawn, 1)
    }

    func testRedMoonClosingLeavesNoClickInTheWidgets() {
        let click = makeClick(), engine = StandaloneMetronomeEngine(band: .metronome)
        click.opened(engine)
        engine.start()
        defer { engine.stop() }
        click.tellWidgets()
        XCTAssertEqual(said?.isOn, true)
        click.redMoonIsClosing()
        XCTAssertNil(said?.isOn)
        click.turn(on: true)
        XCTAssertEqual(said?.isOn, true)
        click.redMoonIsClosing()
        XCTAssertNil(said?.isOn, "nor the one with no screen")
        XCTAssertEqual(logged.count, 1)
    }

    // MARK: - The buttons

    func testBothButtonsPullTheOneSwitch() async throws {
        let connected = ClickSwitch.flip
        defer { ClickSwitch.flip = connected }
        XCTAssertNotNil(connected, "the app never connected it")
        var pressed: [Bool] = []
        ClickSwitch.flip = { pressed.append($0) }
        _ = try await SwitchClickIntent(on: true).perform()
        _ = try await SwitchClickIntent(on: false).perform()
        XCTAssertEqual(pressed, [true, false])
        XCTAssertFalse(SwitchClickIntent.isDiscoverable)
        guard #available(iOS 18.0, *) else { return }
        let moved = ClickControlIntent()
        moved.value = true
        _ = try await moved.perform()
        XCTAssertEqual(pressed, [true, false, true])
        XCTAssertFalse(ClickControlIntent.isDiscoverable)
    }
}

/// What the click's tests share: one that writes to a folder of its own and says what it logged and redrew.
@MainActor
class LoneClickTestCase: XCTestCase {

    var folder: URL!
    var defaults: UserDefaults!
    var logged: [DateInterval] = []
    var redrawn = 0
    /// Whether the drone, the chords and the drums are on, which the whole suite and the simulator share. A drone fades for a
    /// second after the click stops, and holds the audio session for as long.
    private static let bandKeys = [AppSettings.Key.droneOn, AppSettings.Key.chordsOn, AppSettings.Key.grooveOn]
    private var band: [String: Any] = [:]

    override func setUp() async throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "click-\(UUID().uuidString)")
        defaults = try XCTUnwrap(UserDefaults(suiteName: "LoneClickTests-\(UUID().uuidString)"))
        logged = []
        redrawn = 0
        for key in Self.bandKeys {
            band[key] = UserDefaults.standard.object(forKey: key)
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    override func tearDown() async throws {
        AudioPlumbing.refusesSound = false
        try? FileManager.default.removeItem(at: folder)
        for key in Self.bandKeys { UserDefaults.standard.set(band[key], forKey: key) }  // `nil` takes it out
    }

    func makeClick(isRecording: @escaping @MainActor () -> Bool = { false }) -> LoneClick {
        LoneClick(folder: folder, defaults: defaults, log: { [unowned self] in logged.append($0) },
                  redraw: { [unowned self] in redrawn += 1 }, isRecording: isRecording)
    }

    var said: WidgetSnapshot.LastClick? { WidgetSnapshot.read(from: folder)?.click }

    func state(_ title: String, isPlaying: Bool) -> NowPlayingState {
        NowPlayingState(title: title, artist: "", duration: 0, elapsedTime: 0, isPlaying: isPlaying, speed: 1)
    }

    /// Not for Objective-C, which XCTest offers everything here to, and which can't wait on a closure that doesn't escape.
    @nonobjc func until(_ isDone: () -> Bool) async {
        for _ in 0..<60 where !isDone() { try? await Task.sleep(for: .milliseconds(50)) }
    }
}
