import Foundation

/// **Which octave of the box a one-octave run plays** (ADR 0338): the **lower**, measured up from the run's
/// first note, as every one-octave run did before; or the **upper**, measured down from the box's highest
/// note. Two octaves play the whole box, so the choice is read only at one.
///
/// Stored String-backed on `ScaleRun` and `ArpeggioRun` (ADR 0036), and decoded as `.lower` when absent
/// or unknown, so a run saved before the choice existed plays exactly as it did (ADR 0189: an additive
/// optional key, payload version 1).
enum BoxOctave: String, CaseIterable, Identifiable, Equatable {
    case lower, upper

    var id: String { rawValue }

    /// Decode tolerantly: anything this build doesn't know plays the lower octave.
    init(storage: String?) {
        self = storage.flatMap(BoxOctave.init(rawValue:)) ?? .lower
    }

    /// The segment's title in the editors' *Which octave* row.
    var displayName: String {
        switch self {
        case .lower: return "Lower"
        case .upper: return "Upper"
        }
    }

    /// Keep `notes` (ascending) to `octaves` octaves: all of them for two; for one, those within 12
    /// semitones of the first note (lower) or of the highest note (upper). `pitch` reads a note's MIDI on
    /// the instrument it's for, since a guitar and a bass box measure on different strings.
    static func trimmed(_ notes: [FretNote], toOctaves octaves: Int, keeping octave: BoxOctave,
                        pitch: (FretNote) -> Int) -> [FretNote] {
        guard octaves < 2, let first = notes.first else { return notes }
        switch octave {
        case .lower:
            let low = pitch(first)
            return notes.filter { pitch($0) <= low + 12 }
        case .upper:
            let high = notes.map(pitch).max() ?? pitch(first)
            return notes.filter { pitch($0) >= high - 12 }
        }
    }
}
