import SwiftUI

/// One **take** on the aggregated Journal feed — a play/pause toggle, its owner caption, duration and
/// time. Plays through the shared `RecordingPlayer` (one at a time). Read-only bar the play control,
/// which is the exception the Journal space makes for takes: playing one *is* their nature.
///
/// Lifted out of `JournalTabView` when that file took on the session-entry work (ADR 0143) and ran up
/// against the 400-line cap. It is a row, like its sibling `JournalEntryRow` — which has always lived
/// in its own file.
struct JournalTakeRow: View {
    let take: Recording
    let ownerLabel: String?
    /// Open the take's owner (ADR 0142); `nil` for a song-owned take, which has no run screen.
    let onOpenOwner: (() -> Void)?
    let isPlaying: Bool
    let onToggle: () -> Void
    /// Open the take's own screen — scrub, trim, note (ADR 0174). Scoped to the **title line** only:
    /// this row already spends its second line on the owner caption, which is its own link, and a
    /// whole-row tap target would sit on top of it.
    let onOpen: () -> Void
    /// The count that ends the caption line when the take's unit has more than one row (ADR 0286).
    var thread: JournalThreadLink?
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            // Gold, not a kind tint: a take has no `EntryKind`. Same rail, same position, so the
            // two row types read as siblings in one feed (ADR 0100).
            JournalKindRail(tint: PocketColor.journal)
            if textSize.isAccessibilitySize {
                // Only the name stands beside the button. What's under it has the whole row: *12 entries* ran off the screen, and
                // *12:00 PM* was cut (ADR 0440 D7).
                VStack(alignment: .leading, spacing: 3) {
                    openButton.overlay(alignment: .topLeading) { playButton.accessibilitySortPriority(1) }
                    context
                }
            } else {
                playButton
                VStack(alignment: .leading, spacing: 3) { openButton; context }
            }
        }
        .padding(.vertical, 6)
    }

    private var playButton: some View {
        Button(action: onToggle) { playSymbol }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? "Pause take" : "Play take")
    }

    private var playSymbol: some View {
        Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
            .font(.futura(.title))
            .foregroundStyle(PocketColor.journal)
            .roomToTouch()
    }

    private var openButton: some View {
        Button(action: onOpen) {
            heading.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the take")
        .accessibilityIdentifier(UITestHooks.takeRowOpen)
    }

    @ViewBuilder private var context: some View {
        if let ownerLabel {
            JournalOwnerCaption(label: ownerLabel, onOpen: onOpenOwner, thread: thread)
        }
        // The click a metronome take was played to (ADR 0287), in the line a metronome note
        // uses for the same snapshot.
        if let sitting = take.metronomeContext {
            Text(sitting.summary)
                .font(.pocketMono(.caption))
                .foregroundStyle(PocketColor.textSecondary)
        }
    }

    /// The name, how long it is and when it was made, on one line. At the accessibility text sizes the name has a line of its
    /// own, or as many as it needs: sharing one, it was down to *Ta…* and *0:47* was broken in two (ADR 0440 D7).
    @ViewBuilder private var heading: some View {
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .top, spacing: 10) {
                    playSymbol.hidden()     // the button's own room, which stands over this
                    name.multilineTextAlignment(.leading)
                }
                LineEnds {
                    HStack(spacing: 8) { length }
                } trailing: {
                    HStack(spacing: 8) { madeAt }
                }
            }
        } else {
            HStack(spacing: 8) {
                name.lineLimit(1)
                length
                Spacer(minLength: 0)
                madeAt
            }
        }
    }

    /// `displayTitle` falls back to the generic word every take used to be stuck with, so an unnamed take renders exactly as it
    /// always did (ADR 0069 amendment).
    ///
    /// `.body`, matching `JournalEntryRow`'s note text: on a take the title *is* the content line, so the two rows must set
    /// their content at one size or takes read as a lesser kind of row.
    private var name: some View {
        Text(take.displayTitle)
            .font(.futura(.body))
            .foregroundStyle(PocketColor.textPrimary)
    }

    @ViewBuilder private var length: some View {
        Text(take.durationLabel)
            .font(.pocketMono(.caption))
            .foregroundStyle(PocketColor.textSecondary)
        if take.hasWriting {
            Image(systemName: "text.alignleft")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityLabel("Has notes")
        }
    }

    /// Same position and same reasoning as `JournalEntryRow`'s (ADR 0190 D3): one feed, so the mark must read identically on
    /// either kind of row.
    @ViewBuilder private var madeAt: some View {
        if take.isPinned { PinnedGlyph() }
        Text(take.createdAt.formatted(date: .omitted, time: .shortened))
            .font(.pocketMono(.caption))
            .foregroundStyle(PocketColor.textSecondary)
    }
}
