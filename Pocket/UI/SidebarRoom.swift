import SwiftUI

// What a screen in Home's stack says to the sidebar (ADR 0382 D3): I'm one of its rows; I need the room;
// I'm holding work; your Metronome mustn't open over my sound. All of them do nothing on a phone, and
// nothing in a sheet or a cover, which the sidebar is behind.

extension View {
    /// One of the sidebar's own screens. Where there's a sidebar there is no Back, since Home is a row in it,
    /// and while it's hidden its button leads the bar. On a phone, Back as ever.
    func sidebarPlace(_ root: RootNavigation) -> some View {
        navigationBarBackButtonHidden(root.sidebar.isAvailable)
            .toolbar {
                if root.sidebar.needsButton {
                    ToolbarItem(placement: .topBarLeading) { SidebarButton(root: root) }
                }
            }
    }

    /// The song player or a run: the sidebar steps aside while it's open, and its button brings it back.
    /// `inBar: false` for a screen that hides the navigation bar and places `SidebarRoomButton` itself.
    func takesSidebarRoom(inBar: Bool = true) -> some View {
        modifier(TakesSidebarRoom(inBar: inBar))
    }

    /// The sidebar's Metronome opens over this screen, which doesn't disappear under it. For a sound or a
    /// microphone the lock screen can't pause (`NowPlayingHub` pauses the rest).
    func onMetronomeOver(_ covered: @escaping () -> Void, uncovered: @escaping () -> Void = {}) -> some View {
        modifier(OnMetronomeOver(covered: covered, uncovered: uncovered))
    }

    /// While `unsaved`, a sidebar row asks *Leave without saving?* before it leaves this screen. `onLeave`
    /// runs if the person does, for anything the screen's own Cancel would have cleared up.
    func holdsUnsavedWork(_ unsaved: Bool, losing: String, onLeave: @escaping () -> Void = {}) -> some View {
        modifier(HoldsUnsavedWork(unsaved: unsaved, losing: losing, onLeave: onLeave))
    }
}

private struct TakesSidebarRoom: ViewModifier {
    let inBar: Bool
    @Environment(RootNavigation.self) private var root: RootNavigation?
    /// The environment reaches sheets and covers too, so being given a root doesn't mean being in its stack.
    @State private var isInRootStack = false
    @State private var isShowing = false
    @State private var holdsRoom = false

    private var owner: RootNavigation? { isInRootStack ? root : nil }

    func body(content: Content) -> some View {
        content
            .environment(\.sidebarOwner, owner)
            .toolbar {
                if inBar, let owner, owner.sidebar.needsButton {
                    ToolbarItem(placement: .topBarLeading) { SidebarButton(root: owner) }
                }
            }
            .background {
                EnclosingStack { stack in
                    isInRootStack = stack != nil && stack === root?.stack
                    settle()
                }
            }
            .onAppear { isShowing = true; settle() }
            .onDisappear { isShowing = false; settle() }
    }

    /// Take the room or give it back, once each however often either signal repeats.
    private func settle() {
        let wants = isShowing && isInRootStack
        guard let root, wants != holdsRoom else { return }
        holdsRoom = wants
        if wants { root.takeRoom() } else { root.giveRoom() }
    }
}

private struct OnMetronomeOver: ViewModifier {
    let covered: () -> Void
    let uncovered: () -> Void
    @Environment(RootNavigation.self) private var root: RootNavigation?

    func body(content: Content) -> some View {
        content.onChange(of: root?.showingMetronome == true) { _, isOver in
            if isOver { covered() } else { uncovered() }
        }
    }
}

private struct HoldsUnsavedWork: ViewModifier {
    let unsaved: Bool
    let losing: String
    let onLeave: () -> Void
    @Environment(RootNavigation.self) private var root: RootNavigation?
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .onChange(of: unsaved, initial: true) { _, unsaved in
                if unsaved { root?.hold(id, losing: losing, onLeave: onLeave) } else { root?.release(id) }
            }
            .onDisappear { root?.release(id) }
    }
}

/// The sidebar's button for a screen with no navigation bar: the song player's header. Draws nothing unless
/// the screen is in Home's stack and the sidebar is hidden.
struct SidebarRoomButton: View {
    @Environment(\.sidebarOwner) private var owner

    var body: some View {
        if let owner, owner.sidebar.needsButton {
            Button(action: owner.toggleSidebar) {
                Image(systemName: "sidebar.leading")
                    .font(.futura(size: 15, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(PocketColor.surfaceStandard))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Show sidebar")
            .accessibilityIdentifier(UITestHooks.showSidebar)
        }
    }
}

private struct SidebarOwnerKey: EnvironmentKey {
    static let defaultValue: RootNavigation? = nil
}

extension EnvironmentValues {
    /// The root whose stack this screen is in, set by `takesSidebarRoom`; `nil` anywhere else.
    var sidebarOwner: RootNavigation? {
        get { self[SidebarOwnerKey.self] }
        set { self[SidebarOwnerKey.self] = newValue }
    }
}

// MARK: - The window's own buttons

extension View {
    /// Keep a bar that the app draws itself off the close, minimise and full-screen buttons iPadOS 26 puts
    /// in a window's leading corner: the sidebar's header, and the song player's, which hides the navigation
    /// bar. A navigation bar moves for them by itself. In a full-screen window there are none.
    @ViewBuilder func clearOfWindowControls() -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            containerCornerOffset(.leading, sizeToFit: true)
        } else { self }
        #else
        self
        #endif
    }
}
