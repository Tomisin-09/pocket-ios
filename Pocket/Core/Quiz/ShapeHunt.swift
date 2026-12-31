import Foundation

/// Looking for a three-note shape on the neck that can be in more than one place (ADR 0434 D2): a triad in one inversion
/// is an octave along the same strings, and a wide enough spot has two shapes of one chord. The first note tapped picks
/// the place, and the rest are looked for there.
struct ShapeHunt: Equatable, Sendable {
    /// Everywhere the shape can be, each low string to high.
    let places: [[NeckSpot]]
    /// The notes found so far, all in one of the places.
    var found: [NeckSpot] = []

    enum Tap: Equatable, Sendable {
        /// One of the shape's notes, not found before.
        case found
        /// Found already, or a note of another place than the one begun: heard, and neither right nor wrong.
        case heard
        case wrong
    }

    /// Where it can still be, given what's found.
    var left: [[NeckSpot]] { places.filter { place in found.allSatisfy(place.contains) } }

    /// The place found, once every note of it is.
    var whole: [NeckSpot]? { places.first { place in place.allSatisfy(found.contains) } }

    func look(at spot: NeckSpot) -> Tap {
        if found.contains(spot) { return .heard }
        if left.contains(where: { $0.contains(spot) }) { return .found }
        return places.contains { $0.contains(spot) } ? .heard : .wrong
    }
}
