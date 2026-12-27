import SwiftUI
import XCTest
@testable import Pocket

/// Where a widget's tap leads (ADR 0396 D4), before any screen: the addresses, the mailbox and the click asked for.
@MainActor
final class WidgetDoorTests: XCTestCase {

    func testEachDoorReadsBackFromItsAddress() throws {
        for door in [WidgetDoor.song(UUID().uuidString), .song("a/b?c=d&e #50% é"), .metronome, .tuner,
                     .routine(UUID()), .startRoutine(UUID()), .practice, .puzzle(UUID())] {
            XCTAssertEqual(WidgetDoor(try XCTUnwrap(door.url)), door)
        }
    }

    func testOtherAddressesOpenNothing() throws {
        for address in ["https://redmoonpractice.com/r/abc", "file:///song/x", "other://metronome", "redmoon-widget://",
                        "redmoon-widget://journal", "redmoon-widget://song?id=", "redmoon-widget://song",
                        "redmoon-widget://routine?id=binta", "redmoon-widget://start", "redmoon-widget://puzzle"] {
            XCTAssertNil(WidgetDoor(try XCTUnwrap(URL(string: address))), address)
        }
    }

    /// The address isn't registered, so no page and no message can open one of these doors (D4).
    func testTheAddressIsntRegisteredForAnythingElseToOpen() throws {
        let types = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] ?? []
        let schemes = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        XCTAssertFalse(schemes.contains(try XCTUnwrap(WidgetDoor.tuner.url?.scheme)))
    }

    func testADoorOpensOnce() {
        let doors = WidgetDoors()
        XCTAssertNil(doors.take())
        doors.open(.tuner)
        doors.open(.metronome)
        XCTAssertEqual(doors.take(), .metronome, "the last tap is the one meant")
        XCTAssertNil(doors.take())
    }

    /// The Control Center button asks for the door its widget does. The Metronome's opens none (ADR 0405).
    func testTheTunersButtonLeadsToTheTuner() {
        XCTAssertEqual(ControlTool.allCases, [.tuner])
        XCTAssertEqual(ControlTool.tuner.door, .tuner)
        XCTAssertFalse(OpenToolIntent.isDiscoverable)
    }

    // MARK: - What's open

    func testASongIsShowingForAsLongAsItsPlayerIs() {
        let root = RootNavigation(), song = "binta", first = UUID(), second = UUID()
        XCTAssertFalse(root.isShowing(song: song))
        root.songAppeared(song, on: first)
        root.songAppeared(song, on: second)     // the same song, opened again as the first leaves
        root.songDisappeared(on: first)
        XCTAssertTrue(root.isShowing(song: song))
        XCTAssertFalse(root.isShowing(song: "another"))
        root.songDisappeared(on: second)
        XCTAssertFalse(root.isShowing(song: song))
    }

    /// Left listening when it's already up. One under a cover isn't: the cover goes, and the tuner opens again.
    func testTheTunerIsShowingUnlessSomethingCoversIt() {
        let root = RootNavigation(), tuner = UUID()
        XCTAssertFalse(root.isShowingTuner)
        root.tunerAppeared(on: tuner)
        XCTAssertTrue(root.isShowingTuner)
        root.showingMetronome = true
        XCTAssertFalse(root.isShowingTuner)
        root.showingMetronome = false
        root.tunerDisappeared(on: tuner)
        XCTAssertFalse(root.isShowingTuner)
    }

    /// Nothing starts behind a screen that's still up, and nothing starts later if it never goes.
    func testADoorWaitsForWhatWasOpenToGo() async throws {
        let root = RootNavigation(), stack = UINavigationController(rootViewController: UIViewController())
        root.stack = stack
        var opened = 0
        stack.pushViewController(UIViewController(), animated: false)
        root.onceHomeIsClear(within: 20) { opened += 1 }
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(opened, 0, "it opened over a screen that was still there")
        stack.popToRootViewController(animated: false)
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(opened, 1)

        stack.pushViewController(UIViewController(), animated: false)
        root.onceHomeIsClear(within: 2) { opened += 1 }
        try await Task.sleep(for: .milliseconds(250))
        stack.popToRootViewController(animated: false)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(opened, 1, "it opened by itself long after the tap")
    }

    /// With no reminder set, its widget opens Practice, and leaves it alone if that's what's on screen (ADR 0406 D3).
    func testPracticeIsClearWithNothingOverIt() {
        let root = RootNavigation(), stack = UINavigationController(rootViewController: UIViewController())
        root.stack = stack
        XCTAssertFalse(root.isClear(at: .practice), "Home is")
        root.path = [.practice]
        stack.pushViewController(UIViewController(), animated: false)
        XCTAssertTrue(root.isClear(at: .practice))
        XCTAssertFalse(root.isClear(at: .metronome))
        XCTAssertFalse(root.isHomeClear)
        stack.pushViewController(UIViewController(), animated: false)
        XCTAssertFalse(root.isClear(at: .practice), "a page of Practice's is open over it")
    }

    func testTheClickAskedForIsTakenOnce() {
        let root = RootNavigation()
        XCTAssertNil(root.takeClickRequest())
        root.startClick(.asLastPlayed)
        XCTAssertEqual(root.takeClickRequest(), .asLastPlayed)
        XCTAssertNil(root.takeClickRequest())
    }

    /// A preset somebody sent (ADR 0415 D5) goes to the Metronome that's up. Otherwise Home's own opens for it, in place of
    /// what was on screen.
    func testASentPresetIsPlayedOnTheMetronome() async throws {
        let preset = MetronomePresetSetting(bpm: 72, signature: .standard, beats: BeatState.defaults(for: .standard),
                                            grouping: TimeSignature.standard.defaultGrouping)
        let root = RootNavigation()
        root.path = [.metronome]
        root.play(preset)
        XCTAssertEqual(root.takeClickRequest(), .preset(preset))
        XCTAssertEqual(root.path, [.metronome], "the one that's up stays")

        root.path = [.toolkit]
        root.play(preset)
        for _ in 0..<40 where !root.isShowingMetronome { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertTrue(root.isShowingMetronome)
        XCTAssertFalse(root.path.contains(.toolkit), "it opened over what was there")
        XCTAssertEqual(root.takeClickRequest(), .preset(preset))
    }

    func testTheMetronomeIsShowingAsACoverOrAsAPlace() {
        let root = RootNavigation()
        XCTAssertFalse(root.isShowingMetronome)
        root.showingMetronome = true
        XCTAssertTrue(root.isShowingMetronome)
        root.showingMetronome = false
        root.path = [.metronome]
        XCTAssertTrue(root.isShowingMetronome)
        root.playingShared = Song.sample()      // over it, or the click would start under a song
        XCTAssertFalse(root.isShowingMetronome)
    }

    // MARK: - What a tap comes to

    private let doors: [WidgetDoor] = [.song("binta"), .metronome, .tuner]

    /// Nothing opens behind a question, so nothing is closed for it either.
    func testATapLeavesEverythingAloneWhileAQuestionWaits() {
        let root = RootNavigation()
        XCTAssertEqual(doors.map(root.answer(to:)), [.open, .open, .open])
        root.isReceiving = true
        XCTAssertEqual(doors.map(root.answer(to:)), [.nothing, .nothing, .nothing])
        root.isReceiving = false
        root.importingSong = true
        XCTAssertEqual(doors.map(root.answer(to:)), [.nothing, .nothing, .nothing])
    }

    func testATapOnWhatIsAlreadyThere() {
        let root = RootNavigation()
        root.tunerAppeared(on: UUID())
        root.songAppeared("binta", on: UUID())
        XCTAssertEqual(doors.map(root.answer(to:)), [.comeForward, .open, .nothing])
        root.showingMetronome = true
        XCTAssertEqual(doors.map(root.answer(to:)), [.comeForward, .clickHere, .open])
        XCTAssertEqual(root.answer(to: .song("another")), .open)
    }

    /// The reminder's (ADR 0406 D3). Its page has nothing to open while you're in the routine, like its notification. Start has
    /// nothing to do only while it's being played.
    func testARoutineAlreadyOpenIsLeftAlone() {
        let root = RootNavigation(), uid = UUID(), screen = UUID()
        let page = WidgetDoor.routine(uid), start = WidgetDoor.startRoutine(uid)
        XCTAssertEqual([page, start].map(root.answer(to:)), [.open, .open])
        root.hold(screen, asking: nil, in: uid) {}                              // reading its page
        XCTAssertEqual([page, start].map(root.answer(to:)), [.nothing, .open])
        root.hold(screen, asking: .unsaved("Changes."), in: uid) {}             // editing it
        XCTAssertEqual([page, start].map(root.answer(to:)), [.nothing, .open])
        root.hold(screen, asking: .routine, in: uid) {}                         // playing it
        XCTAssertEqual([page, start].map(root.answer(to:)), [.nothing, .nothing])
        XCTAssertEqual([WidgetDoor.routine(UUID()), .startRoutine(UUID())].map(root.answer(to:)), [.open, .open])
        root.isReceiving = true
        XCTAssertEqual([WidgetDoor.routine(UUID()), .startRoutine(UUID()), .practice].map(root.answer(to:)),
                       [.nothing, .nothing, .nothing])
    }

    /// A round that's asking something stays as it is (ADR 0407 D4). One that's over, or gone, is no reason not to open another.
    func testARoundOfPuzzlesIsLeftAlone() {
        let root = RootNavigation(), door = WidgetDoor.puzzle(UUID()), list = UUID(), block = UUID()
        XCTAssertEqual(root.answer(to: door), .open)
        root.puzzles(on: list, areAsking: true)
        root.puzzles(on: block, areAsking: true)
        XCTAssertEqual(root.answer(to: door), .nothing)
        root.puzzles(on: list, areAsking: false)
        XCTAssertEqual(root.answer(to: door), .nothing)
        root.puzzles(on: block, areAsking: false)
        XCTAssertEqual(root.answer(to: door), .open)
        root.isReceiving = true
        XCTAssertEqual(root.answer(to: door), .nothing)
    }

    /// Home appears on the way, and holds back its invitation and its App Store question until the tool has been.
    func testHomeKnowsAToolIsOnItsWay() async {
        let root = RootNavigation()
        XCTAssertFalse(root.isOpeningTool)
        let opened = expectation(description: "it opened")
        root.onceHomeIsClear {
            XCTAssertTrue(root.isOpeningTool)
            opened.fulfill()
        }
        XCTAssertTrue(root.isOpeningTool)
        await fulfillment(of: [opened], timeout: 2)
        XCTAssertFalse(root.isOpeningTool)

        root.onceHomeIsClear(within: 0) { XCTFail("it had no tries") }
        for _ in 0..<50 where root.isOpeningTool { await Task.yield() }
        XCTAssertFalse(root.isOpeningTool, "one that never opened holds Home back for good")
    }
}

/// When Home looks for a click it hasn't met (ADR 0405 D5). The click here is the test's own: Red Moon itself is running under
/// it, and its Home would open the Metronome on the shared one.
@MainActor
final class ComesToTheFrontTests: LoneClickTestCase {

    @Observable
    @MainActor
    final class Shown {
        var phase = ScenePhase.background
        var isQuiet = true
        @ObservationIgnored var heard: [String] = []
    }

    private struct Home: View {
        let shown: Shown
        let click: LoneClick

        var body: some View {
            Color.clear
                .modifier(ComesToTheFront(isQuiet: shown.isQuiet, click: click,
                                          arrived: { shown.heard.append("arrived") },
                                          left: { shown.heard.append("left") }, meet: { shown.heard.append("meet") }))
                .environment(\.scenePhase, shown.phase)
        }
    }

    func testHomeHearsEachMomentAClickMayNeedItsMetronome() async throws {
        let shown = Shown(), click = makeClick()
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Home(shown: shown, click: click))
        window.isHidden = false
        defer { window.isHidden = true }

        func hears(_ expected: [String], as moment: String, _ happens: () -> Void) async {
            shown.heard = []
            happens()
            try? await Task.sleep(for: .milliseconds(150))
            XCTAssertEqual(shown.heard, expected, moment)
        }
        await hears([], as: "launched in the background") {}
        await hears([], as: "a click there, with nobody to meet it") { click.turn(on: true) }
        await hears([], as: "something closing there") { shown.isQuiet = false }
        await hears([], as: "and Home with it") { shown.isQuiet = true }
        await hears([], as: "on its way to the front") { shown.phase = .inactive }
        await hears(["arrived"], as: "in front") { shown.phase = .active }
        await hears([], as: "something opened") { shown.isQuiet = false }
        await hears(["meet"], as: "and closed again") { shown.isQuiet = true }
        await hears([], as: "the click stopped") { click.turn(on: false) }
        // As the Action button can.
        await hears(["left", "meet"], as: "a click started in front") { click.turn(on: true) }
        await hears(["left"], as: "Control Center coming down, or the app being left") { shown.phase = .inactive }
        await hears([], as: "and gone") { shown.phase = .background }
        click.end()
    }
}
