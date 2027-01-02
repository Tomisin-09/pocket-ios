import SwiftData
import SwiftUI

/// Edit a song's metadata (ADR 0012). Reached by swiping a library row → Edit.
/// Mirrors the loop/marker sheets (`WaveformEditSheets.swift`): local `@State`
/// seeded in `init`, written back to the persisted `Song` on **Done** so **Cancel**
/// discards. Read-only practice stats (loops / markers / annotations) sit at the
/// bottom — the song record is where we enrich the data that drives routines.
struct SongEditSheet: View {
    let song: Song

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    // Collections already used across the library, to suggest against (ADR 0033). Loaded in
    // `.task` rather than held as a `@Query` of every `Song` — this sheet is reached from song
    // details, which itself opens over playing audio.
    @State private var collectionPool: [String] = []

    @State private var title: String
    @State private var artist: String
    @State private var album: String
    @State private var genre: String
    @State private var year: String          // numeric text → Int? on save
    @State private var key: MusicalKey        // closed picker → Song.musicalKey on save (ADR 0036)
    @State private var pitchShift: Int        // semitones → Song.pitchShift on save (ADR 0305 D4)
    @State private var bpm: String           // numeric text → Int? on save
    @State private var downbeat: String      // decimal seconds → TimeInterval? on save (ADR 0022)
    @State private var collections: [String]
    @State private var comment: String
    @State private var newCollection = ""
    /// The fields as the sheet opened, to tell what Cancel would lose (ADR 0343).
    @State private var opened: FormFields?
    private var fields: FormFields {
        FormFields(title, artist, album, genre, year, key, pitchShift, bpm, downbeat, collections, comment)
    }
    private var songChanged: Bool { opened.map { $0 != fields } ?? false }
    @State private var saveFailed = false

    init(song: Song) {
        self.song = song
        _title = State(initialValue: song.title)
        _artist = State(initialValue: song.artist)
        _album = State(initialValue: song.album)
        _genre = State(initialValue: song.genre)
        _year = State(initialValue: song.year.map(String.init) ?? "")
        _key = State(initialValue: song.musicalKey)
        _pitchShift = State(initialValue: song.heardShift)
        _bpm = State(initialValue: song.bpm.map(String.init) ?? "")
        _downbeat = State(initialValue: song.downbeatSeconds.map { String(format: "%g", $0) } ?? "")
        _collections = State(initialValue: song.collections)
        _comment = State(initialValue: song.comment)
    }

    var body: some View {
        NavigationStack {
            Form {
                detailsSection
                // Its own section rather than a row in Details: the root grid is two rows of
                // controls, which a `LabeledContent`-shaped row can't carry (v2 close-out N10).
                // The key is the recording's, whatever the song's shift (ADR 0305 D4), so it says so.
                KeyPickerSection(key: $key, footer: { key in
                    key == .unknown ? "Not set." : "\(key.displayName), as the record plays it."
                })
                // Straight under the key: like the key, it describes the recording (ADR 0305 D4).
                SongPitchSection(shift: $pitchShift, key: key)
                collectionsSection
                notesSection
                statsSection
            }
            .onAppear { if opened == nil { opened = fields } }
            .navigationTitle("Edit song")
            .navigationBarTitleDisplayMode(.inline)
            // After the first frame, not during presentation — see `collectionPool`.
            .task { collectionPool = LibraryPools.songCollections(in: modelContext) }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    LeaveButton("Cancel", unsaved: songChanged, losing: LeaveWarning.changes) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: save)
                }
            }
        }
        .sheetHoldsWork(songChanged, losing: LeaveWarning.changes)
        .presentationDetents([.large])
        .saveFailedAlert(isPresented: $saveFailed, retry: commit)
    }

    // MARK: - Sections

    private var detailsSection: some View {
        Section("Details") {
            ClearableTextField("Title", text: $title)
            ClearableTextField("Artist", text: $artist)
            ClearableTextField("Album", text: $album)
            ClearableTextField("Genre", text: $genre)
            NumberRow(label: "Year", text: $year)
            NumberRow(label: "BPM", text: $bpm)
            // Downbeat phase anchor for the beat grid (ADR 0022) — the seconds at
            // which bar 1 lands. Decimal seconds; empty ⇒ no grid. Needs BPM to do
            // anything, so it reads as "off" until both are set.
            NumberRow(label: "Downbeat (s)", text: $downbeat, keyboard: .decimalPad)
        }
    }

    private var collectionsSection: some View {
        Section("Collections") {
            ForEach(collections, id: \.self) { collection in
                Text(collection).foregroundStyle(PocketColor.textPrimary)
            }
            .onDelete { collections.remove(atOffsets: $0) }
            HStack {
                TextField("Add a collection", text: $newCollection)
                    .submitLabel(.done)
                    .onSubmit(addCollection)
                Button("Add", action: addCollection)
                    .disabled(Labels.canonical(newCollection) == nil)
            }
            if !collectionSuggestions.isEmpty {
                suggestionChips
            }
        }
    }

    /// Tappable chips of collections already used elsewhere in the library — tap to
    /// add the canonical form (reuse over re-entry, the convergence mechanism).
    private var suggestionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(collectionSuggestions, id: \.self) { suggestion in
                    Button {
                        collections = Labels.adding(suggestion, to: collections)
                    } label: {
                        Text(suggestion)
                            .font(.pocketMono(.caption))
                            .lineLimit(1)
                            .foregroundStyle(PocketColor.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(PocketColor.surfaceStandard))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
    }

    private var collectionSuggestions: [String] {
        Labels.suggestions(from: collectionPool, excluding: collections)
    }

    private var notesSection: some View {
        Section("Notes") {
            TextField("A note about this song", text: $comment, axis: .vertical)
                .lineLimit(3...8)
        }
    }

    private var statsSection: some View {
        Section("Practice stats") {
            statRow("Loops", song.loops.count)
            statRow("Markers", song.markers.count)
            statRow("Annotations", song.annotationCount)
        }
    }

    private func statRow(_ label: String, _ value: Int) -> some View {
        LabeledContent(label) {
            Text("\(value)").font(.pocketMono(.body)).foregroundStyle(PocketColor.textPrimary)
        }
    }

    // MARK: - Actions

    private func addCollection() {
        // Canonicalise and de-dup case-insensitively through the shared normaliser
        // (ADR 0033) so the collection set doesn't fragment into Blues/blues/"blues ".
        collections = Labels.adding(newCollection, to: collections)
        newCollection = ""
    }

    /// Write the edited values back to the persisted `Song`. Title falls back to the
    /// existing one when cleared (the library sorts and labels rows by it).
    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        song.title = trimmedTitle.isEmpty ? song.title : trimmedTitle
        song.artist = artist
        song.album = album
        // Canonicalise genre through the shared normaliser and converge it onto an existing
        // library genre's display form (ADR 0036 slice 4) so group-by-genre doesn't fragment
        // into Blues / blues / "blues ". Pool excludes this song so a deliberate case change of
        // its own genre isn't folded back onto the old form.
        // Read here rather than from a standing query: the pool is needed once, on an explicit
        // Done, where a fetch costs nothing anyone can feel — and it must be complete, unlike
        // the suggestion pool above, which is only ever an offer.
        song.genre = Labels.canonicalSingle(
            genre, against: LibraryPools.songGenres(in: modelContext, excluding: song))
        song.year = Int(year)
        song.musicalKey = key
        song.pitchShift = KeyShift.clamped(pitchShift)
        song.bpm = Int(bpm)
        song.downbeatSeconds = Double(downbeat.trimmingCharacters(in: .whitespaces))
        song.collections = collections
        song.comment = comment
        commit()
    }

    /// The save and the close, which *Try again* repeats (ADR 0318 D9).
    private func commit() {
        guard modelContext.saveOrLog() else { saveFailed = true; return }
        dismiss()
    }
}

/// A right-aligned numeric field for optional integer metadata (Year, BPM). Empty
/// reads as "unknown" (`nil`); a `—` placeholder makes that state legible.
private struct NumberRow: View {
    let label: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .numberPad
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // Under its name at the accessibility text sizes, where a year is wider than its 90 points (ADR 0440 D7).
        RowOrColumn {
            Text(label)
                .foregroundStyle(PocketColor.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            TextField("—", text: $text)
                .keyboardType(keyboard)
                .multilineTextAlignment(textSize.isAccessibilitySize ? .leading : .trailing)
                .font(.pocketMono(.body))
                .frame(maxWidth: textSize.isAccessibilitySize ? .infinity : 90)
        }
    }
}
