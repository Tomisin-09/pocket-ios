import Foundation

/// How the song player lays itself out, from the window's layout and its own size (ADR 0382 D4).
///
/// **Its own width, not the window's.** The sidebar can stand beside the player, so the same window gives the
/// player 1194 pt with the sidebar hidden and 924 pt with it shown. The player picks its columns from what it
/// has, and changes when the sidebar comes or goes (D2).
///
/// **On an iPhone it is the player as it was.** A phone's window is `.phone` upright and `.short` on its side,
/// and those are `.phone` and `.rail` here, with the 140 pt waveform and the side drawer they always had.
/// The wide layouts start at ADR 0382's wide column (700 pt), which no iPhone reaches.
///
/// Pure (Foundation only) so the rule is unit-tested: `SongPlayerLayoutTests`.
enum SongPlayerLayout: Equatable, Sendable {
    /// The window is short (D2's `.short`), or the player is (`railUnderHeight`): the phone's landscape layout, the
    /// waveform filling the height and the loops in a drawer from the side (ADR 0042).
    case rail
    /// The phone, upright: the cockpit over the loops, a waveform of 140 pt or what there's room for.
    case phone
    /// Wider than a phone but under `columnsFromWidth`: the phone's stack, with a waveform kept in proportion
    /// to its width (`waveformHeight`). An 11-inch iPad upright.
    case stacked
    /// From `columnsFromWidth`: the cockpit on the left and the loops beside it. Markers and snags go under the
    /// transport when there's room (`listsUnderTransport`), and beside it, under the loops, when there isn't.
    case columns

    /// From this width of its own the player takes two columns. An 11-inch iPad upright (834 pt) stacks: two
    /// columns there would leave the waveform about 410 pt beside a 360 pt list. On its side it has two, with
    /// the sidebar hidden (1194 pt) or shown (924 pt). A starting value, to be tuned on the device.
    static let columnsFromWidth: CGFloat = 900

    /// Under this height of its own, a player in an iPad's window has the rail. Stacked, its rows and the first of its
    /// loops need 538 pt while a loop's ends move, and 594 in the largest text they go to. A quarter of a 13-inch iPad is
    /// 516 pt tall and leaves it 472, so Back was off the top there and Play near the bottom edge (ADR 0438).
    static let railUnderHeight: CGFloat = 595

    /// A player narrower than this is on a phone with its display zoomed, 320 pt wide, whose rows are made for that
    /// (`CockpitRoom`). No iPad's window goes under 375.
    static let zoomedUnderWidth: CGFloat = 372

    init(window: WindowLayout, size: CGSize) {
        let isShort = size.height < Self.railUnderHeight && size.width >= Self.zoomedUnderWidth
        switch window {
        case .short: self = .rail
        case .phone, .wideColumn, .sidebar:
            if isShort {
                self = .rail
            } else if window == .phone {
                self = .phone
            } else {
                self = size.width < Self.columnsFromWidth ? .stacked : .columns
            }
        }
    }

    // MARK: - The list column

    /// The loops column's share of the player's width at `.columns`: the first canvas gave it 404 of 1194 pt.
    static let listShare: CGFloat = 0.34
    /// The list column never goes narrower than a phone's list (360 pt), or wider than 420 pt: past that, the
    /// waveform should get the room.
    static let listWidthRange: ClosedRange<CGFloat> = 360...420

    /// How wide the loops column is beside the cockpit, for a player this wide.
    static func listWidth(playerWidth: CGFloat) -> CGFloat {
        (playerWidth * listShare).clamped(to: listWidthRange)
    }

    // MARK: - The waveform

    /// The phone's waveform height, and the least an iPad's is in proportion to its width.
    static let phoneWaveformHeight: CGFloat = 140

    /// What a waveform gives way to, but on the rail, when the rows round it or the first song's guide need the height
    /// (ADR 0438). Of it, 40 pt are its marker and loop bands.
    static let waveformMinimum: CGFloat = 96

    /// The least the loops get under the rows: their panel's name and the first of them, at the standard text size. It's
    /// what an iPhone SE has left there with a loop on, so the waveform gives nothing up for it.
    static let loopsMinimumHeight: CGFloat = 90

    /// The least a waveform gets on the rail (ADR 0437). It was 120, and as the rows round it grew, Back and Play went off
    /// the screen. Its marker and loop bands take 40 pt. An iPhone 17 has 94 with a loop on and 128 without; only
    /// a phone with its display zoomed comes near this.
    static let railWaveformMinimum: CGFloat = 48

    /// Width to height, from the first canvas, which Tomisin picked as the one that looked proportional
    /// (2026-12-20): a 262 pt waveform in a 722 pt column, about 2.76 : 1.
    static let waveformAspect: CGFloat = 722.0 / 262.0

    /// The tallest a waveform grows, on a 13-inch iPad on its side. It stays under the second canvas's 340 pt,
    /// which drew it too tall.
    static let waveformHeightCap: CGFloat = 300

    /// At `.stacked` the cockpit sits over the list, and a tall waveform would push the list off the window.
    /// So the waveform takes at most this share of the player's height. An 11-inch iPad upright still gets
    /// its proportional height (291 pt of 1150); a wide, short window gets less.
    static let stackedHeightShare: CGFloat = 0.3

    /// The cockpit's padding each side, inside the player: the phone's 16 pt.
    static let cockpitPadding: CGFloat = 16

    /// The waveform's height for a waveform this wide: in proportion, between the phone's height and the cap.
    /// It never stretches to fill the column's spare height; at `.columns` that goes to markers and snags.
    static func waveformHeight(forWidth width: CGFloat) -> CGFloat {
        (width / waveformAspect).clamped(to: phoneWaveformHeight...waveformHeightCap)
    }

    /// The cockpit's width at `.columns`: the player less the list beside it, its hairline, and the cockpit's
    /// padding.
    static func cockpitWidth(playerWidth: CGFloat) -> CGFloat {
        playerWidth - listWidth(playerWidth: playerWidth) - 1 - 2 * cockpitPadding
    }

    /// The waveform's height in a player of this size.
    ///
    /// At `.stacked` and `.columns` the answer is the most it takes: with less height to spare it gives up the
    /// difference, down to `waveformMinimum`, before anything else on the screen is squeezed.
    func waveform(playerSize size: CGSize) -> WaveformHeight {
        switch self {
        case .rail:
            return .fills
        case .phone:
            return .between(least: Self.waveformMinimum, most: Self.phoneWaveformHeight)
        case .stacked:
            let proportional = Self.waveformHeight(forWidth: size.width - 2 * Self.cockpitPadding)
            let share = max(Self.phoneWaveformHeight, size.height * Self.stackedHeightShare)
            return .upTo(min(proportional, share))
        case .columns:
            return .upTo(Self.waveformHeight(forWidth: Self.cockpitWidth(playerWidth: size.width)))
        }
    }

    // MARK: - Markers and snags under the transport

    /// At `.columns` the transport sits straight under the overview, and markers and snags take the height
    /// under it, at least this much: a panel's name and one row. The waveform gives way to it first, as it does
    /// to anything else in a short column. Tomisin, on the iPad, 2026-12-22: the waveform keeps its proportions,
    /// so an 11-inch on its side had about 150 pt empty between the overview and a transport pinned to the
    /// bottom. It leaves 166 pt now; an iPad mini on its side leaves 95, so its waveform gives about 9.
    static let listsMinimumHeight: CGFloat = 104

    /// From this height of its own the player has markers and snags under the transport. In a shorter window
    /// they stay under the loops. The cockpit's rows besides the waveform measured about 300 pt (an iPad mini,
    /// 2026-12-22), and the player's header 43, so a 140 pt waveform and `listsMinimumHeight` need about 590:
    /// the rest is for larger text, which needs 669 while the 1 is being corrected. Every full-screen iPad on its
    /// side is taller; a mini is 700.
    static let listsUnderTransportFromHeight: CGFloat = 670

    /// Whether markers and snags sit under the transport, in a player this tall. From its height and not from
    /// what the cockpit leaves, which swings by 100 pt while the window settles, on launch and on turning, and
    /// would move the panels between the columns (measured 2026-12-22).
    static func listsUnderTransport(playerHeight: CGFloat) -> Bool {
        playerHeight >= listsUnderTransportFromHeight
    }

    /// The least width each of the two panels gets side by side. Narrower, markers go over snags.
    static let listsPanelMinimumWidth: CGFloat = 280

    /// Whether markers and snags stand side by side under the transport, in a player this wide.
    static func listsSideBySide(playerWidth: CGFloat) -> Bool {
        cockpitWidth(playerWidth: playerWidth) >= 2 * listsPanelMinimumWidth + 16
    }

    // MARK: - The song's tab under the loops

    /// How the right-hand column is shared by the loops and the song's tab under them (ADR 0386 D1).
    ///
    /// Open, the tab takes what the loops leave, and the loops take what they need up to half the column, then
    /// scroll. `tab` is the height of a tab that isn't open on anything, folded or saying *None*: it stands
    /// straight under the loops, which scroll only when there's no room for both.
    static func sideColumn(height: CGFloat, loops: CGFloat, tab: CGFloat?) -> (loops: CGFloat, tab: CGFloat) {
        guard let tab else {
            let taken = min(loops, height / 2)
            return (taken, height - taken)
        }
        return (min(loops, max(0, height - tab)), tab)
    }
}

/// How tall the song player's waveform is drawn (ADR 0382 D4). Pure, beside `SongPlayerLayout`.
enum WaveformHeight: Equatable, Sendable {
    /// Exactly this tall, as in a preview.
    case fixed(CGFloat)
    /// The phone's, upright: `most` where there's room for it, and `least` where there isn't (ADR 0438).
    case between(least: CGFloat, most: CGFloat)
    /// The short window's rail: whatever height is left, so the transport stays at the bottom (ADR 0042).
    case fills
    /// In proportion to its width, at most this tall, and down to `waveformMinimum` if the room runs out.
    case upTo(CGFloat)

    /// The least the waveform takes.
    var minimum: CGFloat {
        switch self {
        case .fixed(let height): height
        case .between(let least, _): least
        case .fills: SongPlayerLayout.railWaveformMinimum
        case .upTo: SongPlayerLayout.waveformMinimum
        }
    }

    /// Drawn in proportion to its width, which a short column may cut down.
    var isProportional: Bool {
        if case .upTo = self { return true }
        return false
    }

    /// The most the waveform takes.
    var maximum: CGFloat {
        switch self {
        case .fixed(let height): height
        case .between(_, let most): most
        case .fills: .infinity
        case .upTo(let height): height
        }
    }
}
