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

    // MARK: - The click's engine

    private func drill(_ name: String, _ template: ExerciseTemplate = .basic) -> Exercise {
        let drill = Exercise(name: name, template: template)
        context.insert(drill)
        return drill
    }

    func testTheClicksScreensMakeNoneUntilTheyOpen() {
        let spider = drill("Spider Walk"), words = drill("Own words", .freeform)
        let screens: [(name: String, make: () -> Void)] = [
            ("The Metronome", { _ = MetronomeView() }),
            ("The Metronome, at a song's tempo", { _ = MetronomeView(initialBPM: 96) }),
            ("An exercise", { _ = ExerciseRunView(exercise: spider) }),
            ("A block in your own words", { _ = FreeformRunView(exercise: words) }),
            ("An exercise's block", { _ = ExerciseBlockPreview(exercise: spider, usesAuthoredLength: .constant(false),
                                                               recordsTake: .constant(false)) })
        ]
        for screen in screens {
            let before = StandaloneMetronomeEngine.madeSoFar
            for _ in 0..<3 { screen.make() }
            XCTAssertEqual(StandaloneMetronomeEngine.madeSoFar - before, 0, screen.name)
        }
    }

    /// Each redraw made another and threw the last away, and one thrown away as the headphones changed took the app with it.
    func testAnOpenClickHasOneEngineHoweverOftenItsScreenIsMade() async throws {
        let spider = drill("Spider Walk"), words = drill("Own words", .freeform)
        try context.save()
        try await visit("The Metronome", makes: 1) { MetronomeView(initialBPM: 96, isCover: false) }
        try await visit("An exercise", makes: 1) { ExerciseRunView(exercise: spider) }
        try await visit("An exercise's block", makes: 1) {
            ExerciseBlockPreview(exercise: spider, usesAuthoredLength: .constant(false), recordsTake: .constant(false))
        }
        // Nobody asked this one for a click.
        try await visit("A block in your own words", makes: 0) { FreeformRunView(exercise: words) }
    }

    /// What the Groove page plays before Start has an engine of its own (ADR 0430 D4). The Mix page wants none.
    func testTheBandSheetMakesAnEngineOnlyForAPageThatPlays() async throws {
        let click = StandaloneMetronomeEngine(band: .exercise)
        let drone = try XCTUnwrap(click.drone), groove = try XCTUnwrap(click.groove)
        for (page, engines) in [(MetronomeBandSheet.Page.mix, 0), (.groove, 1), (.chords, 1)] {
            try await visit("The band's \(page.title) page", makes: engines) {
                MetronomeBandSheet(engine: click, drone: drone, chords: click.chords, groove: groove, page: page)
            }
        }
    }

    /// Opens `page`, draws what's behind it five times over, and closes it. Closing mustn't make one only to stop it.
    private func visit(_ name: String, makes engines: Int,
                       @ViewBuilder _ page: @escaping () -> some View) async throws {
        let doors = Doors()
        let window = try window(UIHostingController(rootView: handed(Behind(doors: doors, page: page))))
        defer { window.isHidden = true }
        try await settle { doors.stack != nil }
        let before = StandaloneMetronomeEngine.madeSoFar
        func made() -> Int { StandaloneMetronomeEngine.madeSoFar - before }

        doors.showing = true
        try await settle { doors.isOpen }
        XCTAssertTrue(doors.isOpen, "\(name) never opened, so this proves nothing")
        for _ in 0..<5 {
            let drawn = doors.drawn
            doors.redraws += 1
            try await settle { doors.drawn > drawn }
            XCTAssertGreaterThan(doors.drawn, drawn, "the screen behind never changed")
        }
        XCTAssertEqual(made(), engines, name)
        doors.showing = false
        try await settle { !doors.isOpen }
        XCTAssertFalse(doors.isOpen, "\(name) never closed")
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(made(), engines, "\(name), closed")
    }

    // MARK: - Hosting

    private func rowsDrawn(in host: UIViewController) -> Int {
        host.view.everySubview.compactMap { ($0 as? UICollectionView)?.visibleCells.count }.max() ?? 0
    }

    private func handed(_ screen: some View) -> some View {
        screen.modelContainer(container)
            .environment(PlanStore(preview: .payOnce))
            .environment(PracticeReminder(defaults: UserDefaults(suiteName: "EnginesMadeOnOpeningTests") ?? .standard,
                                          centre: nil))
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
    var showing = false
    var redraws = 0
    @ObservationIgnored var drawn = 0
    @ObservationIgnored var isOpen = false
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

/// Home with any page over it, made again each time Home is drawn, as an iPad's sidebar does.
private struct Behind<Page: View>: View {
    @Bindable var doors: Doors
    @ViewBuilder let page: () -> Page

    var body: some View {
        NavigationStack {
            Text("Home \(doors.redraws)" + doors.draw())
                .navigationDestination(isPresented: $doors.showing) {
                    page().onAppear { doors.isOpen = true }.onDisappear { doors.isOpen = false }
                }
                .background { EnclosingStack { doors.stack = $0 } }
        }
    }
}

private extension UIView {
    var everySubview: [UIView] { subviews + subviews.flatMap(\.everySubview) }
}
