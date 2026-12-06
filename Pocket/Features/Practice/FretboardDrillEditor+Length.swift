import SwiftUI

// **Length** (ADR 0341 D1, D6): the length of the note in hand, under the row it changes, where the
// subdivision was. Split out for file length.
extension FretboardDrillEditor {

    /// *Length*, what it acts on, and *All notes*; the four lengths; and what the tempo is counted in.
    var lengthRow: some View {
        let resting = draft.selected.map { draft.content.labels[$0] == nil } ?? false
        return NoteLengthControl(twelfths: lengthBinding,
                                 caption: NoteLengthControl.caption(selected: draft.selected, isRest: resting),
                                 canApplyToAll: !draft.isEmpty,
                                 applyToAll: { change { $0.setAllLengths(lengthInHand) } },
                                 footnote: rateLine, prefix: "drill", tint: tint)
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
