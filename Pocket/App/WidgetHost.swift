import SwiftData
import SwiftUI
import WidgetKit

/// **The app's half of the widgets** (ADR 0396 D2), applied once at the root: it writes what they draw as the app is
/// left, which is the only time anyone can look at one. A click stopped from the Lock Screen changes it with the app
/// already away, so that writes it too. Whether the click is going, `LoneClick` says as it happens (ADR 0405).
private struct WidgetHost: ViewModifier {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    /// The theme the app draws in, as `MoonThemeHost` above it sets it.
    @Environment(\.moonTheme) private var theme
    @AppStorage(AppSettings.Key.lastPlayedClick) private var lastPlayedClick: Data?

    func body(content: Content) -> some View {
        content
            .onChange(of: phase) { _, phase in
                if phase == .background { write() }
            }
            .onChange(of: lastPlayedClick) {
                if phase == .background { write() }
            }
    }

    private func write() {
        guard let folder = WidgetSnapshot.folder() else { return }
        var snapshot = WidgetSnapshot(context: context, theme: theme)
        snapshot.click.isOn = LoneClick.shared.isGoing ? true : nil
        if (try? snapshot.write(to: folder)) == true {
            WidgetCenter.shared.reloadAllTimelines()
            // The switch in Control Center says the tempo too, and it isn't one of the timelines.
            if #available(iOS 18.0, *) { ControlCenter.shared.reloadControls(ofKind: ClickButton.control) }
        }
    }
}

extension View {
    /// Install the widgets' app half (once, at the root).
    func widgetHost() -> some View { modifier(WidgetHost()) }
}
