import AVFoundation

/// The band's side of the engine (ADR 0353): the parts on the engine and in each play stretch, the
/// click's level and sound as the band sheet changes them, and stopping the engine once the band has
/// faded. Split out of the core file, which sits near the 400-line ceiling.
extension StandaloneMetronomeEngine {

    /// Which parts of the band an engine plays, and where they're kept.
    enum BandHost: Sendable {
        /// The click alone, at full level: a tempo preview, a freeform block, a strum preview.
        case none
        /// The free-play metronome: the drone, the chords and the drums, and the click's level, kept in app
        /// settings so it opens as it was left (ADR 0353 D7).
        case metronome
        /// An exercise's run (ADR 0368, 0369, 0416): the drone, the chords, the drums and the drill's own notes. Its band
        /// is the exercise's own, put on the engine by `setBand(of:)` and written back by the run screen on *Save changes*
        /// or Start; nothing is kept in app settings (D6).
        case exercise
        /// What a tap on the Groove and Chords pages plays before Start (`BandPreviewPlayer`, ADR 0430 D4): the drums or the
        /// chords for a few bars. It keeps nothing, and never reaches the lock screen.
        case preview

        /// The app settings its parts read and keep: the metronome's alone.
        var defaults: UserDefaults? { self == .metronome ? .standard : nil }
    }

    /// Put the band's voices on the engine, and join the parts that answer each other. Once, from `init`.
    func attachBand() {
        drone?.attach(to: engine)
        chords?.attach(to: engine)
        groove?.attach(to: engine)
        notes?.attach(to: engine)
        joinBandKey()
        guard bandHost == .exercise else { return }
        // The click goes off only while another part plays (ADR 0368 D5, 0369 D7): turning the last of
        // them off brings it back.
        let keep: () -> Void = { [weak self] in self?.keepTheClick() }
        drone?.changed = keep
        chords?.changed = keep
        groove?.changed = keep
        notes?.changed = keep
    }

    /// The band as a play stretch begins.
    func bandSchedules() -> MetronomeScheduler.Band {
        MetronomeScheduler.Band(drone: drone?.stretchSchedule(), chords: chords?.stretchSchedule(),
                                drums: groove?.stretchSchedule(), notes: notes?.stretchSchedule())
    }

    /// Whether a part that's on is still getting its sound: the chords' and the drums' recordings, or the drone's loop. A play
    /// begun now would leave it out of the first bar, or have the drone in the key before (ADR 0415 D5).
    var bandIsGettingReady: Bool {
        chords?.isLoading == true || groove.map { $0.settings.isOn && !$0.isLoaded } == true
            || drone.map { $0.settings.isOn && !$0.isReady } == true
    }

    /// Returns once every part that's on has its sound. Five seconds is far more than that needs, and then it returns as it is.
    func waitForTheBand() async {
        for _ in 0..<100 where bandIsGettingReady { try? await Task.sleep(for: .milliseconds(50)) }
    }

    /// Pause or stop: the drone fades, the chords and the drill's notes are damped, and the drums stop ringing.
    func fadeOutBand() {
        drone?.fadeOut()
        chords?.fadeOut()
        groove?.fadeOut()
        notes?.fadeOut()
    }

    /// Set the click's level in the mix, 0 to 1. The metronome keeps it in app settings; an exercise's
    /// run screen keeps it on the exercise (ADR 0368 D5).
    func setClickLevel(_ level: Float) {
        let level = min(1, max(0, level))
        guard level != clickLevel else { return }
        clickLevel = level
        clickVoice.volume = level
        bandHost.defaults?.set(level, forKey: AppSettings.Key.clickLevel)
    }

    /// Turn the click off or back on, keeping its level. The metronome doesn't keep it between visits: a
    /// metronome that opened silent would look broken. On an exercise it goes off only while another part
    /// plays (`clickCanGoOff`, ADR 0368 D5).
    ///
    /// Off, it isn't queued, but for a count-in (`MetronomeTimeline.clickIsOff`, ADR 0423). Its voice was turned down
    /// instead, and one more click could be heard: iOS fades a change of volume across the next sound
    /// (`docs/audio-gotchas.md`).
    func setClickMuted(_ muted: Bool) {
        guard !muted || clickCanGoOff else { return }
        clickMuted = muted
    }

    /// The meter changed: the lock screen says so, and an exercise's click comes back if its drums rest in the new
    /// one (ADR 0389 D3).
    func meterDidChange() {
        pushNowPlaying()
        keepTheClick()
    }

    /// The click goes off only while another part plays (ADR 0368 D5, 0369 D7), and comes back when the last stops.
    private func keepTheClick() {
        guard bandHost == .exercise, clickMuted, !clickCanGoOff else { return }
        setClickMuted(false)
    }

    /// Whether the click may be turned off: always on the metronome, and on an exercise only while another part plays,
    /// so an exercise never plays, or keeps, silence (ADR 0368 D5, 0369 D7, 0416 D5). Drums that rest in the exercise's
    /// meter don't count (ADR 0389 D3), nor do notes with no drill to play.
    var clickCanGoOff: Bool {
        guard bandHost == .exercise else { return true }
        let drums = groove.map { $0.settings.isOn && $0.fits(beatsPerBar: timeSignature.beats) } ?? false
        return drone?.settings.isOn == true || chords?.settings.isOn == true || drums || notes?.plays == true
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
    /// either way, since Start took one of its own. `leavingSession` gives the lease up and leaves the session on.
    func halt(leavingSession: Bool) {
        let band = [drone?.mayBeSounding, chords?.mayBeSounding, groove?.mayBeSounding, notes?.mayBeSounding]
        let letGo = {
            if leavingSession { AudioPlumbing.leaveSession() } else { AudioPlumbing.releaseSession(label: "metronome") }
        }
        guard band.contains(true) else {
            engine.stop()
            return letGo()
        }
        let longest = max(DroneSchedule.exitSeconds, ChordSchedule.dampSeconds, DrumSchedule.chokeSeconds)
        let wait = MetronomeScheduler.horizon + longest + 0.08
        Task { [self] in
            try? await Task.sleep(for: .seconds(wait))
            if transport == .stopped { engine.stop() }
            letGo()
        }
    }

    // MARK: - A take through a speaker (ADR 0360 D2)

    /// Turn the drone, the chords and the drill's notes down by `gain` (`BandDuck`), or back up with 1. The
    /// drums keep their level, as the click does (ADR 0361 D5). Stopped or paused,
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
        notes?.duck = duck
    }

    // MARK: - The band's key (ADR 0353 D5, 0358 D5)

    /// The drone holds the chords' key while its follow switch is on: a key set on either page, or by
    /// *Start from*, reaches both. Called once, from `attachBand()`. The metronome's alone: an exercise's
    /// drone follows the drill (ADR 0368 D4), and its chords keep to the drill's key by their own rule (0369 D1).
    func joinBandKey() {
        guard bandHost == .metronome, let drone, let chords else { return }
        chords.keyChanged = { [weak drone] key in
            guard let drone, drone.settings.followsChords else { return }
            drone.change { $0.pitchClass = key }
        }
        if drone.settings.followsChords, drone.settings.pitchClass != chords.settings.loop.key {
            drone.change { $0.pitchClass = chords.settings.loop.key }
        }
    }

    /// The Drone page's key: on the metronome, the band's key while the drone follows the chords, which
    /// moves the chords to it as the Chords page's Key does (ADR 0358 D5); the drone's own otherwise.
    func setDroneKey(_ pitchClass: Int) {
        guard let drone else { return }
        if bandHost == .metronome, drone.settings.followsChords, let chords {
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
