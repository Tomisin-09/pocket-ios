import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// A routine's page makes its private copy of the routine when it opens, once (ADR 0401). Each check is a **difference** in
/// how many have been made, since other tests in the same run make their own.
@MainActor
final class RoutineMadeOnOpeningTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }
    /// Kept to the end of the run. A page on its way out still reads its routine, after the test is over, and SwiftData
    /// stops the app when the store behind a model has gone.
    private static var stores: [ModelContainer] = []

    override func setUp() async throws {
        container = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: .init(isStoredInMemoryOnly: true))
        Self.stores.append(container)
    }

    // MARK: - Before it's open

    func testAPageThatIsntOpenHasNoRoutine() throws {
        let song = try song("Slow Bend"), routine = try routine("Morning")
        var built = 0
        let pages: [(name: String, make: () -> Void)] = [
            ("A saved routine", { _ = RoutineDetailView(container: self.container, existing: routine) }),
            ("A new routine", { _ = RoutineDetailView(container: self.container, existing: nil) }),
            ("A session built for you", { _ = self.session(for: song) }),
            ("Put it together", {
                _ = RoutineDetailView(container: self.container, startsAs: .saved) { _ in built += 1; return Routine() }
            })
        ]
        for page in pages {
            let before = RoutineSandbox.madeSoFar
            for _ in 0..<20 { page.make() }
            XCTAssertEqual(RoutineSandbox.madeSoFar - before, 0, page.name)
        }
        XCTAssertEqual(built, 0)
    }

    /// The two sheets that build a routine behind a button. Each made its page with every redraw, open or not.
    func testTheSheetsThatOpenOneMakeNoneThemselves() async throws {
        let song = try song("Slow Bend")
        try await staysClosed("Song details", SongDetailsSheet(song: song), changing: song)
        try await staysClosed("Build a session", CollectionSessionSheet(collection: "Blues", songs: [song]),
                              changing: song)
    }

    /// Draws `sheet`, changes what it shows, and expects no routine out of either.
    private func staysClosed(_ name: String, _ sheet: some View, changing song: Song) async throws {
        let before = RoutineSandbox.madeSoFar
        let host = UIHostingController(rootView: handed(sheet))
        let window = try window(host)
        defer { window.isHidden = true }
        try await settle { self.rowsDrawn(in: host) >= 3 }
        XCTAssertGreaterThanOrEqual(rowsDrawn(in: host), 3, "\(name) was never drawn, so this proves nothing")
        for number in 1...3 {
            let last = try await picture(of: window)
            let loop = Loop(name: "Fill \(number)", start: 0.5, end: 0.6, speed: 1, repeats: 4)
            context.insert(loop)
            song.loops.append(loop)
            song.title = "Slow Bend \(number)"
            let next = try await picture(of: window)
            XCTAssertNotEqual(next, last, "\(name) never changed, so this proves nothing")
        }
        XCTAssertEqual(RoutineSandbox.madeSoFar - before, 0, name)
    }

    // MARK: - While it's open

    /// *Today's session* is under the player while you practise, and changes with every block you finish.
    func testAnOpenPageHasOneHoweverOftenTheScreenBehindChanges() async throws {
        let song = try song("Slow Bend"), routine = try routine("Morning")
        try await visits("A session built for you") { self.session(for: song) }
        try await visits("A saved routine") { RoutineDetailView(container: self.container, existing: routine) }
        try await visits("A new routine") { RoutineDetailView(container: self.container, existing: nil) }
    }

    /// Redraws the screen `page` is behind, opens it, redraws that five times over, and closes it; then once more, for the
    /// second visit's own.
    private func visits(_ name: String, @ViewBuilder _ page: @escaping () -> some View) async throws {
        let doors = Doors()
        let window = try window(UIHostingController(rootView: handed(Behind(doors: doors, page: page))))
        defer { window.isHidden = true }
        try await settle { doors.drawn > 0 }
        let before = RoutineSandbox.madeSoFar
        func made() -> Int { RoutineSandbox.madeSoFar - before }

        try await redrawBehind(doors)
        XCTAssertEqual(made(), 0, "\(name), before it opened")
        for visit in 1...2 {
            doors.showing = true
            try await settle { doors.isOpen }
            XCTAssertTrue(doors.isOpen, "\(name) never opened, so this proves nothing")
            try await redrawBehind(doors)
            XCTAssertEqual(made(), visit, "\(name), visit \(visit)")
            doors.showing = false
            try await settle { !doors.isOpen }
            XCTAssertFalse(doors.isOpen, "\(name) never closed")
        }
    }

    private func redrawBehind(_ doors: Doors) async throws {
        for _ in 0..<5 {
            let drawn = doors.drawn
            doors.redraws += 1
            try await settle { doors.drawn > drawn }
            XCTAssertGreaterThan(doors.drawn, drawn, "the screen behind never changed")
        }
    }

    // MARK: - The copy

    func testCancelGoesBackToWhatWasSaved() throws {
        let saved = try routine("Morning"), id = saved.persistentModelID
        let sandbox = RoutineSandbox(container: container) { $0.model(for: id) as? Routine ?? Routine() }
        XCTAssertFalse(sandbox.context.autosaveEnabled)
        sandbox.routine.name = "Evening"
        sandbox.context.delete(try XCTUnwrap(sandbox.routine.orderedItems.first))
        XCTAssertTrue(sandbox.context.hasChanges)
        XCTAssertEqual(saved.name, "Morning", "a change that wasn't saved got out")

        sandbox.rebuild()
        XCTAssertEqual(sandbox.routine.name, "Morning")
        XCTAssertEqual(sandbox.routine.items.count, 3)
        XCTAssertFalse(sandbox.context.hasChanges)
        XCTAssertFalse(sandbox.context.autosaveEnabled)
        XCTAssertTrue(sandbox.routine.modelContext === sandbox.context, "it's still the one that was dropped")
    }

    // MARK: - A small library

    private func song(_ title: String) throws -> Song {
        let song = Song(title: title, duration: 100, ref: SongRef(id: title, source: .localFile, bookmark: nil))
        let loop = Loop(name: "Verse", start: 0.2, end: 0.35, speed: 1, repeats: 4)
        context.insert(song)
        context.insert(loop)
        loop.song = song
        song.collections = ["Blues"]
        try context.save()
        return song
    }

    private func routine(_ name: String) throws -> Routine {
        let routine = Routine(name: name), drill = Exercise(name: "Triads", template: .basic)
        context.insert(routine)
        context.insert(drill)
        for order in 0..<3 {
            let block = RoutineItem.item(drill, order: order)
            context.insert(block)
            block.routine = routine
        }
        try context.save()
        return routine
    }

    private func session(for song: Song) -> RoutineDetailView {
        RoutineDetailView(container: container, generatedSession: SongRoutineBuilder.sessionBlocks(for: song),
                          defaultName: "Slow Bend practice", startsAs: .saved)
    }

    // MARK: - Hosting

    private func handed(_ screen: some View) -> some View {
        screen.modelContainer(container)
            .environment(PlanStore(preview: .payOnce))
            .environment(PracticeReminder(defaults: UserDefaults(suiteName: "RoutineMadeOnOpeningTests") ?? .standard,
                                          usesSystemNotifications: false))
            .environment(DiagnosticsRecorder(usesSystemMetrics: false, seeded: []))
    }

    private func window(_ host: UIViewController) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        window.isHidden = false
        return window
    }

    private func rowsDrawn(in host: UIViewController) -> Int {
        host.view.everySubview.compactMap { ($0 as? UICollectionView)?.visibleCells.count }.max() ?? 0
    }

    /// What's drawn, once two looks at it are the same.
    private func picture(of window: UIWindow) async throws -> Data? {
        var last: Data?
        for _ in 0..<40 {
            let next = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
                window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
            }.pngData()
            if next == last { return next }
            last = next
            try await Task.sleep(for: .milliseconds(100))
        }
        return last
    }

    private func settle(_ done: () -> Bool) async throws {
        for _ in 0..<80 where !done() { try await Task.sleep(for: .milliseconds(50)) }
    }
}

/// Stands for the screen a routine's page opens from, and what changes on it.
@MainActor @Observable
private final class Doors {
    var showing = false
    var redraws = 0
    @ObservationIgnored var drawn = 0
    @ObservationIgnored var isOpen = false
    /// Adds nothing to the words it's in: it counts the times they're drawn.
    func draw() -> String { drawn += 1; return "" }
}

private struct Behind<Page: View>: View {
    @Bindable var doors: Doors
    @ViewBuilder let page: () -> Page

    var body: some View {
        NavigationStack {
            Text("Behind \(doors.redraws)" + doors.draw())
                .navigationDestination(isPresented: $doors.showing) {
                    page().onAppear { doors.isOpen = true }.onDisappear { doors.isOpen = false }
                }
        }
    }
}

private extension UIView {
    var everySubview: [UIView] { subviews + subviews.flatMap(\.everySubview) }
}
