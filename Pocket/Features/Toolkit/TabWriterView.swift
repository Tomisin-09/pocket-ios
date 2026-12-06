import SwiftData
import SwiftUI

/// **Write a tab** (ADR 0235 D3, D4): a title, the strip with its one open slot, a **+**, then *Bar line* and
/// *Section*, Name the notes' neck (`NeckNoteEditor`) in the Toolkit's colour, and *The tab so far*. A tap on the
/// neck fills the + with a new note and moves on, silently; pick a note to change it, put one in before it,
/// or take it out. Every change is one step of ↶ ↷, bar lines and sections included, for the visit.
///
/// **It keeps the tab on *Done*** and nowhere else (ADR 0342 D2): writing touches nothing saved, so My tabs,
/// underneath, never redraws while you tap. *Back* with work unkept asks first, and leaving loses it. A new tab
/// is made only when *Done* has something to keep, a note or a title, so an empty one is never kept (0235 D2).
struct TabWriterView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue

    /// The tab being written, `nil` for a new one until *Done* makes it.
    @State private var tab: WrittenTab?
    /// The tab as it opened, to tell whether there's anything to keep: `nil` for a new tab.
    @State private var opened: (title: String, payload: WrittenTabPayload)?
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
    @State private var saveFailed = false

    init(tab: WrittenTab?) {
        let payload = tab?.payload
        let draft = TabDraft(content: payload?.content ?? TabContent())
        let tuner = CountTheNotesModel.tunerTuning()
        let tuning = NamingTuning(openMidi: payload?.openMidi ?? tuner.openMidi,
                                  label: payload?.tuningLabel ?? tuner.label)
        _tab = State(initialValue: tab)
        // As the writer reads it, not as stored: a tab kept before strings were saved opens on the tuner's.
        _opened = State(initialValue: tab.map {
            ($0.title, WrittenTabPayload(content: draft.content, openMidi: tuning.openMidi, tuningLabel: tuning.label))
        })
        _title = State(initialValue: tab?.title ?? "")
        _draft = State(initialValue: draft)
        _tuning = State(initialValue: tuning)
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
        .navigationTitle(opened == nil ? "New tab" : "Edit tab")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", action: done)
                    .fontWeight(.semibold)
            }
        }
        .leaveWarningBack(unsaved: hasUnkeptWork,
                          losing: opened == nil ? "This tab won’t be kept." : "Your changes to this tab won’t be kept.",
                          leave: { dismiss() })
        .saveFailedAlert(isPresented: $saveFailed, retry: done)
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

    /// Every change goes through here: one step of the history. Nothing is saved until *Done*.
    func change(_ edit: (inout TabDraft) -> Void) {
        let before = step
        edit(&draft)
        history.record(before, now: step)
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
    }

    /// New strings: a new tuning keeps the frets, a new instrument clears them, as one step ↶ brings back.
    private func retune(to next: NamingTuning) {
        let before = step
        draft.retune(tuning.carrying(draft.content.labels, to: next))
        tuning = next
        history.record(before, now: step)
    }

    /// What *Done* would keep.
    private var payload: WrittenTabPayload {
        WrittenTabPayload(content: draft.content, openMidi: tuning.openMidi, tuningLabel: tuning.label)
    }

    private var keptTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Whether leaving now would lose anything: for a new tab, a note or a title, which is what *Done* would
    /// make a tab of; for one being edited, any difference from how it opened. Undone back to that, nothing.
    var hasUnkeptWork: Bool {
        guard let opened else { return !draft.isEmpty || !keptTitle.isEmpty }
        return keptTitle != opened.title.trimmingCharacters(in: .whitespacesAndNewlines) || payload != opened.payload
    }

    /// *Done*: keep the tab, if there's anything to keep, and close. A tab opened and closed unchanged isn't
    /// written, so it doesn't move up My tabs. A save that fails keeps the writer open (ADR 0318).
    private func done() {
        if hasUnkeptWork {
            if tab == nil {
                let made = WrittenTab()
                modelContext.insert(made)
                tab = made
            }
            tab?.title = keptTitle
            tab?.write(payload)
            opened = (keptTitle, payload)
        }
        guard modelContext.saveOrLog() else { saveFailed = true; return }
        dismiss()
    }
}
