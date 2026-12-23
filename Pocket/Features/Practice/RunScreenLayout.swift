import Foundation

/// How a run screen uses an iPad's room (ADR 0382 D4): a drill's (`ExerciseRunView`) and a loop's
/// (`LoopRunView`), on their own or as a block of the routine player.
///
/// **The step chart keeps its proportions.** The staircase (`RoutineStairs`) plans a run while it's stopped
/// and says how far it got while it's paused (ADR 0371 D1). On a phone its bars are 96 pt tall, about a
/// quarter of their width. Across an iPad at that height they were a strip: 1162 pt by 96 on an 11-inch on
/// its side. So on a wider screen they grow with their width, at the iPhone 17's proportion, up to a cap and
/// a share of the screen's height, and only into room the screen has spare: what's above and under them, a
/// drill's board, Practice Settings, a loop's note, the Journal and Takes bar, stays above the transport.
///
/// **From the screen's own size, not the window's** (D2). The sidebar can come back beside a run, which
/// takes the screen from 1194 pt to 924 on an 11-inch on its side, and the chart follows.
///
/// **On an iPhone it is the screen as it was.** A phone upright is narrower than D2's wide column (700 pt), and on its
/// side, which only a run opened from the song player can be (ADR 0042), it's short: the bars are 96 pt either way.
///
/// Pure (Foundation only) so the rule is unit-tested: `RunScreenLayoutTests`.
enum RunScreenLayout: Equatable, Sendable {
    /// Narrower than D2's wide column, or short: the phone's run screen.
    case phone
    /// From D2's wide column: the phone's column, with the step chart in proportion to its width.
    case wide
    /// Wide, and wider than it is tall: the drill, and beside it what goes with the run (`RunPanes`). An iPad on
    /// its side. A 13-inch upright is as wide (1032 pt), but its height goes further in one column.
    case panes

    /// D2's layouts, read on the screen's own size: `.phone` and `.short` are the phone's.
    ///
    /// `bottomInset` is what the size leaves out at the bottom: the home indicator, or the keyboard while it's up.
    /// It is added back, since the keyboard doesn't change a layout (D2): without it, a note typed on a 13-inch
    /// upright would make the screen wider than it is tall and put it in two panes under the player's hands.
    init(screen size: CGSize, bottomInset: CGFloat = 0) {
        let height = size.height + bottomInset
        switch WindowLayout(width: size.width, height: height) {
        case .phone, .short: self = .phone
        case .wideColumn, .sidebar:
            self = size.width >= RunPanes.fromWidth && size.width > height ? .panes : .wide
        }
    }

    /// The bars' height on a phone, which `RoutineStairs` has always drawn, and the least they get anywhere.
    static let phoneStairsHeight: CGFloat = 96

    /// Width to height: the iPhone 17's chart, 354 pt across (its 402 pt less the screen's padding) and 96 tall.
    /// The first canvas drew the same shape across an 11-inch iPad, 300 pt tall at about 1120 pt.
    static let stairsAspect: CGFloat = 354.0 / 96.0

    /// The tallest the bars grow: the first canvas's 300 pt, which is the song player's waveform cap too.
    static let stairsHeightCap: CGFloat = 300

    /// The most of the screen's height the bars take. Stopped, the screen also holds Practice Settings,
    /// Backing and the Journal and Takes bar, and sometimes the drill's board; paused, the tempo and the board.
    /// The song player's stacked waveform takes the same share.
    static let stairsHeightShare: CGFloat = 0.3

    /// The run screens' padding each side.
    static let screenPadding: CGFloat = 24

    /// The bars' height on a screen this size: the phone's 96 pt, or in proportion to the chart's width (the
    /// screen less its padding, or the drill's pane), held under the cap, the share of the screen's height and
    /// `room`, and never under 96.
    ///
    /// `room` is what the screen has left for the bars above its transport once everything else it shows has
    /// its height: a drill's board, a loop's note, the Journal and Takes bar. On an iPad on its side those
    /// can leave less than the share, and the bars take only what's left, down to the phone's 96, under
    /// which the screen scrolls as it always has.
    func stairsHeight(screen size: CGSize, room: CGFloat = .infinity) -> CGFloat {
        switch self {
        case .phone:
            return Self.phoneStairsHeight
        case .wide:
            return Self.proportionalStairs(width: size.width - 2 * Self.screenPadding, screen: size, room: room)
        case .panes:
            let width = RunPanes.drillWidth(screenWidth: size.width)
            return Self.proportionalStairs(width: width, screen: size, room: room)
        }
    }

    private static func proportionalStairs(width: CGFloat, screen size: CGSize, room: CGFloat) -> CGFloat {
        let ceiling = min(stairsHeightCap, size.height * stairsHeightShare, room)
        return min(width / stairsAspect, ceiling).clamped(to: phoneStairsHeight...stairsHeightCap)
    }

    /// The room for the bars: the height the screen shows between its navigation bar and its transport, less
    /// the height of everything else in it. `content` is the screen's content laid out with bars `bars` tall,
    /// so what it says doesn't move when they do: the bars never grow into room they made themselves.
    static func stairsRoom(shown viewport: CGFloat, content: CGFloat, bars: CGFloat) -> CGFloat {
        viewport - (content - bars)
    }
}
