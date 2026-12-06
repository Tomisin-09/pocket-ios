import Foundation

// **Lengths and ties** in Draw your own (ADR 0341 D1, D4): what the *Length* control and *Tie* do to the
// draft. Pure and SwiftUI-free, beside `DrillDraft`'s other rules, so they're unit-tested.
extension NoteRowDraft where Content == DrillContent {
    /// The length the *Length* control shows: the picked slot's, else `inHand`, the one the next note gets.
    func shownLength(inHand: Int) -> Int {
        guard let note = selected, content.lengths.indices.contains(note) else { return inHand }
        return content.lengths[note]
    }

    /// *Length* on slot `index`: it takes `twelfths`. Where the writer is stays put.
    mutating func setLength(_ twelfths: Int, at index: Int) {
        guard content.lengths.indices.contains(index) else { return }
        change { content in
            var changed = content
            changed.lengths[index] = max(1, twelfths)
            return changed
        }
    }

    /// *All notes*: every slot, rests too, at one length, **keeping the notes** (ADR 0336 D4, now 0341 D1).
    /// On an empty drawing it sets the rate the drawing starts at.
    mutating func setAllLengths(_ twelfths: Int) {
        change { content in
            var changed = content
            changed.lengths = Array(repeating: max(1, twelfths), count: content.count)
            changed.notesPerBeat = NoteLength(rawValue: twelfths)?.perBeat ?? content.notesPerBeat
            return changed
        }
    }

    /// `edit`, and when it put a slot in at the + (a note placed there, a rest written there), that slot
    /// at `length`: the length in hand sticks for every note placed after it (ADR 0341 D1). A note changed
    /// where it was keeps its own length.
    mutating func adding(length: Int, _ edit: (inout Self) -> Void) {
        let before = count
        edit(&self)
        guard count == before + 1, let added = marked else { return }
        setLength(length, at: added)
    }

    /// Whether *Tie* can act (ADR 0341 D4): on a picked note that's tied already or could be
    /// (`DrillContent.canTie`); at the +, when there's a note just before it to hold on.
    var canTie: Bool {
        if let note = selected { return content.ties[note] || DrillContent.canTie(note, of: content.labels) }
        return slot > 0 && content.labels[slot - 1]?.singleNote != nil
    }

    /// Whether the picked note is tied: *Tie* shows lit.
    var isTied: Bool {
        guard let note = selected, content.ties.indices.contains(note) else { return false }
        return content.ties[note]
    }

    /// *Tie* (ADR 0341 D4). On a picked note it ties it to the note before, or unties it, and stays on it. At
    /// the + it **holds the note before on**: a copy of it at the same string and fret, tied, at `length`,
    /// and the + moves on past it, as placing does. The copy is the note's place only: a bend or vibrato on
    /// the note held is its own.
    mutating func tie(length: Int) {
        guard canTie else { return }
        awaitingStart = nil
        if let note = selected {
            change { content in
                var changed = content
                changed.ties[note].toggle()
                return changed
            }
            return
        }
        guard let held = content.labels[slot - 1]?.singleNote else { return }
        adding(length: length) { $0.insert(.fretted(string: held.string, fret: held.fret)) }
        guard let added = marked else { return }
        change { content in
            var changed = content
            changed.ties[added] = true
            return changed
        }
    }
}
