import Foundation

/// Stay in position as it's played (ADR 0434 D4): the chords are looked for in turn, each a shape in the spot. A note that isn't in
/// the chord is struck, and its mark is that chord's: it goes once the chord is found, so the neck starts clean for the next one, and
/// comes back with the chord in the answer.
struct StayHunt: Equatable, Sendable {
    let question: StayInPositionQuestion
    /// The shapes found so far, in the chords' order.
    private(set) var shapes: [[NeckSpot]] = []
    /// The notes found of the chord being looked for.
    private(set) var found: [NeckSpot] = []
    /// The frets struck, by the chord that was being looked for.
    private var struck: [Int: [NeckSpot]] = [:]

    init(_ question: StayInPositionQuestion) { self.question = question }

    /// What a tap did, beside playing its note.
    enum Tap: Equatable, Sendable {
        /// Heard, and nothing more: off the three strings, found or struck already, or a right note with nowhere to go.
        case heard
        case found
        case struck
        /// The last note of a chord's shape.
        case chord([NeckSpot])
    }

    /// The chord being looked for, by its place; `nil` once they're all found.
    var place: Int? { shapes.count < question.steps.count ? shapes.count : nil }

    /// The frets struck while looking for a chord.
    func strays(of place: Int) -> [NeckSpot] { struck[place] ?? [] }

    /// Whether any chord had one struck, which makes the question a miss.
    var hasStruck: Bool { !struck.isEmpty }

    /// Every chord found, and nothing struck on the way.
    var isRight: Bool { place == nil && !hasStruck }

    mutating func tap(_ spot: NeckSpot) -> Tap {
        guard let place, question.light.contains(spot), !strays(of: place).contains(spot) else { return .heard }
        let hunt = ShapeHunt(places: question.places(of: place), found: found)
        switch hunt.look(at: spot) {
        case .heard: return .heard
        case .wrong where question.isInTheChord(spot, of: place): return .heard
        case .wrong:
            struck[place, default: []].append(spot)
            return .struck
        case .found:
            found.append(spot)
            guard let shape = ShapeHunt(places: hunt.places, found: found).whole else { return .found }
            shapes.append(shape)
            found = []
            return .chord(shape)
        }
    }

    /// A chord's shape as the answer shows it: the one found, the one begun, or the first it has in the spot.
    func shape(of place: Int) -> [NeckSpot] {
        if hasFound(place) { return shapes[place] }
        let hunt = ShapeHunt(places: question.places(of: place), found: place == self.place ? found : [])
        return hunt.left.first ?? []
    }

    func hasFound(_ place: Int) -> Bool { shapes.indices.contains(place) }

    /// Every chord's, in order.
    var all: [[NeckSpot]] { question.steps.indices.map(shape) }
}
