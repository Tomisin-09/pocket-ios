import Foundation

/// The drums as the player set them (ADR 0361 D9): on or off, the level, the groove, and whether it plays its fill. App
/// settings, like the chords', so the metronome opens as it was left. Pure.
struct GrooveSettings: Equatable, Sendable {

    /// Off until the player turns it on.
    var isOn = false
    /// Its level in the mix, 0 to 1.
    var level: Float = Self.defaultLevel
    var groove: DrumGroove.Name = .rock
    /// Whether a groove that has a fill plays it (ADR 0426 D4). One switch for them all, kept while the groove picked
    /// has none.
    var fills = false

    static let defaultLevel: Float = 0.8

    /// Read back each setting on its own, so one that's missing or unreadable falls back to its default
    /// without taking the others with it.
    static func load(from defaults: UserDefaults) -> GrooveSettings {
        var settings = GrooveSettings()
        settings.isOn = defaults.bool(forKey: AppSettings.Key.grooveOn)
        settings.level = AppSettings.resolvedLevel(defaults.object(forKey: AppSettings.Key.grooveLevel),
                                                   default: defaultLevel)
        if let raw = defaults.string(forKey: AppSettings.Key.groove), let groove = DrumGroove.Name(rawValue: raw) {
            settings.groove = groove
        }
        settings.fills = defaults.bool(forKey: AppSettings.Key.grooveFills)
        return settings
    }

    func save(to defaults: UserDefaults) {
        defaults.set(isOn, forKey: AppSettings.Key.grooveOn)
        defaults.set(level, forKey: AppSettings.Key.grooveLevel)
        defaults.set(groove.rawValue, forKey: AppSettings.Key.groove)
        defaults.set(fills, forKey: AppSettings.Key.grooveFills)
    }
}
