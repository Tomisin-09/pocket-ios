import SwiftData
import SwiftUI

/// **Write a tab** (ADR 0235 D3, D4): a title, the strip with its one open slot, a **+**, then *Bar line* and
/// *Section*, Name the notes' neck (`NeckNoteEditor`) in the Toolkit's colour, and *The tab so far*. A tap on the
/// neck fills the + with a new note and moves on, silently; pick a note to change it, put one in before it,
/// or take it out. Every change is one step of ↶ ↷, bar lines and sections included, for the visit.
///
/// **It saves as you go**, once the taps pause, and at once on *Done*, on leaving, or when the app goes to the
/// background (ADR 0342 D2). The tab is made on its first note or first letter of title, so a tab left with
/// nothing in it is never kept (0235 D2); a tab this visit made and emptied again goes when the writer closes.
struct TabWriterView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue

    /// The tab being written, `nil` until there's something to keep.
    @State private var tab: WrittenTab?
    /// Whether this visit made the tab: only then may closing the writer delete it.
    @State private var madeHere: Bool
    @State private var title: String
    @State var draft: TabDraft
    @State var history = EditHistory<TabStep>()
    @State var tuning: NamingTuning
    @State private var showingInstrument = false
    /// The fret the neck scrolls to: set when a note is picked, never on a tap, so placing a note never slides
    /// the board out from under the finger (0227 D2).
    @State var neckTarget: Int?
    /// *Section* open under the strip.
    @State var naming = false
    /// The length the next note placed gets, with a time signature (ADR 0341 D9).
    @State var lengthInHand: Int
    @State var showingRhythm = false
    /// *Techniques* open: shut as it opens, as Draw your own's is (ADR 0342 D1).
    @State var showsTechniques = false
    /// The save waiting for the taps to pause (ADR 0342 D2).
    @State private var pendingSave: Task<Void, Never>?

    init(tab: WrittenTab?) {
        let payload = tab?.payload
        let draft = TabDraft(content: payload?.content ?? TabContent())
        let tuner = CountTheNotesModel.tunerTuning()
        _tab = State(initialValue: tab)
        _madeHere = State(initialValue: tab == nil)
        _title = State(initialValue: tab?.title ?? "")
        _draft = State(initialValue: draft)
        _tuning = State(initialValue: NamingTuning(openMidi: payload?.openMidi ?? tuner.openMidi,
                                                   label: payload?.tuningLabel ?? tuner.label))
        _neckTarget = State(initialValue: draft.marked.flatMap { NameTheNotesSheet.fret(of: draft.content.labels[$0]) })
        _lengthInHand = State(initialValue: Self.openingLength(draft.content))
    }

    var spelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                TextField("Name this tab", text: $title)
                    .font(.futura(.title3, weight: .semibold))
                    .submitLabel(.done)
                    .accessibilityIdentifier("tab.title")
                Divider()
                rhythmRow
                stripHeader
                strip
                stripLine
                if draft.content.meter != nil { lengthRow }
                controls
                if naming {
                    TabSectionNamer(position: draft.position, count: draft.count,
                                    current: draft.content.section(startingAt: draft.position)?.name,
                                    onSave: { name in change { $0.setSection(name) }; naming = false },
                                    onRemove: { change { $0.setSection(nil) }; naming = false },
                                    onCancel: { naming = false })
                }
                neckEditor(.neck)
                techniquesHeader
                if showsTechniques { neckEditor(.marks) }
                soFar
            }
            .padding(20)
            .readableWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(madeHere ? "New tab" : "Edit tab")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { saveNow(); dismiss() }
                    .fontWeight(.semibold)
            }
        }
        .tint(PocketColor.toolkit)
        .sheet(isPresented: $showingRhythm) {
            TabRhythmSheet(meter: draft.content.meter) { next in
                change { $0.change { $0.settingMeter(next) } }
            }
        }
        .sheet(isPresented: $showingInstrument) {
            NamingInstrumentSheet(current: tuning, placed: NamingTuning.placed(in: draft.content.labels)) { next in
                retune(to: next)
            }
        }
        .onChange(of: title) { saveSoon() }
        .onChange(of: scenePhase) { _, phase in if phase != .active { saveNow() } }
        .onDisappear { saveNow(); finish() }
    }

    /// Name the notes' neck in the Toolkit's colour, drawn in two pieces as Draw your own draws it: the neck, with
    /// *Chords* under it, then *Into it*, *Bend* and *Vibrato* behind *Techniques* (ADR 0342 D1).
    private func neckEditor(_ piece: NeckEditorPiece) -> some View {
        NeckNoteEditor(answers: draft.editorLabels, cursor: cursor, tuning: tuning, spelling: spelling,
                       noun: "note", voice: .writing, scrollTarget: neckTarget,
                       write: { labels in
                           change { $0.adding(length: newLength) { $0.write(editorLabels: labels) } }
                       },
                       onPlace: { string, fret in
                           change { $0.adding(length: newLength) { $0.place(string: string, fret: fret) } }
                       },
                       onMute: { string in
                           change { $0.adding(length: newLength) { $0.mute(string: string) } }
                       },
                       onInstrument: { showingInstrument = true }, leading: EmptyView(), trailing: EmptyView(),
                       piece: piece)
            .environment(\.neckAccent, PocketColor.toolkit)
    }

    /// *Techniques* (ADR 0342 D1, from 0340): the marks folded under one row that says what's on the note they
    /// go on, *None on this note* or *Hammer-on · Vibrato*, so a run of picked notes isn't written over a block
    /// of controls it never uses.
    private var techniquesHeader: some View {
        EditorDisclosureHeader(title: "Techniques", isExpanded: $showsTechniques,
                               summaryParts: NeckTechniques.summary(labels: draft.editorLabels, cursor: draft.cursor),
                               tint: PocketColor.toolkit)
            .accessibilityIdentifier("tab.techniques")
    }

    /// The editor's cursor: read from the draft, and only its ringed string, *Chords* and *Into it* written
    /// back. Where the writer is stays the draft's to say.
    private var cursor: Binding<NeckCursor> {
        Binding(get: { draft.cursor }, set: { draft.adopt($0) })
    }

    // MARK: - The tab so far

    @ViewBuilder private var soFar: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("The tab so far")
                .font(.futura(.subheadline, weight: .semibold))
            if draft.isEmpty {
                Text("Nothing placed yet. Tap the neck to add the first note.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            } else {
                PieceDrawing(notes: notes, spelling: spelling)
            }
        }
        .padding(.top, 8)
    }

    /// What's written, ready to draw and to keep.
    var notes: PieceNotes {
        PieceNotes(labels: draft.content.labels, openMidi: tuning.openMidi, tuningLabel: tuning.label,
                   bars: draft.content.bars, sections: draft.content.sections, lengths: draft.content.lengths,
                   ties: draft.content.ties, meter: draft.content.meter)
    }

    // MARK: - Changes, history and saving

    /// Every change goes through here: one step of the history, then saved once the taps pause.
    func change(_ edit: (inout TabDraft) -> Void) {
        let before = step
        edit(&draft)
        history.record(before, now: step)
        saveSoon()
    }

    /// The writer as a step: the draft's, with the strings.
    var step: TabStep {
        var step = draft.step
        step.openMidi = tuning.openMidi
        step.tuningLabel = tuning.label
        return step
    }

    func restore(_ step: TabStep) {
        draft.restore(step)
        if !step.openMidi.isEmpty { tuning = NamingTuning(openMidi: step.openMidi, label: step.tuningLabel) }
        naming = false
        saveSoon()
    }

    /// New strings: a new tuning keeps the frets, a new instrument clears them, as one step ↶ brings back.
    private func retune(to next: NamingTuning) {
        let before = step
        draft.retune(tuning.carrying(draft.content.labels, to: next))
        tuning = next
        history.record(before, now: step)
        saveSoon()
    }

    /// The save, once the taps pause. Saving on every tap re-drew My tabs underneath, which reads every tab to
    /// say what's in it, and that drew the writer twice more: 60–200 ms of each tap, where Draw your own takes 5
    /// (ADR 0342 D2). A change a moment later starts the wait again.
    private func saveSoon() {
        pendingSave?.cancel()
        pendingSave = Task {
            try? await Task.sleep(for: Self.savePause)
            guard !Task.isCancelled else { return }
            persist()
        }
    }

    /// The save, now: on *Done*, on leaving, and when the app leaves the foreground.
    private func saveNow() {
        pendingSave?.cancel()
        pendingSave = nil
        persist()
    }

    /// How long the taps pause before the tab is saved.
    static let savePause: Duration = .milliseconds(600)

    /// Write the tab as it stands, making it on its first note or letter of title.
    private func persist() {
        let hasTitle = !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if tab == nil {
            guard !draft.isEmpty || hasTitle else { return }
            let made = WrittenTab()
            modelContext.insert(made)
            tab = made
        }
        guard let tab else { return }
        tab.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        tab.write(WrittenTabPayload(content: draft.content, openMidi: tuning.openMidi, tuningLabel: tuning.label))
    }

    /// Closing: a tab this visit made and left empty isn't kept.
    private func finish() {
        guard let tab, madeHere, draft.isEmpty,
              title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        modelContext.delete(tab)
        self.tab = nil
    }
}
