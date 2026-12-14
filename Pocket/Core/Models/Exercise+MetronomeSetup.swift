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

    /// What the click plays between the beats (ADR 0365 D1): the click's, never the drill's Rhythm.
    /// None until the player picks one.
    var clickSubdivision: Subdivision { metronomeSetup?.subdivision ?? .none }

    /// The click's swing (ADR 0365). Straight until picked, and only ever with Eighths or Sixteenths.
    var clickSwing: Swing { metronomeSetup?.swing ?? .straight }

    /// Everything this exercise's click plays (ADR 0365 D4): the meter, the row, the grouping, the
    /// subdivision and the swing, as one feel. Loaded as a preset's is (`ClickFeel.load`), so the row
    /// lands as it was saved and a swing with nothing to swing reads as Straight.
    var clickFeel: ClickFeel {
        var feel = ClickFeel(signature: timeSignature)
        feel.load(timeSignature, beats: beatStates, grouping: beatGrouping,
                  subdivision: clickSubdivision, swing: clickSwing)
        return feel
    }

    /// Store a whole click (ADR 0365 D3): the meter in its columns, the row and grouping as `setMeter`
    /// stores them, and the subdivision and swing beside them. Each write keeps what this build doesn't
    /// know.
    func setClick(_ feel: ClickFeel) {
        setMeter(feel.signature, beats: feel.beats, grouping: feel.grouping)
        setClickFeel(subdivision: feel.subdivision, swing: feel.swing)
    }

    /// Store the click's subdivision and swing alone (ADR 0365 D5), leaving the meter, the row and the
    /// grouping as they are. None and Straight are left out, so an untouched exercise stores nothing
    /// new, and a swing the subdivision can't carry is not kept.
    func setClickFeel(subdivision: Subdivision, swing: Swing) {
        var setup = metronomeSetup ?? MetronomeSetup()
        setup.subdivision = subdivision == .none ? nil : subdivision
        setup.swing = Swing.applies(to: subdivision) && swing != .straight ? swing : nil
        metronomeSetupPayload = MetronomeSetup.payload(setup, over: metronomeSetupPayload)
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
