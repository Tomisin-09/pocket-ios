import Foundation

/// The drone as the player set it (ADR 0353 D5–D7): what the band sheet's Drone page sets and the
/// Drone tile says. Pure, so its defaults and its reading back are tested without audio.
struct DroneSettings: Equatable, Sendable {

    /// Off until the player turns it on (D6).
    var isOn = false
    /// The key, as a pitch class: 0 is C. A to start, the key of the redesign's 12-bar blues.
    var pitchClass = 9
    /// Organ, Root + 5th, Middle: Tomisin's choice, 2026-12-09 (ADR 0352 D9).
    var sound: DroneSound = .organ
    var voicing: DroneVoicing = .rootFifth
    var register: DroneRegister = .middle
    /// Its level in the mix, 0 to 1.
    var level: Float = Self.defaultLevel
    /// Holds the chords' key, so a player with both on sets one key (ADR 0353 D5, 0358 D5). Off, the
    /// drone keeps a key of its own.
    var followsChords = true
    /// Holds the drill's key on an exercise (ADR 0368 D4). On until the player turns it off, which only
    /// an exercise's Drone page offers: the metronome's drone has no drill. Not an app setting.
    var followsDrill = true

    static let defaultLevel: Float = 0.8

    /// The key it plays under a drill that marks `drillKey` (`nil`: a drill with no root, or none at all):
    /// the drill's while it follows it, its own otherwise (ADR 0368 D4).
    func key(drillKey: Int?) -> Int { followsDrill ? drillKey ?? pitchClass : pitchClass }

    /// What the loop is built from: a change to any of it is a new drone, crossing over at the next
    /// downbeat. The switch and the level are not.
    struct Tone: Equatable, Sendable {
        let pitchClass: Int
        let sound: DroneSound
        let voicing: DroneVoicing
        let register: DroneRegister
    }

    var tone: Tone { tone(inKey: pitchClass) }

    /// The loop for these settings played in `key`: an exercise's drone plays its drill's.
    func tone(inKey key: Int) -> Tone { Tone(pitchClass: key, sound: sound, voicing: voicing, register: register) }

    /// The key's name as it's spelled: B♭, not A♯.
    var keyName: String { Self.keyName(pitchClass: pitchClass) }

    /// What the Drone tile says: "Organ · A · Root + 5th". Each part keeps its own spaces unbroken,
    /// so two lines break at a dot and never inside "Root + 5th".
    var summary: String {
        [sound.label, keyName, voicing.label]
            .map { $0.replacingOccurrences(of: " ", with: "\u{00A0}") }
            .joined(separator: " · ")
    }

    static func keyName(pitchClass: Int) -> String {
        MusicalKey.make(pitchClass: pitchClass, quality: .major).rootLabel
    }

    // MARK: - Kept as app settings

    /// Read back each setting on its own, so one that's missing or unrecognised falls back to its
    /// default without taking the others with it.
    static func load(from defaults: UserDefaults) -> DroneSettings {
        var settings = DroneSettings()
        settings.isOn = defaults.bool(forKey: AppSettings.Key.droneOn)
        if let key = defaults.object(forKey: AppSettings.Key.droneKey) as? Int, (0..<12).contains(key) {
            settings.pitchClass = key
        }
        if let sound = defaults.string(forKey: AppSettings.Key.droneSound).flatMap(DroneSound.init(rawValue:)) {
            settings.sound = sound
        }
        if let voicing = defaults.string(forKey: AppSettings.Key.droneVoicing)
            .flatMap(DroneVoicing.init(rawValue:)) {
            settings.voicing = voicing
        }
        if let register = defaults.string(forKey: AppSettings.Key.droneRegister)
            .flatMap(DroneRegister.init(rawValue:)) {
            settings.register = register
        }
        settings.level = AppSettings.resolvedLevel(defaults.object(forKey: AppSettings.Key.droneLevel),
                                                   default: defaultLevel)
        if let follows = defaults.object(forKey: AppSettings.Key.droneFollowsChords) as? Bool {
            settings.followsChords = follows
        }
        return settings
    }

    func save(to defaults: UserDefaults) {
        defaults.set(isOn, forKey: AppSettings.Key.droneOn)
        defaults.set(pitchClass, forKey: AppSettings.Key.droneKey)
        defaults.set(sound.rawValue, forKey: AppSettings.Key.droneSound)
        defaults.set(voicing.rawValue, forKey: AppSettings.Key.droneVoicing)
        defaults.set(register.rawValue, forKey: AppSettings.Key.droneRegister)
        defaults.set(level, forKey: AppSettings.Key.droneLevel)
        defaults.set(followsChords, forKey: AppSettings.Key.droneFollowsChords)
    }
}
