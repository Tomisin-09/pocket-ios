import Foundation

/// The metronome band's settings (ADR 0353 D7): each part's, and its level in the mix. Kept
/// as app settings so the metronome opens as it was left. Their own file: `AppSettings.swift` sits near
/// the 400-line ceiling.
extension AppSettings.Key {
    static let droneOn = "metronomeDroneOn"
    static let droneKey = "metronomeDroneKey"
    static let droneSound = "metronomeDroneSound"
    static let droneVoicing = "metronomeDroneVoicing"
    static let droneRegister = "metronomeDroneRegister"
    static let droneLevel = "metronomeDroneLevel"
    static let clickLevel = "metronomeClickLevel"
    /// Whether the drone holds the chords' key (ADR 0353 D5, 0358 D5). On unless turned off.
    static let droneFollowsChords = "metronomeDroneFollowsChords"
    static let chordsOn = "metronomeChordsOn"
    static let chordsLevel = "metronomeChordsLevel"
    /// The loop, its key and its rhythm, as JSON (ADR 0358 D8).
    static let chordsLoop = "metronomeChordsLoop"
    static let grooveOn = "metronomeGrooveOn"
    static let grooveLevel = "metronomeGrooveLevel"
    /// The groove picked, by name (ADR 0361 D9).
    static let groove = "metronomeGroove"
    /// Whether a groove that has a fill plays it (ADR 0426 D4).
    static let grooveFills = "metronomeGrooveFills"
}

extension AppSettings {

    /// The click's level in the metronome's mix, 0 to 1. Full, as it has always been, until the player
    /// sets it on the Mix page.
    static var clickLevel: Float { resolvedLevel(UserDefaults.standard.object(forKey: Key.clickLevel), default: 1) }

    /// A stored level, or `fallback` when it's missing or not a number, clamped to 0...1.
    static func resolvedLevel(_ stored: Any?, default fallback: Float) -> Float {
        guard let number = stored as? NSNumber else { return fallback }
        return min(1, max(0, number.floatValue))
    }
}
