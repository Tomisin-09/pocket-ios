import SwiftUI
import UIKit
import XCTest
@testable import Pocket

/// **What a sidebar row does to Home's stack** (ADR 0382 D3): it goes there, it closes the sidebar if it was
/// over the screen, and it never drops work without having had the chance to ask.
@MainActor
final class RootNavigationTests: XCTestCase {

    func testARowWritesThePathATileWrites() {
        let root = RootNavigation()
        XCTAssertEqual(root.row, .home)
        root.show(.place(.library))
        XCTAssertEqual(root.path, [.library])
        XCTAssertEqual(root.row, .place(.library))
        root.show(.place(.journal))
        XCTAssertEqual(root.path, [.journal], "one place at a time, not one on top of the other")
        root.show(.home)
        XCTAssertEqual(root.path, [])
    }

    func testTheMetronomeIsACoverAndLeavesNothing() {
        let root = RootNavigation()
        root.show(.place(.toolkit))
        root.hold(UUID(), losing: "This tab won’t be kept.") { XCTFail("nothing was left") }
        root.show(.metronome)
        XCTAssertTrue(root.showingMetronome)
        XCTAssertEqual(root.path, [.toolkit])
        XCTAssertNotNil(root.losing, "the work is still held")
    }

    /// The song or run it opens over would sound against its click, so it's paused as the lock screen pauses it.
    func testTheMetronomePausesWhatIsPlaying() {
        let song = NowPlayingController()
        var paused = 0
        song.activate(onPlay: { XCTFail("nothing asked it to play") }, onPause: { paused += 1 },
                      onToggle: { XCTFail("a toggle would start a paused song") })
        defer { song.teardown() }
        let root = RootNavigation()
        root.show(.place(.journal))
        XCTAssertEqual(paused, 0)
        root.show(.metronome)
        XCTAssertEqual(paused, 1)
    }

    /// Picking **+** and then no file: the editor is still there, so its work is too, and so is the question.
    func testAddingASongLeavesNothingUntilItComesIn() {
        let root = RootNavigation()
        var left = 0
        root.hold(UUID(), losing: "form") { left += 1 }
        root.addSong()
        XCTAssertTrue(root.importingSong)
        XCTAssertEqual(left, 0, "opening the files threw the work away")
        XCTAssertEqual(root.losing, "form")
        root.leaveHeldWork()
        XCTAssertEqual(left, 1)
        XCTAssertNil(root.losing)
    }

    func testPickingARowClosesASidebarThatIsOverTheScreen() {
        let root = RootNavigation()
        root.windowBecame(.wideColumn)
        root.toggleSidebar()
        XCTAssertTrue(root.sidebar.isOver)
        root.show(.place(.practice))
        XCTAssertFalse(root.sidebar.isOver)
    }

    func testHeldWorkIsNamedUntilItIsReleasedOrLeft() {
        let root = RootNavigation()
        let form = UUID(), tab = UUID()
        var left: [String] = []
        XCTAssertNil(root.losing)
        root.hold(form, losing: "form") { left.append("form") }
        root.hold(tab, losing: "tab") { left.append("tab") }
        XCTAssertEqual(root.losing, "tab", "the newest is the one on screen")
        root.hold(tab, losing: "tab, changed") { left.append("tab") }
        root.release(form)
        XCTAssertEqual(root.losing, "tab, changed")
        root.show(.home)
        XCTAssertEqual(left, ["tab"], "each clears up once, and a released one doesn't")
        XCTAssertNil(root.losing)
    }

    /// The row that is already marked, with something open on top: back to its screen, as it was left.
    func testTheSameRowPopsToItsScreen() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let root = RootNavigation()
        let stack = UINavigationController()
        // In a window: an animated pop never finishes outside one.
        let window = UIWindow(windowScene: scene)
        window.rootViewController = stack
        window.isHidden = false
        defer { window.isHidden = true }
        let home = UIViewController(), library = UIViewController(), song = UIViewController()
        root.stack = stack

        stack.setViewControllers([home, library, song], animated: false)
        root.path = [.library]
        root.show(.place(.library))
        try await settle { stack.viewControllers.last === library }
        XCTAssertEqual(stack.viewControllers, [home, library])
        root.show(.place(.library))
        XCTAssertEqual(stack.viewControllers, [home, library], "nothing on top, nothing to pop")

        // One of Home's own cards, which push outside the path.
        stack.setViewControllers([home, song], animated: false)
        root.path = []
        root.show(.home)
        try await settle { stack.viewControllers.last === home }
        XCTAssertEqual(stack.viewControllers, [home])
    }

    /// Every place has a row, and the sidebar's list has no place twice.
    func testEveryPlaceHasOneRow() {
        let rows = SidebarRow.sections.flatMap(\.rows) + [.home, .place(.settings)]
        XCTAssertEqual(Set(rows).count, rows.count)
        for place in HomePlace.allCases { XCTAssertTrue(rows.contains(.place(place)), "\(place)") }
        XCTAssertTrue(rows.contains(.metronome))
    }
}

/// **A resized window never rebuilds what's open** (ADR 0382 D3). A swap of roots at 700 pt was tried first,
/// and made a new song player each time. So this hosts the real `RootShell` in a window, puts a screen on
/// its stack that counts how often it is made, and takes the window through every layout and back.
@MainActor
final class RootShellTests: XCTestCase {

    @MainActor private final class Log {
        var made = 0
    }

    /// Stands for the song player: what it holds must be the same object after every resize.
    @MainActor private final class Engine: ObservableObject {
        init(log: Log) { log.made += 1 }
    }

    private struct Screen: View {
        @StateObject private var engine: Engine
        init(log: Log) { _engine = StateObject(wrappedValue: Engine(log: log)) }
        var body: some View { Text("Open").navigationTitle("Open") }
    }

    private struct Stack: View {
        @Bindable var root: RootNavigation
        let log: Log
        var body: some View {
            NavigationStack(path: $root.path) {
                Text("Home")
                    .navigationDestination(for: HomePlace.self) { _ in Screen(log: log) }
                    .background { EnclosingStack { root.stack = $0 } }
            }
        }
    }

    func testTheOpenScreenOutlivesEveryResize() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let root = RootNavigation()
        let log = Log()
        let host = UIHostingController(rootView: RootShell(root: root) {
            Color.red.frame(width: HomeSidebar.width)
        } content: {
            Stack(root: root, log: log)
        })
        let window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.frame = CGRect(x: 0, y: 0, width: 1194, height: 834)
        window.isHidden = false
        defer { window.isHidden = true }

        try await settle { root.sidebar.layout == .sidebar && root.stack != nil }
        root.path = [.library]
        try await settle { log.made == 1 && root.stack?.viewControllers.count == 2 }
        let open = try XCTUnwrap(root.stack?.topViewController)

        let sizes: [(size: CGSize, layout: WindowLayout)] = [
            (CGSize(width: 592, height: 834), .phone), (CGSize(width: 1194, height: 834), .sidebar),
            (CGSize(width: 834, height: 1194), .wideColumn), (CGSize(width: 1194, height: 480), .short),
            (CGSize(width: 375, height: 834), .phone), (CGSize(width: 1194, height: 834), .sidebar)
        ]
        for (size, layout) in sizes {
            window.frame = CGRect(origin: .zero, size: size)
            try await settle { root.sidebar.layout == layout }
            XCTAssertEqual(root.sidebar.layout, layout, "\(size)")
            XCTAssertEqual(root.sidebar.isBeside, layout == .sidebar, "\(size)")
            XCTAssertTrue(root.stack?.topViewController === open, "the open screen went at \(size)")
            XCTAssertEqual(log.made, 1, "the open screen was rebuilt at \(size)")
        }

        // The keyboard on an 11-inch iPad on its side leaves 464 pt, which read as a phone on its side: the
        // sidebar left as soon as you typed.
        host.additionalSafeAreaInsets.bottom = 370
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertEqual(root.sidebar.layout, .sidebar, "the keyboard changed the window's layout")
    }

    /// **+** in the sidebar works with a song already open. The second song's screen has to replace the
    /// first's: without an identity of its own SwiftUI kept the first one up, playing the first song.
    func testASecondSongOpensOverTheFirst() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let root = RootNavigation()
        root.windowBecame(.sidebar)
        let doors = Doors()
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: OpeningStack(root: root, doors: doors))
        window.isHidden = false
        defer { window.isHidden = true }
        let title = { root.stack?.topViewController?.navigationItem.title }

        try await settle { root.stack != nil }
        doors.song = Song("First")
        try await settle { title() == "First" && root.sidebar.roomTakers == 1 }
        XCTAssertEqual(title(), "First")
        doors.song = Song("Second")
        try await settle { title() == "Second" && root.sidebar.roomTakers == 1 }
        XCTAssertEqual(title(), "Second")
        XCTAssertEqual(root.stack?.viewControllers.count, 2, "one song at a time")
        XCTAssertEqual(root.sidebar.roomTakers, 1, "the first song still holds the sidebar's room")

        // And the sidebar's Metronome, which opens over it without it disappearing.
        root.show(.metronome)
        try await settle { doors.covered == 1 }
        root.showingMetronome = false
        try await settle { doors.uncovered == 1 }
        XCTAssertEqual([doors.covered, doors.uncovered], [1, 1])

        root.show(.home)
        try await settle { root.sidebar.roomTakers == 0 }
        XCTAssertNil(doors.song, "leaving by the sidebar left the song marked open")
        XCTAssertEqual(root.sidebar.roomTakers, 0)
    }

    fileprivate final class Song { let title: String; init(_ title: String) { self.title = title } }

    @MainActor @Observable fileprivate final class Doors {
        var song: Song?
        @ObservationIgnored var covered = 0
        @ObservationIgnored var uncovered = 0
    }

    /// Keeps the title it was made with, as the song player keeps the song it was made with.
    private struct Player: View {
        @State private var title: String
        init(_ song: Song) { _title = State(initialValue: song.title) }
        var body: some View { Text(title).navigationTitle(title) }
    }

    private struct OpeningStack: View {
        @Bindable var root: RootNavigation
        @Bindable var doors: Doors
        var body: some View {
            NavigationStack(path: $root.path) {
                Text("Home")
                    .navigationDestination(opening: $doors.song) { song in
                        Player(song)
                            .takesSidebarRoom()
                            .onMetronomeOver({ doors.covered += 1 }, uncovered: { doors.uncovered += 1 })
                    }
                    .background { EnclosingStack { root.stack = $0 } }
            }
            .environment(root)
        }
    }
}

@MainActor
private func settle(_ done: () -> Bool) async throws {
    for _ in 0..<60 where !done() { try await Task.sleep(for: .milliseconds(50)) }
}
