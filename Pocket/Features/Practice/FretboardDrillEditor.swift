import SwiftUI

/// **Draw your own** (ADR 0065 build 2, rebuilt on the shared neck by ADR 0336): a run placed note by note
/// on the neck Name the notes and the tab writer use (`NeckNoteEditor`). The row under it keeps the note in
/// hand in the middle, with bar lines where the notes' lengths add up (ADR 0341 D2); the three notes either
/// side are numbered on the neck; and the **+** at the end grows the run, so there's no bar limit (D3). Pick a
/// note to change it, put one in before it or take it out; *Rest* writes a rest and *Tie* holds a note on
/// (0341 D4). *Length* sets the picked note's length and the next ones' (0341 D1); *All notes* keeps the
/// notes (D4). *Into it* joins a note to the one before (D5); in a Legato drill the joins the template works
/// out show first, and a drawn one overrides them.
///
/// The rules are pure (`DrillDraft`, `DrillContent`); this view maps taps to them and writes the drill back on
/// every change, one step of ↶ ↷ each. It's a run of Form rows (D8, ADR 0293 D1), so a row that changes height
/// never re-measures the preview, which redraws every frame.
struct FretboardDrillEditor: View {
    /// Beats per bar (the exercise's meter): where the row's bar lines fall, and the whole bars a run is
    /// stored in.
    let beatsPerBar: Int
    @Binding var drill: FretboardDrill
    var tint: Color = PocketColor.practice
    /// When set, shows the **guide**: a scale or arpeggio whose notes are marked across the neck to trace
    /// (ADR 0107). A drawing aid only; nothing snaps.
    var referenceEnabled: Bool = false
    /// What the guide lists: the scale references by default, or the arpeggio chord-tone shapes.
    var guideCatalog: [ScaleReference] = ScaleReference.all
    /// The drill's template: a Legato drill's joins are worked out from the frets (ADR 0251), and a drawn
    /// join overrides one (ADR 0336 D5). The preview plays it the way the run will.
    var template: ExerciseTemplate = .basic

    @State var draft: DrillDraft
    @State var history = EditHistory<DrillStep>()
    /// The fret the neck scrolls to: set when a note is picked, never on a tap, so placing a note never
    /// slides the board out from under the finger (0227 D2).
    @State var neckTarget: Int?
    /// The drill as this editor last wrote it, so a change made elsewhere (a new meter, a new instrument)
    /// is told apart from its own.
    @State private var lastWritten: FretboardDrill
    @State private var playOnceToken: Date?
    /// *Techniques* open: shut by default, open in a Legato drill, where the joins are the point (ADR 0340).
    @State private var showsTechniques: Bool
    /// The length, in twelfths of a beat, each note placed at the + gets (ADR 0341 D1): set by *Length*, and
    /// it sticks. Opens at the last slot's length, so a run goes on as it was going.
    @State var lengthInHand: Int
    /// The guide's scale by name (`""` is off) and its key, kept on the phone rather than on the drill, so the
    /// next drawing opens on the last guide (ADR 0337 D6); the scales' canvas and the arpeggios' keep their own
    /// (`AppSettings.drawGuideKey`). Read through `referenceScale`. Non-private for `+Guide.swift`.
    @AppStorage private var storedGuide: String
    @AppStorage(AppSettings.Key.drawGuideRoot) var referenceRoot = 0
    /// The guide's sheet, where its key and its scale are picked together (ADR 0337 D2).
    @State var showingGuide = false
    @AppStorage(AppSettings.Key.accidentalPreference)
    var accidentalRaw = NoteSpelling.default.rawValue
    @AppStorage("fretboardLabelMode") private var storedLabelMode = FretLabelMode.none.rawValue

    /// The full neck: frets 0…24, so the octave double-inlay at 12 has its partner (2026-07-28).
    static let maxFret = 24

    init(beatsPerBar: Int, drill: Binding<FretboardDrill>, tint: Color = PocketColor.practice,
         referenceEnabled: Bool = false, guideCatalog: [ScaleReference] = ScaleReference.all,
         template: ExerciseTemplate = .basic) {
        self.beatsPerBar = beatsPerBar
        _drill = drill
        self.tint = tint
        self.referenceEnabled = referenceEnabled
        self.guideCatalog = guideCatalog
        self.template = template
        _storedGuide = AppStorage(wrappedValue: "",
                                  AppSettings.drawGuideKey(arpeggios: ScaleReference.isArpeggios(guideCatalog)))
        let draft = DrillDraft(content: DrillContent(drill: drill.wrappedValue, legato: template == .legato,
                                                     beatsPerBar: beatsPerBar))
        _draft = State(initialValue: draft)
        _lastWritten = State(initialValue: drill.wrappedValue)
        _showsTechniques = State(initialValue: template == .legato)
        _lengthInHand = State(initialValue: Self.openingLength(draft.content))
        _neckTarget = State(initialValue: draft.marked.flatMap { NameTheNotesSheet.fret(of: draft.content.labels[$0]) })
    }

    var legato: Bool { template == .legato }
    var spelling: NoteSpelling { drill.spelling(preference: guideSpelling) }
    /// How the guide's key menu spells its roots: the preference, since a bare formula names no key.
    var guideSpelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }
    var referenceActive: Bool { referenceEnabled && referenceScale != nil }
    /// The guide's scale, or `nil` while it's off: the stored name, read against this canvas's list.
    var referenceScale: ScaleReference? {
        get { guideCatalog.first { $0.name == storedGuide } }
        nonmutating set { storedGuide = newValue?.name ?? "" }
    }
    private var guide: NeckGuide? {
        guard referenceActive, let referenceScale else { return nil }
        return NeckGuide(pitchClasses: referenceScale.pitchClasses(root: referenceRoot), root: referenceRoot)
    }
    /// A hand-placed drill usually names no root, so an Interval caption resolves to Off here (2026-07-28).
    private var labelMode: FretLabelMode {
        (FretLabelMode(rawValue: storedLabelMode) ?? .none).resolved(hasRoot: drill.rootPitchClass != nil)
    }

    var body: some View {
        Group {
            // The neck you tap comes first, under *Generate | Draw your own*, so it's on screen when the editor
            // opens, and the row it fills straight under it, so a tap shows up under the finger; then the length
            // of the note in hand, ↶ ↷ with *Rest* and *Tie*, and the marks for the note just placed behind
            // *Techniques*. The preview, which only watches, goes last (ADR 0337 D1, D5; ADR 0340; ADR 0341).
            Group {
                neckEditor(.neck)
                    .sheet(isPresented: $showingGuide) { guideSheet }
                rowSection
                lengthRow
                controlsRow
                techniquesHeader
                if showsTechniques { neckEditor(.marks) }
            }
            .editorRowInsets()
            previewRow
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .onChange(of: drill) { _, changed in reload(changed) }
        .onChange(of: beatsPerBar) { write() }
    }

    // MARK: - Rows

    /// Hear · Watch · Display over the walking preview, alone in its row (ADR 0293 D1), and last (ADR 0337 D1).
    private var previewRow: some View {
        let walked = template.articulating(drill)
        return VStack(alignment: .leading, spacing: 14) {
            FretboardDisplayOptionsBar(playToken: $playOnceToken, tint: tint, hasRoot: drill.rootPitchClass != nil,
                                       heard: walked)
            FretboardDrillPreview(drill: walked, tint: tint, labelMode: labelMode, playOnceToken: playOnceToken)
        }
    }

    /// *Techniques* (ADR 0340): *Into it*, *Bend* and *Vibrato* folded under one row that says what's on the
    /// note they go on, so a run of plain picked notes isn't drawn under a block of controls it never uses.
    /// The rows come and go as rows of the form (ADR 0293 D1), as Generate's *Advanced* do.
    private var techniquesHeader: some View {
        EditorDisclosureHeader(title: "Techniques", isExpanded: $showsTechniques,
                               summaryParts: NeckTechniques.summary(labels: draft.editorLabels, cursor: draft.cursor),
                               tint: tint)
            .accessibilityIdentifier("drill.techniques")
    }

    /// The shared neck, with only what a drill can hold (ADR 0336 D1): no Chords, no ✕s, no lead-ins. Drawn in
    /// two pieces, the neck and then *Into it*, *Bend* and *Vibrato*, with the row between them (ADR 0337 D5).
    /// *Guide* sits on the neck's top row with *Names* (D2), and the guide's sheet hangs off that row: picking a
    /// guide redraws the spots and never adds or takes away a row, so the row it's presented from stays put.
    private func neckEditor(_ piece: NeckEditorPiece) -> some View {
        NeckNoteEditor(answers: draft.editorLabels, cursor: cursor, tuning: tuning, spelling: spelling,
                       noun: "note", voice: .drawing, scrollTarget: neckTarget,
                       write: { labels in
                           change { $0.adding(length: lengthInHand) { $0.write(editorLabels: labels) } }
                       },
                       onPlace: { string, fret in
                           change { $0.adding(length: lengthInHand) { $0.place(string: string, fret: fret) } }
                       },
                       onMute: { _ in }, onInstrument: nil, leading: guideSlot,
                       trailing: AccidentalSwitch(place: .practice),
                       parts: .drawing, maxFret: Self.maxFret, guide: guide, piece: piece)
            .environment(\.neckAccent, tint)
    }

    /// The editor's cursor: read from the draft, and only *Into it* waiting written back.
    private var cursor: Binding<NeckCursor> {
        Binding(get: { draft.cursor }, set: { draft.adopt($0) })
    }

    /// The strings the neck draws: the drill's own tuning (ADR 0116 S5).
    private var tuning: NamingTuning {
        NamingTuning(openMidi: drill.editorOpenMidi, label: "")
    }

    // MARK: - Changes and history

    /// Every change goes through here: one step of the history, then the drill written back.
    func change(_ edit: (inout DrillDraft) -> Void) {
        let before = draft.step
        edit(&draft)
        history.record(before, now: draft.step)
        write()
    }

    func undo() {
        guard let step = history.undo(from: draft.step) else { return }
        draft.restore(step)
        follow()
        write()
    }

    func redo() {
        guard let step = history.redo(from: draft.step) else { return }
        draft.restore(step)
        follow()
        write()
    }

    /// Pick a note in the row: the neck scrolls to it.
    func pick(_ note: Int) {
        draft.pick(note)
        follow()
    }

    /// Scroll the neck to the note in hand, when it's a note.
    private func follow() {
        if let fret = draft.selected.flatMap({ NameTheNotesSheet.fret(of: draft.content.labels[$0]) }) {
            neckTarget = fret
        }
    }

    /// The drill as the draft now stands, in whole bars (ADR 0336 D3).
    private func write() {
        let next = drill.drawn(draft.content, legato: legato, beatsPerBar: beatsPerBar)
        lastWritten = next
        if next != drill { drill = next }
    }

    /// A drill changed elsewhere (a new meter re-padded it, a new instrument replaced it) is read in again.
    /// The same notes keep the history; different ones start a fresh one.
    private func reload(_ changed: FretboardDrill) {
        guard changed != lastWritten else { return }
        lastWritten = changed
        let content = DrillContent(drill: changed, legato: legato, beatsPerBar: beatsPerBar)
        guard content != draft.content else { return }
        draft = DrillDraft(content: content)
        history = EditHistory()
    }
}
