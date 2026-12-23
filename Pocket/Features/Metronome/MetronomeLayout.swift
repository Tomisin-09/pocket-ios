import CoreGraphics

/// How the metronome uses the room it has, from its own size (ADR 0382 D4).
///
/// On a phone, setting up and playing are two screens (ADR 0363 D1): a phone has room for the band's tiles or for
/// the chord card, not both. An iPad has room for all of it, so from D2's wide column there's one screen, stopped
/// and playing alike, and **Start and Pause move nothing**.
///
/// **Its own size, not the window's.** The sidebar stands beside it, so an 11-inch iPad on its side gives it 914 pt
/// of 1194, or all of them with the sidebar hidden.
///
/// Pure (CoreGraphics only) so the rule is unit-tested: `MetronomeLayoutTests`.
enum MetronomeLayout: Equatable, Sendable {
    /// Narrower than D2's wide column, or short: the phone's two screens.
    case phone
    /// From D2's wide column: the tempo over the chord card, the band and the ramp, in one column at the readable
    /// width. Any iPad upright.
    case stacked
    /// From `columnsFromWidth`, on a screen wider than it is tall: the tempo on the left, over the buttons, and the
    /// chord card, the band and the ramp beside it.
    case columns

    /// What the tempo between its steppers and the band need between them. Less than the song player's and a run's
    /// 900 pt, so that a mini on its side has both beside its sidebar (853 pt).
    static let columnsFromWidth: CGFloat = 820

    /// `bottomInset` is what the size leaves out at the bottom: the home indicator, or the keyboard while it's up.
    /// It's added back, since the keyboard doesn't change a layout (D2). At the accessibility text sizes there's one
    /// column, as a run has: a second is too narrow for their words.
    init(size: CGSize, bottomInset: CGFloat = 0, largeText: Bool = false) {
        let height = size.height + bottomInset
        switch WindowLayout(width: size.width, height: height) {
        case .phone, .short: self = .phone
        case .wideColumn, .sidebar:
            let hasRoom = size.width >= Self.columnsFromWidth && size.width > height
            self = hasRoom && !largeText ? .columns : .stacked
        }
    }

    /// The right column's width: the song player's loops column, 34% of the screen from 360 to 420 pt.
    static func sideWidth(of width: CGFloat) -> CGFloat { SongPlayerLayout.listWidth(playerWidth: width) }

    /// Tiles across in the band: a phone's two beside the tempo, and all four in the wide column while their words
    /// fit it.
    func bandColumns(largeText: Bool = false) -> Int { self == .stacked && !largeText ? 4 : 2 }

    /// The buttons and the room round them. The tempo stands in the middle of what's over this, and not of what's
    /// over the buttons as they are, which gain a line when a take is armed or saved: it would move with them.
    static let transportHeight: CGFloat = 92
}
