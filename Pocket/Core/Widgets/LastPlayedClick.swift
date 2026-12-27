import Foundation

/// **What the Metronome last played** (ADR 0396 D4), so a widget can say it and its ▶ can bring it back: the
/// tempo, the bar and the feel, kept as a preset keeps them (`MetronomePreset`), without being one. The Metronome
/// opens on it too (ADR 0415 D2).
///
/// Not the band. Its pages save every change as it's made, playing or not, so the band is always as it was left, and one
/// kept from the last time the click played could write older chords over newer ones.
struct LastPlayedClick: Codable, Equatable {
    private let bpm: Int
    private let beatsPerBar: Int
    private let noteValue: Int
    private let accentBeats: [Int]
    private let setup: Data?

    init(_ setting: MetronomePresetSetting) {
        // Never inserted: only its way of writing a setting.
        let preset = MetronomePreset(name: "", setting: setting.over(nil))
        bpm = preset.bpm
        beatsPerBar = preset.beatsPerBar
        noteValue = preset.noteValue
        accentBeats = preset.accentBeats
        setup = preset.metronomeSetupPayload
    }

    /// What it puts back on the Metronome, held to what this build can play: over the band that's there.
    var setting: MetronomePresetSetting {
        let preset = MetronomePreset(name: "")
        preset.bpm = bpm
        preset.beatsPerBar = beatsPerBar
        preset.noteValue = noteValue
        preset.accentBeats = accentBeats
        preset.metronomeSetupPayload = setup
        return preset.setting
    }

    static func kept(in defaults: UserDefaults = .standard) -> LastPlayedClick? {
        defaults.data(forKey: AppSettings.Key.lastPlayedClick)
            .flatMap { try? JSONDecoder().decode(LastPlayedClick.self, from: $0) }
    }

    func keep(in defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        defaults.set(data, forKey: AppSettings.Key.lastPlayedClick)
    }

    /// For a UI test's launch: what one test played would be how the next one's Metronome opens.
    static func forget(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: AppSettings.Key.lastPlayedClick)
    }
}

extension MetronomePresetSetting {
    /// The same tempo, bar and feel over another band.
    func over(_ band: BandSetup?) -> MetronomePresetSetting {
        MetronomePresetSetting(bpm: bpm, signature: signature, beats: beats, grouping: grouping,
                               subdivision: subdivision, swing: swing, band: band)
    }
}
