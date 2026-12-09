import AVFoundation

/// The band's side of the engine (ADR 0353): the click's level and sound as the band sheet changes
/// them, and stopping the engine once a drone has faded. Split out of the core file, which sits near
/// the 400-line ceiling.
extension StandaloneMetronomeEngine {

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

    /// Stop the engine and release the session: at once with no drone, or once a drone's fade has
    /// played (ADR 0352 D6). The drone fades from a render slice past what's been played, so the wait
    /// covers the look-ahead, the fade and a little more. A Start inside the wait keeps the engine
    /// running; the session's lease is released either way, since Start took one of its own.
    func halt() {
        guard drone?.mayBeSounding == true else {
            engine.stop()
            AudioPlumbing.releaseSession(label: "metronome")
            return
        }
        let wait = MetronomeScheduler.horizon + DroneSchedule.exitSeconds + 0.08
        Task { [self] in
            try? await Task.sleep(for: .seconds(wait))
            if transport == .stopped { engine.stop() }
            AudioPlumbing.releaseSession(label: "metronome")
        }
    }
}
