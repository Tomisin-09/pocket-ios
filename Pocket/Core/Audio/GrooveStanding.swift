import Foundation

/// How the groove picked stands in a meter, and the words for it on the Groove tile and page (ADR 0389 D2). Pure, so
/// the words are tested without a screen.
enum GrooveStanding: Equatable {
    /// It plays.
    case plays(DrumGroove)
    /// It rests, and other grooves play in this meter.
    case elsewhere(DrumGroove)
    /// It rests, and no groove plays in this meter yet.
    case noneYet(DrumGroove)
    /// A newer Red Moon's groove, which this build hasn't got.
    case newer(othersToPick: Bool)

    init(_ name: DrumGroove.Name, beatsPerBar: Int, among grooves: [DrumGroove] = DrumGroove.all) {
        let others = grooves.contains { $0.fits(beatsPerBar: beatsPerBar) }
        guard let picked = grooves.first(where: { $0.id == name }) else {
            self = .newer(othersToPick: others)
            return
        }
        if picked.fits(beatsPerBar: beatsPerBar) {
            self = .plays(picked)
        } else {
            self = others ? .elsewhere(picked) : .noneYet(picked)
        }
    }

    /// The tile's value while the drums are on. It has two lines (`BandTile`).
    func tile(in meter: String) -> String {
        switch self {
        case .plays(let groove): return groove.title
        case .elsewhere: return "Pick one for \(meter)"
        case .noneYet: return "None in \(meter) yet"
        case .newer: return "Needs a newer Red Moon"
        }
    }

    /// The Groove page's line while the groove picked rests; `nil` while it plays.
    func line(in meter: String, onExercise: Bool) -> String? {
        switch self {
        case .plays:
            return nil
        case .elsewhere(let groove):
            return "\(groove.title) is in \(groove.meterName), so the drums rest in \(meter). "
                + "Pick a groove for \(meter) below."
        case .noneYet(let groove):
            return onExercise
                ? "No grooves in \(meter) yet, so the drums rest under this exercise."
                : "No grooves in \(meter) yet. The drums rest until the metronome is back in \(groove.meterNames)."
        case .newer(let othersToPick):
            return "This groove came from a newer Red Moon, so the drums rest. Update the app to hear it"
                + (othersToPick ? ", or pick another below." : ".")
        }
    }
}
