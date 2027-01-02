import SwiftUI

/// The right pane of a run on its own, on an iPad on its side (ADR 0382 D4): the exercise's or the loop's notes, its
/// last take and its settings. In one column they are behind the *Journal* and *Takes* bar and two rows.
///
/// **Start moves nothing here.** The takes and the settings wait where they are, dimmed, until the run is over, and
/// the notes stay open to be written on: a run is when most of them are owed (ADR 0142). Paused, the run's staircase
/// takes the dimmed cards' place.
struct RunSidePane<Settings: View>: View {
    let panes: RunPanes
    let entries: [JournalEntry]
    let takes: [Recording]
    /// The run is playing or paused.
    let isRunning: Bool
    /// The run's staircase while it's paused.
    let chart: RunChart?
    let playback: TakePlayback
    let actions: RunSideActions
    /// The run's settings, as rows, and *Save changes* while there are any.
    @ViewBuilder let settings: Settings

    var body: some View {
        // As tall as the window, with the spare height going to the notes. In a short window, or with larger text,
        // the cards can need more than that, and scroll.
        ViewThatFits(in: .vertical) {
            cards(notes: .fitting)
            ScrollView { cards(notes: .latest) }.scrollsPastItsButtons()
        }
        .frame(width: panes.sideWidth)
        .padding(.top, RunPanes.margin)
        .padding(.trailing, RunPanes.margin)
        .padding(.bottom, RunPanes.sideBottom)
    }

    private func cards(notes: RunJournalCard.Notes) -> some View {
        VStack(spacing: RunPanes.sideSpacing) {
            RunJournalCard(entries: entries, notes: notes, onNote: actions.writeNote, onOpen: actions.openJournal)
            if let chart {
                // As tall as the cards it stands in for, or as itself: a loop, with no Backing, has the shorter
                // cards. The notes give up the difference.
                ZStack {
                    lowerCards.hidden()
                    RunChartCard(chart: chart, barHeight: panes.sideStairsHeight)
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                lowerCards
            }
        }
    }

    private var lowerCards: some View {
        VStack(spacing: RunPanes.sideSpacing) {
            RunTakesCard(takes: takes, playback: playback, onOpen: actions.openTakes)
            VStack(spacing: 0) { settings }
                .padding(.horizontal, RunPanes.sideCardPadding)
                .padding(.vertical, RunSideCardStyle.inset / 2)
                .runSideCard()
        }
        .disabled(isRunning)
    }
}

/// What the right pane's journal and takes open, each on the run screen's own sheet.
struct RunSideActions {
    let writeNote: () -> Void
    let openJournal: () -> Void
    let openTakes: () -> Void
}

/// **Journal**: a field to write a note, and the latest notes, as many as there is room for. Each opens the whole
/// journal.
struct RunJournalCard: View {
    /// Which notes the card shows.
    enum Notes {
        /// As many whole notes as the card's height holds, up to `most`: it takes what the other cards leave.
        case fitting
        /// The latest few, at their own height, where the cards scroll.
        case latest

        static let most = 5
        static let few = 3
    }

    /// Newest first.
    let entries: [JournalEntry]
    let notes: Notes
    let onNote: () -> Void
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RunSideHeading(title: "Journal", itemCount: entries.count, onOpen: onOpen)
            writeField
            switch notes {
            case .fitting:
                fitting
                    .padding(.top, 18)
                    .frame(minHeight: 0, idealHeight: 0, maxHeight: .infinity, alignment: .topLeading)
            case .latest:
                list(Notes.few).padding(.top, 18)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, RunPanes.sideCardPadding)
        .padding(.top, RunSideCardStyle.inset)
        .padding(.bottom, RunPanes.sideCardPadding)
        .runSideCard()
    }

    /// Opens the quick note, over a run as over anything else (ADR 0142). It is the pencil of the one-column
    /// screen's bar, so it says the same to VoiceOver.
    private var writeField: some View {
        Button(action: onNote) {
            HStack(spacing: 10) {
                Image(systemName: "square.and.pencil")
                    .foregroundStyle(PocketColor.journal)
                Text("Write a note")
                    .foregroundStyle(PocketColor.textSecondary)
                Spacer(minLength: 0)
            }
            .font(.futura(.body))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 14).fill(PocketColor.surfaceStandard))
            .contentShape(Rectangle())
        }
        .buttonStyle(.inSheet(RunCardButtonStyle()))
        .accessibilityLabel("Write a quick journal note")
        .accessibilityInputLabels(["Write a note"])
    }

    /// The most notes that fit whole. Nothing when not one does: a note cut through the middle says less.
    private var fitting: some View {
        let most = max(1, min(entries.count, Notes.most))
        return ViewThatFits(in: .vertical) {
            ForEach(Array(stride(from: most, through: 1, by: -1)), id: \.self) { list($0) }
            Color.clear.frame(height: 0)
        }
    }

    @ViewBuilder private func list(_ count: Int) -> some View {
        if entries.isEmpty {
            Text("No notes yet. A note remembers the tempo you were at.")
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(entries.prefix(count).enumerated()), id: \.element.uid) { index, entry in
                    if index > 0 { RunCardDivider() }
                    Button(action: onOpen) { RunSideNote(entry: entry) }
                        .buttonStyle(.inSheet(RunCardButtonStyle()))
                }
            }
        }
    }
}

/// One note in the pane: its kind and day, its first lines, and the tempo it remembers.
private struct RunSideNote: View {
    let entry: JournalEntry

    private var tint: Color { KindChip.tint(for: entry.kind) }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            JournalKindRail(tint: tint)
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    // The glyph and the word, as the Journal's rows have them (ADR 0207 D1).
                    Text(entry.kind.emoji)
                        .font(.futura(.footnote))
                        .accessibilityHidden(true)
                    Text(entry.kind.label)
                        .font(.futura(.subheadline, weight: .semibold))
                        .foregroundStyle(tint)
                    Spacer(minLength: 8)
                    Text(ShortDay.label(entry.createdAt))
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                Text(entry.text)
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                JournalSnapshotLine(entry: entry, textStyle: .footnote)
            }
        }
        // The rail is as tall as the words beside it, not as the room the notes have.
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the journal")
    }
}
