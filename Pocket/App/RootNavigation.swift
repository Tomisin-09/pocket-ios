import SwiftUI
import UIKit

/// The app's root, in one place (ADR 0382 D3): what Home's stack is showing, and the sidebar beside it.
///
/// **One stack at every size.** The window never swaps one root for another, because that rebuilds
/// whatever is open: tried in a small app on iOS 18.5 and 26.5, a swap at 700 pt made a new song player
/// and then fell back to Home. So Home's `NavigationStack` is always there, the sidebar comes and goes
/// next to it (`RootShell`), and both write to this.
@MainActor
@Observable
final class RootNavigation {
    /// Home's stack, as far as the places go. A song, a run or a routine is pushed on top by the screen that
    /// opens it and isn't in here, which is why `show` pops as well as writing it.
    var path: [HomePlace] = []
    /// A phone's Metronome, full screen over Home. Where there's a sidebar it's one of the places instead.
    var showingMetronome = false
    /// A song shared from another app, over whatever screen the person was on (ADR 0273 D3).
    var playingShared: Song?
    /// A routine started from its widget, over Home (ADR 0406 D3).
    var playingRoutine: Routine?
    /// A round of puzzles gone on with from the puzzle's widget, the same way (ADR 0407 D4).
    var playingPuzzles: QuizRoundModel?
    /// The file importer behind both **+** buttons, Home's and the sidebar's.
    var importingSong = false

    private(set) var sidebar = SidebarVisibility()

    /// The song players on screen, each under an id of its own (ADR 0396 D4). `showsSong` keeps it.
    private(set) var shownSongs: [UUID: String] = [:]
    /// The tuners on screen, the same way. `showsTuner` keeps it.
    private(set) var shownTuners: Set<UUID> = []
    /// The rounds of puzzles with a question up, wherever they were started. `asksPuzzles` keeps it.
    private(set) var askingPuzzles: Set<UUID> = []
    /// The click a widget asked for, until the Metronome takes it.
    private(set) var clickRequest: ClickRequest?
    /// Something that arrived is up, waiting for an answer: its preview, *Added*, or why it couldn't be opened.
    var isReceiving = false
    /// A file that arrived is still being read, and what it holds comes up when it has been.
    var isReading = false
    /// Something that arrived has something to say, and it's waiting for what's up to close (`WaitsItsTurn`).
    var isWaiting = false
    /// Home is asking its first-run questions, or for a name, or it's about to.
    var isAskingFirst = false
    /// Something a widget opens is on its way through Home, which has nothing of its own to offer until it's been.
    var isOpeningTool = false
    /// Goes up when the song on screen is asked for, for a metronome opened from it to make way.
    private(set) var songCalls = 0
    /// Goes up each time something outside Red Moon opens a place: a widget, a reminder, something just sent. A song that was
    /// still being imported as it did stays in the library.
    @ObservationIgnored private(set) var arrivals = 0
    /// Whether Red Moon was at its Home, with nothing open, when it was last left (ADR 0405 D5).
    @ObservationIgnored var wasLeftAtHome = true

    /// Home's `UINavigationController`, found by `EnclosingStack`. Weak: SwiftUI owns it.
    @ObservationIgnored weak var stack: UINavigationController?

    /// The open screens that leaving would matter to, newest last.
    private var holds: [Hold] = []

    struct Hold {
        let id: UUID
        /// What leaving asks. `nil` for a routine's own screen while there's nothing to lose.
        let question: LeaveQuestion?
        /// The routine it's in, when it's in one: that routine's own reminder has nothing to open.
        let routineUID: UUID?
        let sheet: Sheet?
        /// Runs once the person has chosen to leave.
        let onLeave: () -> Void
    }

    /// The sheet a hold is in, or is.
    struct Sheet {
        let id: UUID
        /// The routine being played under it.
        let playing: UUID?
    }

    /// The sidebar row to mark.
    var row: SidebarRow { path.last.map(SidebarRow.place) ?? .home }

    /// What leaving asks, or `nil` when nothing would be lost.
    private var question: LeaveQuestion? { LeaveQuestion.about(holds.compactMap(\.question)) }

    /// What picking a row would lose, or `nil` when nothing would be.
    var losing: String? { question?.losing }

    // MARK: - Going somewhere

    /// A sidebar row. The caller has already asked about unsaved work (`losing`).
    func show(_ row: SidebarRow) {
        sidebar.closeIfOver()
        leaveHeldWork()
        switch row {
        case .home: go(to: [])
        case .place(let place): go(to: [place])
        }
    }

    /// Home's Metronome tile. Where there's a sidebar the Metronome is a place beside it, like the others: leaving
    /// it ends the click, as Back does on a phone (ADR 0382 D3).
    func openMetronome() {
        if sidebar.isAvailable { show(.place(.metronome)) } else { showingMetronome = true }
    }

    /// The sidebar's **+**. The song that comes in opens over what's there, so the caller asks about unsaved
    /// work as a row does. But nothing is left yet: closing the files without picking one goes back to it.
    func addSong() {
        sidebar.closeIfOver()
        importingSong = true
    }

    /// Writing the path takes everything above it off, whoever pushed it. But writing the path it already
    /// has changes nothing, and then what was pushed on top has to be popped instead: tapping *Song library*
    /// with a song open goes back to the library, as it was left.
    ///
    /// Never empty the path **and** raise one of Home's own destinations in one step (a tapped reminder, an
    /// imported song): the stack is left on a blank screen. Raising the destination alone clears the path.
    private func go(to places: [HomePlace]) {
        guard places == path else {
            path = places
            return
        }
        guard let stack, stack.viewControllers.count > places.count + 1 else { return }
        stack.popToViewController(stack.viewControllers[places.count], animated: true)
    }

    // MARK: - The sidebar

    func windowBecame(_ layout: WindowLayout) { sidebar.windowBecame(layout) }
    func toggleSidebar() { sidebar.toggle() }
    func closeSidebarIfOver() { sidebar.closeIfOver() }
    func takeRoom() { sidebar.takeRoom() }
    func giveRoom() { sidebar.giveRoom() }

    func songAppeared(_ song: String, on id: UUID) { shownSongs[id] = song }
    func songDisappeared(on id: UUID) { shownSongs[id] = nil }
    func tunerAppeared(on id: UUID) { shownTuners.insert(id) }
    func tunerDisappeared(on id: UUID) { shownTuners.remove(id) }
    func puzzles(on id: UUID, areAsking: Bool) {
        if areAsking { askingPuzzles.insert(id) } else { askingPuzzles.remove(id) }
    }

    func callForSong() { songCalls += 1 }

    func startClick(_ request: ClickRequest) { clickRequest = request }
    func takeClickRequest() -> ClickRequest? {
        defer { clickRequest = nil }
        return clickRequest
    }

    // MARK: - Unsaved work

    func hold(_ id: UUID, asking question: LeaveQuestion?, in routineUID: UUID? = nil, inside sheet: Sheet? = nil,
              onLeave: @escaping () -> Void) {
        release(id)
        holds.append(Hold(id: id, question: question, routineUID: routineUID, sheet: sheet, onLeave: onLeave))
    }

    /// Whether this sheet has something to lose, its own or on a page open inside it. A swipe can't close it meanwhile
    /// (ADR 0400 D1).
    func isWorking(inSheet id: UUID) -> Bool {
        holds.contains { $0.sheet?.id == id && $0.question != nil }
    }

    /// Whether a sheet over this routine's block has something to lose. The routine waits for it to close before it
    /// moves on (ADR 0400 D4).
    func isWorking(over routineUID: UUID) -> Bool {
        holds.contains { $0.sheet?.playing == routineUID && $0.question != nil }
    }

    /// Whether the person is in this routine: on its page, editing it or playing it. Not with a shared song over a page they're
    /// only reading: the song goes, and there it is. One they're editing counts all the same. Asked to leave it for itself, it
    /// would stay up, still being edited, with the pictures they'd added deleted.
    func isBusy(with routineUID: UUID) -> Bool {
        holds.contains { $0.routineUID == routineUID && ($0.question != nil || playingShared == nil) }
    }

    /// Whether this routine is being played, between its first block and its last.
    func isPlaying(_ routineUID: UUID) -> Bool {
        holds.contains { $0.routineUID == routineUID && $0.question == .routine }
    }

    func release(_ id: UUID) { holds.removeAll { $0.id == id } }

    /// What was open is about to go, and the person has agreed to lose what it held.
    func leaveHeldWork() {
        let leaving = holds
        holds = []
        leaving.forEach { $0.onLeave() }
    }

    /// Go somewhere that nothing on screen asked to go: a tapped reminder (ADR 0387). A row, a tile or a Back
    /// asks from its own button, but this has none, so its question stands over whatever is up. Staying goes
    /// nowhere.
    func leaveFromOutside(
        asking ask: @MainActor (LeaveQuestion, @escaping @MainActor () -> Void) -> Void = LeaveAlert.ask,
        then arrive: @escaping @MainActor () -> Void) {
        let leave: @MainActor () -> Void = { [weak self] in
            self?.makeWay()
            self?.arrivals += 1
            arrive()
        }
        guard let question else { return leave() }
        ask(question, leave)
    }

    /// Clear the way for one of Home's own destinations, a routine or a song, to take the place of what's open. The
    /// person has agreed to lose what that held.
    ///
    /// Two things don't go by themselves. A cover from the root stands over Home's stack, so what opens there
    /// opens out of sight. And when a destination changes for another of its kind, SwiftUI swaps the screen and
    /// leaves whatever the first had pushed standing on the second.
    func makeWay() {
        leaveHeldWork()
        sidebar.closeIfOver()
        showingMetronome = false
        playingShared = nil
        playingRoutine = nil
        playingPuzzles = nil
        guard path.isEmpty, let stack, stack.viewControllers.count > 2 else { return }
        stack.popToViewController(stack.viewControllers[1], animated: false)
    }
}

/// Finds the `UINavigationController` a screen is in. Reports after the update that found it, so the
/// answer can go into state.
struct EnclosingStack: UIViewControllerRepresentable {
    let found: @MainActor (UINavigationController?) -> Void

    func makeUIViewController(context: Context) -> Controller { Controller(found: found) }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController {
        private let found: @MainActor (UINavigationController?) -> Void

        init(found: @escaping @MainActor (UINavigationController?) -> Void) {
            self.found = found
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { nil }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.found(self.navigationController)
            }
        }
    }
}
