import SwiftUI

/// The click a widget or a Control Center button asked for (ADR 0396 D4), and the setting it asks by.
extension MetronomeView {
    func startOnArrival() {
        guard let request = root?.takeClickRequest() else { return }
        if request == .asLastPlayed, let last = LastPlayedClick.kept() { engine.load(last) }
        if engine.transport != .playing { primaryTapped() }
    }

    /// Remember what was playing, as it stops or the app is left. Pausing counts: the app can be left there, and often is.
    func keepAsLastPlayed() { LastPlayedClick(screenSetting).keep() }
}
