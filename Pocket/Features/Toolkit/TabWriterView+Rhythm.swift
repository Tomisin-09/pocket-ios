import SwiftUI

// **Rhythm** in the tab writer (ADR 0341 D9, board 5): the row under the title that opens the Rhythm sheet,
// and with a time signature the *Length* control and the tally. Split out for file length.
extension TabWriterView {

    /// *Rhythm*, and what it is: *None*, *4/4*, *4/4 · with a pickup*.
    var rhythmRow: some View {
        Button { showingRhythm = true } label: {
            HStack(spacing: 10) {
                Text(NoteLength.quarter.glyph)
                    .font(.futura(.headline))
                    .foregroundStyle(PocketColor.toolkit)
                    .accessibilityHidden(true)
                Text("Rhythm")
                    .font(.futura(.subheadline, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                Spacer(minLength: 8)
                Text(draft.content.meter?.summary ?? "None")
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(PocketColor.surfaceSubtle))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rhythm")
        .accessibilityValue(draft.content.meter?.summary ?? "None")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("tab.rhythm")
    }

    /// *Length*, as Draw your own has it (D1): the picked note's, or the next one's.
    var lengthRow: some View {
        let resting = draft.selected.map { draft.content.labels[$0] == nil } ?? false
        return NoteLengthControl(twelfths: lengthBinding,
                                 caption: NoteLengthControl.caption(selected: draft.selected, isRest: resting),
                                 canApplyToAll: !draft.isEmpty,
                                 applyToAll: { change { $0.setAllLengths(lengthInHand) } },
                                 prefix: "tab", tint: PocketColor.toolkit)
    }

    /// The length shown. Set, it changes the picked note and becomes the one in hand.
    private var lengthBinding: Binding<Int> {
        Binding(get: { draft.shownLength(inHand: lengthInHand) },
                set: { twelfths in
                    lengthInHand = twelfths
                    if let note = draft.selected { change { $0.setLength(twelfths, at: note) } }
                })
    }

    /// The length a note placed at the + gets: the one in hand with a time signature, and an eighth on
    /// *None*, so a note written there starts as an eighth when rhythm comes on, as older notes do.
    var newLength: Int {
        draft.content.meter == nil ? TabContent.defaultLength : lengthInHand
    }

    /// *4 bars · 30 notes, 2 rests · ½ beat short*, a pickup not counted as a bar.
    var tally: String {
        guard let meter = draft.content.meter, !draft.isEmpty else { return "Nothing placed yet" }
        let rests = draft.content.labels.filter { $0 == nil }.count
        let notes = draft.count - rests
        let total = draft.content.lengths.reduce(0, +)
        let bars = meter.bars(spanning: total)
        let short = meter.shortOfBar(total)
        return "\(bars) \(bars == 1 ? "bar" : "bars") · \(notes) \(notes == 1 ? "note" : "notes")"
            + (rests > 0 ? ", \(rests) \(rests == 1 ? "rest" : "rests")" : "")
            + (short > 0 ? " · \(meter.span(short)) short" : "")
    }

    /// The length the writer opens holding: the last note's when it's one of the four, else an eighth.
    static func openingLength(_ content: TabContent) -> Int {
        if let last = content.lengths.last, NoteLength(rawValue: last) != nil { return last }
        return TabContent.defaultLength
    }
}
