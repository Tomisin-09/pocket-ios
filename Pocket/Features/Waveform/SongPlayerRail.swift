import SwiftUI

/// The song player on a phone on its side, and in an iPad window as short (ADR 0042). The waveform has the full
/// width, and the loops, markers and snags slide in from the right. They're shut to begin with, so the waveform
/// keeps the width until they're wanted.
///
/// There's width to spare here and no height, so what can stand beside something does (ADR 0437): see
/// `PracticeCockpit`.
struct SongPlayerRail: View {
    @Bindable var model: WaveformPracticeModel
    /// The player's own size: what the window leaves it.
    let size: CGSize
    /// It goes when the phone is turned upright, so a drawer left open is shut the next time.
    @State private var drawerOpen = false
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var room: RailRoom { RailRoom(size: size, text: textSize) }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            PracticeCockpit(model: model, waveform: .fills, room: room) { header }
                .padding(.horizontal, SongPlayerLayout.cockpitPadding)
                .padding(.vertical, 8)

            if drawerOpen {
                // Tap outside the drawer to shut it.
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture { drawerOpen = false }
                    .transition(.opacity)
                PracticeReference(model: model, compact: true)
                    .frame(width: 320)
                    .frame(maxHeight: .infinity)
                    .background(PocketColor.background)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(PocketColor.surfaceSubtle).frame(width: 1)
                    }
                    .transition(.move(edge: .trailing))
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: drawerOpen)
        // Moving a loop's ends starts from its row in the drawer, and A and B are on the waveform it covers (ADR 0438).
        .onChange(of: model.isRangeEditing) { _, isMoving in
            if isMoving { drawerOpen = false }
        }
    }

    // MARK: - The top bar

    /// Back, the song, what the screen's doing, and the drawer's button. Short of width, the words *semitones* and
    /// *Loop controls* go first, and then the end of the song's name.
    private var header: some View {
        HStack(spacing: 12) {
            Group {
                SongPlayerBackButton()
                SidebarRoomButton()
            }
            .dynamicTypeSize(...room.largestText)
            ViewThatFits(in: .horizontal) {
                songAndStatus(saysLoopControls: true)
                songAndStatus(saysLoopControls: false)
            }
            drawerButton
                .dynamicTypeSize(...room.largestText)
        }
        .clearOfWindowControls()
    }

    private func songAndStatus(saysLoopControls: Bool) -> some View {
        HStack(spacing: 12) {
            if !statusNeedsTheRow {
                title
                if model.song.heardShift != 0 {
                    SongShiftChip(shift: model.song.heardShift, isShort: !room.saysSemitones) {
                        model.showingSongEdit = true
                    }
                    .fixedSize()
                    .dynamicTypeSize(...room.largestText)
                }
            }
            Spacer(minLength: 0)
                .layoutPriority(-1)     // or it takes half of what the name could have
            if room.statusIsInHeader {
                PracticeStatusLine(model: model, room: room, saysLoopControls: saysLoopControls)
                    .layoutPriority(1)
            }
        }
    }

    /// Placing the 1 has the most to say, and so has moving a loop's ends, with the loop's own name. You know which song
    /// you're in.
    private var statusNeedsTheRow: Bool {
        room.statusIsInHeader && (model.isSettingDownbeat || model.isRangeEditing)
    }

    /// Held for the song's details, as on the strip upright.
    private var title: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(model.song.title)
                .font(.futura(.headline))
                .foregroundStyle(PocketColor.textPrimary)
            if room.hasArtist {
                Text(model.song.artist)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
        .lineLimit(1)
        .dynamicTypeSize(...room.largestText)
        .contentShape(Rectangle())
        .onLongPressGesture(minimumDuration: 0.4) {
            haptic(.medium)
            model.holdTitle()
        }
        .gestureHintTarget(.songTitle)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Opens the song’s details")
        .accessibilityAction { model.holdTitle() }
    }

    private var drawerButton: some View {
        Button { drawerOpen.toggle() } label: {
            Image(systemName: "line.3.horizontal")
                .font(.futura(size: 17, weight: .semibold))
                .foregroundStyle(drawerOpen ? PocketColor.background : PocketColor.textPrimary)
                .frame(width: 32, height: 32)
                .background(Circle().fill(drawerOpen ? PocketColor.textPrimary : PocketColor.surfaceStandard))
                .roomToTouch()
        }
        .buttonStyle(.plain)
        .symbolButton("Loops and markers", "line.3.horizontal")
        .accessibilityValue(drawerOpen ? "Open" : "Closed")
    }
}

/// What a phone on its side has room for (ADR 0437), from the player's own size and its text. An iPhone 17 leaves it
/// 750 by 382 pt, the shortest (a mini) 354. With the display zoomed it's 568 by 320, or 597 by 303.
struct RailRoom: Equatable {
    /// *Follow* and *Grid* beside the song's name, for want of height. An iPad's short window has the height for a row of
    /// their own, 460 pt at the least, and can be too narrow for anything else: 375.
    let statusIsInHeader: Bool
    /// The largest text its rows have room for. Past it the waveform would be a line.
    let largestText: DynamicTypeSize
    /// And while the 1 is being placed, which has a sentence and up to five buttons to get on one row.
    let largestTextForTheOne: DynamicTypeSize
    /// *+2 semitones* beside the song's name, and not just *+2*.
    let saysSemitones: Bool
    /// The minimap stays while the waveform's own bars are taller than the minimap's with a loop playing, when the speed
    /// bar has a row more. So it doesn't come and go as a loop starts and stops.
    let hasMinimap: Bool
    /// The artist, under the song's name.
    let hasArtist: Bool
    /// How wide the first song's guide is beside the waveform, which keeps about the width it has upright.
    let guideWidth: CGFloat
    /// The time ruler's six times beside the guide. A window narrower than any phone on its side has room for the first
    /// and the last, and six broke into letters.
    let hasSixTimesBesideTheGuide: Bool

    init(size: CGSize, text: DynamicTypeSize) {
        statusIsInHeader = size.height < 440
        let isNarrow = size.width < 640
        largestText = isNarrow ? .xLarge : .xxxLarge
        largestTextForTheOne = isNarrow ? .large : .xLarge
        saysSemitones = !isNarrow && text <= .large
        hasMinimap = size.height >= (text > .large ? 400 : 360)
        hasArtist = size.height >= 340
        guideWidth = (size.width * 0.44).clamped(to: 220...340)
        hasSixTimesBesideTheGuide = size.width >= 560
    }
}
