import SwiftData
import SwiftUI

/// A read-first **song details** view, opened by holding the title on the practice
/// screen (workstream 5). It reads as a descriptive overview rather than a form of editable
/// fields, in the categories every detail sheet shares (ADR 0258): what you glance at stays on
/// the sheet — the title, a key · tempo · length line, the mastery, **About** (the notes) and
/// **Practise** — and the rest sits behind rows that each say what is behind them: **Progress**,
/// **References**, **Audio file**, **Collections**. Editing the structured facts is one tap away via **Edit**,
/// which presents the existing `SongEditSheet`; on save the values flow back through
/// the observed `Song`. **Notes are the exception** (ADR 0038): they're editable inline
/// here, behind a deliberate edit affordance — tap the pencil in the Notes header to
/// start, an **Update** button commits the change (with a brief "Saved" confirmation),
/// so quick capture doesn't need the Edit-sheet detour but still feels intentional.
struct SongDetailsSheet: View {
    let song: Song

    /// How **Replace audio file…** performs the swap (ADR 0152). `nil` — the library's case — goes
    /// straight through `SongRelinker`. The practice screen passes its own, because it has the file
    /// open and has to stop and reload the engine around the replacement.
    private let replaceAudio: ((URL) async throws -> SongRelinker.Outcome)?
    /// Pause the practice screen's waveform before the song map opens a piece in ear training (ADR 0232),
    /// which plays the loop itself. A no-op from the library, where nothing else is playing.
    let onOpenNestedAudio: () -> Void
    /// Close this sheet and show the song's waveform, for the song map's *Set the tempo and the 1* (ADR
    /// 0232 D7). The practice screen just closes the sheet; the library closes it and opens the song.
    let onShowWaveform: (() -> Void)?
    /// The loop the practice screen's waveform is playing, which the song map never removes (ADR 0310 D5).
    /// `nil` from the library, where no waveform is open.
    let heldLoop: UUID?

    init(song: Song, replaceAudio: ((URL) async throws -> SongRelinker.Outcome)? = nil,
         onOpenNestedAudio: @escaping () -> Void = {}, onShowWaveform: (() -> Void)? = nil, heldLoop: UUID? = nil) {
        self.song = song
        self.replaceAudio = replaceAudio
        self.onOpenNestedAudio = onOpenNestedAudio
        self.onShowWaveform = onShowWaveform
        self.heldLoop = heldLoop
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) var modelContext
    // The linked drills and their picker live on `SongExercisesScreen`, one tap down (ADR 0309 D3). Its
    // candidates still load on the tap that opens the picker, not with this sheet, which is opened by a
    // hold on the practice screen while audio plays.
    @State var buildingRoutine = false
    /// **Map the song** (ADR 0232 D1), open full screen over this sheet.
    @State var mappingSong = false
    /// The map asked for the waveform: once it has closed, this sheet goes too.
    @State private var showWaveformAfterMap = false
    @State private var editing = false
    // Inline notes editing: a local draft committed on Update, so the read view only
    // changes when you explicitly save (not keystroke-by-keystroke).
    @State private var editingNotes = false
    @State private var draftComment = ""
    @FocusState private var notesFocused: Bool
    @State private var savedPulse = false
    /// The notes couldn't be saved (ADR 0318 D9): *Couldn’t save*, over an editor that stays open.
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            KeyboardFollowingScroll {
                Form {
                    headerSection
                    // The notes sit directly under the header — the song's free-text standing
                    // facts (tuning, capo…), the song-scope half of the notes/journal feature
                    // (ADR 0038). Always shown so they're discoverable. Headed **About** (ADR 0258).
                    notesSection
                    practiseSection
                    categoriesSection
                }
                .readableRows()
            }
            .sheetTitle("Song details")
            // Full screen, not pushed inside this sheet: the board is wide, and on iPad a sheet is a narrow
            // card (ADR 0232 D1). At the `NavigationStack`, never on the row inside the `Form`.
            .fullScreenCover(isPresented: $mappingSong, onDismiss: {
                guard showWaveformAfterMap else { return }
                showWaveformAfterMap = false
                // This closes the sheet, and nobody was asked about notes half written in it: kept (ADR 0400 D3).
                if hasUnkeptNotes, !saveNotes() { return }
                onShowWaveform?()
            }, content: {
                SongMapView(song: song, onOpenNestedAudio: onOpenNestedAudio,
                            onShowWaveform: onShowWaveform == nil ? nil : {
                                showWaveformAfterMap = true
                                mappingSong = false
                            }, heldLoop: heldLoop)
            })
            // Push (not a modal cover) so RoutineDetailView's provisional state — Save-only, no
            // Cancel button — still has the nav back button to abandon it, matching the planner flow.
            .navigationDestination(isPresented: $buildingRoutine) {
                RoutineDetailView(container: modelContext.container,
                                  generatedSession: SongRoutineBuilder.sessionBlocks(for: song),
                                  defaultName: SongRoutineBuilder.defaultName(for: song),
                                  // A song's routine is a recipe: Start keeps it (ADR 0243 D1).
                                  startsAs: .saved)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    LeaveButton("Done", unsaved: hasUnkeptNotes, losing: LeaveWarning.writing) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Edit") { editing = true }
                }
            }
        }
        .pageSheet()
        .sheetHoldsWork(hasUnkeptNotes, losing: LeaveWarning.writing)
        // Edit is a nested sheet over the details so dismissing it returns here; the
        // edited values write straight back to the persisted `Song`, which this view
        // observes, so the read view refreshes on save.
        .sheet(isPresented: $editing) {
            SongEditSheet(song: song)
        }
        .saveFailedAlert(isPresented: $saveFailed) { commitNotes() }
    }

    // MARK: - Sections

    private var headerSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text(song.title)
                    .font(.futura(.title3, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                if !song.artist.isEmpty {
                    Text(song.artist)
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                if !albumLine.isEmpty {
                    Text(albumLine)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                if !factsLine.isEmpty {
                    Text(factsLine)
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textPrimary)
                        .padding(.top, 6)
                }
                // Nothing to measure until there is a loop, so a song without one says nothing here.
                if !song.loops.isEmpty { speedLine }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
        }
    }

    /// The song's one progress line (ADR 0359 D1): how fast it can be played, as its slowest
    /// measured loop goes. Progress names that loop.
    private var speedLine: some View {
        Text(speedCaption)
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            .padding(.top, 2)
            .accessibilityLabel(song.speedReading?.accessibilityLabel ?? speedCaption)
    }

    private var notesSection: some View {
        Section {
            if editingNotes {
                TextField("Tuning, capo, anything worth remembering…",
                          text: $draftComment, axis: .vertical)
                    .lineLimit(1...8)
                    .foregroundStyle(PocketColor.textPrimary)
                    .onAppear { notesFocused = true }   // open the keyboard on entry
                    .scrollsIntoViewWhenFocused("notes", focused: $notesFocused)
                // One over the other where the two words don't fit, at the largest text sizes.
                ViewThatFits(in: .horizontal) {
                    HStack { cancelNotes; Spacer(); updateNotes }
                    VStack(alignment: .leading, spacing: 16) { updateNotes; cancelNotes }
                }
                // Clear of the keyboard's ✓, which floats at the screen's edge just over the keyboard, where this
                // row stands while you type: it lay over half of Update, and took the tap (ADR 0414 D5).
                .padding(.trailing, KeyboardAccessoryPlacement.side)
                // Without a style of their own, a tap on either of two buttons in a form's row fires both, so
                // Cancel saved the notes and Update closed the editor before they were.
                .buttonStyle(.borderless)
            } else if song.comment.isEmpty {
                Text("No notes yet — tap the pencil to add tuning, capo, or anything "
                    + "worth remembering.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            } else {
                Text(song.comment).foregroundStyle(PocketColor.textPrimary)
            }
        } header: {
            HStack {
                Text("About")
                Spacer()
                if savedPulse {
                    Label("Saved", systemImage: "checkmark.circle.fill")
                        .font(.futura(.caption))
                        .foregroundStyle(PocketColor.activeText)
                        .transition(.opacity)
                } else if !editingNotes {
                    Button { startNotesEditing() } label: {
                        Image(systemName: "square.and.pencil")
                            .foregroundStyle(PocketColor.library)
                            .roomToTouch()
                    }
                    .accessibilityLabel("Edit notes")
                }
            }
        }
    }

    // MARK: - Inline notes editing

    private var cancelNotes: some View {
        Button("Cancel", role: .cancel) { endNotesEditing() }
            .foregroundStyle(PocketColor.textSecondary)
    }

    /// Disabled until the draft actually differs — the button lighting up *is* the "you've made changes" cue.
    private var updateNotes: some View {
        Button("Update") { saveNotes() }
            .fontWeight(.semibold)
            .tint(PocketColor.library)
            .disabled(draftComment == song.comment)
    }

    /// Notes typed and not yet put in with *Update*.
    private var hasUnkeptNotes: Bool { editingNotes && draftComment != song.comment }

    private func startNotesEditing() {
        draftComment = song.comment
        savedPulse = false
        withAnimation { editingNotes = true }
    }

    private func endNotesEditing() {
        notesFocused = false
        withAnimation { editingNotes = false }
    }

    @discardableResult private func saveNotes() -> Bool {
        song.comment = draftComment
        return commitNotes()
    }

    /// Says *Saved* only once they are; *Try again* repeats it (ADR 0318 D9). `false` leaves the editor open.
    @discardableResult private func commitNotes() -> Bool {
        guard modelContext.saveOrLog() else { saveFailed = true; return false }
        endNotesEditing()
        withAnimation { savedPulse = true }
        AccessibilityNotification.say("Saved")
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation { savedPulse = false }
        }
        return true
    }
}

/// Row builders, derived text and the replace seam — in an extension so they don't count against
/// the view's body-length cap.
extension SongDetailsSheet {

    // MARK: - Derived text

    /// `Album · Year`, omitting whichever half is unknown (empty when neither is set).
    var albumLine: String {
        [song.album.isEmpty ? nil : song.album, song.year.map(String.init)]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    /// `F# Minor · 83 BPM · 3:24` — whatever of the three is known (`DetailSheetText.facts`).
    var factsLine: String {
        DetailSheetText.facts(key: song.musicalKey == .unknown ? nil : song.musicalKey.displayName,
                              tempo: song.bpm.map { "\($0) BPM" },
                              length: song.duration > 0 ? timecode(song.duration) : nil)
    }

    /// `slowest 70%` or `full speed`, or `Not measured` before any loop has a command tempo.
    var speedCaption: String { song.speedReading?.stripLabel ?? SongSpeed.Tier.notMeasured.title }

    /// The injected replacer, or the plain one for a caller with no audio engine to quiet first
    /// (ADR 0152).
    func replace(_ url: URL) async throws -> SongRelinker.Outcome {
        if let replaceAudio { return try await replaceAudio(url) }
        return try await SongRelinker.replace(audioAt: url, on: song, in: modelContext)
    }
}
