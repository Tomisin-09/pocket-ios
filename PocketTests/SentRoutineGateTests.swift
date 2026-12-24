import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// The plan starting and lapsing under something you were sent, a routine (ADR 0393 D7) or an exercise on its own (0399).
/// No UI test can reach it: a launch's plan is fixed, and there's no App Store to buy it from. The screen that's up is
/// read off its title.
@MainActor
final class SentRoutineGateTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }
    /// Kept to the end of the run. A screen on its way out still reads its routine, after the test is over, and SwiftData
    /// stops the app when the store behind a model has gone.
    private static var stores: [ModelContainer] = []

    override func setUp() async throws {
        container = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: .init(isStoredInMemoryOnly: true))
        Self.stores.append(container)
    }

    // MARK: - The page

    func testNothingBehindThePageIsBuilt() async throws {
        let stage = try stage(plan: .none, routine: routine(from: "Ade"))
        try await settle { stage.title == "Open mic" }
        XCTAssertEqual(stage.title, "Open mic")
        XCTAssertEqual(stage.probe.made, 0, "the whole screen was built under the page")
    }

    func testYourOwnRoutineStillMeetsTheWall() async throws {
        let stage = try stage(plan: .none, routine: routine(from: nil))
        try await settle { stage.title == PlanDoor.routine.title }
        XCTAssertEqual(stage.title, PlanDoor.routine.title)
        XCTAssertEqual(stage.probe.made, 0)
    }

    func testThePlanStartingTurnsThePageIntoTheRoutine() async throws {
        let stage = try stage(plan: .none, routine: routine(from: "Ade"))
        try await settle { stage.title == "Open mic" }
        let page = try XCTUnwrap(stage.probe.stack?.topViewController)
        stage.plan.pretend(.payOnce)
        try await settle { stage.title == Self.whole }
        XCTAssertEqual(stage.title, Self.whole)
        XCTAssertEqual(stage.probe.stack?.viewControllers.count, 2)
        XCTAssertTrue(stage.probe.stack?.topViewController === page, "the routine came up somewhere else")
    }

    /// Start brought the wall up over the page. Buying from it closes it, and the routine is what's under it.
    func testTheWallClosesItself() async throws {
        let stage = try stage(plan: .none, routine: routine(from: "Ade"), meetingWall: true)
        try await settle { stage.window.rootViewController?.presentedViewController != nil }
        XCTAssertNotNil(stage.window.rootViewController?.presentedViewController, "Start brought no wall up")
        stage.plan.pretend(.payOnce)
        try await settle {
            stage.window.rootViewController?.presentedViewController == nil && stage.title == Self.whole
        }
        XCTAssertNil(stage.window.rootViewController?.presentedViewController, "the wall stayed up")
        XCTAssertEqual(stage.title, Self.whole)
        XCTAssertEqual(stage.probe.stack?.viewControllers.count, 2)
    }

    func testALapseTurnsItBack() async throws {
        let stage = try stage(plan: .payOnce, routine: routine(from: "Ade"))
        try await settle { stage.title == Self.whole }
        XCTAssertEqual(stage.title, Self.whole)
        stage.plan.pretend(.none)
        try await settle { stage.title == "Open mic" }
        XCTAssertEqual(stage.title, "Open mic", "a routine that was sent met the wall")
    }

    // MARK: - From Practice

    /// Practice's own wall turns into the hub in the same moment, under the page that was opened from it.
    func testBuyingDoesntLoseTheRoutineOpenedFromPractice() async throws {
        let sent = routine(from: "Ade")
        let probe = Probe(), plan = PlanStore(preview: .none)
        let window = try window(plan) {
            Host(probe: probe) {
                PracticeGate(sent: [.routine(sent)], opening: .routine(sent)) { Text("Hub").navigationTitle("Hub") }
            }
        }
        defer { window.isHidden = true }
        try await settle { probe.titles.count == 3 && probe.titles.last == "Open mic" }
        XCTAssertEqual(probe.titles, ["Home", PlanDoor.practice.title, "Open mic"])
        let page = try XCTUnwrap(probe.stack?.topViewController)
        plan.pretend(.payOnce)
        try await settle { probe.titles.count == 3 && probe.titles[1] == "Hub" }
        XCTAssertEqual(probe.titles, ["Home", "Hub", "Open mic"])
        XCTAssertTrue(probe.stack?.topViewController === page, "buying the plan put the routine away")
    }

    // MARK: - An exercise sent on its own

    func testAnExerciseIsReadTheSameWay() async throws {
        let stage = try stage(plan: .none, exercise: exercise(from: ""))
        try await settle { stage.title == "Triads" }
        XCTAssertEqual(stage.title, "Triads")
        XCTAssertEqual(stage.probe.made, 0, "its run was built under the page")
        let page = try XCTUnwrap(stage.probe.stack?.topViewController)
        stage.plan.pretend(.payOnce)
        try await settle { stage.title == Self.whole }
        XCTAssertEqual(stage.title, Self.whole)
        XCTAssertTrue(stage.probe.stack?.topViewController === page, "the exercise came up somewhere else")
        stage.plan.pretend(.none)
        try await settle { stage.title == "Triads" }
        XCTAssertEqual(stage.title, "Triads", "an exercise that was sent met the wall")
    }

    func testYourOwnExerciseStillMeetsTheWall() async throws {
        let stage = try stage(plan: .none, exercise: exercise(from: nil))
        try await settle { stage.title == PlanDoor.drill.title }
        XCTAssertEqual(stage.title, PlanDoor.drill.title)
        XCTAssertEqual(stage.probe.made, 0)
    }

    func testItsWallClosesItself() async throws {
        let stage = try stage(plan: .none, exercise: exercise(from: ""), meetingWall: true)
        try await settle { stage.window.rootViewController?.presentedViewController != nil }
        XCTAssertNotNil(stage.window.rootViewController?.presentedViewController, "Start brought no wall up")
        stage.plan.pretend(.payOnce)
        try await settle {
            stage.window.rootViewController?.presentedViewController == nil && stage.title == Self.whole
        }
        XCTAssertNil(stage.window.rootViewController?.presentedViewController, "the wall stayed up")
        XCTAssertEqual(stage.title, Self.whole)
    }

    /// The real screen behind the row, up to the plan starting: past that it's the run, which plays.
    func testPracticeOpensTheExerciseItLists() async throws {
        let sent = exercise(from: "")
        let probe = Probe()
        let window = try window(PlanStore(preview: .none)) {
            Host(probe: probe) {
                PracticeGate(sent: [.exercise(sent)], opening: .exercise(sent)) { Text("Hub").navigationTitle("Hub") }
            }
        }
        defer { window.isHidden = true }
        try await settle { probe.titles.count == 3 && probe.titles.last == "Triads" }
        XCTAssertEqual(probe.titles, ["Home", PlanDoor.practice.title, "Triads"])
    }

    // MARK: - The stage

    private static let whole = "Whole screen"

    @MainActor private final class Probe {
        var made = 0
        var pushed = false
        weak var stack: UINavigationController?
        var titles: [String?] { stack?.viewControllers.map(\.navigationItem.title) ?? [] }
    }

    /// The routine's own screen, as far as the gate knows.
    private struct Whole: View {
        init(probe: Probe) { probe.made += 1 }
        var body: some View {
            Text("Everything").navigationTitle(SentRoutineGateTests.whole).navigationBarTitleDisplayMode(.inline)
        }
    }

    private struct Host<Page: View>: View {
        let probe: Probe
        @ViewBuilder let page: () -> Page
        @State private var showing = false

        var body: some View {
            NavigationStack {
                Text("Home")
                    .navigationTitle("Home")
                    .navigationDestination(isPresented: $showing) { page() }
                    .background {
                        EnclosingStack { stack in
                            // Once the stack is known, or the push comes first and it never is. And once only: pushed
                            // again, it would hide a page that had put itself away.
                            guard let stack, !probe.pushed else { return }
                            probe.stack = stack
                            probe.pushed = true
                            showing = true
                        }
                    }
            }
        }
    }

    private struct Stage {
        let window: UIWindow
        let plan: PlanStore
        let probe: Probe
        @MainActor var title: String? { probe.stack?.topViewController?.navigationItem.title }
    }

    private func stage(plan access: PlanAccess, routine: Routine, meetingWall: Bool = false) throws -> Stage {
        try stage(plan: access) { probe in
            SentRoutineGate(routine: routine, meetingWall: meetingWall) { Whole(probe: probe) }
        }
    }

    private func stage(plan access: PlanAccess, exercise: Exercise, meetingWall: Bool = false) throws -> Stage {
        try stage(plan: access) { probe in
            SentExerciseGate(exercise: exercise, meetingWall: meetingWall) { Whole(probe: probe) }
        }
    }

    private func stage(plan access: PlanAccess, @ViewBuilder _ gate: @escaping (Probe) -> some View) throws -> Stage {
        let probe = Probe(), plan = PlanStore(preview: access)
        let window = try window(plan) { Host(probe: probe) { gate(probe) } }
        addTeardownBlock { @MainActor in window.isHidden = true }
        return Stage(window: window, plan: plan, probe: probe)
    }

    private func window(_ plan: PlanStore, @ViewBuilder _ screen: () -> some View) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let reminders = PracticeReminder(defaults: UserDefaults(suiteName: "SentRoutineGateTests") ?? .standard,
                                         usesSystemNotifications: false)
        window.rootViewController = UIHostingController(rootView: screen()
            .modelContainer(container)
            .environment(plan)
            .environment(reminders)
            .environment(DiagnosticsRecorder(usesSystemMetrics: false, seeded: [])))
        window.isHidden = false
        return window
    }

    private func exercise(from sender: String?) -> Exercise {
        let drill = Exercise(name: "Triads", template: .basic)
        drill.receivedFrom = sender
        context.insert(drill)
        context.saveOrLog()
        return drill
    }

    private func routine(from sender: String?) -> Routine {
        let routine = Routine(name: "Open mic"), drill = Exercise(name: "Triads", template: .basic)
        routine.receivedFrom = sender
        context.insert(routine)
        context.insert(drill)
        let block = RoutineItem.item(drill, order: 0)
        context.insert(block)
        block.routine = routine
        context.saveOrLog()     // its own screen finds it again in a context of its own
        return routine
    }

    private func settle(_ done: () -> Bool) async throws {
        for _ in 0..<60 where !done() { try await Task.sleep(for: .milliseconds(50)) }
    }
}
