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
    /// The Metronome's cover, raised at the root so a sidebar row can open it over any screen.
    var showingMetronome = false
    /// The file importer behind both **+** buttons, Home's and the sidebar's.
    var importingSong = false

    private(set) var sidebar = SidebarVisibility()

    /// Home's `UINavigationController`, found by `EnclosingStack`. Weak: SwiftUI owns it.
    @ObservationIgnored weak var stack: UINavigationController?

    /// Screens open now with work that leaving would lose, newest last.
    private var holds: [Hold] = []

    struct Hold {
        let id: UUID
        /// What's lost, said under *Leave without saving?*.
        let losing: String
        /// Runs once the person has chosen to leave.
        let onLeave: () -> Void
    }

    /// The sidebar row to mark.
    var row: SidebarRow { path.last.map(SidebarRow.place) ?? .home }

    /// What picking a row would lose, or `nil` when nothing would be.
    var losing: String? { holds.last?.losing }

    // MARK: - Going somewhere

    /// A sidebar row. The caller has already asked about unsaved work (`losing`).
    func show(_ row: SidebarRow) {
        sidebar.closeIfOver()
        switch row {
        case .metronome:
            // A cover, over whatever is open: nothing is left, so nothing is lost. But a song or a run under it
            // would play on against the click, so it's paused, as the lock screen's pause does it.
            NowPlayingHub.shared.perform(.pause)
            showingMetronome = true
        case .home:
            leaveHeldWork()
            go(to: [])
        case .place(let place):
            leaveHeldWork()
            go(to: [place])
        }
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

    // MARK: - Unsaved work

    func hold(_ id: UUID, losing: String, onLeave: @escaping () -> Void) {
        release(id)
        holds.append(Hold(id: id, losing: losing, onLeave: onLeave))
    }

    func release(_ id: UUID) { holds.removeAll { $0.id == id } }

    /// What was open is about to go, and the person has agreed to lose what it held.
    func leaveHeldWork() {
        let leaving = holds
        holds = []
        leaving.forEach { $0.onLeave() }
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
