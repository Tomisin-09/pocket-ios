import SwiftUI
import XCTest
@testable import Pocket

/// **The wall in front of something to do**, which is a metronome preset's save (ADR 0415 D1): what it says, and what it
/// does. Bought, it closes, and what was asked for is done once it has gone, so that a question it ends in comes up: iOS
/// drops one raised while a sheet is closing. *Not now* does nothing. No UI test can buy the plan: there's no App Store.
@MainActor
final class PlanWallTests: XCTestCase {

    fileprivate struct Wanted: Identifiable { let id: String }

    @Observable @MainActor fileprivate final class Screen {
        var asked: Wanted?
        var done: [String] = []
        var isNaming = false
    }

    /// Presets, as far as the wall knows: a save that goes on to ask for a name.
    private struct Asking: View {
        @Bindable var screen: Screen
        var body: some View {
            Text("Presets")
                .planWall(.presets, for: $screen.asked) { wanted in
                    screen.done.append(wanted.id)
                    screen.isNaming = true
                }
                .alert("Name it", isPresented: $screen.isNaming) { Button("Save") {} }
        }
    }

    private let plan = PlanStore(preview: .none)
    private let screen = Screen()
    private var window: UIWindow!
    private var overIt: UIViewController? { window.rootViewController?.presentedViewController }

    private func open() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Asking(screen: screen).environment(plan))
        window.isHidden = false
        addTeardownBlock { @MainActor [window] in window?.isHidden = true }
    }

    func testBoughtItClosesAndThenDoesWhatWasAsked() async throws {
        try open()
        screen.asked = Wanted(id: "save")
        try await settle { overIt != nil }
        XCTAssertNotNil(overIt, "no wall came up")
        XCTAssertEqual(screen.done, [], "it was done without the plan")

        plan.pretend(.payOnce)
        try await settle { overIt is UIAlertController }
        XCTAssertEqual(screen.done, ["save"])
        XCTAssertTrue(overIt is UIAlertController, "the name was never asked for: \(String(describing: overIt))")
        XCTAssertNil(screen.asked)

        screen.isNaming = false
        try await settle { overIt == nil }
        plan.pretend(.none)                         // it can end with the screen still up
        screen.asked = Wanted(id: "later")
        try await settle { overIt != nil }
        XCTAssertNotNil(overIt, "no wall came up")
        screen.asked = nil
        try await settle { overIt == nil }
        XCTAssertEqual(screen.done, ["save"], "Not now did what was bought before, again")
    }

    func testNotNowDoesNothingThenOrLater() async throws {
        try open()
        screen.asked = Wanted(id: "save")
        try await settle { overIt != nil }
        XCTAssertNotNil(overIt, "no wall came up")
        screen.asked = nil                          // what *Not now* and a swipe down both do
        try await settle { overIt == nil }
        XCTAssertNil(overIt, "the wall stayed up")
        XCTAssertEqual(screen.done, [])

        plan.pretend(.payOnce)                      // bought later, from somewhere else
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(screen.done, [], "an old tap was done when the plan came on")

        screen.asked = Wanted(id: "another")
        try await settle { !screen.done.isEmpty }
        XCTAssertEqual(screen.done, ["another"], "the tap it was closed on came back")
    }

    // MARK: - What it says

    /// The Metronome stays free, by name, with everything on it.
    func testItKeepsTheMetronomeFree() {
        XCTAssertEqual(PlanDoor.presets.title, "Presets")
        XCTAssertEqual(PlanWallCopy.headline(returning: false, door: .presets),
                       "Metronome presets are part of the plan.")
        let explanation = PlanWallCopy.explanation(returning: false, door: .presets)
        for free in ["The Metronome is free for good", "grooves", "chords", "drone", "as you last played it"] {
            XCTAssertTrue(explanation.contains(free), "\(free): \(explanation)")
        }
        XCTAssertEqual(PlanWallCopy.headline(returning: true, door: .presets), "Everything you made is still here.")
        XCTAssertEqual(PlanWallCopy.explanation(returning: true, door: .presets),
                       "Your presets are just as you left them, and they still load. Saving, updating or sending one "
                           + "comes with the plan, along with your drills and routines.",
                       "a player who's stopped paying tapped a preset's lock, and reads about it")
    }

    /// The free line names presets wherever it's said, and *What happens if I stop paying?* says what's saved still loads.
    func testTheFreeLineNamesPresets() {
        let free = FAQEntry.all.first { $0.question == "What's free, and what is the plan for?" }?.answer ?? ""
        for line in [PlanWallCopy.explanation(returning: false), PlanWallCopy.withoutThePlan, free] {
            XCTAssertTrue(line.localizedCaseInsensitiveContains("metronome presets"), line)
        }
        let stopping = FAQEntry.all.first { $0.question == "What happens if I stop paying?" }?.answer ?? ""
        XCTAssertTrue(stopping.contains("Metronome presets you saved still load"), stopping)
    }

    private func settle(_ done: () -> Bool) async throws {
        for _ in 0..<80 where !done() { try await Task.sleep(for: .milliseconds(50)) }
    }
}
