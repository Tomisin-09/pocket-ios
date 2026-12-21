import SwiftUI

/// The iPad's **sidebar** (ADR 0382 D3): Home, the three sections of Home's map, then Settings, with the
/// green **+** and its own button in the header. `RootShell` decides where it stands; this draws it.
///
/// A row asks before it leaves unsaved work, the way that screen's own Back does (ADR 0343): the sidebar
/// is a second way out of every screen, and it would otherwise be the one that doesn't ask.
struct HomeSidebar: View {
    let root: RootNavigation
    @Environment(PlanStore.self) private var plan: PlanStore?
    @Environment(\.moonTheme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    static let width: CGFloat = 270
    /// At the accessibility text sizes, where 270 breaks *Metronome* in the middle of the word. Rows drop
    /// their icons there for the same reason.
    static let wideWidth: CGFloat = 340
    /// Between the panel and the window's edges.
    static let margin: CGFloat = 10

    var body: some View {
        VStack(spacing: 2) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    wordmark
                    row(.home)
                    ForEach(SidebarRow.sections, id: \.title) { section in
                        sectionTitle(section.title)
                        ForEach(section.rows, id: \.self) { row($0) }
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            row(.place(.settings))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(width: typeSize.isAccessibilitySize ? Self.wideWidth : Self.width)
        .background { panel.ignoresSafeArea(edges: .vertical) }
        .padding(.leading, Self.margin)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(UITestHooks.sidebar)
    }

    /// Opaque, because at a wide column it lies over the screen.
    private var panel: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(PocketColor.background)
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(PocketColor.surfaceStandard))
            .padding(.vertical, Self.margin)
    }

    private var header: some View {
        HStack {
            SidebarButton(root: root, shows: false)
            Spacer()
            LeaveButton(unsaved: root.losing != nil, losing: root.losing ?? "", leave: root.addSong) {
                AddSongDisc()
            }
            .accessibilityLabel("Add a song")
        }
        .frame(minHeight: 44)
        .clearOfWindowControls()
        // A bar's buttons, and a bar's buttons don't grow with the text.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var wordmark: some View {
        // Decoration here: the row under it says Home, and VoiceOver has the app's name already.
        Image(theme.wordmarkImage)
            .resizable()
            .scaledToFit()
            .frame(height: 26)
            .padding(.horizontal, 10)
            .padding(.top, 6)
            .padding(.bottom, 10)
            .accessibilityHidden(true)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.futura(.caption, weight: .semibold))
            .tracking(1.4)
            .foregroundStyle(PocketColor.textSecondary)
            .padding(.horizontal, 10)
            .padding(.top, 14)
            .padding(.bottom, 4)
            .accessibilityAddTraits(.isHeader)
    }

    private func row(_ row: SidebarRow) -> some View {
        let selected = root.row == row
        let locked = row == .place(.practice) && plan.showsPlanLocks
        // The Metronome is a cover over what's open, so it leaves nothing and asks nothing.
        let losing = row == .metronome ? nil : root.losing
        return LeaveButton(unsaved: losing != nil, losing: losing ?? "", leave: { root.show(row) }, label: {
            SidebarRowLabel(door: row.door, selected: selected, locked: locked)
        })
        .buttonStyle(.plain)
        .accessibilityLabel(row.door.title)
        .planLockedValue(locked)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(UITestHooks.sidebarRow(row.door.title))
    }
}

private struct SidebarRowLabel: View {
    let door: HomeDoor
    let selected: Bool
    let locked: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize {
                Image(systemName: door.icon)
                    .font(.futura(size: 14, weight: .semibold))
                    .foregroundStyle(door.tint)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(door.circleWash))
            }
            Text(door.title)
                .font(.futura(.body, weight: .medium))
                .foregroundStyle(PocketColor.textPrimary)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 4)
            if locked { PlanLockBadge() }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(minHeight: 44)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(selected ? PocketColor.surfaceStandard : .clear)
        }
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .hoverEffect(.highlight)
    }
}

/// Opens or closes the sidebar. On a screen's bar it opens it; on the sidebar it closes it.
struct SidebarButton: View {
    let root: RootNavigation
    /// Whether it brings the sidebar in, which is also what VoiceOver is told.
    var shows = true

    var body: some View {
        Button(action: root.toggleSidebar) {
            Image(systemName: "sidebar.leading")
                .font(.futura(size: 17, weight: .medium))
                .foregroundStyle(PocketColor.textSecondary)
                // The bar sizes its own buttons; on the sidebar there's no bar to do it.
                .frame(minWidth: shows ? nil : 40, minHeight: shows ? nil : 40)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(shows ? "Show sidebar" : "Hide sidebar")
        .accessibilityIdentifier(shows ? UITestHooks.showSidebar : UITestHooks.hideSidebar)
    }
}

/// The green disc behind both **+** buttons, Home's and the sidebar's: dark plus on the live green, as the
/// app draws every filled control.
struct AddSongDisc: View {
    var body: some View {
        Image(systemName: "plus")
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(PocketColor.background)
            .frame(width: 34, height: 34)
            .background(Circle().fill(PocketColor.active))
    }
}
