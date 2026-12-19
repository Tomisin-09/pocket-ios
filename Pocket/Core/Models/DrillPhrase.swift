import Foundation

/// **A drill's phrase** (ADR 0367 D4): how many bars it takes to come round, counted from the run's first beat,
/// so that what it plays starts again together on a bar line. Holds step by it (D5), and holds already set are
/// read in whole phrases of it (D6). It is worked out from the drill as it is set up now, its meter and any rest
/// included, and it is **never stored**.
///
/// `nil` is no phrase: a drill that doesn't come round in whole bars, one that plays nothing, or an exercise with
/// no drill. Its holds step by the bar, as they always have (ADR 0344).
///
/// Pure and Foundation-only (AGENTS.md), and unit-tested for each kind of drill in `DrillPhraseTests`.
enum DrillPhrase {
    /// The whole bars in a length, when it is a whole number of them. Both are counted in one unit: slots,
    /// twelfths of a beat or beats. `nil` for an empty length, or one that ends partway through a bar.
    static func bars(inLength length: Int, perBar: Int) -> Int? {
        guard length > 0, perBar > 0, length % perBar == 0 else { return nil }
        return length / perBar
    }

    /// When two cycles that start together next start together: the least common multiple of their lengths.
    /// A cycle of nothing doesn't hold the other back, so it comes round with the other alone.
    static func togetherLength(_ first: Int, _ second: Int) -> Int {
        guard first > 0, second > 0 else { return max(0, first, second) }
        return first / greatestCommonDivisor(first, second) * second
    }

    private static func greatestCommonDivisor(_ first: Int, _ second: Int) -> Int {
        var (larger, smaller) = (first, second)
        while smaller != 0 { (larger, smaller) = (smaller, larger % smaller) }
        return larger
    }
}

// MARK: - Each kind of drill (D4's table)

extension FretboardDrill {
    /// Its phrase in a bar of `beatsPerBar`: its whole bars, counted in its own slots, or in twelfths of a beat
    /// when its notes have lengths (ADR 0341). A run that rests is whole bars because of its rest (D1). A drawn
    /// drill is whole bars because of its finishing rests (0336 D3), unless its meter has changed since.
    func phraseBars(beatsPerBar: Int) -> Int? {
        let beats = max(1, beatsPerBar)
        if let lengths = unevenLengths {
            return DrillPhrase.bars(inLength: lengths.reduce(0, +), perBar: NoteLength.twelfthsPerBeat * beats)
        }
        return DrillPhrase.bars(inLength: noteCount, perBar: max(1, notesPerBeat) * beats)
    }
}

extension StrumPattern {
    /// Its phrase in a bar of `beatsPerBar`: its length, if that is whole bars.
    func phraseBars(beatsPerBar: Int) -> Int? {
        DrillPhrase.bars(inLength: slotCount, perBar: max(1, slotsPerBeat) * max(1, beatsPerBar))
    }
}

extension ChordProgression {
    /// Its phrase in a bar of `beatsPerBar`: its length, if that is whole bars.
    func phraseBars(beatsPerBar: Int) -> Int? {
        DrillPhrase.bars(inLength: lengthInBeats, perBar: max(1, beatsPerBar))
    }
}

extension StrumChordSheet {
    /// The bars after which the groove and the chords come round together, if they are whole bars. Each wraps
    /// at its own length from one beat (`StrumChordsView`), so they meet at the least common multiple of the
    /// two lengths, counted here in the groove's slots. A sheet with only one of the two comes round with it.
    func phraseBars(beatsPerBar: Int) -> Int? {
        let perBeat = max(1, strumPattern.slotsPerBeat)
        let together = DrillPhrase.togetherLength(strumPattern.slotCount, chordProgression.lengthInBeats * perBeat)
        return DrillPhrase.bars(inLength: together, perBar: perBeat * max(1, beatsPerBar))
    }
}

extension TriadRun {
    /// The bars of the progression the run plays, once through, or `nil` when it plays none. Each chord holds
    /// for its bars (ADR 0313 D4), one at least, as `slotCount(for:beatsPerBar:)` plays it.
    var progressionBars: Int? {
        playedProgression.map { $0.steps.reduce(0) { $0 + max(1, $1.bars) } }
    }
}

extension FretboardContent {
    /// Its phrase as `instrument` plays it in a bar of `beatsPerBar`: the drill it expands to, measured. The
    /// one exception is a Triads run through a progression, whose phrase is the progression's bars even when it
    /// climbs the neck in three passes. That is D4's one judgement: the climb comes back to its first chord
    /// every pass, a position higher, and stepping by all three passes would make the shortest rung three
    /// times as long.
    func phraseBars(instrument: Instrument, beatsPerBar: Int) -> Int? {
        if case .triads(let triadRun) = self, let bars = triadRun.progressionBars { return bars }
        return drill(instrument: instrument, beatsPerBar: beatsPerBar).phraseBars(beatsPerBar: beatsPerBar)
    }
}

// MARK: - The exercise's phrase, and its holds read in it

extension Exercise {
    /// The drill's phrase in a bar of `beatsPerBar` (ADR 0367 D4). The run screen asks with the meter it
    /// holds for *Save changes* (ADR 0365 D3), because Start plays that meter; everything else reads `phrase`,
    /// in the stored meter. A phrase longer than the longest hold is no phrase, since no hold could play it
    /// even once (D5).
    func drillPhrase(beatsPerBar: Int) -> Int? {
        let bars: Int?
        switch kind {
        case .fretboard: bars = fretboardContent?.phraseBars(instrument: instrument, beatsPerBar: beatsPerBar)
        case .strumming: bars = strumPattern?.phraseBars(beatsPerBar: beatsPerBar)
        case .chords: bars = chordProgression?.phraseBars(beatsPerBar: beatsPerBar)
        case .strumChords: bars = strumChordSheet?.phraseBars(beatsPerBar: beatsPerBar)
        // Puzzles have no phrase: a round is questions, not bars (ADR 0378 D8).
        case .metronome, .flashcard: bars = nil
        }
        return bars.flatMap { $0 <= RunShape.exerciseHoldCeiling ? $0 : nil }
    }

    /// What the exercise's holds step by in a bar of `beatsPerBar` (ADR 0369 D4): the drill's phrase, with the
    /// chords of its stored band while they play a loop of the drill's own and keep in step with it.
    func heldPhrase(beatsPerBar: Int) -> HeldPhrase {
        let chords = band.chords
        // Only asked when it could matter: reading the drill's chords means expanding the drill.
        let following = chords.isOn && chords.keepsInStep && chords.followsDrill
            && drillHarmony(beatsPerBar: beatsPerBar).followed != nil
        return HeldPhrase(drill: drillPhrase(beatsPerBar: beatsPerBar),
                          chords: chords.barsInStep(followingTheDrill: following))
    }

    /// What the holds step by in the exercise's own meter: what the block preview, the planner and a routine
    /// read, the stored band's chords included.
    var heldPhrase: HeldPhrase { heldPhrase(beatsPerBar: beatsPerBar) }

    /// The bars the holds step by in the exercise's own meter (`heldPhrase`), or `nil` to step by the bar.
    var phrase: Int? { heldPhrase.bars }

    /// The run's shape **as it plays** (ADR 0367 D6): `runShape`, in bars as stored, with every hold read as
    /// the nearest whole number of phrases. It is what the rows show and the ramp plays, and the next save
    /// writes it (`applyRunShape(_:)`). A ramp that steps in seconds has no bars to read, so it is left alone.
    var playedShape: RunShape {
        rampIntervalUnit == .bars ? runShape.inPhrases(of: phrase) : runShape
    }
}
