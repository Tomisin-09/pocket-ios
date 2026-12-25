import SwiftUI

/// The click a widget or a Control Center button asked for (ADR 0396 D4), and the setting it asks by.
extension MetronomeView {
    /// The button outside is this Metronome's while it's open (ADR 0405). A click that was already going counts as
    /// practice from when it started, not from when its screen came up.
    func takeTheClick() {
        LoneClick.shared.opened(engine)
        guard engine.transport != .stopped, let from = engine.startedAt else { return }
        runLog.transportChanged(from: .stopped, to: engine.transport, at: from)
    }

    func startOnArrival() {
        guard let request = root?.takeClickRequest() else { return }
        // One that's already going, or paused, is at its own tempo. Loading would undo what's been changed since.
        if engine.transport == .stopped, request == .asLastPlayed, let last = LastPlayedClick.kept() {
            engine.load(last)
        }
        if engine.transport != .playing { primaryTapped() }
    }

    /// Remember what was playing, as it stops or the app is left. Pausing counts: the app can be left there, and often is.
    func keepAsLastPlayed() {
        LastPlayedClick(screenSetting).keep()
        LoneClick.shared.tellWidgets()      // the tempo may have moved since it started
    }
}
