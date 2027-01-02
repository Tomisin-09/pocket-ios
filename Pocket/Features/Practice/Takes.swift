import SwiftData
import SwiftUI

/// Relisten to **practice takes** (ADR 0069, slice 3) — the audio counterpart to the journal. The
/// full playable list (`TakesSheet`) is reached from the compact `PracticeReviewBar`; takes are the
/// app's own AAC files, played by a shared `RecordingPlayer`. Owner-agnostic via `RecordingOwner`,
/// so the same UI serves loops, exercises, and songs.

/// The full playable Takes list — one row per take with a play/pause toggle, rename, and delete.
/// Owns the `RecordingPlayer` (one take plays at a time) and stops it on dismiss. Delete is handled
/// by the caller (`onDelete`) so the model-context write stays at the owning screen.
///
/// **Delete is a hold, not a swipe, and it is undoable** (2026-08-06). Both used to be the other way
/// round, which made this the easiest place in the app to lose a recording: a swipe is the cheapest
/// gesture in a list, and `onDelete` removes the AAC file from disk. A take has no source to
/// regenerate it from — unlike an exercise, which can be rebuilt from the same idea — so the gesture
/// now costs what the mistake does, and the deferral means the file survives until the toast does.
struct TakesSheet: View {
    let owner: RecordingOwner
    let onDelete: (Recording) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var player = RecordingPlayer()
    /// The take being named, by stable `uid` — never `persistentModelID` (ADR 0090).
    @State private var renaming: StableRef<Recording>?
    /// The take pushed onto the detail screen (ADR 0174), held the same way and for the same reason.
    @State private var opened: StableRef<Recording>?
    /// Deferred, undoable deletion, sheet-owned. The host screens are untouched: their existing
    /// `onDelete` becomes the *deferred action* rather than the immediate one.
    @State private var rowDeletion = RowDeletionCoordinator()
    /// Every take, newest-first — read only for the **metronome's** list (ADR 0287), which has no
    /// owning model to read its takes from. Filtered in memory by `Recording.metronomeTakes(in:)`.
    @Query(sort: \Recording.createdAt, order: .reverse) private var allTakes: [Recording]

    /// Newest-first, minus anything awaiting deletion — so the row leaves on the request and comes
    /// back on Undo, and the empty state follows without a second rule.
    private var takes: [Recording] {
        let source = owner.isMetronome ? Recording.metronomeTakes(in: allTakes) : owner.recordingsByRecent
        return source.filter { !rowDeletion.isPending($0.uid) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if takes.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Takes")
            .navigationBarTitleDisplayMode(.inline)
            .background(PocketColor.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        // Above the list-vs-empty-state branch, so deleting the last take doesn't take the toast with
        // it when the sheet swaps to its empty view.
        .pocketRowUndoHost(rowDeletion)
        .onDisappear { player.stop() }
        .renameTakeAlert($renaming, context: modelContext)
    }

    /// The detail screen (ADR 0174), pushed from a row. The **same** `player` goes with it — one
    /// take plays at a time across the sheet and the screen it pushes, so a take auditioned from a
    /// row and then opened is still the one that is playing. Delete routes back through this sheet's
    /// deferred, undoable path rather than the caller's immediate one.
    @ViewBuilder
    private func detailDestination(_ ref: StableRef<Recording>) -> some View {
        TakeDetailView(take: ref.value, player: player, siblings: takes) { delete(ref.value) }
    }

    private var list: some View {
        List {
            ForEach(takes, id: \.uid) { take in
                TakeRow(take: take,
                        isPlaying: player.isPlaying(take.fileName),
                        onToggle: { player.toggle(take.fileName, label: take.lockScreenLabel) },
                        onOpen: { opened = StableRef(value: take) })
                .listRowBackground(PocketColor.background)
                // Rename leads, because a list of identical "Take" rows is the problem this sheet
                // has. Not `role: .destructive` — this button changes nothing until you type.
                .swipeActions(edge: .leading) {
                    Button { renaming = StableRef(value: take) } label: {
                        Label("Rename", systemImage: "pencil")
                    }
                    .tint(PocketColor.practice)
                }
                // The same two verbs on a hold, matching the Journal's take rows — a swipe is only
                // discoverable by trying it, and this list's rows are the ones most in need of a name.
                .contextMenu {
                    Button {
                        renaming = StableRef(value: take)
                    } label: {
                        Label("Rename", systemImage: "pencil")
                    }
                    ExportTakeMenuItem(take: take)
                    Button(role: .destructive) { delete(take) } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.plain)
        .navigationDestination(item: $opened) { detailDestination($0) }
    }

    /// Hide the row, raise the Undo toast, and hand the real delete to the owning screen only once the
    /// window closes — `onDelete` removes the audio file, so nothing irreversible happens while Undo
    /// is still on screen. The player stops up front rather than in the deferred closure: hearing a
    /// take you just deleted keep playing is its own kind of wrong.
    private func delete(_ take: Recording) {
        if player.isPlaying(take.fileName) { player.stop() }
        let name = take.title.map { "“\($0)”" } ?? "this take"
        rowDeletion.request(PocketRowDelete(id: take.uid, name: name) { onDelete(take) })
        haptic(.light)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "waveform")
                .font(.futura(.largeTitle))
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityHidden(true)
            Text("No takes yet")
                .font(.futura(.headline))
                .foregroundStyle(PocketColor.textPrimary)
            // Surface-neutral: this sheet now also serves a freeform block, which has no arm and no
            // Start training to arm against (ADR 0069 amendment).
            Text("Record while you practise to capture your playing.")
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .multilineTextAlignment(.center)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// One take row — a play/pause toggle, the take's name or number, its duration and its date.
///
/// **Two tap targets, not one.** The glyph plays; everything to the right of it opens the take's own
/// screen (ADR 0174). They are separate buttons rather than a `NavigationLink` wrapping the row,
/// because a link that owns the whole cell swallows the play control — and playing a take from the
/// list without leaving it is the thing this list was built to do.
struct TakeRow: View {
    let take: Recording
    let isPlaying: Bool
    let onToggle: () -> Void
    let onOpen: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    /// In large text the name alone stands beside the play button, and the rest has the whole row, as the Journal's takes do
    /// (ADR 0440 D7).
    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                openButton.overlay(alignment: .topLeading) { playButton.accessibilitySortPriority(1) }
            } else {
                HStack(spacing: 14) { playButton; openButton }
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
            .foregroundStyle(PocketColor.practice)
            .roomToTouch()
    }

    private var openButton: some View {
        Button(action: onOpen) {
            Group {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .top, spacing: 10) {
                            playSymbol.hidden()     // the button's own room, which stands over this
                            RowTitle(take.displayTitle)
                                .font(.futura(.subheadline))
                                .foregroundStyle(PocketColor.textPrimary)
                        }
                        LineEnds { length } trailing: { notes }
                        madeAt
                        sitting
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            // Its name, or its number, *Take 3* (ADR 0307 D3); the date moves to the line
                            // beneath, where a named take already had it. A list of six used to be six
                            // timestamps.
                            Text(take.displayTitle)
                                .font(.futura(.subheadline))
                                .foregroundStyle(PocketColor.textPrimary)
                            HStack(spacing: 8) { length; madeAt }
                            sitting
                        }
                        Spacer(minLength: 0)
                        notes
                        Image(systemName: "chevron.right")
                            .font(.futura(.caption))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the take")
        .accessibilityIdentifier(UITestHooks.takeRowOpen)
    }

    private var length: some View { detail(take.durationLabel) }
    private var madeAt: some View { detail(take.createdAt.formatted(date: .abbreviated, time: .shortened)) }

    /// At the metronome every take has the same caption, so what tells them apart is the click each was played to (ADR 0287).
    @ViewBuilder private var sitting: some View {
        if let sitting = take.metronomeContext { detail(sitting.summary) }
    }

    /// The note itself stays on the take's screen — a row this dense has room to say that one exists, and nothing more.
    @ViewBuilder private var notes: some View {
        if take.hasWriting {
            Image(systemName: "text.alignleft")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityLabel("Has notes")
        }
    }

    private func detail(_ words: String) -> some View {
        Text(words).font(.pocketMono(.caption2)).foregroundStyle(PocketColor.textSecondary)
    }
}
