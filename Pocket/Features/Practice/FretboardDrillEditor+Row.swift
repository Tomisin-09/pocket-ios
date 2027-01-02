import SwiftUI

// **The row** (ADR 0336 D2): the drill's notes as chips in one line that keeps the note in hand in the
// middle, rests as chips of their own, joins between chips, and bar lines where the lengths add up, with the
// rhythm drawn under the chips and ties over them (ADR 0341 D2–D4). The one open slot is the **+**, at the
// end while writing or in front of a note after *Insert before*. Split out for file length.
extension FretboardDrillEditor {

    /// The header, the chips, and the line under them, as one row.
    var rowSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            rowHeader
            strip
            rowLine
        }
    }

    // MARK: - Header

    /// *Note 6 of 12* or *Note 13, new*, and what the run holds: *2 bars · 12 notes, 1 rest*, with how short
    /// the last bar is when it isn't full (ADR 0341 D2): *· ½ beat short*.
    private var rowHeader: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(draft.selected.map { "Note \($0 + 1) of \(draft.count)" } ?? "Note \(draft.slot + 1), new")
                .font(.futura(.subheadline, weight: .semibold))
                .monospacedDigit()
            Spacer(minLength: 8)
            Text(tally)
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private var tally: String {
        let rests = draft.content.labels.filter { $0 == nil }.count
        let notes = draft.count - rests
        guard !draft.isEmpty else { return "Nothing placed yet" }
        let bars = (rhythm.total + rhythm.bar - 1) / rhythm.bar
        let short = rhythm.shortOfBar
        return "\(bars) \(bars == 1 ? "bar" : "bars") · \(notes) \(notes == 1 ? "note" : "notes")"
            + (rests > 0 ? ", \(rests) \(rests == 1 ? "rest" : "rests")" : "")
            + (short > 0 ? " · \(DrillRowRhythm.beats(short)) short" : "")
    }

    /// The run's rhythm as the row draws it: its lengths against the meter.
    private var rhythm: DrillRowRhythm {
        DrillRowRhythm(lengths: draft.content.lengths, isNote: draft.content.labels.map { $0 != nil },
                       beatsPerBar: beatsPerBar)
    }

    // MARK: - The chips

    private var strip: some View {
        let rhythm = rhythm
        return ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(0...draft.count), id: \.self) { index in
                        if rhythm.barLine(before: index), index < draft.count || index == draft.slot { barLine }
                        if index == draft.slot { slotChip }
                        if index < draft.count {
                            if let join = NeckJoin.symbol(into: index, of: draft.content.labels) { joinMark(join) }
                            noteChip(index)
                        }
                    }
                    // While the + is in front of a note, a quieter one at the end goes back to writing there.
                    if draft.slot < draft.count {
                        chipShape(lit: false) { Text("+").font(.futura(.headline)) }
                            .opacity(0.6)
                            .onTapGesture { draft.pickEnd() }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Back to the end")
                            .accessibilityAddTraits(.isButton)
                            .accessibilityIdentifier("drill.end")
                    }
                }
                .fixedSize(horizontal: false, vertical: true)       // every chip as tall as the tallest
                // Room over the chips for a tie's arc, and under them for stems, beams and a triplet's 3.
                .padding(.top, 14)
                .padding(.bottom, DrillRowRhythmMarks.stem + 16)
                .overlayPreferenceValue(DrillChipBoundsKey.self) { chips in
                    DrillRowRhythmMarks(rhythm: rhythm, ties: draft.content.ties, chips: chips, tint: tint)
                }
            }
            .onAppear { proxy.scrollTo(litID, anchor: .center) }
            .onChange(of: draft) { withAnimation { proxy.scrollTo(litID, anchor: .center) } }
        }
        // Past here the row would push the neck it's written on off a phone.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// Typed ids, so a scroll to the + can't land on a note that happens to share its number.
    private enum ChipID: Hashable {
        case slot
        case note(Int)
    }

    private var litID: ChipID { draft.selected.map(ChipID.note) ?? .slot }

    private var slotChip: some View {
        let lit = draft.selected == nil
        let length = NoteLength(rawValue: lengthInHand)
        return chipShape(lit: lit) {
            VStack(spacing: 0) {
                Text("+").font(.futura(.headline))
                // The length the note placed here gets (ADR 0341 D1).
                Text(length?.glyph ?? "").font(.futura(.caption2, weight: .semibold))
            }
        }
        .onTapGesture { draft.slot == draft.count ? draft.pickEnd() : draft.lightSlot() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel((draft.slot < draft.count ? "Add a note before note \(draft.slot + 1)"
                                                      : "Add note \(draft.count + 1)")
                            + (length.map { ", \($0.spoken)" } ?? ""))
        .accessibilityAddTraits(lit ? [.isButton, .isSelected] : .isButton)
        .id(ChipID.slot)
        .accessibilityIdentifier("drill.slot")
    }

    private func noteChip(_ index: Int) -> some View {
        let lit = draft.selected == index
        let note = draft.content.labels[index]?.singleNote
        let tied = draft.content.ties[index]
        return chipShape(lit: lit, marked: draft.marked == index && !lit) {
            VStack(spacing: 0) {
                Text("\(index + 1)")
                    .font(.futura(.caption2))
                    .monospacedDigit()
                // The marks after the fret, as tab writes them (ADR 0336 D6): 7b9, 7b9r, 7pb9, 7b¼, 7~, 7\.
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    // A tied note in brackets, as tab writes one held on (ADR 0341 D4): (7).
                    Text(note.map { tied ? "(\($0.fret))" : "\($0.fret)" } ?? "–")
                        .font(.futura(.headline, weight: .bold))
                    if let marks = note.map(Self.chipMarks), !marks.isEmpty {
                        Text(marks).font(.futura(.caption2, weight: .bold))
                    }
                }
                .monospacedDigit()
                Text(note.map { stringName($0.string) } ?? "rest")
                    .font(.futura(.caption2))
            }
        }
        .anchorPreference(key: DrillChipBoundsKey.self, value: .bounds) { [index: $0] }
        .onTapGesture { pick(index) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(chipWords(index, note: note, tied: tied))
        .accessibilityAddTraits(lit ? [.isButton, .isSelected] : .isButton)
        .id(ChipID.note(index))
        .accessibilityIdentifier("drill.chip.\(index)")
    }

    /// A note's marks, short enough for a chip: `b9`, `b9r` (let down), `pb9` (pre-bent), `b¼`, `~`, and `\` or `/`
    /// slid off. The bent pitch is named as a fret, as tab names it; the chip's spoken label says it in words.
    nonisolated static func chipMarks(_ note: FrettedNote) -> String {
        let bend = note.bend > 0 ? (note.preBent ? "pb" : "b") + "\(note.bentFret)" + (note.releases ? "r" : "")
            : note.bendTab
        return bend + (note.vibrato ? "~" : "") + (note.slideOff?.symbol ?? "")
    }

    /// A chip's box: lit in the accent while it's the one the neck acts on, ringed while the marks are on it.
    /// As wide as a marked note needs, 40 points at least, and as tall as its lines, 52 at least.
    private func chipShape(lit: Bool, marked: Bool = false, @ViewBuilder content: () -> some View) -> some View {
        content()
            .foregroundStyle(lit ? PocketColor.background : PocketColor.textPrimary)
            .padding(.horizontal, 4)
            .frame(minWidth: 40, minHeight: 52, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(lit ? tint : PocketColor.surfaceSubtle))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(marked ? tint : .clear, lineWidth: 2))
            .contentShape(Rectangle())
    }

    /// A hammer-on, pull-off or slide into the chip after it, as the tab writes it: `h`, `p`, `/`, `\`.
    private func joinMark(_ symbol: String) -> some View {
        Text(symbol)
            .font(.futura(.footnote, weight: .bold))
            .foregroundStyle(tint)
            .accessibilityHidden(true)
    }

    /// The line that closes a bar, drawn from the meter and the subdivision, never placed.
    private var barLine: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(PocketColor.textSecondary.opacity(0.6))
            .frame(width: 2, height: 40)
            .accessibilityHidden(true)
    }

    /// *Note 3, G fret 7, an eighth*, *tied to note 2* when it's held on, and *Note 4, an eighth rest*.
    private func chipWords(_ index: Int, note: FrettedNote?, tied: Bool) -> String {
        let twelfths = draft.content.lengths[index]
        let length = NoteLength(rawValue: twelfths)?.spoken ?? DrillRowRhythm.beats(twelfths)
        guard let note else { return "Note \(index + 1), \(length) rest" }
        return "Note \(index + 1), \(spoken(note)), \(length)" + (tied ? ", tied to note \(index)" : "")
    }

    private func stringName(_ string: Int) -> String {
        FretboardGrid.stringName(string, of: drill.stringCount)
    }

    private func spoken(_ note: FrettedNote) -> String {
        let name = stringName(note.string)
        return (note.fret == 0 ? "\(name) open" : "\(name) fret \(note.fret)")
            + note.marksWords.map { ", " + $0 }.joined()
    }

    // MARK: - The line under the row

    /// For a picked note: *Insert before N* and *Take note N out* (ADR 0235 D3, reused). Otherwise what a tap
    /// on the neck will do, in the writer's words (ADR 0337 D5): one line, under the row it fills, where a
    /// paragraph at the foot of the editor said it before.
    @ViewBuilder private var rowLine: some View {
        if let note = draft.selected {
            HStack(spacing: 18) {
                NamingControls.link("Insert before \(note + 1)", tint: tint) { change { $0.insertBefore(note) } }
                    .accessibilityIdentifier("drill.insertBefore")
                NamingControls.link("Take note \(note + 1) out", tint: tint) { change { $0.takeOut(note) } }
                    .accessibilityIdentifier("drill.takeOut")
            }
        } else if draft.slot < draft.count {
            NamingControls.hint("Each tap adds a note before \(draft.slot + 1).")
                .accessibilityIdentifier("drill.hint")
        } else {
            NamingControls.hint(draft.isEmpty ? "Tap the neck for the first note."
                                                 : "Tap the neck for note \(draft.count + 1).")
                .accessibilityIdentifier("drill.hint")
        }
    }

    // MARK: - Controls

    /// ↶ ↷, *Rest*, *Tie* and *Clear*, which is one step ↶ brings back. ↶ ↷ are the tab writer's bordered
    /// buttons (ADR 0337 D3), without its ⌘Z: here they share a form with the exercise's name field, whose own
    /// ⌘Z a shortcut would take. A rest written at the + takes the length in hand, as a note does (ADR 0341).
    var controlsRow: some View {
        HStack(spacing: 18) {
            HStack(spacing: 10) {
                EditHistoryButton.undo(enabled: history.canUndo, action: undo)
                    .accessibilityIdentifier("drill.undo")
                EditHistoryButton.redo(enabled: history.canRedo, action: redo)
                    .accessibilityIdentifier("drill.redo")
            }
            Spacer()
            Button("Rest") { change { $0.adding(length: lengthInHand) { $0.rest() } } }
                .accessibilityIdentifier("drill.rest")
            tieButton
            Button(role: .destructive) {
                change { $0 = DrillDraft(content: DrillContent(notesPerBeat: $0.content.notesPerBeat)) }
            } label: { Text("Clear").deleteWords() }
            .disabled(draft.isEmpty)
        }
        .font(.futura(.subheadline, weight: .semibold))
        .buttonStyle(.borderless)
        .tint(tint)
    }

    /// *Tie* (ADR 0341 D4): lit while the picked note is tied, and off where there's nothing to hold on.
    private var tieButton: some View {
        let held = draft.isTied
        return Button { change { $0.tie(length: lengthInHand) } } label: {
            Text("Tie")
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(tint.opacity(held ? 0.2 : 0)))
        }
        .disabled(!draft.canTie)
        .accessibilityValue(held ? "On" : "")
        .accessibilityHint(draft.selected == nil ? "Holds the note before on"
                                                 : "Holds this note on from the one before")
        .accessibilityIdentifier("drill.tie")
    }
}
