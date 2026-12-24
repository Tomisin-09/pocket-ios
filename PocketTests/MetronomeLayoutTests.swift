import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// What picks the metronome's screen on an iPad (ADR 0382 D4): the room it's given, never the device.
final class MetronomeLayoutTests: XCTestCase {

    private func layout(_ width: CGFloat, _ height: CGFloat, keyboard: CGFloat = 0) -> MetronomeLayout {
        MetronomeLayout(size: CGSize(width: width, height: height - keyboard), bottomInset: keyboard)
    }

    /// Every iPhone, and an iPad's window at a phone's width or height.
    func testAPhoneKeepsItsTwoScreens() {
        let phones: [(CGFloat, CGFloat)] = [(375, 603), (402, 778), (440, 860), (699, 1100), (914, 420)]
        for (width, height) in phones {
            XCTAssertEqual(layout(width, height), .phone, "\(width) by \(height)")
        }
    }

    /// Any iPad upright, a 13-inch beside its sidebar or alone, and a window just too narrow for two.
    func testUprightItIsOneColumn() {
        let upright: [(CGFloat, CGFloat)] = [(744, 1059), (834, 1120), (752, 1302), (1032, 1302), (819, 670)]
        for (width, height) in upright {
            XCTAssertEqual(layout(width, height), .stacked, "\(width) by \(height)")
        }
    }

    /// Beside its sidebar a mini has 853 pt, and an 11-inch 914.
    func testOnItsSideTheTempoStandsOnTheLeft() {
        let sideways: [(CGFloat, CGFloat)] = [(853, 670), (914, 760), (1133, 670), (1194, 760), (1096, 958),
                                              (1376, 958)]
        for (width, height) in sideways {
            XCTAssertEqual(layout(width, height), .columns, "\(width) by \(height)")
        }
    }

    /// Typing a tempo takes half the height, which would otherwise make it a phone on its side.
    func testTheKeyboardChangesNothing() {
        XCTAssertEqual(layout(914, 760, keyboard: 400), .columns)
        XCTAssertEqual(layout(834, 1120, keyboard: 400), .stacked)
    }

    /// As a run does: a second column is too narrow for the words. A phone's screens are their own.
    func testTheLargestTextHasOneColumn() {
        let sideways = CGSize(width: 1194, height: 760), phone = CGSize(width: 402, height: 778)
        XCTAssertEqual(MetronomeLayout(size: sideways, largeText: true), .stacked)
        XCTAssertEqual(MetronomeLayout(size: phone, largeText: true), .phone)
        XCTAssertEqual(MetronomeLayout.stacked.bandColumns(largeText: true), 2)
    }

    func testTheBandHasRoomForItsTilesInEitherLayout() {
        XCTAssertEqual(MetronomeLayout.columns.bandColumns(), 2)
        XCTAssertEqual(MetronomeLayout.stacked.bandColumns(), 4)
        XCTAssertEqual(MetronomeLayout.sideWidth(of: 914), 360)
        XCTAssertEqual(MetronomeLayout.sideWidth(of: 1194), 1194 * 0.34, accuracy: 0.5)
        XCTAssertEqual(MetronomeLayout.sideWidth(of: 1376), 420)
    }
}

/// **Start and Pause move nothing** (ADR 0382 D4), measured from the parts whose words change as the click plays. On an
/// iPad they stand over others in a column, so one that grew would push the rest down.
@MainActor
final class MetronomeHoldsStillTests: XCTestCase {

    private func height(_ view: some View, width: CGFloat = 336) -> CGFloat {
        UIHostingController(rootView: view.environment(\.dynamicTypeSize, .large))
            .sizeThatFits(in: CGSize(width: width, height: 2000)).height
    }

    /// A ramp counts in over its staircase, so **Stop ramp** comes up under the finger that pressed **Start ramp**.
    func testARampCountsInWithoutMovingItsButton() {
        let engine = StandaloneMetronomeEngine(band: .metronome)
        defer { engine.stop() }
        engine.setRampOn(true)
        for endless in [false, true] {
            engine.setAutomatorNoLimit(endless)
            let before = height(MetronomeAutomatorPanel(engine: engine) {})
            engine.startAutomatorRun()
            XCTAssertNotNil(engine.automatorCountdown, "it isn't counting in")
            let countingIn = height(MetronomeAutomatorPanel(engine: engine) {})
            XCTAssertEqual(countingIn, before, accuracy: 0.5, endless ? "with no limit" : "to a target")
            engine.stop()
        }
    }

    /// A long name shrinks to fit beside Next, and the card keeps its height. A phone's is 362 pt wide.
    func testTheChordCardIsAsTallWhateverItNames() {
        let chords = [LoopChord(letter: 0), LoopChord(letter: 0, accidental: 1, quality: .min7flat5),
                      LoopChord(letter: 6, accidental: -1, quality: .minMaj7), nil]
        let loop = ChordLoop(bars: chords.map { LoopBar($0) }, key: 0, rhythm: .default)
        for width: CGFloat in [336, 362, 700] {
            let waiting = height(ChordCardFace(card: ChordCard(waitingFor: loop, beatsToEntry: nil)), width: width)
            for bar in chords.indices {
                let card = ChordCard(playing: loop, bar: bar, beatInBar: 0, beatsPerBar: 4)
                XCTAssertEqual(height(ChordCardFace(card: card), width: width), waiting, accuracy: 0.5,
                               "\(card.now ?? "an empty bar") at \(width) pt")
            }
        }
    }
}

/// Where there's a sidebar the metronome is one of Home's places, and leaving it by any row has to end the click as
/// its Back does on a phone (ADR 0382 D3). Hosted, since it's the screen going away that ends it.
@MainActor
final class MetronomePlaceTests: XCTestCase {

    private struct Stack: View {
        @Bindable var root: RootNavigation
        let metronome: MetronomeView
        var body: some View {
            NavigationStack(path: $root.path) {
                Text("Home")
                    .navigationDestination(for: HomePlace.self) { place in
                        if place == .metronome { metronome } else { Text(place.rawValue) }
                    }
            }
        }
    }

    func testLeavingItStopsTheClick() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let root = RootNavigation()
        root.windowBecame(.sidebar)
        let metronome = MetronomeView(initialBPM: 100, isCover: false)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Stack(root: root, metronome: metronome)
            .modelContainer(container))
        window.isHidden = false
        defer { window.isHidden = true }

        root.openMetronome()
        XCTAssertEqual(root.path, [.metronome])
        try await Task.sleep(for: .milliseconds(800))
        let engine = try XCTUnwrap(StandaloneMetronomeEngine.lastMade, "the Metronome didn't open")
        XCTAssertEqual(engine.bpm, 100, "it opened at another tempo")
        engine.start()
        XCTAssertEqual(engine.transport, .playing)
        root.show(.place(.journal))
        for _ in 0..<60 where engine.transport != .stopped { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertEqual(engine.transport, .stopped, "the click played on after its screen had gone")
    }
}
