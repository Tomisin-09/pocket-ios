import SwiftData
import SwiftUI
import WidgetKit

/// **The app's half of the widgets** (ADR 0396 D2), applied once at the root: it writes what they draw as the app is
/// left, which is the only time anyone can look at one. A click stopped from the Lock Screen changes it with the app
/// already away, so that writes it too.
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
        let snapshot = WidgetSnapshot(context: context, theme: theme)
        if (try? snapshot.write(to: folder)) == true { WidgetCenter.shared.reloadAllTimelines() }
    }
}

extension View {
    /// Install the widgets' app half (once, at the root).
    func widgetHost() -> some View { modifier(WidgetHost()) }
}
