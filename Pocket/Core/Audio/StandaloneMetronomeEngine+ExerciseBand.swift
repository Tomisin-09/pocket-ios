import Foundation

/// **An exercise's band on its run's engine** (ADR 0368, 0369, 0416): put on as stored, its drone, its chords and
/// its notes following the drill, and read back for the run screen to keep. Only an engine built for an exercise
/// (`BandHost.exercise`) takes it; the tempo preview and a freeform block share the engine type and keep the click
/// alone (D8).
extension StandaloneMetronomeEngine {

    /// Put an exercise's band on the engine: the drums, the drone in the drill's key while it follows the
    /// drill (D4), and the click's level and switch (D5). Each lands as the same change on the band sheet
    /// does, so set up stopped nothing sounds, and the drone's loop is built only if it's on. Called with
    /// `setClick(of:)` wherever an exercise is set up or started.
    func setBand(of exercise: Exercise) {
        guard bandHost == .exercise else { return }
        let band = exercise.band
        // The drill's key first, so an on drone builds its loop once, in the key it plays.
        drone?.follow(drillKey: exercise.drillKey)
        drone?.change { $0 = band.drone }
        // Chords it never kept read back as the start: a minor drill's own loop starts minor (ADR 0369 D1).
        chords?.putOn(band.chords, isTheStart: band.chords == ChordsSettings(droneKey: band.drone.pitchClass))
        followDrillsChords(of: exercise)
        groove?.change { $0 = band.groove }
        notes?.follow(exercise.fretboardDrill)
        notes?.change { $0 = band.notes }
        setClickLevel(band.clickLevel)
        // After the parts, which say whether the click may be off.
        setClickMuted(!band.clickOn)
    }

    /// The drill or the meter was changed (*Edit shape*, the Click page): a following drone moves to the
    /// drill's key (D4), the chords to its chords or its key (ADR 0369 D1), and the notes to its own (ADR 0416),
    /// at the next downbeat.
    func followDrill(of exercise: Exercise) {
        guard bandHost == .exercise else { return }
        drone?.follow(drillKey: exercise.drillKey)
        followDrillsChords(of: exercise)
        notes?.follow(exercise.fretboardDrill)
    }

    /// The drill's chords, laid out in the meter being set up, and the key it marks (ADR 0369 D1, D2).
    private func followDrillsChords(of exercise: Exercise) {
        let harmony = exercise.drillHarmony(beatsPerBar: timeSignature.beats,
                                            preference: AppSettings.accidentalPreference)
        chords?.follow(drill: harmony, drillKey: exercise.drillKey, minor: exercise.drillReadsAsMinor)
    }

    /// The Chords page's *Follow the drill's chords* (ADR 0369 D1). Turned off, the chords it was following
    /// become a loop of the drill's own, so nothing jumps; turned on, the drill's play from the next downbeat.
    func setChordsFollowDrill(_ follows: Bool) {
        guard let chords else { return }
        let following = chords.followsDrillChords
        let played = chords.playedLoop
        chords.change { settings in
            settings.followsDrill = follows
            if !follows, following { settings.loop = played }
        }
    }

    /// The band as the exercise would keep it (`BandSetup.forExercise`): what *Save changes* compares and
    /// Start writes. The band every exercise starts with on an engine that doesn't play one.
    var exerciseBand: BandSetup {
        bandSetup?.forExercise(beatsPerBar: timeSignature.beats, hasNotes: notes?.line != nil) ?? .exerciseStart
    }

    /// The Drone page's *Follow the drill's key* (D4). Turned off, the drone keeps the key it was playing,
    /// as the metronome's does when it stops following the chords: nothing jumps, and the key grid starts
    /// from what was heard.
    func setDroneFollowsDrill(_ follows: Bool) {
        guard let drone else { return }
        let playing = drone.playedKey
        drone.change { settings in
            settings.followsDrill = follows
            if !follows { settings.pitchClass = playing }
        }
    }
}
