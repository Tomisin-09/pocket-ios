import Foundation

/// The chords as the player set them (ADR 0358 D8): on or off, the level, and the loop with its key and
/// rhythm. App settings, like the drone's, so the metronome opens as it was left. Pure.
struct ChordsSettings: Equatable, Sendable {

    /// Off until the player turns it on.
    var isOn = false
    /// Its level in the mix, 0 to 1.
    var level: Float = Self.defaultLevel
    var loop: ChordLoop
    /// On an exercise whose drill has chords of its own: the band plays those, not `loop` (ADR 0369 D1). On
    /// by default; the metronome has no drill and never reads it.
    var followsDrill = true

    static let defaultLevel: Float = 0.8

    /// The first chords are I–V–vi–IV in the drone's key, so turning Chords on never moves the drone
    /// (ADR 0358 D5).
    init(droneKey: Int, preference: NoteSpelling = .default) {
        loop = .standard(key: droneKey, preference: preference)
    }

    /// Read back each setting on its own, so one that's missing or unreadable falls back to its default
    /// without taking the others with it.
    static func load(from defaults: UserDefaults, droneKey: Int,
                     preference: NoteSpelling = .default) -> ChordsSettings {
        var settings = ChordsSettings(droneKey: droneKey, preference: preference)
        settings.isOn = defaults.bool(forKey: AppSettings.Key.chordsOn)
        settings.level = AppSettings.resolvedLevel(defaults.object(forKey: AppSettings.Key.chordsLevel),
                                                   default: defaultLevel)
        if let data = defaults.data(forKey: AppSettings.Key.chordsLoop),
           let loop = try? JSONDecoder().decode(ChordLoop.self, from: data) {
            settings.loop = loop
        }
        return settings
    }

    func save(to defaults: UserDefaults) {
        defaults.set(isOn, forKey: AppSettings.Key.chordsOn)
        defaults.set(level, forKey: AppSettings.Key.chordsLevel)
        if let data = try? JSONEncoder().encode(loop) {
            defaults.set(data, forKey: AppSettings.Key.chordsLoop)
        }
    }
}
