import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// When the app writes what the widgets draw (ADR 0396 D2): as it's left, and at no other time. And what it says there about
/// the reminders, which the plan and iOS have a say in (ADR 0406).
@MainActor
final class WidgetHostTests: XCTestCase {

    @Observable
    @MainActor
    final class Scene {
        var phase = ScenePhase.background
    }

    private struct Root: View {
        let scene: Scene
        let folder: URL

        var body: some View {
            Color.clear.widgetHost(writingTo: { folder })
                .environment(\.scenePhase, scene.phase)
        }
    }

    /// Red Moon opened and left.
    private func openAndLeave(writingTo folder: URL, _ container: ModelContainer, plan: PlanStore,
                              reminder: PracticeReminder? = nil) async throws {
        let shown = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: shown), scene = Scene()
        defer { window.isHidden = true }
        window.rootViewController = UIHostingController(
            rootView: Root(scene: scene, folder: folder)
                .environment(reminder).environment(plan).modelContainer(container))
        window.isHidden = false
        for phase in [ScenePhase.active, .background] {
            try await Task.sleep(for: .milliseconds(200))
            scene.phase = phase
        }
        try await Task.sleep(for: .milliseconds(200))
    }

    /// The puzzle's widget gets the puzzles this player can have (ADR 0407 D1, D2): the free one, and all three on the plan.
    /// Until the App Store has answered it keeps what it had, or leaving Red Moon quickly would take them off somebody paying.
    func testThePuzzlesWrittenAreTheOnesThePlanAllows() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "host-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        func leaving(_ plan: PlanStore) async throws -> [WidgetPuzzle]? {
            try await openAndLeave(writingTo: folder, container, plan: plan)
            return WidgetPuzzles.read(from: folder)?.decks.map(\.puzzle)
        }
        let free = try await leaving(PlanStore(preview: .none))
        XCTAssertEqual(free, [.nameTheNote])
        let paid = try await leaving(PlanStore(preview: .payOnce))
        XCTAssertEqual(paid, WidgetPuzzle.allCases)
        let unanswered = try await leaving(PlanStore(preview: .none, hasAnswered: false))
        XCTAssertEqual(unanswered, WidgetPuzzle.allCases, "before the App Store had answered")
        let ended = try await leaving(PlanStore(preview: .none))
        XCTAssertEqual(ended, [.nameTheNote])
    }

    /// The plan off is the lock and notifications off are the bell, whether iOS was told no or nobody told it anything. What says
    /// since when a reminder has been set that way is the file from before, so leaving Red Moon again doesn't move it.
    func testTheRemindersAreWrittenWithTheirLockTheirBellAndSinceWhen() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "host-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let routine = Routine(name: "Chords")
        container.mainContext.insert(routine)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "WidgetHostTests-\(UUID().uuidString)"))
        let iOS = StandInForIOS(says: .granted), reminder = PracticeReminder(defaults: defaults, centre: iOS)
        var schedule = PracticeReminderPlan.Schedule(isOn: true, weekdays: [2, 5], hour: 18, minute: 30)
        reminder.setSchedule(schedule, for: routine.uid, name: "Chords", blockCount: 0)

        func leaving(_ plan: PlanAccess,
                     _ permission: NotificationPermission) async throws -> WidgetSnapshot.Reminders {
            iOS.says = permission
            await reminder.look()
            try await openAndLeave(writingTo: folder, container, plan: PlanStore(preview: plan), reminder: reminder)
            return try XCTUnwrap(WidgetSnapshot.read(from: folder)?.reminders)
        }
        let open = try await leaving(.payOnce, .granted)
        XCTAssertEqual(open.routines.map(\.name), ["Chords"])
        XCTAssertEqual([open.isLocked, open.isSilent], [false, false])
        let since = try XCTUnwrap(open.routines.first?.since)
        XCTAssertLessThan(abs(since.timeIntervalSinceNow), 5)
        let locked = try await leaving(PlanAccess.none, .granted)
        XCTAssertEqual([locked.isLocked, locked.isSilent], [true, false])
        let silent = try await leaving(.monthly, .denied)
        XCTAssertEqual([silent.isLocked, silent.isSilent], [false, true])
        XCTAssertEqual(silent.routines.first?.since, since)
        schedule.hour = 19
        reminder.setSchedule(schedule, for: routine.uid, name: "Chords", blockCount: 0)
        let moved = try await leaving(.payOnce, .granted)
        XCTAssertEqual([moved.isLocked, moved.isSilent], [false, false])
        XCTAssertGreaterThan(try XCTUnwrap(moved.routines.first?.since), since)
        let unanswered = try await leaving(.payOnce, .notDetermined)
        XCTAssertEqual([unanswered.isLocked, unanswered.isSilent], [false, true], "nobody has allowed it")
    }

    /// ▶ goes on at the tempo an open Metronome is paused at. A ramp can have moved it since the last one kept.
    func testAPausedMetronomesTempoIsWrittenAsRedMoonIsLeft() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "host-\(UUID().uuidString)")
        let engine = StandaloneMetronomeEngine(band: .metronome), scene = Scene()
        engine.setBPM(137)
        engine.start()
        engine.pause()
        LoneClick.shared.opened(engine)
        defer {
            engine.stop()
            LoneClick.shared.closed(engine)
            try? FileManager.default.removeItem(at: folder)
        }
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let shown = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: shown)
        defer { window.isHidden = true }
        scene.phase = .active
        window.rootViewController = UIHostingController(rootView: Root(scene: scene, folder: folder)
            .modelContainer(container))
        window.isHidden = false
        try await Task.sleep(for: .milliseconds(200))
        scene.phase = .background
        for _ in 0..<40 where WidgetSnapshot.read(from: folder) == nil { try await Task.sleep(for: .milliseconds(50)) }
        let click = try XCTUnwrap(WidgetSnapshot.read(from: folder)?.click)
        XCTAssertEqual(click.bpm, 137)
        XCTAssertNil(click.isOn)
    }

    /// A press of the click's button launches Red Moon in the background (ADR 0405), with nothing to write and nobody leaving.
    func testALaunchInTheBackgroundWritesNothingAndLeavingDoes() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "host-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let shown = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: shown), scene = Scene()
        defer { window.isHidden = true }
        window.rootViewController = UIHostingController(rootView: Root(scene: scene, folder: folder)
            .modelContainer(container))
        window.isHidden = false
        for phase in [ScenePhase.inactive, .active] {
            try await Task.sleep(for: .milliseconds(200))
            XCTAssertNil(WidgetSnapshot.read(from: folder), "it wrote before it was \(phase)")
            scene.phase = phase
        }
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertNil(WidgetSnapshot.read(from: folder), "it wrote in front")
        scene.phase = .background
        for _ in 0..<40 where WidgetSnapshot.read(from: folder) == nil { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertNotNil(WidgetSnapshot.read(from: folder), "leaving it wrote nothing")
    }

    /// `-plan unanswered`, for a UI test to stand where every launch a player makes begins: no plan, and nobody has said so.
    func testAUITestCanStandWhereTheAppStoreHasntAnswered() {
        let uiTesting = UITestHooks.launchArgument, plan = UITestHooks.planArgument
        XCTAssertEqual(UITestRuntime.parsePlan(in: [uiTesting, plan, UITestHooks.planUnanswered]), PlanAccess.none)
        XCTAssertTrue(UITestRuntime.parsePlanIsUnanswered(in: [uiTesting, plan, UITestHooks.planUnanswered]))
        for other in [[uiTesting], [uiTesting, plan], [uiTesting, plan, UITestHooks.planFree],
                      [plan, UITestHooks.planUnanswered]] {
            XCTAssertFalse(UITestRuntime.parsePlanIsUnanswered(in: other), "\(other)")
        }
    }
}
