import SwiftData
import SwiftUI

/// **My Progressions** (ADR 0218 D10) — the progressions the player has written, newest first, and the
/// management home for them: tap one to edit it, swipe to delete, **+** to write a new one. The *Use a
/// progression* sheet lists the same rows under *Your progressions* but only inserts from them — the
/// split ADR 0103 D5 made for saved chords, for the same reason: one place to manage, less on the way in.
///
/// A row's context menu offers *Practice as triads* (ADR 0313 D9) and *Send this progression…* (ADR 0394 D4), as the
/// progression's own screen does.
struct MyProgressionsView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \SavedProgression.createdAt, order: .reverse) private var progressions: [SavedProgression]

    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue

    /// What a row's *Practice as triads* opens the form on, set with `practisingAsTriads`.
    @State private var triadsSeed: NewExerciseSeed?
    @State private var practisingAsTriads = false
    /// What a row's *Send this progression…* opens on.
    @State private var sending: SentToolkitItem?

    /// Free for good (ADR 0263 D1), so the screen carries no `PlanGated`.
    var body: some View {
        Group {
            if progressions.isEmpty { emptyState } else { list }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle("My progressions")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    ProgressionBuilderView(tint: PocketColor.toolkit)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("New progression")
            }
        }
        .tint(PocketColor.toolkit)
        // One flow for every row, at the screen: a sheet raised from a List row loses its write on iOS 18.
        .newExerciseFlow(isPresented: $practisingAsTriads, seed: triadsSeed)
        .sheet(item: $sending) { SendToolkitSheet(item: $0) }
    }

    private var list: some View {
        List {
            ForEach(progressions) { progression in
                NavigationLink {
                    ProgressionBuilderView(progression: progression, tint: PocketColor.toolkit)
                } label: {
                    row(progression)
                }
                .contextMenu {
                    if let seed = progression.practiceAsTriadsSeed {
                        PracticeAsTriadsMenuItem {
                            triadsSeed = seed
                            practisingAsTriads = true
                        }
                    }
                    if ToolkitContent.progression(progression.payload).canBeSent {
                        Button("Send this progression…", systemImage: "square.and.arrow.up") {
                            sending = SharedToolkitBuilder.item(progression)
                        }
                    }
                }
            }
            .onDelete { offsets in
                offsets.map { progressions[$0] }.forEach(modelContext.delete)
            }
        }
        .scrollContentBackground(.hidden)
        .readableRows()
    }

    /// Its name, the chords in the key it was written in, and the numerals that move it anywhere.
    private func row(_ progression: SavedProgression) -> some View {
        let spelling = NoteSpelling(rawValue: accidentalRaw) ?? .default
        let steps = progression.steps
        let key = progression.payload.key
        return VStack(alignment: .leading, spacing: 3) {
            Text(progression.name)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
            Text(steps.map { key.chordName(of: $0, preference: spelling) }.joined(separator: " · "))
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
            Text(steps.numerals)
                .font(.futura(.caption2))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No progressions yet", systemImage: "list.bullet")
        } description: {
            Text("Write a progression once, then use it in any key from any chord exercise.")
        } actions: {
            NavigationLink {
                ProgressionBuilderView(tint: PocketColor.toolkit)
            } label: {
                Label("New progression", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .tint(PocketColor.toolkit)
        }
    }
}

#Preview("My progressions — populated") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: SavedProgression.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    container.mainContext.insert(SavedProgression(ProgressionDraft(
        name: "Verse changes", tonic: 7, steps: [ProgressionStep(9, .minor), ProgressionStep(5), ProgressionStep(0)])))
    return NavigationStack { MyProgressionsView() }
        .modelContainer(container)
        .preferredColorScheme(.dark)
}

#Preview("My progressions — empty") {
    NavigationStack { MyProgressionsView() }
        .modelContainer(for: SavedProgression.self, inMemory: true)
        .preferredColorScheme(.dark)
}
