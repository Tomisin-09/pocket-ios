import Foundation

/// An exercise's **metronome setup** (ADR 0325) — the one stored value 1.7's beat row, and later its
/// drone, groove and chords, are kept in. Read and written only through here, never decoded ad hoc.
extension Exercise {

    /// The stored setup, or `nil` when there is none (every exercise saved before ADR 0325).
    var metronomeSetup: MetronomeSetup? {
        MetronomeSetup.decoding(metronomeSetupPayload)
    }

    /// The meter this exercise is played in, rebuilt from its own columns (ADR 0043 slice 6).
    var timeSignature: TimeSignature {
        TimeSignature.forStored(beats: beatsPerBar, noteValue: noteValue, accentBeats: accentBeats)
    }

    /// What each beat of its bar sounds as: the stored row when it fits the meter, else the meter's own.
    var beatStates: [BeatState] {
        (metronomeSetup ?? MetronomeSetup()).beatStates(for: timeSignature)
    }

    /// How its bar's beats group (ADR 0326): the stored grouping when it divides the meter, else the
    /// meter's own.
    var beatGrouping: [Int] {
        (metronomeSetup ?? MetronomeSetup()).grouping(for: timeSignature)
    }

    /// Store a meter. The same meter keeps the row and grouping it has; a new one starts from its own.
    /// Every screen that saves a meter goes through here, so saving a run's tempo can't reset an
    /// edited row.
    func setMeter(_ signature: TimeSignature) {
        let same = signature == timeSignature
        setMeter(signature, beats: same ? beatStates : nil, grouping: same ? beatGrouping : nil)
    }

    /// Store a meter, the row its beats play and how they group (`nil`: the meter's own). The meter
    /// goes in its own columns and the rest in the setup, written over what's there so fields this
    /// build doesn't know survive. `accentBeats` is written from the row, so a build without the setup
    /// still hears the accents.
    func setMeter(_ signature: TimeSignature, beats states: [BeatState]?, grouping: [Int]? = nil) {
        let states = states.flatMap { $0.count == signature.beats ? $0 : nil } ?? BeatState.defaults(for: signature)
        beatsPerBar = signature.beats
        noteValue = signature.noteValue
        accentBeats = MetronomeSetup.accentBeats(of: states)
        let stored = MetronomeSetup.storing(states, grouping: grouping, for: signature)
        var setup = metronomeSetup ?? MetronomeSetup()
        setup.beats = stored.beats
        setup.grouping = stored.grouping
        metronomeSetupPayload = MetronomeSetup.payload(setup, over: metronomeSetupPayload)
    }
}
