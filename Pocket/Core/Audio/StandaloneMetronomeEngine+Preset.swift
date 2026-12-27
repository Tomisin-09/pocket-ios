import Foundation

/// **A preset on the metronome** (ADR 0346, ADR 0364): what a preset keeps, read from the engine as it
/// stands, and a preset put back on it. Split out of the core file, which sits near the 400-line ceiling.
extension StandaloneMetronomeEngine {

    /// The band as it stands, for a preset to keep (ADR 0364 D1, D2): each part's switch, settings and
    /// level, the click's switch and level. On an exercise's run, the band the exercise keeps, whose
    /// chords are the starting ones (ADR 0368 D7). `nil` on a host with no band, as a tempo preview.
    var bandSetup: BandSetup? {
        guard let drone, let groove else { return nil }
        return BandSetup(clickOn: !clickMuted, clickLevel: clickLevel, drone: drone.settings,
                         chords: chords?.settings, groove: groove.settings, notes: notes?.settings ?? NotesSettings())
    }

    /// Everything a preset keeps, as the metronome stands: what a save writes, and what *Update* compares
    /// the loaded preset with.
    var presetSetting: MetronomePresetSetting {
        MetronomePresetSetting(bpm: bpm, signature: timeSignature, beats: beatStates, grouping: grouping,
                               subdivision: subdivision, swing: swing, band: bandSetup)
    }

    /// Put a preset on the metronome (ADR 0364 D4): the tempo, the bar, the subdivision, the swing and the
    /// band. Each lands as the same change made by hand does (ADR 0325 D3): the tempo, the levels and the
    /// click's switch at once, the bar and subdivision at the next downbeat (one feel change, so the bar
    /// lands as saved), each part's change as its page's would, and the chords from their first bar. A
    /// running ramp stops, so it doesn't climb away from what was just loaded; the automator stays armed
    /// (ADR 0346 D3). A preset with no band loads as the click alone.
    func load(_ setting: MetronomePresetSetting) {
        stopAutomatorRun()
        changeFeel {
            $0.load(setting.signature, beats: setting.beats, grouping: setting.grouping,
                    subdivision: setting.subdivision, swing: setting.swing)
        }
        setBPM(setting.bpm)
        guard let current = bandSetup else { return }
        apply(setting.band ?? BandSetup.clickAlone(over: current))
    }

    /// Bring back what last played (ADR 0396 D4), over the band as it was left.
    func load(_ last: LastPlayedClick) { load(last.setting.over(bandSetup)) }

    /// A Metronome as it was last played: how it opens (ADR 0415 D2), and what a button outside Red Moon starts
    /// (ADR 0405). At 90 in 4/4 where none has played yet.
    static func asLastPlayed(in defaults: UserDefaults = .standard) -> StandaloneMetronomeEngine {
        let engine = StandaloneMetronomeEngine(band: .metronome)
        if let last = LastPlayedClick.kept(in: defaults) { engine.load(last) }
        return engine
    }

    /// The chords before the drone, so the drone lands on what the preset has with the chords already in
    /// their key. A drone that follows them holds that key whatever the band says, as `joinBandKey` keeps
    /// it (ADR 0358 D5).
    private func apply(_ band: BandSetup) {
        setClickMuted(!band.clickOn)
        setClickLevel(band.clickLevel)
        chords?.change(restart: true) { $0 = band.chords }
        drone?.change { settings in
            settings = band.drone
            if settings.followsChords, let key = chords?.settings.loop.key { settings.pitchClass = key }
        }
        groove?.change { $0 = band.groove }
    }
}
