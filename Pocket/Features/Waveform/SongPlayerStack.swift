import SwiftUI

/// The song player with its rows stacked over the loops, split by a hairline: a phone upright, and an iPad's window too
/// narrow for two columns (ADR 0042, ADR 0382 D4).
///
/// **Short of height, the waveform gives way first** (ADR 0438). The first song's guide takes what it needs, then the
/// rows, and the loops have the rest, which is never less than `loopsMinimumHeight`. The rows once took all they wanted
/// and the guide as much again, which on an iPhone SE was taller than the screen. Being centred, it lost both ends.
struct SongPlayerStack: View {
    let model: WaveformPracticeModel
    let layout: SongPlayerLayout
    /// The player's own size: what the window leaves it.
    let size: CGSize
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let room = room(for: textSize)
        VStack(spacing: 0) {
            rows(in: room)
                .padding(.horizontal, SongPlayerLayout.cockpitPadding)
                .padding(.top, 4)
                .padding(.bottom, 12)
                .layoutPriority(1)
            Rectangle()
                .fill(PocketColor.surfaceSubtle)
                .frame(height: 1)
            // Straight under the transport it's about, and outside the list, so it can't be scrolled away from it.
            if model.walkthrough != nil {
                WalkthroughCard(model: model, oneStep: !room.hasThreeSteps(withAHint: model.walkthroughHint != nil),
                                scrolls: true, largestText: room.largestTextForTheGuide)
                    .padding(.horizontal, SongPlayerLayout.cockpitPadding)
                    .padding(.top, 12)
                    .layoutPriority(2)
                    .transition(.opacity)
                    .dimsWhileEndsMove(model)
            }
            PracticeReference(model: model, hasGuide: false)
                .frame(minHeight: leavesTheLoopsARow ? SongPlayerLayout.loopsMinimumHeight : 0)
        }
    }

    /// Not with the guide over them, or while you place the 1, whose bar is up to five lines: you're not choosing a loop.
    private var leavesTheLoopsARow: Bool { model.walkthrough == nil && !model.isSettingDownbeat }

    func room(for text: DynamicTypeSize) -> CockpitRoom {
        CockpitRoom(width: size.width - 2 * SongPlayerLayout.cockpitPadding, height: size.height, text: text)
    }

    /// Everything above the loops.
    func rows(in room: CockpitRoom) -> some View {
        PracticeCockpit(model: model, waveform: layout.waveform(playerSize: size), rows: room) {
            SongPlayerHeader(model: model, saysSemitones: room.hasRoomForWords)
                .dynamicTypeSize(...room.largestText)
        }
    }
}

/// What the rows over the loops have room for (ADR 0438): how wide they are, how tall the player is, and its text.
/// `RailRoom` is the same for a phone on its side.
struct CockpitRoom: Equatable {
    /// The largest text they have room for. They went on growing once, to nearly twice as wide as a phone. A full-screen
    /// iPad has room for the largest there is, but for an 11-inch or a mini on its side, which haven't the height.
    let largestText: DynamicTypeSize
    /// A phone with its display zoomed is 320 pt wide, whatever phone it is.
    let isNarrow: Bool
    /// *Loop controls*, and not just its ⓘ, and *+2 semitones*, and not just *+2*.
    let hasRoomForWords: Bool
    /// The spaces between the ruler's times: six times, or four.
    let rulerSpaces: Int
    /// The overview strip. An iPhone SE with its display zoomed is 548 pt tall and has no room for it, and nor has an
    /// iPad's window that's little more. Nobody else is without it.
    let hasMinimap: Bool
    /// Between one row and the next: 16 pt, and 12 where the strip has only just enough room, or none.
    let spacing: CGFloat

    private let height: CGFloat
    private let text: DynamicTypeSize

    init(width: CGFloat, height: CGFloat, text: DynamicTypeSize) {
        self.height = height
        isNarrow = width < SongPlayerLayout.zoomedUnderWidth - 2 * SongPlayerLayout.cockpitPadding
        largestText = width >= 680 && height >= 900 ? .accessibility5 : isNarrow ? .xLarge : .xxxLarge
        self.text = min(text, largestText)
        // Every iPhone narrower than a 17: the largest text leaves the song's name no room beside *+2 semitones*.
        let isTight = width < 365 && self.text > .xxLarge
        hasRoomForWords = !isNarrow && !isTight
        rulerSpaces = isTight || self.text.isAccessibilitySize ? 3 : 5
        // What the rows need with the waveform at its least, a loop under them, and a loop's ends being moved.
        let needs: (strip: CGFloat, spaces: CGFloat) = self.text > .xLarge ? (635, 660) : (600, 620)
        hasMinimap = height >= needs.strip
        spacing = height >= needs.spaces ? 16 : 12
    }

    /// A phone's guide stops at *xxxLarge*, whatever its rows do, and an iPad's where they do.
    var largestTextForTheGuide: DynamicTypeSize { max(largestText, .xxxLarge) }

    /// The guide's three steps, or the one you're on, where the three would be taller than what's left under the rows with
    /// the waveform at its least. A hint on the card is a fourth thing to say.
    func hasThreeSteps(withAHint: Bool) -> Bool {
        let needs: (steps: CGFloat, hint: CGFloat) = switch text {
        case ...DynamicTypeSize.large: (675, 76)
        case .xLarge: (700, 82)
        case .xxLarge: (748, 92)
        case .xxxLarge: (778, 100)
        // An upright iPad's: 1089 pt tall on a mini, and 1150 on an 11-inch.
        case .accessibility1: (795, 110)
        case .accessibility2: (860, 120)
        case .accessibility3: (985, 104)
        case .accessibility4: (1072, 120)
        default: (1180, 230)
        }
        return height >= needs.steps + (withAHint ? needs.hint : 0)
    }
}

extension View {
    /// While you move a saved loop's ends, everything but the waveform and its bar steps back.
    func dimsWhileEndsMove(_ model: WaveformPracticeModel) -> some View {
        opacity(model.isRangeEditing ? 0.25 : 1)
            .disabled(model.isRangeEditing)
            .animation(.easeOut(duration: 0.2), value: model.isRangeEditing)
    }
}
