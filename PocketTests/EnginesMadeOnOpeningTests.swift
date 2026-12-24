import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// No screen makes its audio engine before it's open (ADR 0388). Each check is a **difference** in how many have
/// been made, since other tests in the same run make their own.
@MainActor
final class EnginesMadeOnOpeningTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        container = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: .init(isStoredInMemoryOnly: true))
    }

    override func tearDown() async throws { container = nil }

    /// No audio, so opening it claims no audio session.
    private func song(_ title: String) -> Song {
        let song = Song(title: title, duration: 100, ref: SongRef(id: title, source: .localFile, bookmark: nil))
        context.insert(song)
        return song
    }

    private func enginesMade(by work: @MainActor () async throws -> Void) async rethrows -> Int {
        let before = TimeStretcher.madeSoFar
        try await work()
        return TimeStretcher.madeSoFar - before
    }

    func testASongPlayerThatIsntOpenHasNoEngine() async {
        let song = song("Slow Bend")
        let made = await enginesMade {
            for _ in 0..<20 { _ = WaveformPracticeView(song: song, context: context) }
        }
        XCTAssertEqual(made, 0)
    }

    func testTheLibrarysRowsMakeNoEngine() async throws {
        let key = "libraryCollapsedSections", was = UserDefaults.standard.object(forKey: key)
        UserDefaults.standard.removeObject(forKey: key)
        defer { UserDefaults.standard.set(was, forKey: key) }
        let songs = (1...9).map { song("Song \($0)") }
        try context.save()

        let made = try await enginesMade {
            let host = UIHostingController(rootView: handed(NavigationStack { LibraryView() }))
            let window = try window(host)
            defer { window.isHidden = true }
            try await settle { rowsDrawn(in: host) >= 5 }
            XCTAssertGreaterThanOrEqual(rowsDrawn(in: host), 5, "the rows were never drawn, so this proves nothing")
            songs[0].title = "Song 0"
            try context.save()
            try await Task.sleep(for: .milliseconds(300))
        }
        XCTAssertEqual(made, 0)
    }

    /// The real player through the real door, with the screen behind it changing.
    func testAnOpenSongHasOneEngineHoweverOftenTheScreenBehindChanges() async throws {
        let first = song("Slow Bend"), second = song("Binta")
        try context.save()
        let doors = Doors(), leases = OrientationLease.holderCount
        let window = try window(UIHostingController(rootView: handed(Home(doors: doors, context: context))))
        defer { window.isHidden = true }
        try await settle { doors.stack != nil }
        let before = TimeStretcher.madeSoFar
        func made() -> Int { TimeStretcher.madeSoFar - before }

        doors.song = first
        try await settle { first.lastPracticed != nil }
        XCTAssertNotNil(first.lastPracticed, "it never finished opening, so this proves nothing")
        XCTAssertEqual(made(), 1)
        for _ in 0..<5 {
            let drawn = doors.drawn
            doors.redraws += 1
            try await settle { doors.drawn > drawn }
            XCTAssertGreaterThan(doors.drawn, drawn, "the screen behind never changed")
        }
        XCTAssertEqual(made(), 1, "the screen behind made more")
        first.lastPracticedSpeed = 0.8
        try await Task.sleep(for: .milliseconds(200))
        first.amplitudes = [0.2, 0.4, 0.6]
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(made(), 1, "what the player keeps on the song made more")
        for size in [CGSize(width: 1194, height: 834), CGSize(width: 393, height: 852)] {
            window.frame = CGRect(origin: .zero, size: size)
            try await Task.sleep(for: .milliseconds(300))
        }
        XCTAssertEqual(made(), 1, "a resized window made more")

        doors.song = second
        try await settle { second.lastPracticed != nil }
        XCTAssertEqual(made(), 2, "a second song has its own")

        // Popped before the test ends, or what the player holds for the app leaks into the next one.
        doors.song = nil
        try await settle { doors.stack?.viewControllers.count == 1 && OrientationLease.holderCount == leases }
        XCTAssertEqual(OrientationLease.holderCount, leases)
    }

    func testTheLoopAndSongScreensMakeNoneUntilTheyOpen() async {
        let song = song("Slow Bend"), loop = Loop(name: "Verse riff", start: 0.2, end: 0.35, speed: 1, repeats: 4)
        context.insert(loop)
        loop.song = song
        let screens: [(name: String, make: () -> Void)] = [
            ("Active listening", { _ = EarTrainingSheet(loop: loop) }),
            ("Active listening, pushed", { _ = EarTrainingScreen(loop: loop) }),
            ("Improvise", { _ = ImproviseSheet(loop: loop) }),
            ("Improvise, pushed", { _ = ImproviseScreen(loop: loop) }),
            ("The loop trainer", { _ = LoopRunView(loop: loop) }),
            ("Listening in a routine", { _ = EarLoopRunView(loop: loop) }),
            ("Improvising in a routine", { _ = ImproviseLoopRunView(loop: loop) }),
            ("Playing along", { _ = SongPlayAlongView(song: song) }),
            ("A listening block", { _ = RampLessBlockPreview(loop: loop, mode: .ear) }),
            ("A loop's block", { _ = LoopBlockPreview(loop: loop, usesAuthoredLength: .constant(false),
                                                      recordsTake: .constant(false)) }),
            ("Watch it on the neck", { _ = WatchOnNeckSheet(loop: loop) })
        ]
        for screen in screens {
            let made = await enginesMade { for _ in 0..<3 { screen.make() } }
            XCTAssertEqual(made, 0, screen.name)
        }
    }

    // MARK: - Hosting

    private func rowsDrawn(in host: UIViewController) -> Int {
        host.view.everySubview.compactMap { ($0 as? UICollectionView)?.visibleCells.count }.max() ?? 0
    }

    private func handed(_ screen: some View) -> some View {
        screen.modelContainer(container)
            .environment(PlanStore(preview: .payOnce))
            .environment(PracticeReminder(defaults: UserDefaults(suiteName: "EnginesMadeOnOpeningTests") ?? .standard,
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

    private func settle(_ done: () -> Bool) async throws {
        for _ in 0..<80 where !done() { try await Task.sleep(for: .milliseconds(50)) }
    }
}

/// Stands for Home: what opens a song, and what changes behind it.
@MainActor @Observable
private final class Doors {
    var song: Song?
    var redraws = 0
    @ObservationIgnored var drawn = 0
    @ObservationIgnored weak var stack: UINavigationController?
    /// Adds nothing to the words it's in: it counts the times they're drawn.
    func draw() -> String { drawn += 1; return "" }
}

private struct Home: View {
    @Bindable var doors: Doors
    let context: ModelContext

    var body: some View {
        NavigationStack {
            Text("Home \(doors.redraws)" + doors.draw())
                .navigationDestination(opening: $doors.song) { WaveformPracticeView(song: $0, context: context) }
                .background { EnclosingStack { doors.stack = $0 } }
        }
    }
}

private extension UIView {
    var everySubview: [UIView] { subviews + subviews.flatMap(\.everySubview) }
}
