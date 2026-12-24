import SwiftUI
import XCTest
@testable import Pocket

/// What a screen makes for itself is made when it opens, and once (ADR 0388).
@MainActor
final class MadeOnceTests: XCTestCase {

    @MainActor private final class Log {
        var made = 0
        var drawn = 0
        /// Whether there was one already, each time `Quiet` was drawn.
        var found: [Bool] = []
        /// Adds nothing to the words it's in: it counts the times they're drawn.
        func draw() -> String { drawn += 1; return "" }
    }

    @MainActor private final class Engine {
        let name = "Engine"
        init(log: Log) { log.made += 1 }
    }

    private struct Screen: View {
        let title: String
        let log: Log
        @MadeOnce private var engine: Engine

        init(title: String, log: Log) {
            self.title = title
            self.log = log
            _engine = MadeOnce(wrappedValue: Engine(log: log))
        }

        var body: some View { Text("\(title) \(engine.name)" + log.draw()) }
    }

    /// One that may never use what it owns, as a block in your own words may have no click.
    private struct Quiet: View {
        let uses: Bool
        let log: Log
        @MadeOnce private var engine: Engine

        init(uses: Bool, log: Log) {
            self.uses = uses
            self.log = log
            _engine = MadeOnce(wrappedValue: Engine(log: log))
        }

        var body: some View {
            log.found.append($engine != nil)
            return Text((uses ? engine.name : "No engine") + log.draw())
        }
    }

    private struct Door: View {
        let title: String
        let visit: Int
        let log: Log
        var body: some View { Screen(title: title, log: log).id(visit) }
    }

    /// A row that isn't redrawn between two visits: it shows the one screen it made, twice.
    private struct Row: View {
        let screen: Screen
        let isOpen: Bool
        let log: Log
        var body: some View { if isOpen { screen } else { Text("Closed" + log.draw()) } }
    }

    func testMakingTheScreenMakesNothing() {
        let log = Log()
        for title in ["One", "Two", "Three"] { _ = Screen(title: title, log: log) }
        XCTAssertEqual(log.made, 0)
    }

    func testAnOpenScreenKeepsWhatItMadeAndANewOneMakesItsOwn() async throws {
        let log = Log()
        try await inAWindow(log) { show in
            try await show(Door(title: "One", visit: 0, log: log))
            XCTAssertEqual(log.made, 1)
            for title in ["Two", "Three", "Four"] {
                try await show(Door(title: title, visit: 0, log: log))
                XCTAssertEqual(log.made, 1, "it made another for \(title)")
            }
            try await show(Door(title: "Four", visit: 1, log: log))
            XCTAssertEqual(log.made, 2, "a second visit makes its own")
        }
    }

    /// The first visit stopped what it made, so a second one that found it would open on a player that has let go.
    func testTheSameScreenOpenedAgainMakesItsOwn() async throws {
        let log = Log()
        let screen = Screen(title: "Slow Bend", log: log)
        try await inAWindow(log) { show in
            try await show(Row(screen: screen, isOpen: true, log: log))
            XCTAssertEqual(log.made, 1)
            try await show(Row(screen: screen, isOpen: false, log: log))
            try await show(Row(screen: screen, isOpen: true, log: log))
            XCTAssertEqual(log.made, 2, "the second visit was given what the first one made")
        }
    }

    /// For a screen that's closing: it has nothing to stop if it never used one, and mustn't make one to find that out.
    func testAskingWhetherItsBeenMadeMakesNothing() async throws {
        let log = Log()
        try await inAWindow(log) { show in
            try await show(Quiet(uses: false, log: log))
            XCTAssertEqual(log.found.last, false)
            XCTAssertEqual(log.made, 0)
            try await show(Quiet(uses: true, log: log))
            try await show(Quiet(uses: false, log: log))
            XCTAssertEqual(log.found.last, true)
            XCTAssertEqual(log.made, 1)
        }
    }

    /// Run `body` with a way to put a view on screen, which returns once something of it has been drawn.
    private func inAWindow(_ log: Log, _ body: @MainActor (@MainActor (any View) async throws -> Void) async throws
                           -> Void) async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let host = UIHostingController(rootView: AnyView(EmptyView()))
        let window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        try await body { view in
            let drawn = log.drawn
            host.rootView = AnyView(view)
            for _ in 0..<60 where log.drawn <= drawn { try await Task.sleep(for: .milliseconds(25)) }
            XCTAssertGreaterThan(log.drawn, drawn, "it was never drawn, so this proves nothing")
        }
    }
}
