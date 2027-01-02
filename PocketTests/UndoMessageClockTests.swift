import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// **How long an Undo message stays up** (ADR 0424): its few seconds, and with VoiceOver on, read out and there until
/// it's used, closed or covered. VoiceOver can't be switched on from a test, so each says whether it is.
@MainActor
final class UndoMessageClockTests: XCTestCase {

    /// Says VoiceOver is on or off, and keeps what it's given to read out.
    private final class Voice {
        var isOn = true
        var switches = false
        var said: [String] = []

        @MainActor
        func fill(_ clock: UndoMessageClock) {
            clock.isVoiceOverOn = { self.isOn }
            clock.isSwitchControlOn = { self.switches }
            clock.longer = .zero
            clock.readOut = { self.said.append($0) }
        }
    }

    /// Whether a clock has said the message's time is up.
    private final class Message { var isUp = false }

    private func start(_ clock: UndoMessageClock, for window: Duration) -> Message {
        let state = Message()
        Task { state.isUp = await clock.timeIsUp(for: "Deleted Spider", after: window) }
        return state
    }

    private func pause(_ milliseconds: Int) async throws { try await Task.sleep(for: .milliseconds(milliseconds)) }

    /// Waits for what should come to be, for as long as a slow host needs to get there.
    private func wait(until isSo: () -> Bool) async throws {
        for _ in 0..<100 where !isSo() { try await pause(50) }
    }

    func testWithVoiceOverOffItGoesInItsOwnTimeAndSaysNothing() async throws {
        let clock = UndoMessageClock()
        let voice = Voice()
        voice.isOn = false
        voice.fill(clock)
        let message = start(clock, for: .milliseconds(200))
        XCTAssertFalse(message.isUp)
        try await pause(600)        // less than its time and the breath taken for VoiceOver
        XCTAssertTrue(message.isUp, "it stays longer than it did")
        XCTAssertEqual(voice.said, [])
    }

    /// Read out once, and there long after its time, until VoiceOver is turned off.
    func testWithVoiceOverOnItsReadOutAndStays() async throws {
        let clock = UndoMessageClock()
        let voice = Voice()
        voice.fill(clock)
        let message = start(clock, for: .milliseconds(200))
        try await pause(2_500)
        XCTAssertEqual(voice.said, ["Deleted Spider. Undo is at the bottom of the screen."])
        XCTAssertFalse(message.isUp, "it went while VoiceOver was on")

        voice.isOn = false
        try await wait(until: { message.isUp })
        XCTAssertTrue(message.isUp, "VoiceOver is off, and it's still there")
    }

    /// Switch Control steps from one thing to the next on a timer, so Undo can be a long way off.
    func testWithSwitchControlOnItStays() async throws {
        let clock = UndoMessageClock()
        let voice = Voice()
        voice.isOn = false
        voice.switches = true
        voice.fill(clock)
        let message = start(clock, for: .milliseconds(200))
        try await pause(1_500)
        XCTAssertFalse(message.isUp, "it went while Switch Control was on")
        voice.switches = false
        try await wait(until: { message.isUp })
        XCTAssertTrue(message.isUp, "Switch Control is off, and it's still there")
    }

    /// Ten seconds for everyone (ADR 0440 D9): the four it had, and six more.
    func testItStaysTenSeconds() async throws {
        XCTAssertEqual(UndoMessageClock.first + UndoMessageClock().longer, .seconds(10))
        let clock = UndoMessageClock()
        let voice = Voice()
        voice.isOn = false
        voice.fill(clock)
        clock.longer = .seconds(1.5)
        let message = start(clock, for: .milliseconds(200))
        try await pause(1_000)
        XCTAssertFalse(message.isUp, "it went with its first time")
        try await wait(until: { message.isUp })
        XCTAssertTrue(message.isUp)
    }

    func testTakenDownItNeverSaysItsTimeIsUp() async {
        let clock = UndoMessageClock()
        Voice().fill(clock)
        let task = Task { await clock.timeIsUp(for: "Deleted Spider", after: .seconds(30)) }
        task.cancel()
        let isUp = await task.value
        XCTAssertFalse(isUp, "used, closed or replaced, its delete would run a second time")
    }

    /// The second line is read with the first, its dot as a pause.
    func testWhatsReadOut() {
        XCTAssertEqual(UndoMessageClock.spoken("Command set to 90%", detail: "Verse riff · was 85%", saysWhere: true),
                       "Command set to 90%. Verse riff, was 85%. Undo is at the bottom of the screen.")
        XCTAssertEqual(UndoMessageClock.spoken("Back to one tempo", detail: nil, saysWhere: false),
                       "Back to one tempo.", "with a sheet over it there's no Undo to find")
    }

    /// Told that Undo is at the bottom of the screen, you find something there that says it.
    func testTheMessageIsNamedForUndo() {
        XCTAssertEqual(UndoToastView.label("Deleted Spider", detail: nil), "Undo. Deleted Spider")
        XCTAssertEqual(UndoToastView.label("Command set to 90%", detail: "Verse riff · was 85%"),
                       "Undo. Command set to 90%. Verse riff, was 85%")
    }

    /// A sheet over the message sends it, VoiceOver on or not: what's done there comes before an Undo from here.
    func testAScreenOpenedOverItSendsIt() async throws {
        let clock = UndoMessageClock()
        let voice = Voice()
        voice.fill(clock)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: UndoToastView(
            message: "Deleted Spider", hint: UndoToastView.deletedHint, clock: clock, onClose: {}, onUndo: {}))
        window.isHidden = false
        defer { window.isHidden = true }
        try await wait(until: { clock.view?.window != nil })
        XCTAssertNotNil(clock.view?.window, "the message never said where it's drawn")

        let message = start(clock, for: .milliseconds(200))
        try await pause(2_000)
        XCTAssertFalse(message.isUp, "nothing was over it")
        window.rootViewController?.present(UIViewController(), animated: false)
        try await wait(until: { message.isUp })
        XCTAssertTrue(message.isUp, "it stayed up under a sheet")
        XCTAssertEqual(voice.said.count, 1)

        let covered = start(clock, for: .milliseconds(200))
        try await wait(until: { covered.isUp })
        XCTAssertTrue(covered.isUp)
        XCTAssertEqual(voice.said.last, "Deleted Spider.", "it sent VoiceOver to an Undo it can't reach")
    }

    /// iOS presents the search of a list that's being searched, and the message is still there to be used in front of it.
    func testAListBeingSearchedDoesNotCoverItsMessage() async throws {
        let clock = UndoMessageClock()
        Voice().fill(clock)
        let list = NavigationStack {
            List { Text("Spider") }.searchable(text: .constant(""), isPresented: .constant(true))
                .overlay(alignment: .bottom) {
                    UndoToastView(message: "Deleted Ladder", hint: UndoToastView.deletedHint, clock: clock,
                                  onClose: {}, onUndo: {})
                }
        }
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: list)
        window.isHidden = false
        defer { window.isHidden = true }
        func search() -> UISearchController? {
            var all = [window.rootViewController].compactMap { $0 }
            while let next = all.popLast() {
                if let found = next.presentedViewController as? UISearchController { return found }
                all += next.children
            }
            return nil
        }
        try await wait(until: { search() != nil && clock.view?.window != nil })
        XCTAssertNotNil(search(), "nothing was being searched, so this says nothing")

        let message = start(clock, for: .milliseconds(200))
        try await pause(2_000)
        XCTAssertFalse(message.isUp, "the search took it down")
        search()?.present(UIViewController(), animated: false)
        try await wait(until: { message.isUp })
        XCTAssertTrue(message.isUp, "it stayed up under a sheet")
    }

    // MARK: - The places that show one

    /// A list's delete waits as long as its message does, and *Close message* lets it happen.
    func testAListsDeleteWaitsForItsMessage() async throws {
        let coordinator = RowDeletionCoordinator()
        let voice = Voice()
        voice.fill(coordinator.clock)
        var deleted = false
        coordinator.request(PocketRowDelete(id: UUID(), name: "Spider", detail: "Its Journal stays") { deleted = true })
        try await Task.sleep(for: RowDeletionCoordinator.window + .seconds(2))
        XCTAssertEqual(voice.said, ["Deleted Spider. Its Journal stays. Undo is at the bottom of the screen."])
        XCTAssertFalse(deleted, "it was deleted before it could be undone")
        XCTAssertNotNil(coordinator.toast)

        coordinator.commitPending()
        XCTAssertTrue(deleted)
        XCTAssertNil(coordinator.toast)
    }

    /// Held for as long as a test runs: once a store goes, reading anything out of it stops the app.
    private var store: ModelContainer?

    /// The song player with a loop just deleted, and VoiceOver on.
    private func playerWithADeletedLoop(heardBy voice: Voice) throws -> (song: Song, model: WaveformPracticeModel) {
        let container = try ModelContainer(for: Song.self, Loop.self, Marker.self, JournalEntry.self,
                                           configurations: .init(isStoredInMemoryOnly: true))
        store = container
        let song = Song(title: "Slow Bend", duration: 100, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        container.mainContext.insert(song)
        let model = WaveformPracticeModel(song: song, context: container.mainContext)
        voice.fill(model.undoClock)
        model.createLoop(start: 0.2, end: 0.4)
        model.deleteLoop(try XCTUnwrap(model.loops.first))
        return (song, model)
    }

    /// The song player's stays too, and closing it leaves the loop deleted.
    func testTheSongPlayersMessageStays() async throws {
        let voice = Voice()
        let (song, model) = try playerWithADeletedLoop(heardBy: voice)
        try await pause(6_500)      // its first four seconds, and then some
        XCTAssertEqual(voice.said, ["Deleted Loop 1. Undo is at the bottom of the screen."])
        XCTAssertEqual(model.undoToast?.message, "Deleted Loop 1")
        XCTAssertEqual(song.loops.count, 1, "hidden, and still there to undo")

        model.closeUndo()
        XCTAssertNil(model.undoToast)
        XCTAssertEqual(song.loops.count, 0, "closed, not undone")
    }

    /// Leaving Red Moon finishes a delete there, as it does in a list (D5): iOS may close the app before you're back.
    func testLeavingRedMoonFinishesTheSongPlayersDelete() async throws {
        struct Player: View {
            let model: WaveformPracticeModel
            let phase: ScenePhase
            var body: some View {
                Color.clear.modifier(PlayerUndoMessage(model: model)).environment(\.scenePhase, phase)
            }
        }
        let (song, model) = try playerWithADeletedLoop(heardBy: Voice())
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let screen = UIHostingController(rootView: Player(model: model, phase: .active))
        window.rootViewController = screen
        window.isHidden = false
        defer { window.isHidden = true }
        try await wait(until: { model.undoClock.view?.window != nil })
        XCTAssertEqual(song.loops.count, 1, "it went before Red Moon was left")

        screen.rootView = Player(model: model, phase: .inactive)
        try await wait(until: { model.undoToast == nil })
        XCTAssertNil(model.undoToast)
        XCTAssertEqual(song.loops.count, 0, "the app closed now would bring the loop back")
    }
}
