import AVFoundation

/// The band's side of the engine (ADR 0353): the parts on the engine and in each play stretch, the
/// click's level and sound as the band sheet changes them, and stopping the engine once the band has
/// faded. Split out of the core file, which sits near the 400-line ceiling.
extension StandaloneMetronomeEngine {

    /// Put the band's voices on the engine. Once, from `init`.
    func attachBand() {
        drone?.attach(to: engine)
        chords?.attach(to: engine)
        groove?.attach(to: engine)
    }

    /// The band as a play stretch begins.
    func bandSchedules() -> MetronomeScheduler.Band {
        MetronomeScheduler.Band(drone: drone?.stretchSchedule(), chords: chords?.stretchSchedule(),
                                drums: groove?.stretchSchedule())
    }

    /// Pause or stop: the drone fades, the chords are damped and the drums stop ringing.
    func fadeOutBand() {
        drone?.fadeOut()
        chords?.fadeOut()
        groove?.fadeOut()
    }

    /// Set the click's level in the mix, 0 to 1, and keep it.
    func setClickLevel(_ level: Float) {
        let level = min(1, max(0, level))
        guard level != clickLevel else { return }
        clickLevel = level
        if !clickMuted { clickVoice.volume = level }
        UserDefaults.standard.set(level, forKey: AppSettings.Key.clickLevel)
    }

    /// Turn the click off or back on, keeping its level. Not kept between visits: a metronome that
    /// opened silent would look broken.
    func setClickMuted(_ muted: Bool) {
        clickMuted = muted
        clickVoice.volume = muted ? 0 : clickLevel
    }

    /// The click's sound was changed while the band sheet is open: heard from the next click queued,
    /// not the next Start, since the sheet leaves the click playing (ADR 0353 D5).
    func reloadClickTimbre() {
        clickVoice.loadTimbre(AppSettings.clickTimbre)
        if transport == .playing { scheduler.replaceVoice(clickVoice.handle) }
    }

    /// Stop the engine and release the session: at once with no band playing, or once the drone's fade,
    /// the chords' damping and the drums' stop have played (ADR 0352 D6, 0358 D7, 0361 D3). Each starts a
    /// render slice past what's been played, so the wait covers the look-ahead, the longest of them and a
    /// little more. A Start inside the wait keeps the engine running; the session's lease is released
    /// either way, since Start took one of its own.
    func halt() {
        let band = [drone?.mayBeSounding, chords?.mayBeSounding, groove?.mayBeSounding]
        guard band.contains(true) else {
            engine.stop()
            AudioPlumbing.releaseSession(label: "metronome")
            return
        }
        let longest = max(DroneSchedule.exitSeconds, ChordSchedule.dampSeconds, DrumSchedule.chokeSeconds)
        let wait = MetronomeScheduler.horizon + longest + 0.08
        Task { [self] in
            try? await Task.sleep(for: .seconds(wait))
            if transport == .stopped { engine.stop() }
            AudioPlumbing.releaseSession(label: "metronome")
        }
    }

    // MARK: - A take through a speaker (ADR 0360 D2)

    /// Turn the drone and the chords down by `gain` (`BandDuck`), or back up with 1. The drums keep
    /// their level, as the click does (ADR 0361 D5). Stopped or paused,
    /// it's kept for the next play: a take begins before anything sounds, and one ending at Stop would
    /// otherwise lift the drone's fade-out half-way through. Playing, it moves there over `BandDuck.seconds`
    /// (a take ends when the player leaves the app, and the band plays on).
    func setBandDuck(_ gain: Float) {
        guard gain != bandDuck else { return }
        let from = bandDuck
        bandDuck = gain
        guard transport == .playing else { return }
        Task { [weak self] in
            for step in 1...BandDuck.steps {
                try? await Task.sleep(for: .seconds(BandDuck.seconds / Double(BandDuck.steps)))
                guard let self, self.bandDuck == gain, self.transport == .playing else { return }
                self.setBandLevels(from + (gain - from) * Float(step) / Float(BandDuck.steps))
            }
        }
    }

    /// The duck as it stands, at once: each play stretch begins with it.
    func applyBandDuck() { setBandLevels(bandDuck) }

    private func setBandLevels(_ duck: Float) {
        drone?.duck = duck
        chords?.duck = duck
    }

    // MARK: - The band's key (ADR 0353 D5, 0358 D5)

    /// The drone holds the chords' key while its follow switch is on: a key set on either page, or by
    /// *Start from*, reaches both. Called once, from `init`.
    func joinBandKey() {
        guard let drone, let chords else { return }
        chords.keyChanged = { [weak drone] key in
            guard let drone, drone.settings.followsChords else { return }
            drone.change { $0.pitchClass = key }
        }
        if drone.settings.followsChords, drone.settings.pitchClass != chords.settings.loop.key {
            drone.change { $0.pitchClass = chords.settings.loop.key }
        }
    }

    /// The Drone page's key: the band's key while the drone follows the chords, which moves the chords
    /// to it as the Chords page's Key does (ADR 0358 D5); the drone's own otherwise.
    func setDroneKey(_ pitchClass: Int) {
        guard let drone else { return }
        if drone.settings.followsChords, let chords {
            chords.change { $0.loop.setKey(pitchClass, preference: AppSettings.accidentalPreference) }
        } else {
            drone.change { $0.pitchClass = pitchClass }
        }
    }

    /// Turn the drone's following on or off. Turned on, it takes the chords' key at once.
    func setDroneFollowsChords(_ follows: Bool) {
        guard let drone else { return }
        drone.change { settings in
            settings.followsChords = follows
            if follows, let key = chords?.settings.loop.key { settings.pitchClass = key }
        }
    }
}
