import SwiftUI

/// The two ways to name a tap (ADR 0227 D1): **where you played it**, or **what you heard**. One label type
/// underneath, so a piece named one way and a piece named another are read the same way later.
enum NamingMode: String, CaseIterable, Identifiable {
    case fret, ear

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fret: return "Fret & string"
        case .ear: return "By ear"
        }
    }

    /// Where the sheet opens: the sheet of the first answer already given, else By ear for a chord loop
    /// and Fret & string for everything else.
    static func opening(for labels: [PieceLabel?], loopType: LoopType) -> NamingMode {
        switch labels.compactMap({ $0 }).first {
        case .fretted: return .fret
        case .pitchClass, .chord, .muted: return .ear
        case nil: return loopType == .chords ? .ear : .fret
        }
    }

    /// The By ear kind selected when the sheet opens: the first answer named by ear, else major on a chord
    /// loop and one note on anything else.
    static func openingKind(for labels: [PieceLabel?], loopType: LoopType) -> EarKind {
        labels.lazy.compactMap { $0.flatMap(EarKind.init(namedAs:)) }.first
            ?? (loopType == .chords ? .chord(suffix: "") : .note)
    }
}

/// The strip's arithmetic (ADR 0227 D2), apart from the view so it's unit-tested.
enum NamingStrip {
    /// The next tap with no answer after `index`, wrapping round to the start; `nil` when every other tap
    /// is named. The current tap is never "next", even when it's the last gap.
    static func nextUnnamed(after index: Int, in labels: [PieceLabel?]) -> Int? {
        (1..<max(labels.count, 1)).lazy
            .map { (index + $0) % labels.count }
            .first { labels[$0] == nil }
    }

    /// The chip being heard while the loop plays: the last tap at or before where the ear is now, or `nil`
    /// in the gap before a pass's first tap. Taps are song seconds, and so is the heard clock.
    static func heard(_ reading: LoopClockReading, taps: [TimeInterval]) -> Int? {
        guard let now = TapTally.heardPosition(reading) else { return nil }
        let seconds = reading.regionStart + now.within
        return taps.lastIndex { $0 <= seconds }
    }

    // MARK: - A phrase (0227 D2, after the device check)

    /// How many notes a tap can play: the note alone, up to eight, about a bar of quavers, or every note
    /// before it (`upToTheNote`, ADR 0300). The whole loop, which doesn't stop on the note, is the strip's
    /// play button.
    static let phraseChoices = [1, 2, 3, 4, 6, 8, upToTheNote]

    /// *Up to the note* (ADR 0300): the pass from its first tap, ending on the one being named. Stored as
    /// 0, which a build before it clamps to the note alone, so going back a version plays *Just the note*.
    static let upToTheNote = 0

    /// The taps a phrase ending on `index` plays: up to `notes` of them, `index` the last, or all of them
    /// from the first for `upToTheNote`. Near the start of the pass there are fewer before it to take.
    static func phrase(endingAt index: Int, notes: Int) -> ClosedRange<Int> {
        notes == upToTheNote ? 0...index : max(0, index - max(1, notes) + 1)...index
    }

    /// The strip header's menu, said for a phrase length: *Hear 3 notes*, *Hear 1 note*, *Hear up to the
    /// note*.
    static func hearTitle(_ notes: Int, noun: String) -> String {
        notes == upToTheNote ? "Hear up to the \(noun)" : "Hear \(notes) \(noun)\(notes == 1 ? "" : "s")"
    }

    /// One choice in that menu: *Just the note*, *3 notes*, *Up to the note*.
    static func choiceTitle(_ notes: Int, noun: String) -> String {
        switch notes {
        case upToTheNote: "Up to the \(noun)"
        case 1: "Just the \(noun)"
        default: "\(notes) \(noun)s"
        }
    }

    /// What a tap plays, in the subtitle's words, so the header's *Hear 3 notes* is said in full once:
    /// "Tap a note to hear *it with the 2 notes before it*".
    static func tapPlays(_ notes: Int, noun: String) -> String {
        if notes == upToTheNote { return "it with every \(noun) before it" }
        switch max(1, notes) - 1 {
        case 0: return "just that moment"
        case 1: return "it with the \(noun) before it"
        case let before: return "it with the \(before) \(noun)s before it"
        }
    }

    /// The chip being heard while a phrase plays: the last of its taps the ear has reached, or `nil` before
    /// the first. Never a chip outside the phrase, though the slice starts just before its first tap.
    static func heard(_ reading: SliceClockReading, phrase: ClosedRange<Int>, taps: [TimeInterval]) -> Int? {
        guard let second = AudioSlice.heardSecond(reading) else { return nil }
        return phrase.last { taps.indices.contains($0) && taps[$0] <= second }
    }

    /// What the strip's ring follows: the loop, a phrase of more than one note, or nothing. A single note
    /// is the chip already selected, so it isn't ringed.
    enum Following: Equatable {
        case nothing, loop, phrase(ClosedRange<Int>)

        static func now(loopPlaying: Bool, slicePlaying: Bool, phrase: ClosedRange<Int>?) -> Following {
            if loopPlaying { return .loop }
            if slicePlaying, let phrase, phrase.count > 1 { return .phrase(phrase) }
            return .nothing
        }
    }
}

/// **Name the notes** (ADR 0225, reworked by ADR 0227): the taps of one pass as a strip of numbered chips.
/// Tap a chip to hear a slice of the real recording ending on it (the note alone, or with the notes before
/// it), or play the whole loop along the strip, then say what it was, on the neck or by ear. The player
/// compares by playing it on their own instrument; the app never sounds an answer (0227 D8) and never says
/// whether it's right. **Repeat** plays the note being named round and round, with a gap to play it back,
/// and the moment the last note is named the strip says so, with one thing to do next (ADR 0373).
///
/// Opened with the loop already stopped, and a chip stops the loop before its slice, so a slice never
/// plays over it. Presented from `EarTrainingView`'s body root, never from a row (memory: a `.sheet` on
/// a List row loses its write).
struct NameTheNotesSheet: View {
    let request: NamingRequest
    /// The loop whose piece this is: its song holds the snags a hold makes (ADR 0234 D7), and its Journal
    /// their lines.
    let loop: Loop
    let player: ContinuousLoopPlayer
    let spelling: NoteSpelling
    /// Opens *Watch it on the neck* once this sheet has gone, for the all-named banner (ADR 0373 D6). `nil`
    /// where the host has no Watch to open, and the banner offers *Play it through* instead.
    let onWatch: (() -> Void)?
    /// Keeps the result, and says whether its save worked (ADR 0318).
    let onDone: (NamingResult) -> Bool

    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) var modelContext
    /// Repeat is silent while the app isn't in front (ADR 0373 D4): a slice claims no lock screen to stop it.
    @Environment(\.scenePhase) var scenePhase
    /// **Repeat** (ADR 0373 D1): the switch, kept between visits as *Hear 3 notes* is.
    @AppStorage(AppSettings.Key.namingRepeat) var repeats = AppSettings.namingRepeatDefault
    /// Repeat's cycle: the note it plays, and whether it's running or resting (`NamingRepeat`).
    @State var repeatCue: NamingRepeat
    /// The banner that comes up the moment the last unnamed note goes (ADR 0373 D5), there while every note
    /// is named. Never on opening a piece that's already named.
    @State var showsAllNamed = false
    /// The pass being named: its taps, and since ADR 0231 any taken out or tapped in. Handed back on Done.
    @State var taps: [PieceTranscription.Tap]
    /// Where the neck is: the note being named, the note the marks are on, the ringed string, *Chords*
    /// and *Into it* waiting for a start. One value, so its rules are `NeckEditing`'s (ADR 0235 D9); the
    /// sheet reads it by the old names (`+Neck`).
    @State var cursor: NeckCursor
    @State var mode: NamingMode
    /// The By ear kind left selected (0227 D6): it stays from tap to tap until another kind is tapped.
    /// An answer already named by ear uses its own (`activeKind`).
    @State var earKind: EarKind
    /// A By ear answer waiting on *Replace* or *Keep it*, because it would overwrite neck work (0227 D7).
    @State var replacing: PieceLabel?
    /// Whether that answer moves on once replaced: a name does, a kind doesn't (0227 D6).
    @State var replacingAdvances = false
    /// This piece's instrument and tuning (0227 D3), changed from the instrument row over the neck.
    @State var tuning: NamingTuning
    @State var showingInstrument = false
    /// The fret the neck scrolls to: the selected chip's note, set when the chip changes rather than on
    /// every tap, so placing a note never slides the board out from under the finger.
    @State var neckTarget: Int?
    /// While the strip plays the loop or a phrase, the chip being heard. Apart from `active`, so the chip
    /// being named never moves under the player's finger.
    @State var hearing: Int?
    /// How many notes a tap plays, ending on the one being named (0227 D2): *Hear 3 notes* in the strip's
    /// header.
    @AppStorage(AppSettings.Key.namingPhraseNotes) var phraseNotes = AppSettings.namingPhraseNotesDefault
    /// The taps of the phrase last played, which the ring follows while it sounds.
    @State var sounding: ClosedRange<Int>?
    /// *Missed a note?* is open: the stretch around the chip plays, and the pad waits for one tap (0231).
    @State var addingNote = false
    /// What the last correction did, said under it with **Undo** while nothing has changed since.
    @State var undo: PassCorrection.Undo?
    /// Every change made on this visit, for ↶ and ↷ (ADR 0234 D6).
    @State var history = NamingHistory()
    /// The line being written on the current note's snag, while it is (ADR 0234 D7).
    @State var lineDraft: String?
    /// A save that failed, for *Couldn’t save* (ADR 0318). Not cleared when the alert closes: its retry reads it.
    @State var saveFailed = false
    @State var failedSave = FailedSave.line
    /// Bumped when the pad is tapped with nothing playing, to say why nothing was added.
    @State var missedNudge = 0
    /// *Higher*, *Same* or *Lower* the player gave a note, by its tap's time (ADR 0301). Kept while the sheet
    /// is open and never saved (D6); `PitchDirection.kept` says which survive a change to the pass.
    @State var arrows: [TimeInterval: PitchDirection] = [:]
    /// *Leave them* on the offer to move frets placed before the song's shift changed (ADR 0305 Q5).
    @State var refretDeclined = false

    init(request: NamingRequest, loop: Loop, player: ContinuousLoopPlayer, spelling: NoteSpelling,
         onWatch: (() -> Void)? = nil, onDone: @escaping (NamingResult) -> Bool) {
        self.request = request
        self.loop = loop
        self.player = player
        self.spelling = spelling
        self.onWatch = onWatch
        self.onDone = onDone
        let loopType = loop.loopType
        let labels = request.taps.map(\.label)
        _taps = State(initialValue: request.taps)
        let start = request.taps.indices.contains(request.startAt) ? request.startAt : 0
        // A copy is for placing the notes somewhere else (ADR 0375 D5), so it opens on the neck.
        _mode = State(initialValue: request.isCopy ? .fret : NamingMode.opening(for: labels, loopType: loopType))
        _earKind = State(initialValue: NamingMode.openingKind(for: labels, loopType: loopType))
        let tuner = CountTheNotesModel.tunerTuning()
        _tuning = State(initialValue: NamingTuning(openMidi: request.openMidi ?? tuner.openMidi,
                                                   label: request.tuningLabel ?? tuner.label))
        _neckTarget = State(initialValue: labels.indices.contains(start) ? Self.fret(of: labels[start]) : nil)
        // Resting until a chip is tapped or naming moves on: opening the sheet plays nothing (ADR 0373 D1).
        _repeatCue = State(initialValue: NamingRepeat(note: start))
        // Chords starts on when the piece already holds a shape, ✕s counted (ADR 0262).
        _cursor = State(initialValue: NeckCursor(
            active: start,
            ringed: labels.indices.contains(start) ? labels[start]?.frettedNotes.last?.string : nil,
            chordsOn: labels.contains { ($0?.frettedNotes.count ?? 0) + ($0?.mutedStrings.count ?? 0) > 1 }))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(subtitle)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                    // In another key (ADR 0305 D5), said plainly before anything is named: these aren't kept.
                    if let shifted = request.shifted {
                        Text(shifted.namingLine)
                            .font(.futura(.footnote, weight: .semibold))
                            .foregroundStyle(PocketColor.practice)
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                            .accessibilityIdentifier("naming.shifted.line")
                    }
                    // Naming an earlier version, or a copy (ADR 0375 D4, D5): said before anything is named.
                    if let line = request.versionLine {
                        Text(line)
                            .font(.futura(.footnote, weight: .semibold))
                            .foregroundStyle(PocketColor.practice)
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                            .accessibilityIdentifier("naming.version.line")
                    }
                    refretPrompt
                    Picker("How to name them", selection: $mode) {
                        ForEach(NamingMode.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    strip
                    snagLine
                    correctionControls
                    if let replacing { replacePrompt(replacing) }
                    switch mode {
                    case .fret: neckPicker
                    case .ear: earPicker
                    }
                    nextUnnamedButton
                    NamingResultView(labels: labels, active: active, openMidi: tuning.openMidi,
                                     spelling: spelling, mode: mode, tuningLabel: tuning.label)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .navigationTitle("Name the notes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    LeaveButton("Cancel", unsaved: hasUnkeptWork, losing: LeaveWarning.changes) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) { doneButton }
            }
        }
        // Repeat's cycle and the all-named moment, on a leaf of their own (`+Repeat`, `+AllNamed`).
        .background { namingWatchers }
        .saveFailedAlert(isPresented: $saveFailed, retry: retrySave)
        .presentationDetents([.large])
        .pageSheet()
        .sheetHoldsWork(hasUnkeptWork, losing: LeaveWarning.changes)
        .onChange(of: active) { left, _ in
            letGoOfLine(at: left)
            chipChanged()
        }
        .onChange(of: mode) {
            replacing = nil
            awaitingStart = nil
            neckTarget = Self.fret(of: labels[active]) ?? neckTarget
        }
        .sheet(isPresented: $showingInstrument) {
            NamingInstrumentSheet(current: tuning, placed: NamingTuning.placed(in: labels)) { next in
                // One step for undo: the strings and whatever they did to the frets go back together.
                commit(labeled: tuning.carrying(labels, to: next), tuning: next)
            }
        }
        .onDisappear { player.stop() }
    }

    /// The names, or a snag's line half written (ADR 0400 D1).
    private var hasUnkeptWork: Bool { taps != request.taps || halfLine(at: active) != nil }

    /// Each tap's answer, in order: the names in `taps`, read by every picker and written through
    /// `commit`, so every change is tidied and can be undone (ADR 0234 D6).
    var labels: [PieceLabel?] {
        get { taps.map(\.label) }
        nonmutating set { commit(labeled: newValue) }
    }

    /// The note the marks go on: the one just placed while the strip has moved past it, else the one
    /// being named (ADR 0234 D3).
    var marked: Int { cursor.marked(count: labels.count) }

    /// Everything that follows the chip being named, when it changes or a correction moves the pass
    /// under it. A move made by placing a note leaves the board where it is, so it never slides under the
    /// finger that placed it (0227 D2); any other move brings the note into view.
    func chipChanged() {
        replacing = nil
        awaitingStart = nil
        addingNote = false
        if placedNote == nil { neckTarget = Self.fret(of: labels[active]) ?? neckTarget }
        ringed = labels[marked]?.frettedNotes.last?.string
    }

    /// A chord loop is tapped once per chord, and calls them chords.
    var noun: String { loopType == .chords ? "chord" : "note" }

    var loopType: LoopType { loop.loopType }

    private var subtitle: String {
        let count = taps.count
        let plays = NamingStrip.tapPlays(phraseNotes, noun: noun)
        return "Your saved piece · \(count) \(noun)\(count == 1 ? "" : "s"). Tap a \(noun) to hear \(plays), "
            + "or play the whole loop."
    }

    /// The fret the neck scrolls to for an answer on it: the middle of its frets, bends included.
    nonisolated static func fret(of label: PieceLabel?) -> Int? {
        let frets = (label?.frettedNotes ?? []).map { $0.fret + $0.bend / 2 }
        guard let low = frets.min(), let high = frets.max() else { return nil }
        return (low + high) / 2
    }

    /// Notes on the neck as tab says them, string then fret then marks, lowest string first: "B8",
    /// "G7b9~".
    func fretText(_ notes: [FrettedNote]) -> String {
        let names = TabLine.stringNames(openMidi: tuning.openMidi)
        return notes.sorted { $0.string > $1.string }.map { note in
            let name = names.indices.contains(note.string)
                ? names[note.string].trimmingCharacters(in: .whitespaces) : "?"
            return name + TabLine.cell(note)
        }.joined(separator: "·")
    }

    // MARK: - Hearing

    /// Go to a chip and hear its moment. Tapping a chip is the one way a note is heard on its own (ADR 0234
    /// D3): moving on, by placing a note or *Next unnamed*, is silent. With Repeat on, the cycle plays it,
    /// now and round again, and it closes *Missed a note?*, which would hold Repeat silent (ADR 0373 D3, D4).
    func select(_ index: Int) {
        guard labels.indices.contains(index) else { return }
        placedNote = nil
        active = index
        if repeats {
            if player.isPlaying { player.stop() }
            addingNote = false
            repeatCue.play(index)
        } else {
            hearSlice()
        }
    }

    /// The active chip's moment: the real recording, from just before the first tap of its phrase through
    /// the chip's own, so it ends on the note being named. If the strip is playing the loop, it stops
    /// first: a slice never plays over the loop.
    func hearSlice() {
        if player.isPlaying { player.stop() }
        let phrase = NamingStrip.phrase(endingAt: active, notes: phraseNotes)
        sounding = phrase
        player.playSlice(from: taps[phrase.lowerBound].seconds, to: taps[active].seconds)
    }

    /// Move to the next chip after a name is saved on By ear, if there is one. Silent: the player asks to
    /// hear it, or Repeat follows it (ADR 0373 D3). By ear has no marks, so nothing stays behind.
    func advance() {
        placedNote = nil
        if active < labels.count - 1 { active += 1 }
    }

}
