import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// What the lock screen calls a click (ADR 0402): the exercise it plays for, or *Metronome*.
@MainActor
final class LockScreenNameTests: XCTestCase {

    private var container: ModelContainer!

    override func setUp() async throws {
        container = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: .init(isStoredInMemoryOnly: true))
    }

    override func tearDown() async throws { container = nil }

    func testAClickSaysMetronomeUntilItsTold() {
        let engine = StandaloneMetronomeEngine()
        engine.start()
        defer { engine.stop() }
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Metronome")
    }

    func testAnExercisesClickSaysItsNameAndANewOneAtOnce() {
        let engine = StandaloneMetronomeEngine()
        engine.nameOnLockScreen("Chromatic Warm-up")
        XCTAssertNotEqual(NowPlayingHub.shared.shownTitle, "Chromatic Warm-up", "nothing is playing yet")
        engine.start()
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Chromatic Warm-up")
        engine.nameOnLockScreen("Spider Walk")
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Spider Walk")
        engine.pause()
        XCTAssertEqual(NowPlayingHub.shared.shownTitle, "Spider Walk", "a pause keeps the name")
        engine.stop()
        XCTAssertNotEqual(NowPlayingHub.shared.shownTitle, "Spider Walk", "a click that stopped isn't there")
    }

    func testARunHandsItsExercisesNameOverAndANewOneToo() async throws {
        let exercise = Exercise(name: "Alternate Picking", currentTempo: 70, commandTempo: 96)
        container.mainContext.insert(exercise)
        let engine = try await engine(made: NavigationStack { ExerciseRunView(exercise: exercise) })
        XCTAssertEqual(engine.lockScreenName, "Alternate Picking")
        exercise.name = "Economy Picking"
        try await settle { engine.lockScreenName == "Economy Picking" }
        XCTAssertEqual(engine.lockScreenName, "Economy Picking")
        exercise.name = ""
        try await settle { engine.lockScreenName == "Exercise" }
        XCTAssertEqual(engine.lockScreenName, "Exercise", "with no name it's what the screen calls it")
    }

    func testAFreeformBlocksClickSaysItsName() async throws {
        let block = Exercise(name: "Sight-reading", currentTempo: 70, commandTempo: 96)
        block.template = .freeform
        block.clickEnabled = true
        container.mainContext.insert(block)
        let engine = try await engine(made: NavigationStack { FreeformRunView(exercise: block) })
        XCTAssertEqual(engine.lockScreenName, "Sight-reading")
        block.name = "Ear training"
        try await settle { engine.lockScreenName == "Ear training" }
        XCTAssertEqual(engine.lockScreenName, "Ear training", "renamed while it clicks")
    }

    /// Switched off in *Edit instructions* while the block is open. Its button goes, and it clicked on without one.
    func testAFreeformBlocksClickEndsWhenItsSwitchedOff() async throws {
        let block = Exercise(name: "Sight-reading", currentTempo: 70, commandTempo: 96)
        block.template = .freeform
        block.clickEnabled = true
        container.mainContext.insert(block)
        let engine = try await engine(made: NavigationStack { FreeformRunView(exercise: block) })
        XCTAssertTrue(engine.isPlaying)
        block.clickEnabled = false
        try await settle { !engine.isPlaying }
        XCTAssertEqual(engine.transport, .stopped)
    }

    // MARK: - A screen on a window

    private var window: UIWindow?

    /// The engine a screen makes as it opens. The window goes when the test does.
    private func engine(made screen: some View) async throws -> StandaloneMetronomeEngine {
        let before = StandaloneMetronomeEngine.madeSoFar
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: screen.modelContainer(container))
        window.isHidden = false
        self.window = window
        addTeardownBlock { @MainActor in
            window.isHidden = true
            window.rootViewController = nil
            self.window = nil
        }
        try await settle { StandaloneMetronomeEngine.madeSoFar > before }
        try await Task.sleep(for: .milliseconds(200))
        return try XCTUnwrap(StandaloneMetronomeEngine.lastMade, "the screen made no engine")
    }

    private func settle(_ isDone: () -> Bool) async throws {
        for _ in 0..<60 where !isDone() { try await Task.sleep(for: .milliseconds(50)) }
    }
}
