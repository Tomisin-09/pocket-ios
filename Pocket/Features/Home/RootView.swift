import SwiftData
import SwiftUI

/// The app's root (ADR 0382 D3): Home's stack, with the sidebar beside it or over it when the window has
/// room for one. On a phone it is Home and nothing else.
struct RootView: View {
    @State private var root = RootNavigation()

    var body: some View {
        RootShell(root: root) {
            HomeSidebar(root: root)
        } content: {
            HomeView(root: root)
        }
        // A phone's Metronome, over Home. An iPad's window can turn into a phone's and back with it up.
        .fullScreenCover(isPresented: $root.showingMetronome) { MetronomeView() }
        // A routine started from its widget (ADR 0406). The widget can be older than the plan's end, so the wall is here too.
        .fullScreenCover(item: $root.playingRoutine) { routine in
            PlanGated(.routine, presentation: .modal) { RoutinePlayerView(routine: routine) }
        }
        // A question tapped on the puzzle's widget (ADR 0407).
        .fullScreenCover(item: $root.playingPuzzles) { PuzzlesFromWidgetView(model: $0) }
        // The inbound door for shared routines (ADR 0188 S2) — `.onOpenURL` plus the one
        // preview sheet both doors present. Tap-to-open can arrive on a cold launch with no
        // screen of the app's own on top, which is why it lives at the root at all.
        .practiceReceiveHost()
        .environment(root)
    }
}

/// Where the sidebar stands, and the promise that **the content is never rebuilt**: `content` keeps its
/// place in the tree whatever the window does, so a song keeps playing while its window is resized
/// (`RootShellTests`). An `if` around `content`, or a `NavigationSplitView` for some widths and not for
/// others, breaks that.
struct RootShell<Sidebar: View, Content: View>: View {
    let root: RootNavigation
    @ViewBuilder let sidebar: Sidebar
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            if root.sidebar.isBeside {
                sidebar.transition(.move(edge: .leading))
            }
            content
                .accessibilityHidden(root.sidebar.isOver)
        }
        .overlay(alignment: .leading) {
            if root.sidebar.isOver { over }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: root.sidebar)
        .background {
            // The window itself, safe areas and keyboard included, so measured **inside** `ignoresSafeArea()`:
            // outside it, an 11-inch iPad with its keyboard up reads 464 pt tall, which is `.short`, and the
            // sidebar left as you typed. This view can't grow past the window, so unlike
            // `onWindowLayoutChange` it can be measured from behind, and `content` isn't wrapped.
            PocketColor.background
                .onGeometryChange(for: WindowLayout.self) {
                    WindowLayout(width: $0.size.width, height: $0.size.height)
                } action: {
                    root.windowBecame($0)
                }
                .ignoresSafeArea()
        }
    }

    private var over: some View {
        ZStack(alignment: .leading) {
            // Tap outside to close. VoiceOver has the sidebar's own button, and the escape gesture.
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture { root.closeSidebarIfOver() }
                .accessibilityHidden(true)
                .transition(.opacity)
            sidebar
                .accessibilityAddTraits(.isModal)
                .accessibilityAction(.escape) { root.closeSidebarIfOver() }
                .transition(.move(edge: .leading))
        }
    }
}
