import Foundation

/// A row of notes that has **lengths and ties** (ADR 0341): Draw your own's drill, and a written tab, which
/// keeps them whether or not it has a time signature (D9). Each slot has a length in twelfths of a beat and
/// a tie flag, parallel to `labels`, kept aligned through every insert and removal by the content itself.
protocol RhythmicRowContent: NoteRowContent {
    var lengths: [Int] { get set }
    var ties: [Bool] { get set }
    /// Whether the note at `index` can be held on from the slot before.
    static func canTie(_ index: Int, of labels: [PieceLabel?]) -> Bool
    /// What *Tie* at the + writes to hold `label` on: its place on the neck alone, or `nil` when it has none.
    static func held(_ label: PieceLabel?) -> PieceLabel?
    /// Every slot at `twelfths`, the notes kept: *All notes*.
    func withAllLengths(_ twelfths: Int) -> Self
}

// **Lengths, ties and rests** (ADR 0341 D1, D4, D9): what the *Length* control, *Tie* and *Rest* do to a
// draft, the same in Draw your own and the tab writer. Pure and SwiftUI-free, so they're unit-tested.
extension NoteRowDraft where Content: RhythmicRowContent {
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
    mutating func setAllLengths(_ twelfths: Int) {
        change { $0.withAllLengths(max(1, twelfths)) }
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

    /// *Rest*: a rest at the +, or over the picked note, moving on as placing does (ADR 0336 D2).
    mutating func rest() {
        awaitingStart = nil
        if let note = selected {
            replace(note, with: nil)
        } else {
            insert(nil)
        }
    }

    /// Whether *Tie* can act (ADR 0341 D4): on a picked note that's tied already or could be (`canTie`); at
    /// the +, when there's a note just before it to hold on, one that didn't slide off (ADR 0420 D4).
    var canTie: Bool {
        if let note = selected { return content.ties[note] || Content.canTie(note, of: content.labels) }
        return slot > 0 && Content.held(content.labels[slot - 1]) != nil
    }

    /// Whether the picked note is tied: *Tie* shows lit.
    var isTied: Bool {
        guard let note = selected, content.ties.indices.contains(note) else { return false }
        return content.ties[note]
    }

    /// *Tie* (ADR 0341 D4). On a picked note it ties it to the note before, or unties it, and stays on it. At
    /// the + it **holds the note before on**: a copy of its place on the neck, tied, at `length`, and the +
    /// moves on past it, as placing does. A bend or vibrato on the note held is its own.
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
        guard let held = Content.held(content.labels[slot - 1]) else { return }
        adding(length: length) { $0.insert(held) }
        guard let added = marked else { return }
        change { content in
            var changed = content
            changed.ties[added] = true
            return changed
        }
    }
}
