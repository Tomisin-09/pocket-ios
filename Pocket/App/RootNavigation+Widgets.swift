import SwiftUI

/// What a widget's tap needs to know about what's open (ADR 0396 D4).
extension RootNavigation {
    /// The click a widget or a Control Center button asked for.
    enum ClickRequest { case asLastPlayed, asItStands }

    /// What a widget's tap comes to: its place opens, the click starts in the Metronome that's up, the song on screen
    /// comes forward, or nothing.
    enum DoorAnswer { case open, clickHere, comeForward, nothing }

    /// A question of Red Moon's own stays until it's answered, and nothing opens behind it. So nothing is closed for it
    /// either, or somebody would lose their place for a Metronome that never came.
    func answer(to door: WidgetDoor) -> DoorAnswer {
        if isReceiving || importingSong { return .nothing }
        switch door {
        case .song(let id): return isShowing(song: id) ? .comeForward : .open
        case .metronome: return isShowingMetronome ? .clickHere : .open
        case .tuner: return isShowingTuner ? .nothing : .open
        case .routine(let uid): return isBusy(with: uid) ? .nothing : .open
        case .startRoutine(let uid): return isPlaying(uid) ? .nothing : .open
        case .practice: return .open
        }
    }

    /// The Metronome that's one of Home's own, whichever way this window shows it, with no song of the root's over it.
    /// One opened from a song's tempo isn't this one, and closes with its song.
    var isShowingMetronome: Bool { (showingMetronome || path.last == .metronome) && playingShared == nil }

    /// Whether this song's player is on screen, with or without one of its loops being practised over it.
    func isShowing(song sourceID: String) -> Bool { shownSongs.values.contains(sourceID) }

    /// Whether the tuner is, with no cover of the root's over it. A routine's own tuner isn't this one.
    var isShowingTuner: Bool { !shownTuners.isEmpty && !showingMetronome && playingShared == nil }

    /// Run `action` once Home is all there is: whatever was over it has gone, sheets and covers too. One cover can't be
    /// presented while another is still on its way out: iOS drops the second, and says so only in the log. And a tuner
    /// that starts before the last screen has let go of the sound hears nothing.
    ///
    /// A sheet of the root's own that comes up meanwhile, *Add this routine?*, stays until it's answered. Then nothing
    /// runs: a click, or a microphone, that starts by itself behind it is worse than tapping the widget again.
    func onceHomeIsClear(within tries: Int = 100, _ action: @escaping @MainActor () -> Void) {
        isOpeningTool = true
        Task {
            defer { isOpeningTool = false }
            for _ in 0..<tries {
                if isHomeClear { return action() }
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    var isHomeClear: Bool { isClear(above: 0) }

    /// Whether this place is what's on screen, with nothing over it.
    func isClear(at place: HomePlace) -> Bool { path == [place] && isClear(above: 1) }

    /// Whether nothing is open above the first `places` pages after Home: no page, no sheet and no cover.
    private func isClear(above places: Int) -> Bool {
        guard let stack else { return true }    // before the first screen has been drawn there's nothing over it
        return stack.presentedViewController == nil && stack.viewControllers.count <= places + 1
            && stack.transitionCoordinator == nil
    }
}

extension View {
    /// Says this song's player is on screen, for as long as it is.
    func showsSong(_ sourceID: String) -> some View { modifier(ShowsSong(song: sourceID)) }

    /// Says a tuner of Home's own is, for as long as it is.
    func showsTuner() -> some View { modifier(ShowsTuner()) }
}

private struct ShowsTuner: ViewModifier {
    @State private var id = UUID()
    @Environment(RootNavigation.self) private var root: RootNavigation?

    func body(content: Content) -> some View {
        content
            .onAppear { root?.tunerAppeared(on: id) }
            .onDisappear { root?.tunerDisappeared(on: id) }
    }
}

private struct ShowsSong: ViewModifier {
    let song: String
    @State private var id = UUID()
    @Environment(RootNavigation.self) private var root: RootNavigation?

    func body(content: Content) -> some View {
        content
            .onAppear { root?.songAppeared(song, on: id) }
            .onDisappear { root?.songDisappeared(on: id) }
    }
}
