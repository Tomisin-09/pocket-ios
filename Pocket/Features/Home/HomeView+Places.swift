import SwiftUI

/// Where Home's tiles, its gear and the sidebar's rows lead (ADR 0382 D3), and what Home's own bar holds.
extension HomeView {

    /// One screen per place, built here and nowhere else, so a tile and a sidebar row open the same one.
    @ViewBuilder
    func placeDestination(_ place: HomePlace) -> some View {
        Group {
            switch place {
            case .practice: PracticeView()
            case .metronome: MetronomeView(isCover: false)
            case .library: LibraryView()
            case .journal: JournalTabView()
            case .toolkit: ToolkitView()
            case .puzzles: QuizzesView()
            case .settings: SettingsView()
            }
        }
        .sidebarPlace(root)
    }

    /// On a phone: the Settings gear, the wordmark and the green **+**, as ever. Where there's a sidebar it
    /// holds all three, so Home's bar is empty beside it, and holds the sidebar's button and the **+** while
    /// it's hidden (Tomisin, 2026-12-21).
    @ToolbarContentBuilder
    var homeToolbar: some ToolbarContent {
        // The wordmark graphic (with its hidden half-note "d", ADR 0061) replaces the plain title text;
        // `navigationTitle` still backs VoiceOver and back-button labels. Light/dark artwork adapts on its
        // own (ADR 0062).
        if !root.sidebar.isAvailable {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink(value: HomePlace.settings) {
                    Image(systemName: "gearshape")
                        .foregroundStyle(PocketColor.textSecondary)
                }
                .accessibilityLabel("Settings")
            }
        } else if root.sidebar.needsButton {
            ToolbarItem(placement: .topBarLeading) { SidebarButton(root: root) }
        }
        ToolbarItem(placement: .principal) {
            if root.sidebar.isAvailable {
                // Not the bar's own title, which would say Red Moon in plain text in the wordmark's place.
                Color.clear.frame(width: 1, height: 1).accessibilityHidden(true)
            } else {
                // The wordmark follows the moon theme (ADR 0312 D2).
                Image(theme.wordmarkImage)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 22)
                    .accessibilityIgnoresInvertColors()
                    .accessibilityLabel("Red Moon")
            }
        }
        if !root.sidebar.isBeside {
            // Drop iOS 26's shared-glass toolbar background so the green add disc
            // reads as a solid fill. The modifier is iOS-26-SDK-only, so `#if compiler`
            // gates it out of Xcode 16 CI (a runtime `#available` can't — symbol absent).
            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                ToolbarItem(placement: .topBarTrailing) { addSongButton }
                    .sharedBackgroundVisibility(.hidden)
            } else { ToolbarItem(placement: .topBarTrailing) { addSongButton } }
            #else
            ToolbarItem(placement: .topBarTrailing) { addSongButton }
            #endif
        }
    }
}
