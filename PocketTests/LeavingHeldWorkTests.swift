import SwiftUI
import UIKit
import XCTest
@testable import Pocket

/// **What a tapped reminder asks before it leaves what's open** (ADR 0387). A screen says what it's holding, and which
/// routine it's in; the root puts that into one question, and once it's answered clears the way.
@MainActor
final class LeavingHeldWorkTests: XCTestCase {

    /// What a tapped reminder asked, and whether it went.
    @MainActor private final class Reminder {
        var asked: [LeaveQuestion] = []
        var went = 0
        var leave: (@MainActor () -> Void)?

        func tap(_ root: RootNavigation) {
            root.leaveFromOutside(asking: { question, leave in
                self.asked.append(question)
                self.leave = leave
            }, then: { self.went += 1 })
        }
    }

    func testItGoesStraightThereWithNothingToLose() {
        let reminder = Reminder(), root = RootNavigation()
        reminder.tap(root)
        XCTAssertEqual(reminder.asked, [], "asked about nothing")
        XCTAssertEqual(reminder.went, 1)
        // On another routine's page, reading it: there's a routine open, and still nothing to lose.
        root.hold(UUID(), asking: nil, in: UUID()) {}
        reminder.tap(root)
        XCTAssertEqual(reminder.asked, [], "asked about a routine being read")
        XCTAssertEqual(reminder.went, 2)
    }

    func testNothingGoesUntilTheQuestionIsAnswered() {
        let root = RootNavigation(), reminder = Reminder()
        root.windowBecame(.wideColumn)
        root.toggleSidebar()
        var left: [String] = []
        root.hold(UUID(), asking: .routine) { left.append("routine") }
        root.hold(UUID(), asking: .unsaved("Note.")) { left.append("note") }
        root.showingMetronome = true
        reminder.tap(root)
        XCTAssertEqual(reminder.asked.count, 1)
        XCTAssertEqual(reminder.went, 0)
        XCTAssertEqual(left, [])
        XCTAssertNotNil(root.losing)
        XCTAssertTrue(root.showingMetronome, "the Metronome closed before the answer")
        // *Leave*: both clear up, what stands over Home's stack goes, and then it goes.
        reminder.leave?()
        XCTAssertEqual(left, ["routine", "note"])
        XCTAssertNil(root.losing)
        XCTAssertFalse(root.showingMetronome, "the routine opened under the Metronome")
        XCTAssertFalse(root.sidebar.isOver, "the routine opened under the sidebar")
        XCTAssertEqual(reminder.went, 1)
    }

    /// A shared song is over everything too, and the first reminder of the day may come with it up.
    func testWhatStandsOverHomeClosesWithNothingToLose() {
        let root = RootNavigation(), reminder = Reminder()
        root.playingShared = Song.sample()
        root.playingRoutine = Routine(name: "Started from its widget")
        root.showingMetronome = true
        reminder.tap(root)
        XCTAssertNil(root.playingShared)
        XCTAssertNil(root.playingRoutine)
        XCTAssertFalse(root.showingMetronome)
        XCTAssertEqual(reminder.went, 1)
    }

    /// A reminder comes at the time you practise, so the routine it's for may be the one you're in: on its page, or
    /// in the player before its first block, when there's nothing to ask about yet.
    func testARoutineIsBusyForAsLongAsYouAreInIt() {
        let root = RootNavigation()
        let screen = UUID(), routine = UUID()
        XCTAssertFalse(root.isBusy(with: routine))
        root.hold(screen, asking: nil, in: routine) {}
        XCTAssertTrue(root.isBusy(with: routine))
        XCTAssertNil(root.losing)
        root.hold(screen, asking: .routine, in: routine) {}
        XCTAssertTrue(root.isBusy(with: routine))
        XCTAssertFalse(root.isBusy(with: UUID()), "another routine's reminder has somewhere to go")
        root.release(screen)
        XCTAssertFalse(root.isBusy(with: routine))
    }

    func testOnlyWorkKeepsASheetOpenOrARoutineWaiting() {
        let root = RootNavigation(), page = UUID(), playing = UUID()
        let sheet = RootNavigation.Sheet(id: UUID(), playing: playing)
        // A routine's page says which routine it is with nothing to lose, too.
        root.hold(page, asking: nil, in: UUID(), inside: sheet) {}
        XCTAssertFalse(root.isWorking(inSheet: sheet.id))
        XCTAssertFalse(root.isWorking(over: playing))
        root.hold(page, asking: .routine, in: UUID(), inside: sheet) {}
        XCTAssertTrue(root.isWorking(inSheet: sheet.id))
        XCTAssertTrue(root.isWorking(over: playing))
        XCTAssertFalse(root.isWorking(inSheet: UUID()), "another sheet")
        XCTAssertFalse(root.isWorking(over: UUID()), "another routine")
    }

    func testOneQuestionNamesEverythingThatGoes() {
        let note = LeaveQuestion.unsaved(LeaveWarning.writing), edit = LeaveQuestion.unsaved(LeaveWarning.changes)
        XCTAssertNil(LeaveQuestion.about([]))
        XCTAssertEqual(LeaveQuestion.about([edit]), edit)
        XCTAssertEqual(LeaveQuestion.about([.routine]), .routine)
        // A note over a routine being played: the routine is what ends, and the note goes with it.
        for held in [[LeaveQuestion.routine, note], [note, .routine]] {
            let question = LeaveQuestion.about(held)
            XCTAssertEqual(question?.title, LeaveQuestion.routine.title)
            XCTAssertEqual(question?.stay, LeaveQuestion.routine.stay)
            XCTAssertTrue(question?.losing.contains(LeaveWarning.writing) == true, "the note isn't mentioned")
            XCTAssertTrue(question?.losing.contains(LeaveQuestion.routine.losing) == true)
        }
        // A link typed over a routine being edited: the newest first.
        XCTAssertEqual(LeaveQuestion.about([edit, note])?.losing, "\(LeaveWarning.writing) \(LeaveWarning.changes)")
        // New exercise says it once as a sheet and once as a page.
        XCTAssertEqual(LeaveQuestion.about([edit, edit]), edit)
    }

    /// A page with another pushed over it has disappeared, and lets go. Back brings it here again with nothing
    /// changed, so nothing but its appearing says it still holds the work.
    func testAPageHoldsItsWorkAgainOnTheWayBack() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let root = RootNavigation()
        let pages = Pages()
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Editor(pages: pages).environment(root))
        window.isHidden = false
        defer { window.isHidden = true }

        try await settle { root.losing != nil }
        XCTAssertEqual(root.losing, "page")
        pages.path = [1]
        try await settle { root.losing == nil }
        XCTAssertNil(root.losing, "a page under another still holds: `sheetHoldsWork` says to hold outside the stack")
        pages.path = []
        try await settle { root.losing != nil }
        XCTAssertEqual(root.losing, "page", "Back left the page's work with nothing holding it")
    }

    /// A routine waits for a **sheet** over its block with something in it to lose (ADR 0400 D4), or for a page inside
    /// one. Never for the block, which is what's ending: it would wait for good.
    func testARoutineWaitsForASheetAndNeverForItsBlock() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let root = RootNavigation(), routine = UUID(), pages = Pages()
        let window = UIWindow(windowScene: scene)
        // The player opened from a sheet, which doesn't put its blocks in one.
        window.rootViewController = UIHostingController(
            rootView: Block(pages: pages).playsRoutine(routine).environment(\.enclosingSheet, UUID()).environment(root))
        window.isHidden = false
        defer { window.isHidden = true }

        try await settle { root.losing == "block" }
        XCTAssertEqual(root.losing, "block")
        XCTAssertFalse(root.isWorking(over: routine), "it would wait for its own block")
        pages.sheetHasWork = true
        try await settle { root.isWorking(over: routine) }
        XCTAssertTrue(root.isWorking(over: routine), "a sheet with work in it doesn't count")
        XCTAssertFalse(root.isWorking(over: UUID()), "it's over this routine and no other")
        pages.sheetHasWork = false
        try await settle { !root.isWorking(over: routine) }
        XCTAssertFalse(root.isWorking(over: routine), "a sheet with nothing in it to lose counts")
        pages.path = [1]
        try await settle { root.isWorking(over: routine) }
        XCTAssertTrue(root.isWorking(over: routine), "a page inside a sheet doesn't count")
        root.leaveHeldWork()
        XCTAssertFalse(root.isWorking(over: routine))
    }

    /// A block with work of its own, and the content of a sheet over it: a stack, as a *Journal* is, with a page for the
    /// entry being changed.
    private struct Block: View {
        @Bindable var pages: Pages
        var body: some View {
            VStack {
                Text("Block").holdsUnsavedWork(true, losing: "block")
                NavigationStack(path: $pages.path) {
                    Text("Journal").navigationDestination(for: Int.self) { _ in
                        Text("Entry").holdsUnsavedWork(true, losing: "entry")
                    }
                }
                .sheetHoldsWork(pages.sheetHasWork, losing: "sheet")
            }
        }
    }

    @MainActor @Observable fileprivate final class Pages {
        var path: [Int] = []
        var sheetHasWork = false
    }

    private struct Editor: View {
        @Bindable var pages: Pages
        var body: some View {
            NavigationStack(path: $pages.path) {
                Text("Page")
                    .holdsUnsavedWork(true, losing: "page")
                    .navigationDestination(for: Int.self) { _ in Text("Over it") }
            }
        }
    }
}

@MainActor
private func settle(_ done: () -> Bool) async throws {
    for _ in 0..<60 where !done() { try await Task.sleep(for: .milliseconds(50)) }
}
