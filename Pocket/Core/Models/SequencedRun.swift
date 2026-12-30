import Foundation

/// **A run with a sequence** (ADR 0108, ADR 0428): what a scale's run and an arpeggio's share about the order they're
/// played in, on a guitar and on a bass.
protocol SequencedRun: BoxRun {
    /// The sequence chosen. The run plays it where it fits (`playedSequence`), and keeps it where it doesn't, so it's
    /// there again when the scale or the octaves go back.
    var chosenSequence: SequencePattern { get }
    /// Its notes within an octave, in semitones from its root, rising.
    var intervals: [Int] { get }
    var repeats: RunRepeats { get }
    /// Its notes from the lowest to the highest on `instrument`, before any sequence.
    func notesGoingUp(on instrument: Instrument) -> [FretNote]
}

extension SequencedRun {
    /// One cycle of a run with `count` notes going up, as indices into them: the way up in its sequence, then, up and
    /// back, the way down. Every note group and every note comes from this one list, so they can't come apart.
    func cycle(count: Int) -> [Int] {
        let sequence = chosenSequence.played(over: intervals, count: count)
        let ascent = sequence.indices(count: count)
        guard roundTrip else { return ascent }
        return ascent + sequence.descentIndices(ascentCount: ascent.count, repeats: repeats).map { ascent[$0] }
    }

    /// The sequences offered on `instrument`: the ones this run can play as it stands.
    func sequenceChoices(on instrument: Instrument) -> [SequencePattern] {
        SequencePattern.choices(over: intervals, count: notesGoingUp(on: instrument).count)
    }

    /// The sequence it plays on `instrument`: the one chosen where it fits, and otherwise straight (ADR 0428 D3).
    func playedSequence(on instrument: Instrument) -> SequencePattern {
        chosenSequence.played(over: intervals, count: notesGoingUp(on: instrument).count)
    }

    /// What its sequence is called, for the closed *Advanced* row and a suggested name. `nil` when it's straight.
    func sequenceName(on instrument: Instrument) -> String? {
        let played = playedSequence(on: instrument)
        return played == .straight ? nil : played.name(over: intervals)
    }

    /// Under the editors' **Sequence**, the notes it starts with (ADR 0427 D3): *A D, C E, D G and so on, up and back.*
    /// Three groups, which is enough to hear how it goes on, and no *and so on* when those are all there are. `nil` when
    /// it's straight. `preference` names the notes of a key that has no way of its own (ADR 0123).
    func sequenceLine(on instrument: Instrument, preference: NoteSpelling) -> String? {
        let played = playedSequence(on: instrument)
        guard played != .straight else { return nil }
        let notes = notesGoingUp(on: instrument), open = instrument.engineOpenMidi
        let spelling = keySpelling ?? preference
        let groups = played.groups(count: notes.count)
        let said = groups.prefix(3).map { group in
            group.map { spelling.name(pitchClass: open[notes[$0].string] + notes[$0].fret) }.joined(separator: " ")
        }
        return said.joined(separator: ", ") + (groups.count > said.count ? " and so on" : "")
            + (roundTrip ? ", up and back." : ".")
    }
}
