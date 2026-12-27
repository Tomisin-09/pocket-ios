import Foundation

/// **The band turns down while a take records through a speaker** (ADR 0360 D2).
///
/// A take is the microphone alone (ADR 0287), so through a speaker it hears whatever is playing. The
/// click is wanted in it: it's the time the playing is heard against. The drone and the chords would
/// bury the playing, so they turn down 10 dB, about half as loud to the ear, and are still there to play
/// against. Through headphones the microphone can't hear them, so nothing changes.
///
/// A song's audio turns down the same way under a take on a loop (ADR 0414 D1).
///
/// Pure, so the rule is tested without a session.
enum BandDuck {

    /// How far the drone and the chords turn down.
    static let decibels: Float = -10

    /// `decibels` as a level to multiply by.
    static var gain: Float { pow(10, decibels / 20) }

    /// What the drone's and the chords' levels are multiplied by: `gain` while a take records through a
    /// speaker, else 1.
    static func gain(recording: Bool, route: RecordingRoute) -> Float {
        recording && !route.isClean ? gain : 1
    }

    /// The steps a duck takes while the band plays, so it's heard as a fall or a rise rather than a jump.
    static let steps = 10
    /// How long it takes.
    static let seconds = 0.3
}

extension RecordingController {
    /// What plays under this controller's take is multiplied by: turned down while it records through a
    /// speaker, else 1.
    var backingGain: Float { BandDuck.gain(recording: isRecording, route: route) }
}
