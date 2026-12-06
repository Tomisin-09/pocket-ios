import SwiftUI

// **Length** (ADR 0341 D1, D6): the length of the note in hand, under the row it changes, where the
// subdivision was. Split out for file length.
extension FretboardDrillEditor {

    /// *Length*, what it acts on, and *All notes*; the four lengths; and what the tempo is counted in.
    var lengthRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Length")
                    .font(.futura(.subheadline, weight: .semibold))
                Text(lengthCaption)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 8)
                Button("All notes") { change { $0.setAllLengths(lengthInHand) } }
                    .font(.futura(.subheadline, weight: .semibold))
                    .buttonStyle(.borderless)
                    .tint(tint)
                    .disabled(draft.isEmpty)
                    .accessibilityHint("Gives every note and rest this length")
                    .accessibilityIdentifier("drill.allLengths")
            }
            Picker("Note length", selection: lengthBinding) {
                ForEach(NoteLength.allCases) { length in
                    Text("\(length.glyph) \(length.label)").tag(length.twelfths)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Note length")
            Text(rateLine)
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityIdentifier("drill.rate")
        }
    }

    /// The length shown, the picked slot's or the one in hand. Set, it changes the picked slot and becomes
    /// the one in hand; on an empty drawing it sets the rate the drawing starts at.
    private var lengthBinding: Binding<Int> {
        Binding(get: { draft.shownLength(inHand: lengthInHand) },
                set: { twelfths in
                    lengthInHand = twelfths
                    if let note = draft.selected {
                        change { $0.setLength(twelfths, at: note) }
                    } else if draft.isEmpty {
                        change { $0.setAllLengths(twelfths) }
                    }
                })
    }

    /// What *Length* acts on: the picked note and the next, or the next alone.
    private var lengthCaption: String {
        guard let note = draft.selected else { return "of the next note you place" }
        let what = draft.content.labels[note] == nil ? "rest" : "note"
        return "of \(what) \(note + 1), and the next you place"
    }

    /// What the tempo is counted in: the fastest note's rate (ADR 0341 D6, ADR 0121).
    private var rateLine: String {
        let rate = NoteRate(perBeat: draft.content.notesPerBeat).label.lowercased()
        let hasNotes = draft.content.labels.contains { $0 != nil }
        return hasNotes ? "Tempo is counted in \(rate), the fastest note in the run." : "Tempo is counted in \(rate)."
    }

    /// The length the editor opens holding: the last slot's when it's one of the four, else the even length
    /// of the drawing's rate.
    static func openingLength(_ content: DrillContent) -> Int {
        if let last = content.lengths.last, NoteLength(rawValue: last) != nil { return last }
        return NoteLength.twelfths(perBeat: content.notesPerBeat)
    }
}
