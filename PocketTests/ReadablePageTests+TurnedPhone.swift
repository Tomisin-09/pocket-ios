import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// **A phone on its side keeps its own width** (ADR 0382 D4). The song player is the one screen a phone turns on (ADR
/// 0042), and what it opens turns with it. There a phone is wider than the readable column, and its pages line up with
/// the player's panels, from one safe area to the other. The column had pushed them past both, under the camera.
extension ReadablePageTests {

    func testAPhoneOnItsSideKeepsItsWidth() async throws {
        let song = Song.sample(), loop = Loop(name: "Verse riff", start: 0.2, end: 0.35, speed: 1, repeats: 4)
        let take = Recording(fileName: "none.m4a", duration: 42, loop: loop)
        let own = Exercise.commandAnchored(name: "Sight-reading", command: 90, template: .freeform)
        context.insert(song)
        context.insert(loop)
        loop.song = song
        context.insert(take)
        context.insert(own)
        try await fillsATurnedPhone(EarTrainingScreen(loop: loop), "Active listening")
        try await fillsATurnedPhone(ImproviseScreen(loop: loop), "Improvise")
        try await fillsATurnedPhone(TakeDetailView(take: take, player: RecordingPlayer()) {}, "A take")
        try await fillsATurnedPhone(FreeformRunView(exercise: own), "Your own practice", rows: 130..<298)
        // Done alone, at the right of a bar with a ground of its own.
        try await fillsATurnedPhone(FreeformRunView(exercise: own), "Done, under it", rows: 345..<395,
                                    inside: 64..<810, fromTheLeft: false)
        try await fillsATurnedPhone(CustomChordSheet(onInsert: { _ in }), "Building a chord", rows: 110..<400)
        let undo = RowDeletionCoordinator()     // here, since a toast goes after four seconds
        undo.request(PocketRowDelete(id: UUID(), name: "Slow Bend") {})
        try await fillsATurnedPhone(PocketColor.background.pocketRowUndoHost(undo), "The Undo toast", rows: 280..<400)
    }

    /// The bar with *Done* stands on a ground that runs on under the camera, as the page's does.
    func testTheGroundUnderDoneRunsFromEdgeToEdge() async throws {
        let own = Exercise.commandAnchored(name: "Sight-reading", command: 90, template: .freeform)
        context.insert(own)
        let window = try turnedPhone(FreeformRunView(exercise: own))
        defer { window.isHidden = true }
        var drawn: ClosedRange<Int>?
        for _ in 0..<30 where drawn != 0...873 {
            try await Task.sleep(for: .milliseconds(100))
            drawn = try reach(of: window, in: 250..<395) ?? drawn
        }
        XCTAssertEqual(drawn, 0...873)
    }

    /// An iPhone 17 on its side: 874 by 402, with 62 pt of safe area at each end.
    private func turnedPhone(_ screen: some View) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.overrideUserInterfaceStyle = .dark
        window.frame = CGRect(x: 0, y: 0, width: 874, height: 402)
        let host = UIHostingController(rootView: handed(NavigationStack { screen }))
        host.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 62, bottom: 0, right: 62)
        host.traitOverrides.verticalSizeClass = .compact
        window.rootViewController = host
        window.isHidden = false
        return window
    }

    /// A page's own padding is 16 or 20 pt in from the safe area. The column's edge, 25 pt further in, won't pass for it.
    private func fillsATurnedPhone(_ screen: some View, _ name: String, rows: Range<Int> = 130..<330,
                                   inside: Range<Int>? = nil, fromTheLeft: Bool = true,
                                   line: UInt = #line) async throws {
        let window = try turnedPhone(screen)
        defer { window.isHidden = true }
        let left = 74...86, right = 788...800
        var drawn: ClosedRange<Int>?
        for _ in 0..<30 {
            try await Task.sleep(for: .milliseconds(100))
            drawn = try reach(of: window, in: rows, inside: inside) ?? drawn
            guard let drawn, right.contains(drawn.upperBound),
                  !fromTheLeft || left.contains(drawn.lowerBound) else { continue }
            break
        }
        let found = try XCTUnwrap(drawn, "\(name): nothing is drawn", line: line)
        XCTAssertTrue(right.contains(found.upperBound), "\(name) ends at \(found.upperBound)", line: line)
        if fromTheLeft {
            XCTAssertTrue(left.contains(found.lowerBound), "\(name) starts at \(found.lowerBound)", line: line)
        }
    }
}
