import SwiftUI

/// **The neck you place notes on** (ADR 0227 D3–D5, 0230, 0234 D3–D4), shared by *Name the notes* and the
/// tab writer (ADR 0235 D9) so the two can't drift apart. A guitar's neck since ADR 0336 D7,
/// every empty spot carrying its note name while *Names* is on, the note being worked on bold on the
/// practice tint, the three notes before it filled and the three after it ringed, each numbered, and the
/// other placed notes in ink; then *Chords*, *Into it*, *Bend* and *Vibrato* under it.
///
/// It holds no state of its own. The answers come in as `labels` and go back through `write`, one step of
/// the owner's history each; where the neck is comes in as `cursor`; and a tap on the neck goes to `onPlace`,
/// since placing means something different to each owner: Name the notes names the note it's on, the writer
/// fills its + with a new note. The rules themselves are `NeckEditing`'s. What it says that differs between
/// hearing and writing is `voice`. The instrument row's ends are the owner's (`leading`, `trailing`), either side
/// of the *Names* pill, whose setting the editor reads for itself (`NeckNamesSetting`), so the owners pass nothing.
/// Draw your own draws it in two pieces, the neck and then the marks, with its row between them (`piece`,
/// ADR 0337 D5).
struct NeckNoteEditor<Leading: View, Trailing: View>: View {
    /// One per note, `nil` where there's none. For the writer, its + is an empty note here.
    let answers: [PieceLabel?]
    @Binding var cursor: NeckCursor
    let tuning: NamingTuning
    let spelling: NoteSpelling
    /// *note* or *chord*, as the owner counts them.
    let noun: String
    let voice: NeckEditorVoice
    /// The fret the board scrolls to, which the owner sets when its note changes rather than on every tap,
    /// so placing a note never slides the board out from under the finger.
    let scrollTarget: Int?
    /// While the owner plays, the note being heard, which glows moving the way it was played.
    var hearing: Int?
    /// What a lit *Higher*, *Same* or *Lower* dims (ADR 0301 D3), from Name the notes; the tab writer has
    /// no recording to compare by ear, so it passes none. *Into it*'s own dim wins while it waits (D8).
    var narrowing: NeckNarrowing?
    /// The owner's line under the neck: what a lit arrow is doing (ADR 0301 D7).
    var footnote: String?
    /// New answers, as one step of the owner's history.
    let write: ([PieceLabel?]) -> Void
    /// A tap on the neck.
    let onPlace: (_ string: Int, _ fret: Int) -> Void
    /// A tap on a string's ✕, pinned beside the letters (ADR 0262 D2).
    let onMute: (_ string: Int) -> Void
    /// *Guitar · Standard ›* tapped: the owner opens its instrument sheet. `nil` where the instrument is
    /// chosen elsewhere, as Draw your own's is, with the rest of the exercise (ADR 0336 D1).
    let onInstrument: (() -> Void)?
    /// What the owner puts at the left of the instrument row, where an instrument it doesn't choose here would
    /// be: Draw your own's *Guide* (ADR 0337 D2), so the guide and *Names* share one row over the neck.
    let leading: Leading
    /// What the owner puts at the right of the instrument row: Name the notes' ↶ ↷ (ADR 0252 D3). The tab
    /// writer's sit above the neck already, so it passes nothing.
    let trailing: Trailing
    /// What this owner's neck offers under it (ADR 0336 D1): everything for Name the notes and the writer.
    var parts: NeckEditorParts = .all
    /// The highest fret the board draws: a piece's 22, or a drill's 24 (ADR 0336 D1).
    var maxFret: Int = PieceLabel.maxFret
    /// Draw your own's guide (ADR 0107, 0336 D1), marked on the empty spots; `nil` when it's off.
    var guide: NeckGuide?
    /// All of it, or for Draw your own, which puts its row between them, the neck or the marks (ADR 0337 D5).
    var piece: NeckEditorPiece = .whole
    /// Name the notes' practice terracotta, unless the owner sets another (`neckAccent`).
    @Environment(\.neckAccent) var accent

    var body: some View {
        NeckNamesSetting(voice: voice) { showsNames in
            editor(showsNames: showsNames)
        }
    }

    private func editor(showsNames: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if piece.drawsNeck { neck(showsNames: showsNames) }
            if piece.drawsMarks {
                marksControls
                    .padding(.top, piece == .whole ? 4 : 0)
            }
        }
    }

    /// The instrument row, the board, and the lines that say what the note in hand is.
    @ViewBuilder private func neck(showsNames: Binding<Bool>) -> some View {
        let neighbours = NeckNeighbours.marks(labels, active: active)
        let mutes = NeckNeighbours.mutes(labels, active: active)
        instrumentRow(showsNames: showsNames)
        FretNeckBoard(stringNames: stringNames, maxFret: maxFret, scrollTarget: scrollTarget,
                      headroom: Self.marksHeadroom, showsPinned: parts.mutes,
                      dots: dots(neighbours)) { string, fret in
            neckSpot(string: string, fret: fret, mark: neighbours[NeckSpot(string: string, fret: fret)],
                     showsName: showsNames.wrappedValue)
        } marks: {
            // The marks are drawn on the note they go on, which after a placement is the one just placed.
            NeckMarksLayer(notes: labels[marked]?.frettedNotes ?? [],
                           previous: marked > 0 ? labels[marked - 1]?.frettedNotes ?? [] : [],
                           join: NeckJoin.symbol(into: marked, of: labels),
                           stringCount: tuning.openMidi.count, maxFret: maxFret,
                           headroom: Self.marksHeadroom,
                           notesNumbered: cursor.marksNoteIsNumbered(count: labels.count))
        } beneath: {
            // While the loop or a phrase plays, the note being heard glows, moving the way it was played.
            HeardGlows(motions: hearing.map { HaloMotion.motions(into: $0, of: labels) } ?? [], token: hearing,
                       headroom: Self.marksHeadroom)
        } pinned: { string in
            muteSpot(string: string, mark: mutes[string])
        }
        if let footnote {
            Text(footnote)
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("naming.direction.line")
        }
        byEarLine
        if let shape = NeckShape.read(labels[active]?.frettedNotes ?? [], openMidi: tuning.openMidi) {
            let name = Text(shape.name(spelling: spelling)).bold().foregroundStyle(accent)
            Text("\(shape.word) · \(name)")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
        }
        if parts.chords { chordsControls }
    }

    /// The spots drawn as a dot, so the wood leaves out an inlay beside one, where it read as a second, smaller
    /// note (ADR 0337 D7): every placed note, and with the guide on, the guide's.
    private func dots(_ neighbours: [NeckSpot: NeckNeighbours.Mark]) -> Set<NeckSpot> {
        var spots = Set(neighbours.keys)
        guard let guide else { return spots }
        for string in tuning.openMidi.indices {
            for fret in 0...maxFret {
                let pitchClass = ((tuning.openMidi[string] + fret) % 12 + 12) % 12
                if guide.mark(pitchClass: pitchClass) != nil { spots.insert(NeckSpot(string: string, fret: fret)) }
            }
        }
        return spots
    }

    /// What the note in hand is when it was named by ear, with no place on the neck: muted, or a name.
    @ViewBuilder private var byEarLine: some View {
        if labels[active] == .muted {
            Text("Named by ear as \(Text("muted").bold()), with no string. Tap a ✕ to say which, or place a "
                 + "note to replace it.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        } else if let byEar = labels[active], !byEar.isOnTheNeck,
           let name = byEar.name(openMidi: tuning.openMidi, spelling: spelling) {
            Text("Named by ear as \(Text(name).bold()). It can’t be drawn here; placing a note replaces it.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The instrument on the left; *Names* and the owner's on the right. The question over it went (0252 D3):
    /// the row says what the strings are, and the neck under it is where you place.
    @ViewBuilder private func instrumentRow(showsNames: Binding<Bool>) -> some View {
        if let onInstrument {
            HStack(spacing: 8) {
                Button {
                    onInstrument()
                } label: {
                    Text("\(tuning.label) \(Image(systemName: "chevron.right"))")
                        .font(.futura(.caption))
                }
                .buttonStyle(.borderlessInSheet)
                .tint(accent)
                .accessibilityLabel("Instrument and tuning, \(tuning.label)")
                leading
                Spacer(minLength: 8)
                NeckNamesPill(isOn: showsNames)
                trailing
            }
        } else {
            // Draw your own's *Guide* says a key and a scale. Where that leaves no room for the rest, they go under it,
            // and its name is whole (ADR 0433 D2).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    leading
                    Spacer(minLength: 8)
                    NeckNamesPill(isOn: showsNames)
                    trailing
                }
                VStack(alignment: .leading, spacing: 0) {
                    leading
                    HStack(spacing: 8) {
                        Spacer(minLength: 0)
                        NeckNamesPill(isOn: showsNames)
                        trailing
                    }
                }
            }
        }
    }

    /// Room above the top string for a bend's arrow and a vibrato's wave.
    private static var marksHeadroom: CGFloat { 16 }

    /// The strings' names down the left edge, thinnest first, as the tab names them.
    private var stringNames: [String] {
        TabLine.stringNames(openMidi: tuning.openMidi).map { $0.trimmingCharacters(in: .whitespaces) }
    }

    /// A dot with its note name, spelled for the key (ADR 0123): `NeckSpotDot`, which *Watch it on the neck*
    /// draws too (ADR 0254). **A faint name is a map, not a hint:** it reads the same whatever you heard, so
    /// it can't point at the answer. A placed note is drawn by where it sits in the pass from the note being
    /// named (`NeckNeighbours`). An empty spot is the wood, its name there while `showsName` (ADR 0336 D7);
    /// VoiceOver says the name either way, since the switch is about what the neck looks like.
    private func neckSpot(string: Int, fret: Int, mark: NeckNeighbours.Mark?, showsName: Bool) -> some View {
        let isPlaced = mark?.tier == .current
        // In a shape, the ringed note is the one bend and vibrato go on.
        let markedNotes = labels[marked]?.frettedNotes ?? []
        let isRinged = markedNotes.count > 1 && string == ringed
            && markedNotes.contains { $0.string == string && $0.fret == fret }
        let pitchClass = ((tuning.openMidi[string] + fret) % 12 + 12) % 12
        let name = spelling.name(pitchClass: pitchClass)
        let guideMark = guide?.mark(pitchClass: pitchClass)
        // While *Into it* waits for a start, only the frets it could have come from stay bright; otherwise a
        // lit arrow dims the spots the note can't be (ADR 0301 D3, D8). Dimmed, never locked.
        let dimmed = awaitingStart.map { request in
            !markedNotes.contains { $0.string == string && $0.fret == fret }
                && !NeckJoin.accepts(string: string, fret: fret, asStartOf: markedNotes, for: request)
        } ?? narrowing?.dims(string: string, fret: fret) ?? false
        return Button {
            onPlace(string, fret)
        } label: {
            NeckSpotDot(name: name, tier: mark?.tier, number: mark.map { $0.note + 1 }, isRinged: isRinged,
                        isDimmed: dimmed, guide: guideMark, guideIsOn: guide != nil,
                        surface: fret == 0 ? .open : .wood, showsName: showsName)
        }
        .buttonStyle(.inSheet(NeckSpotButtonStyle()))
        .accessibilityLabel("\(stringNames[string]) string, \(fret == 0 ? "open" : "fret \(fret)"), \(name)"
                            + Self.guideWords(guideMark) + Self.neighbourWords(mark, noun: noun)
                            + (dimmed ? ", dimmed" : ""))
        .accessibilityAddTraits(isPlaced ? .isSelected : [])
        .accessibilityHint(isRinged ? "Ringed. Tap again to take it out." : "")
    }

    /// A string's ✕ (ADR 0262 D2), pinned beside the letters so it's in reach at any fret, and tapped like
    /// any spot. Drawn as a dot is, by where the nearest tap that muted the string sits from the one being
    /// named; a heard ✕ glows. While *Into it* waits for a start it's dimmed and off: a start is a fret. A lit
    /// arrow dims it too, since a muted note has no pitch, but it still takes a tap (ADR 0301 D3).
    private func muteSpot(string: Int, mark: NeckNeighbours.Mark?) -> some View {
        let isPlaced = mark?.tier == .current
        let isHeard = PieceNeck.heardMutes(hearing, of: labels).contains(string)
        let dimmed = awaitingStart != nil || narrowing?.dimsMute(string: string) == true
        return Button {
            onMute(string)
        } label: {
            NeckSpotDot(name: PieceLabel.mutedName, tier: mark?.tier, number: mark.map { $0.note + 1 },
                        isDimmed: dimmed)
                .background {
                    if isHeard { Circle().fill(accent.opacity(0.42)).frame(width: 36, height: 36) }
                }
        }
        .buttonStyle(.inSheet(NeckSpotButtonStyle()))
        .disabled(awaitingStart != nil)
        .accessibilityLabel("\(stringNames[string]) string, muted" + Self.neighbourWords(mark, noun: noun)
                            + (dimmed ? ", dimmed" : ""))
        .accessibilityAddTraits(isPlaced ? .isSelected : [])
        .accessibilityIdentifier("neck.mute.\(string)")
    }

    /// Write what a rule gave back: the answers as one step of the history (only when they changed), then
    /// where the neck is.
    func apply(_ edit: NeckEditing.Edit) {
        if edit.labels != labels { labels = edit.labels }
        cursor = edit.cursor
    }

    // MARK: - Chords (ADR 0227 D4)

    // The *Chords* switch turns a tap from "replace the note" into "one note per string", the rule the My
    // chords placer already uses, so a double-stop, a triad and a six-string chord are the same gesture.
    var chordsControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            // The ⓘ sits beside the switch, never in its label (`InfoPopoverButton`).
            HStack(spacing: 2) {
                rowTitle("Chords")
                InfoPopoverButton(subject: "Chords", info: voice.chordsInfo)
                    .padding(.vertical, -8)
                Spacer(minLength: 8)
                Toggle("Chords", isOn: $cursor.chordsOn)
                    .labelsHidden()
                    .tint(accent)
            }
            if chordsOn {
                Text("Tap other strings to build a chord, one note per string, as in My chords, or a ✕ to "
                     + "mute a string. Tap a note twice to take it out. Bend and vibrato go on the ringed note.")
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - What the editor reads, by the names the sheet's code has always used

extension NeckNoteEditor {
    /// The answers, read and written: a write is one step of the owner's history.
    var labels: [PieceLabel?] {
        get { answers }
        nonmutating set { write(newValue) }
    }
    var active: Int {
        get { cursor.active }
        nonmutating set { cursor.active = newValue }
    }
    var placedNote: Int? {
        get { cursor.placedNote }
        nonmutating set { cursor.placedNote = newValue }
    }
    var ringed: Int? {
        get { cursor.ringed }
        nonmutating set { cursor.ringed = newValue }
    }
    var awaitingStart: LeadInRequest? {
        get { cursor.awaitingStart }
        nonmutating set { cursor.awaitingStart = newValue }
    }
    var chordsOn: Bool { cursor.chordsOn }
    /// The note the marks go on: the one just placed while the owner has moved past it, else `active`.
    var marked: Int { cursor.marked(count: labels.count) }

    func hint(_ text: String) -> some View { NamingControls.hint(text) }
    func link(_ title: String, action: @escaping () -> Void) -> some View {
        NamingControls.link(title, tint: accent, action: action)
    }

    /// The title of a control under the neck, *Chords*, *Into it* and *Bend*, one size so they read as
    /// one set.
    func rowTitle(_ text: String) -> some View {
        Text(text)
            .font(.futura(.subheadline))
            .lineLimit(1)
    }

    /// Notes on the neck as tab says them, string then fret then marks, lowest string first: "B8",
    /// "G7b9~", and a string struck dead as its name and a ✕ (ADR 0262 D4): "A✕·D5·G5".
    func fretText(_ notes: [FrettedNote]) -> String { Self.fretText(notes, openMidi: tuning.openMidi) }

    nonisolated static func fretText(_ notes: [FrettedNote], muted: Set<Int> = [], openMidi: [Int]) -> String {
        let names = TabLine.stringNames(openMidi: openMidi)
        func name(_ string: Int) -> String {
            names.indices.contains(string) ? names[string].trimmingCharacters(in: .whitespaces) : "?"
        }
        let entries = notes.map { (string: $0.string, text: name($0.string) + TabLine.cell($0)) }
            + muted.map { (string: $0, text: name($0) + PieceLabel.mutedName) }
        return entries.sorted { $0.string > $1.string }.map(\.text).joined(separator: "·")
    }

    /// An answer's notes and ✕s as tab says them, or `""` for one that isn't on the neck.
    nonisolated static func fretText(_ label: PieceLabel?, openMidi: [Int]) -> String {
        fretText(label?.frettedNotes ?? [], muted: label?.mutedStrings ?? [], openMidi: openMidi)
    }
}

// MARK: - The notes around the one being named (ADR 0234 D4)

extension NeckNoteEditor {
    /// What the guide says of a spot: ", in the guide", or ", the guide's root".
    nonisolated static func guideWords(_ mark: NeckGuide.Mark?) -> String {
        switch mark {
        case .root?: return ", the guide's root"
        case .tone?: return ", in the guide"
        case nil: return ""
        }
    }

    /// Where a placed note sits from the one being named, said after the spot: ", note 11, 1 before".
    nonisolated static func neighbourWords(_ mark: NeckNeighbours.Mark?, noun: String) -> String {
        guard let mark else { return "" }
        let note = "\(noun) \(mark.note + 1)"
        switch mark.tier {
        case .before(let steps): return ", \(note), \(steps) before"
        case .after(let steps): return ", \(note), \(steps) after"
        case .current: return ", this \(noun)"
        case .other: return ", \(note)"
        }
    }
}

// MARK: - The accent (ADR 0235 D3)

private struct NeckAccentKey: EnvironmentKey {
    static let defaultValue: Color = PocketColor.practice
}

extension EnvironmentValues {
    /// The neck editor's colour: the current spot, the neighbours, the marks and the switches. Name the
    /// notes' Practice colour by default; the tab writer sets the Toolkit's, where it lives.
    var neckAccent: Color {
        get { self[NeckAccentKey.self] }
        set { self[NeckAccentKey.self] = newValue }
    }
}
