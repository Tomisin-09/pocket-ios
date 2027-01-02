import SwiftUI

// What a screen says to the root (ADR 0382 D3): I'm one of the sidebar's rows; I need the room; I'm holding work.
// The first two do nothing on a phone, and nothing in a sheet or a cover, which the sidebar is behind. The third
// counts everywhere: a tapped reminder leaves any screen (ADR 0387).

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

    /// While `unsaved`, a sidebar row or a tapped reminder asks *Leave without saving?* before it leaves this
    /// screen. `onLeave` runs if the person does, for anything the screen's own Cancel would have cleared up.
    func holdsUnsavedWork(_ unsaved: Bool, losing: String, in routineUID: UUID? = nil,
                          onLeave: @escaping () -> Void = {}) -> some View {
        asksBeforeLeaving(unsaved ? .unsaved(losing) : nil, in: routineUID, onLeave: onLeave)
    }

    /// The same, for something that isn't work to save and asks in words of its own: a routine being played. `nil`
    /// asks nothing, but a routine's own screen says which it is for as long as it's up, whatever it asks.
    func asksBeforeLeaving(_ question: LeaveQuestion?, in routineUID: UUID? = nil,
                           onLeave: @escaping () -> Void = {}) -> some View {
        modifier(AsksBeforeLeaving(question: question, routineUID: routineUID, onLeave: onLeave))
    }

    /// A sheet that keeps its work only on *Save* or *Done*. With some in it, a swipe can't close it (ADR 0343)
    /// and a tapped reminder asks before it does (ADR 0387). Its *Cancel* asks for itself (`LeaveButton`).
    ///
    /// The swipe holds for a page open inside it as well (ADR 0400 D1), so a sheet with nothing of its own to lose says
    /// `sheetHoldsWork()` when its pages might have. A page can't hold it for itself: where two views in a sheet say
    /// whether it can be swiped away, SwiftUI takes the outer one's word.
    ///
    /// **Outside the sheet's own `NavigationStack`, never on the page in it**: a page that has another pushed over
    /// it has disappeared, and what it held goes with it.
    func sheetHoldsWork(_ unsaved: Bool = false, losing: String = LeaveWarning.changes) -> some View {
        modifier(SheetHoldsWork(unsaved: unsaved, losing: losing))
    }

    /// Around a routine's blocks: a sheet with work in it, opened over one, says which routine waits for it (ADR 0400
    /// D4). A block isn't in a sheet itself, even when the player was opened from one.
    func playsRoutine(_ routineUID: UUID) -> some View {
        environment(\.routinePlaying, routineUID).environment(\.enclosingSheet, nil)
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

private struct AsksBeforeLeaving: ViewModifier {
    let question: LeaveQuestion?
    let routineUID: UUID?
    let onLeave: () -> Void
    @Environment(RootNavigation.self) private var root: RootNavigation?
    @Environment(\.routinePlaying) private var routinePlaying
    @Environment(\.enclosingSheet) private var enclosingSheet
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            // Every time it appears, not only the first: a page pushed over this one lets go of it, and Back brings
            // it here again with nothing changed.
            .onAppear { hold(question) }
            .onChange(of: question) { _, question in hold(question) }
            .onDisappear { root?.release(id) }
    }

    private func hold(_ question: LeaveQuestion?) {
        guard question != nil || routineUID != nil else { root?.release(id); return }
        // A routine waits only for a sheet. A block that held something itself would be what it was waiting for, for good.
        let sheet = enclosingSheet.map { RootNavigation.Sheet(id: $0, playing: routinePlaying) }
        root?.hold(id, asking: question, in: routineUID, inside: sheet, onLeave: onLeave)
    }
}

private struct SheetHoldsWork: ViewModifier {
    let unsaved: Bool
    let losing: String
    @Environment(RootNavigation.self) private var root: RootNavigation?
    @State private var sheet = UUID()

    func body(content: Content) -> some View {
        content
            .interactiveDismissDisabled(unsaved || root?.isWorking(inSheet: sheet) == true)
            .holdsUnsavedWork(unsaved, losing: losing)
            .environment(\.enclosingSheet, sheet)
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
                    .roomToTouch()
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

private struct RoutinePlayingKey: EnvironmentKey {
    static let defaultValue: UUID? = nil
}

private struct EnclosingSheetKey: EnvironmentKey {
    static let defaultValue: UUID? = nil
}

extension EnvironmentValues {
    /// The root whose stack this screen is in, set by `takesSidebarRoom`; `nil` anywhere else.
    var sidebarOwner: RootNavigation? {
        get { self[SidebarOwnerKey.self] }
        set { self[SidebarOwnerKey.self] = newValue }
    }

    /// The routine being played, for its blocks and what they open; `nil` anywhere else. Set by `playsRoutine`.
    var routinePlaying: UUID? {
        get { self[RoutinePlayingKey.self] }
        set { self[RoutinePlayingKey.self] = newValue }
    }

    /// The sheet this is, or is a page of, when it's one that can hold work; `nil` anywhere else. Set by `sheetHoldsWork`.
    var enclosingSheet: UUID? {
        get { self[EnclosingSheetKey.self] }
        set { self[EnclosingSheetKey.self] = newValue }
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
