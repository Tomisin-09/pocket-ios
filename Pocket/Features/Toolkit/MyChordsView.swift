import SwiftData
import SwiftUI

/// **My Chords** (ADR 0096 Slice 1) — the `SavedChord` library (ADR 0095) *promoted* from the chord
/// editor's in-context Add menu to a full screen inside the Toolkit hub. A grid of the player's saved
/// voicings, newest first; tap a chord for its large diagram + rename/delete; **+** builds a new one via
/// the existing `CustomChordSheet` placer in "Save" mode (ADR 0096 — confirming keeps it here rather
/// than inserting into a progression).
///
/// This screen is the **management home** for saved chords (ADR 0103 D5) — the chord picker's My chords
/// group is insert-only, so renaming and deleting live here. (The old inline `SavedChordsSheet` manager
/// was removed with the picker redesign.) *Hear* (block-chord tone preview, ADR 0097 Slice 1) lives on
/// the chord detail; the identifier reading is a later Toolkit slice (ADR 0096 D4).
struct MyChordsView: View {
    @Environment(\.modelContext) private var modelContext

    /// Newest first — the just-built chord lands at the top where the player looks for it.
    @Query(sort: \SavedChord.createdAt, order: .reverse) private var savedChords: [SavedChord]
    /// The profile, for the neck a newly built chord opens on (ADR 0164). My Chords is deliberately a
    /// **single library across both instruments** — a saved shape carries its own neck and draws
    /// correctly here whichever it is — so this decides only where the placer starts, and the picker
    /// filters by neck at the point of insertion.
    @Query private var profiles: [Profile]

    @State private var building = false

    /// Two columns of diagrams on any iPhone, which read as a library without crowding the four-fret boxes, and
    /// four in an iPad's readable column (ADR 0382 D4). In large text, as many as leave a name like *A♯maj7* whole
    /// (ADR 0440 D7): one on a small iPhone at 235%.
    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: max(130, nameRoom + 2 * cardPadding)), spacing: 14)]
    }
    @ScaledMetric(relativeTo: .subheadline) private var nameRoom = 66.0
    private let cardPadding = 14.0

    /// Free for good (ADR 0263 D1), so the screen carries no `PlanGated`.
    var body: some View {
        Group {
            if savedChords.isEmpty { emptyState } else { grid }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle("My chords")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { building = true } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Build a chord")
            }
        }
        .fullScreenCover(isPresented: $building) {
            // Reuse the placer in "Save" mode: confirming keeps the shape in My Chords instead of
            // inserting it into a progression. The identifier panel still suggests names as the shape forms.
            CustomChordSheet(onInsert: save, confirmTitle: "Save",
                             instrument: profiles.first?.preferredInstrument ?? .guitar)
        }
        .tint(PocketColor.toolkit)
    }

    private var grid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(savedChords) { saved in
                    NavigationLink {
                        MyChordDetailView(chord: saved)
                    } label: {
                        ChordDiagramView(voicing: saved.voicing, tint: PocketColor.toolkit, widestBoard: 200)
                            .padding(cardPadding)
                            .frame(maxWidth: .infinity)
                            .background(RoundedRectangle(cornerRadius: 16)
                                .fill(PocketColor.toolkitCardWash))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Chord \(saved.name)")
                }
            }
            .padding(20)
            .readableWidth()
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No saved chords yet", systemImage: "square.grid.2x2")
        } description: {
            Text("Chords you save turn up here. Build one, or save one from any chord exercise.")
        } actions: {
            Button { building = true } label: {
                Label("Build a chord", systemImage: "plus")
            }
            .buttonStyle(.filled)
            .tint(PocketColor.toolkit)
        }
    }

    /// Persist an authored voicing, skipping an exact duplicate (same name + geometry) so building the
    /// same shape twice doesn't stack identical entries — the ADR 0095 dedupe rule the editor uses.
    private func save(_ voicing: ChordVoicing) {
        SavedChord.keep(voicing, among: savedChords, in: modelContext)
    }
}

/// A saved chord's detail — its large diagram, a *Hear* preview, plus manage actions (rename, delete).
/// Reached by tapping a cell in `MyChordsView`. Deleting pops back to the grid. *Hear* strums the
/// voicing on the recorded guitar, a bass voicing as a block chord through the shared `ToneEngine`
/// (`ChordHearButton`, ADR 0381); *Use in an exercise* / the identifier reading are deferred to later
/// Toolkit slices (ADR 0096 §3.1).
struct MyChordDetailView: View {
    @Bindable var chord: SavedChord

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var renaming = false
    @State private var draftName = ""
    @State private var confirmingDelete = false
    /// *Delete* was confirmed. The chord goes once this screen has, which shows it until then.
    @State private var deleting = false
    /// What **Send this chord** opens on (ADR 0394 D4).
    @State private var sending: SentToolkitItem?

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                // Width-sized (not `.scaleEffect`, which keeps the old layout bounds and overflowed onto
                // the buttons below); the box lays out to its intrinsic 0.82 aspect. Name suppressed — the
                // navigation title already names the chord.
                ChordDiagramView(voicing: chord.voicing, tint: PocketColor.toolkit, showsName: false)
                    .frame(width: 240)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)

                VStack(spacing: 12) {
                    ChordHearButton(voicing: chord.voicing, style: .prominent, tint: PocketColor.toolkit)

                    Button {
                        draftName = chord.name
                        renaming = true
                    } label: {
                        Label("Rename", systemImage: "pencil")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(PocketColor.toolkit)

                    Button(role: .destructive) {
                        confirmingDelete = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                            .deleteWords()
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(PocketColor.dangerText)
                    // On the button it asks about: on iOS 26 a dialog points at the view it hangs from.
                    .confirmationDialog("Delete this chord?", isPresented: $confirmingDelete,
                                        titleVisibility: .visible) {
                        Button("Delete", role: .destructive) {
                            deleting = true
                            dismiss()
                        }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("“\(chord.name)” will be removed from My chords. This can't be undone.")
                    }
                }
                .font(.futura(.subheadline, weight: .semibold))
            }
            .padding(20)
            .readableWidth()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(chord.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if ToolkitContent.chord(chord.voicing).canBeSent {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Send this chord", systemImage: "square.and.arrow.up") {
                        sending = SharedToolkitBuilder.item(chord)
                    }
                }
            }
        }
        .sheet(item: $sending) { SendToolkitSheet(item: $0) }
        .tint(PocketColor.toolkit)
        .hearStopsOnDisappear()
        .onDisappear {
            guard deleting else { return }
            modelContext.delete(chord)
            modelContext.saveOrLog()     // not left to autosave: an app closed first would bring it back
        }
        .alert("Rename chord", isPresented: $renaming) {
            TextField("Name", text: $draftName)
                .autocorrectionDisabled()
            Button("Save") {
                chord.rename(to: draftName)
                modelContext.saveOrLog()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

#Preview("My chords — populated") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: SavedChord.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    for name in ["Cadd9", "F♯7♯9", "Dsus4"] {
        container.mainContext.insert(SavedChord(ChordVoicing(name, frets: [3, 3, 2, 0, 1, 0])))
    }
    return NavigationStack { MyChordsView() }
        .modelContainer(container)
        .preferredColorScheme(.dark)
}

#Preview("My chords — empty") {
    NavigationStack { MyChordsView() }
        .modelContainer(for: SavedChord.self, inMemory: true)
        .preferredColorScheme(.dark)
}
