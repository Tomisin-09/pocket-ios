import SwiftData
import SwiftUI

/// The page a routine somebody sent is read on while the plan is off (ADR 0393): who it's from, what's in it, how long
/// it takes, and a Start that says it needs the plan. **Everything on it reads, or opens something that's free**: a
/// song or a loop opens the song player, a drill opens a page that only shows it. There's no Edit.
///
/// It draws the **app's** routine, not an editing copy of it, so *add your recording* goes as soon as the song has one.
struct SentRoutineView: View {
    let routine: Routine
    let onStart: () -> Void
    let onSong: (Song) -> Void
    let onExercise: (Exercise) -> Void

    @Environment(\.modelContext) private var context
    @Environment(PracticeReminder.self) private var reminder: PracticeReminder?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var sending = false
    @State private var confirmingDelete = false
    /// *Delete* was confirmed. The routine goes once this page has, which shows it until then.
    @State private var deleting = false

    var body: some View {
        List {
            about
            blocks
            progress
            deleteRow
        }
        .scrollContentBackground(.hidden)
        .readableRows()
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(routine.name.isEmpty ? "Practice routine" : routine.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                RoutineSendControl(routine: routine) { sending = true }
            }
        }
        .tint(PocketColor.practice)
        .safeAreaInset(edge: .bottom) { if routine.hasPlayableBlock { panel } }
        .sheet(isPresented: $sending) { SendRoutineSheet(routine: routine) }
        // It asks nothing. It says which routine is being read, so that one's own reminder leaves it be (ADR 0387 D3).
        .asksBeforeLeaving(nil, in: routine.uid)
        .onDisappear {
            guard deleting else { return }
            reminder?.cancel(routineUID: routine.uid)
            context.delete(routine)
            context.saveOrLog()     // not left to autosave: an app closed first would bring it back
        }
    }

    // MARK: - What it is

    @ViewBuilder private var about: some View {
        Section {
            Text(SentRoutineLine.page(from: routine.receivedFrom, added: routine.dateAdded))
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .listRowBackground(PocketColor.background)
        }
        if !routine.notes.isEmpty {
            Section("About") {
                Text(routine.notes)
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                    .listRowBackground(PocketColor.background)
            }
        }
    }

    private var blocks: some View {
        Section("Practise") {
            ForEach(Array(routine.orderedItems.enumerated()), id: \.element.uid) { index, item in
                block(item, number: index + 1)
                    .listRowBackground(PocketColor.background)
            }
        }
    }

    /// A block with something to look at is a button; a rest or a skipped one is a row and nothing more.
    @ViewBuilder private func block(_ item: RoutineItem, number: Int) -> some View {
        if let open = opening(item) {
            Button(action: open) {
                HStack(spacing: 8) {
                    RoutineItemRow(item: item, number: number, wording: .kept)
                    // The largest text needs its room: with it, a small phone broke a name in the middle of a word.
                    if !typeSize.isAccessibilitySize {
                        Image(systemName: "chevron.right")
                            .font(.futura(.caption, weight: .semibold))
                            .foregroundStyle(PocketColor.textSecondary)
                            .accessibilityHidden(true)
                    }
                }
                // Without it the middle of the row, between the words and the chevron, is dead.
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            RoutineItemRow(item: item, number: number, wording: .kept)
        }
    }

    private func opening(_ item: RoutineItem) -> (() -> Void)? {
        if let song = item.loop?.song ?? item.song { return { onSong(song) } }
        if let exercise = item.exercise { return { onExercise(exercise) } }
        return nil
    }

    private var progress: some View {
        Section("Progress") {
            if routine.hasPlayableBlock {
                EstimatedLengthRow(minutes: PracticePlanner.estimatedMinutes(forRoutine: routine))
            }
            RoutineHistoryRows(routineUID: routine.uid)
        }
    }

    /// The only other delete is in the library, which is the plan's: without this one a routine kept could never go.
    private var deleteRow: some View {
        Section {
            if typeSize.isAccessibilitySize, routine.hasPlayableBlock { sentence }
            Button("Delete routine", role: .destructive) { confirmingDelete = true }
                .font(.futura(.body))
                .listRowBackground(PocketColor.background)
                // On the button it asks about: on iOS 26 a dialog points at the view it hangs from.
                .confirmationDialog("Delete this routine?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                    Button("Delete", role: .destructive) {
                        deleting = true
                        dismiss()
                    }
                } message: {
                    Text("Its songs and exercises stay in your library.")
                }
        }
    }

    // MARK: - Start, and what it needs

    private var panel: some View {
        VStack(spacing: 12) {
            // At the largest sizes the sentence goes into the list, so the blocks keep the screen and only Start stays.
            if !typeSize.isAccessibilitySize {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(PocketColor.practice)
                        .accessibilityHidden(true)
                    sentence
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button(action: onStart) { RoutineStartLabel(systemImage: "lock.fill") }
                .accessibilityLabel("Start routine")
                .planLockedValue(true)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .readableWidth()
        .frame(maxWidth: .infinity)
        .background(PocketColor.background)
        .overlay(alignment: .top) {
            Rectangle().fill(PocketColor.surfaceStandard).frame(height: 1)
        }
    }

    private var sentence: some View {
        Text("Practising is part of the plan. Reading this routine and keeping it are free.")
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .listRowBackground(PocketColor.background)
    }
}
