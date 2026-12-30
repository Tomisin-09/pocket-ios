import Foundation

/// **A note picked twice in a row** (ADR 0427 D4). The board lights places on the neck, so without a sign of its own the
/// second looks like the first held on. A run in a sequence has one at the top, where it turns, and one at the bottom,
/// where it goes round. Pure, and unit-tested in `PickedAgainTests` against what the recorded guitar plays.
extension FretboardDrill {
    /// Whether the note in `slot` is the one in `lit`, just played, picked again: the same place, straight after it,
    /// round the end of the run too. A tie isn't, since it holds the note on (ADR 0341 D4), unless it's the run's first,
    /// which is picked each time round (`DrillLine`). `lit` is the slot the board had lit, `nil` for none, and what comes
    /// after nothing is a first note. A board that plays chords says nothing: there a place can stay lit as part of the
    /// next one (ADR 0313).
    func picksAgain(at slot: Int?, after lit: Int?) -> Bool {
        guard chords == nil, let slot, let lit, notes.indices.contains(slot),
              lit == (slot == 0 ? noteCount : slot) - 1,
              let now = notes[slot], let before = notes[lit], now.position == before.position else { return false }
        return slot == 0 || now.tied != true
    }
}
