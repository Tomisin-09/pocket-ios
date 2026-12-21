import Foundation

/// Which of ADR 0382's four layouts a window gets, from its size alone (D2).
///
/// **The size, never the device or the orientation.** An iPad window can be any size: beside another
/// app, in Slide Over, resized in a window of its own. From the iOS 27 SDK the app can't opt out of
/// that (Apple TN3192). The iPhone Duo's inner display is regular in both size classes. So a layout
/// chosen by `userInterfaceIdiom`, by orientation or by size class is wrong somewhere. Size class
/// can't tell a mini in portrait from a 13-inch in landscape, and `verticalSizeClass` is never compact
/// on an iPad. This type decides instead, and it is the one place the numbers live.
///
/// **On an iPhone it gives the answers the app gave before it existed.** Portrait is `.phone` and
/// landscape is `.short`, which is the split `verticalSizeClass` made there. `WindowLayoutTests`
/// pins it at every iPhone size the app supports, in both orientations.
///
/// Pure (Foundation only) so the rule is unit-tested. The SwiftUI glue that measures a window is
/// `View.onWindowLayoutChange` in `AdaptiveLayout.swift`.
enum WindowLayout: Equatable, Sendable {
    /// Under `shortBelowHeight` tall, whatever the width: the phone's landscape layout where a screen
    /// has one (the practice screen, ADR 0042), the phone layout elsewhere.
    case short
    /// Under `wideColumnFromWidth` wide: the iPhone app as it is.
    case phone
    /// From `wideColumnFromWidth` to under `sidebarFromWidth`: one column at the readable width,
    /// with the sidebar behind its button (ADR 0382 D3).
    case wideColumn
    /// From `sidebarFromWidth`: the sidebar beside the screen (ADR 0382 D3).
    case sidebar

    /// Below this height a window is `.short`. Every iPhone in landscape is under it (440 pt at most)
    /// and every iPhone in portrait is over it (667 pt at least).
    static let shortBelowHeight: CGFloat = 500

    /// From this width a window is wider than a phone: ADR 0105's readable-width cap, so a window
    /// that can't fit one readable column more than fills keeps the phone's layout.
    static let wideColumnFromWidth: CGFloat = PocketLayout.readableContentWidth

    /// From this width the sidebar stays beside the screen. A full-screen 13-inch iPad in portrait
    /// (1024 and 1032 pt) is just over it; an 11-inch in portrait (834 pt) is under it.
    static let sidebarFromWidth: CGFloat = 1000

    /// The layout for a window of this size, in points. Height is checked first: a short window is
    /// short however wide it is.
    init(width: CGFloat, height: CGFloat) {
        if height < Self.shortBelowHeight {
            self = .short
        } else if width < Self.wideColumnFromWidth {
            self = .phone
        } else if width < Self.sidebarFromWidth {
            self = .wideColumn
        } else {
            self = .sidebar
        }
    }
}
