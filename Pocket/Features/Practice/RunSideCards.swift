import SwiftUI

// The cards in a run's right pane, on an iPad on its side (ADR 0382 D4): what they look like, their headings, and
// the last take's. `RunSidePane` lays them out, and `RoutineSetList` draws its own on the same ground.

/// The right pane's measurements, for its cards and what stands in them.
enum RunSideCardStyle {
    static let radius: CGFloat = 20
    /// A card's heading, and a row that opens something.
    static let heading: CGFloat = 48
    static let row: CGFloat = 60
    /// Over and under a card's content.
    static let inset: CGFloat = 6
}

extension View {
    /// The ground of a card in the right pane, as the shape's card on the left has.
    func runSideCard() -> some View {
        background(RoundedRectangle(cornerRadius: RunSideCardStyle.radius).fill(PocketColor.surfaceSubtle))
    }
}

/// A button in a card that says itself whether it's on, by its colours and its chevron. `.plain` would fade it a
/// second time while it's off.
struct RunCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// The hairline between two things in a card.
struct RunCardDivider: View {
    var body: some View {
        Rectangle().fill(PocketColor.surfaceBorder).frame(height: 1).accessibilityHidden(true)
    }
}

/// A card's heading: its name, how many it holds, and a chevron, opening the whole list in its sheet. Read as the
/// *Journal* and *Takes* bar reads in one column (`PracticeReviewBar`).
struct RunSideHeading: View {
    let title: String
    let itemCount: Int
    let onOpen: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.futura(.title3, weight: .bold))
                    .foregroundStyle(isEnabled ? PocketColor.textPrimary : PocketColor.textSecondary)
                Spacer(minLength: 8)
                if itemCount > 0 {
                    Text("\(itemCount)")
                        .font(.futura(.callout))
                        .monospacedDigit()
                        .foregroundStyle(PocketColor.textSecondary)
                }
                if isEnabled {
                    Image(systemName: "chevron.right")
                        .font(.futura(.subheadline, weight: .semibold))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            .frame(minHeight: RunSideCardStyle.heading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.inSheet(RunCardButtonStyle()))
        .accessibilityLabel(itemCount > 0 ? "\(title), \(itemCount)" : title)
    }
}

/// Plays a take from a run screen's right pane. The player behind it claims the lock screen and listens for calls,
/// so it is made the first time a take is played: most runs never play one.
@MainActor
@Observable
final class TakePlayback {
    private var player: RecordingPlayer?

    func isPlaying(_ take: Recording) -> Bool { player?.isPlaying(take.fileName) ?? false }

    /// Whether a take is playing, whichever it is.
    var isPlaying: Bool { player?.isRunning ?? false }

    /// Play the take from its start, or stop it, as its row in the Takes sheet does.
    func toggle(_ take: Recording) {
        let player = player ?? RecordingPlayer()
        self.player = player
        player.toggle(take.fileName, label: take.lockScreenLabel)
    }

    /// Before a run starts, a sheet that can play something opens, or the screen closes.
    func stop() { player?.stop() }
}

/// **Takes**: the last take recorded with this exercise or loop, to play back before the next run. The rest are in
/// the Takes sheet, under the heading.
struct RunTakesCard: View {
    let takes: [Recording]
    let playback: TakePlayback
    let onOpen: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RunSideHeading(title: "Takes", itemCount: takes.count, onOpen: onOpen)
            Group {
                if let take = takes.first {
                    latest(take)
                } else {
                    Text("No takes yet. The button beside Start records your next run.")
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(minHeight: Self.playSize)
            .padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, RunPanes.sideCardPadding)
        .padding(.vertical, RunSideCardStyle.inset)
        .runSideCard()
    }

    private static let playSize: CGFloat = 44

    private func latest(_ take: Recording) -> some View {
        let isPlaying = playback.isPlaying(take)
        return HStack(spacing: 14) {
            Button {
                playback.toggle(take)
                haptic(.light)
            } label: {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.futura(.body))
                    .foregroundStyle(isEnabled ? PocketColor.background : PocketColor.textSecondary)
                    .frame(width: Self.playSize, height: Self.playSize)
                    .background(Circle().fill(isEnabled ? PocketColor.practice : PocketColor.surfaceStandard))
            }
            .buttonStyle(.inSheet(RunCardButtonStyle()))
            .accessibilityLabel(isPlaying ? "Pause take" : "Play take")
            VStack(alignment: .leading, spacing: 2) {
                Text(take.displayTitle)
                    .font(.futura(.body))
                    .foregroundStyle(isEnabled ? PocketColor.textPrimary : PocketColor.textSecondary)
                    .lineLimitUntilLarge(1)
                Text("\(take.durationLabel) · \(take.createdAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.pocketMono(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .lineLimitUntilLarge(1)
                    .minimumScaleFactor(0.7)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
