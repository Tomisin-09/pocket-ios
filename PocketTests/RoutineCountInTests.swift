import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// The *3, 2, 1* before a loop or a song starts (ADR 0071), in a window of its own.
@MainActor
final class RoutineCountInTests: XCTestCase {

    private func window(showing view: some View) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        return window
    }

    /// Shows a count-in, takes it off the screen after `seconds`, and says how many runs it started by a second later.
    private func runsStarted(leavingAfter seconds: Double) async throws -> Int {
        var started = 0, isShown = false
        let window = try window(showing: RoutineCountInOverlay { started += 1 }.onAppear { isShown = true })
        defer { window.isHidden = true }
        for _ in 0..<200 where !isShown { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(isShown, "the count-in never showed, so this says nothing")
        try await Task.sleep(for: .seconds(seconds))
        window.rootViewController = UIViewController()
        try await Task.sleep(for: .seconds(1))
        return started
    }

    func testItStartsTheRunOnceAtZero() async throws {
        let started = try await runsStarted(leavingAfter: 3.5)
        XCTAssertEqual(started, 1)
    }

    /// A block can be left while it counts in: *Skip*, or a tap on another block in an iPad's list (ADR 0382 D4).
    /// Its count-in used to run out there and then, and start the loop with no screen left to stop it from.
    func testABlockLeftWhileItCountsInNeverStarts() async throws {
        let started = try await runsStarted(leavingAfter: 0.4)
        XCTAssertEqual(started, 0)
    }

    /// A stopped block's Practice Settings stand under an iPad's list of blocks (ADR 0382 D4). A loop that is about to
    /// play has none there, though the list is in reach while it counts in: it would start behind their sheet.
    func testALoopAboutToPlayHasNoSettingsUnderTheList() async throws {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        for startsItself in [false, true] {
            let aside = RoutineBlockAside(), loop = Song.sample().loops[0]
            let context = RoutineRunContext(stageIndex: 1, stageCount: 3, autoStart: startsItself, canGoBack: true,
                                            aside: aside, runID: "run",
                                            onBack: {}, onSkip: {}, onFinished: {}, onExit: {})
            let window = try window(showing: NavigationStack { LoopRunView(loop: loop, routineContext: context) }
                .modelContainer(container).environment(PlanStore(preview: .payOnce)))
            for _ in 0..<200 where aside.content(for: "run") == nil { try await Task.sleep(for: .milliseconds(20)) }
            let first = try XCTUnwrap(aside.content(for: "run"), "the loop said nothing").words
            try await Task.sleep(for: .seconds(1))
            let then = try XCTUnwrap(aside.content(for: "run")).words
            XCTAssertEqual([first.settings == nil, then.settings == nil], [startsItself, startsItself],
                           startsItself ? "settings while it's about to play" : "no settings while it's stopped")
            window.rootViewController = UIViewController()
            window.isHidden = true
        }
    }
}
