import Foundation

/// **When the sidebar shows** (ADR 0382 D3), as a pure rule over the window's layout and what the person did.
///
/// - At `.sidebar` it stands beside the screen until its button closes it. A screen that needs the room, the
///   song player or a run, hides it while it's open; the button brings it back beside that screen, and
///   leaving the screen puts the sidebar back the way it was.
/// - At `.wideColumn` it is closed, and its button opens it **over** the screen. Picking a row or tapping
///   outside closes it again.
/// - At `.phone` and `.short` there is none: the phone's Home is the map.
struct SidebarVisibility: Equatable, Sendable {
    private(set) var layout: WindowLayout = .phone
    /// Closed by its button at `.sidebar`. Kept while the window is narrower, so a closed sidebar is still
    /// closed when the window is wide again.
    private var closed = false
    /// Opened by its button where it isn't there by default: over a wide column, or beside a screen that
    /// took its room.
    private var summoned = false
    /// How many open screens want the room. Counted, because one can open over another.
    private(set) var roomTakers = 0

    /// Whether this window has a sidebar at all, shown or not.
    var isAvailable: Bool { layout == .sidebar || layout == .wideColumn }

    /// Beside the screen, taking width from it.
    var isBeside: Bool { layout == .sidebar && (roomTakers > 0 ? summoned : !closed) }

    /// Over the screen, which keeps its width.
    var isOver: Bool { layout == .wideColumn && summoned }

    /// Whether a screen should draw the button that opens it. While it's over a screen the button stays
    /// under it, so the bar doesn't change as it opens.
    var needsButton: Bool { isAvailable && !isBeside }

    mutating func windowBecame(_ new: WindowLayout) {
        guard new != layout else { return }
        layout = new
        summoned = false
    }

    /// The sidebar's button, on a screen or on the sidebar itself.
    mutating func toggle() {
        guard isAvailable else { return }
        if layout == .sidebar && roomTakers == 0 { closed.toggle() } else { summoned.toggle() }
    }

    /// A row was picked, or the person tapped outside it.
    mutating func closeIfOver() {
        if isOver { summoned = false }
    }

    mutating func takeRoom() {
        roomTakers += 1
        summoned = false
    }

    mutating func giveRoom() {
        // Floored: an unbalanced release would otherwise leave every later claim one short.
        roomTakers = max(0, roomTakers - 1)
        if roomTakers == 0 { summoned = false }
    }
}
