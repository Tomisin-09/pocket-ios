import Foundation

/// **An exercise's band on its run's engine** (ADR 0368): put on as stored, its drone following the drill,
/// and read back for the run screen to keep. Only an engine built for an exercise (`BandHost.exercise`)
/// takes it; the tempo preview and a freeform block share the engine type and keep the click alone (D8).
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
        groove?.change { $0 = band.groove }
        setClickLevel(band.clickLevel)
        // After the parts, which say whether the click may be off.
        setClickMuted(!band.clickOn)
    }

    /// The drill was changed (*Edit shape*): a following drone moves to its key at the next downbeat (D4).
    func followDrill(of exercise: Exercise) {
        guard bandHost == .exercise else { return }
        drone?.follow(drillKey: exercise.drillKey)
    }

    /// The band as the exercise would keep it (`BandSetup.forExercise`): what *Save changes* compares and
    /// Start writes. The band every exercise starts with on an engine that doesn't play one.
    var exerciseBand: BandSetup { bandSetup?.forExercise ?? BandSetup() }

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
