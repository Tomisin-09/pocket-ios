import Foundation

/// What the tuner says over the note (ADR 0115): that it's listening, that you're there, or which way you're off.
enum TunerStatus: CaseIterable {
    case listening, locked, inTune, flat, sharp

    init(reading: TunerReading?, isConfirmed: Bool) {
        guard let reading else { self = .listening; return }
        if isConfirmed {
            self = .locked
        } else if reading.isInTune {
            self = .inTune
        } else {
            self = reading.cents < 0 ? .flat : .sharp
        }
    }

    /// Guided knows the string you're tuning, so it says which way to turn. Chromatic has nothing to reach, and only
    /// says how the note is off.
    func words(in mode: TunerMode) -> String {
        switch self {
        case .listening: return "Listening…"
        case .locked: return "You're in tune!"
        case .inTune: return "In tune"
        case .flat: return mode == .guided ? "Too flat, tune up" : "Flat"
        case .sharp: return mode == .guided ? "Too sharp, tune down" : "Sharp"
        }
    }
}
