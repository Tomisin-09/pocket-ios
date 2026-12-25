import Foundation

/// The way to a place on the neck from a note the player already knows, never counted fret by fret from the
/// nut (ADR 0379 D2). The landmarks are the open strings and their 12th frets, and the dots at 3, 5, 7 and 9
/// on the strings whose dots players learn: the low E, the A and the high E, a bass's E and A. Every other
/// place is at most one shape and one fret from one of them. Standard tuning, as the puzzles' necks are.
struct NeckRoute: Equatable, Sendable {
    /// How the place is found.
    enum Way: Equatable, Sendable {
        /// An open string: the strings' own names.
        case openString
        /// Fret 12: the open string, an octave up. The landmark is the open string.
        case octave
        /// A dot on a string with dots, whose names the player learns.
        case onADot
        /// One fret up or down the same string from a landmark: the open string, fret 12 or a dot.
        case besideLandmark
        /// A landmark on another string and a shape from it: its octave, or the same note. `then` is a fret
        /// to move after, up (+1) or down (-1), or 0 where the shape lands on the place.
        case shape(Shape, then: Int)
    }

    /// A shape from another string's landmark to the place.
    enum Shape: Equatable, Sendable, CaseIterable {
        /// The octave two strings up, two frets on: from the low E to the D, the A to the G.
        case octaveSkippingAString
        /// The octave from the A to the B, two frets back: the G and B strings are a 3rd apart.
        case octaveOnTheB
        /// The A string's note on the D, five frets back.
        case sameNoteOnTheD
        /// The B string's note on the G, four frets on.
        case sameNoteOnTheG
        /// The high E's note on the B, five frets on.
        case sameNoteOnTheB
    }

    let way: Way
    /// The places the answer outlines on the way, the landmark first: none for an open string or a dot.
    let landmarks: [NeckSpot]

    /// The dots' frets on a string with dots.
    static let dotFrets: Set<Int> = [3, 5, 7, 9]

    /// The way to `spot` on `neck`; `nil` only for a place off the neck's first twelve frets.
    init?(to spot: NeckSpot, on neck: QuizNeck) {
        guard neck.strings.contains(spot.string), QuizNeck.frets.contains(spot.fret) else { return nil }
        let fret = spot.fret
        if fret == 0 {
            self.init(way: .openString, landmarks: [])
            return
        }
        if fret == 12 {
            self.init(way: .octave, landmarks: [NeckSpot(string: spot.string, fret: 0)])
            return
        }
        if Self.hasDots(spot.string, on: neck) {
            if Self.isLandmark(spot, on: neck) {
                self.init(way: .onADot, landmarks: [])
                return
            }
            let below = NeckSpot(string: spot.string, fret: fret - 1)
            let beside = Self.isLandmark(below, on: neck) ? below : NeckSpot(string: spot.string, fret: fret + 1)
            self.init(way: .besideLandmark, landmarks: [beside])
            return
        }
        let shapes = Self.shapes(to: spot.string, on: neck)
        if let found = Self.landmark(for: spot, through: shapes, on: neck) {
            self.init(way: .shape(found.shape, then: 0), landmarks: [found.landmark])
            return
        }
        if fret == 1 || fret == 11 {
            self.init(way: .besideLandmark, landmarks: [NeckSpot(string: spot.string, fret: fret == 1 ? 0 : 12)])
            return
        }
        for step in [-1, 1] {
            let next = NeckSpot(string: spot.string, fret: fret + step)
            if let found = Self.landmark(for: next, through: shapes, on: neck) {
                self.init(way: .shape(found.shape, then: -step), landmarks: [found.landmark, next])
                return
            }
        }
        return nil
    }

    private init(way: Way, landmarks: [NeckSpot]) {
        self.way = way
        self.landmarks = landmarks
    }

    /// How far past the frets shown the answer reaches for a landmark (ADR 0404 D2): this many frets. One farther
    /// off is in the words alone, so a neck of a few frets never opens out to all of them.
    static let widensBy = 4

    /// The frets an answer shows: those the question did, and any on the way to it that are near them.
    func frets(widening shown: ClosedRange<Int>) -> ClosedRange<Int> {
        let near = (shown.lowerBound - Self.widensBy)...(shown.upperBound + Self.widensBy)
        let frets = landmarks.map(\.fret).filter(near.contains) + [shown.lowerBound, shown.upperBound]
        return (frets.min() ?? shown.lowerBound)...(frets.max() ?? shown.upperBound)
    }

    // MARK: - The landmarks

    /// A string counted from the lowest: 0 is the low E.
    static func position(_ string: Int, on neck: QuizNeck) -> Int { neck.strings.count - 1 - string }

    /// The strings whose dots the player learns: the two lowest, and a guitar's high E.
    static func hasDots(_ string: Int, on neck: QuizNeck) -> Bool {
        let position = position(string, on: neck)
        return position <= 1 || (neck.strings.count == 6 && position == 5)
    }

    static func isLandmark(_ spot: NeckSpot, on neck: QuizNeck) -> Bool {
        guard neck.strings.contains(spot.string), QuizNeck.frets.contains(spot.fret) else { return false }
        return spot.fret == 0 || spot.fret == 12 || (hasDots(spot.string, on: neck) && dotFrets.contains(spot.fret))
    }

    // MARK: - The shapes

    /// A shape that reaches a string from another's landmark: the landmark's string, and how many frets it
    /// sits from the place.
    private struct Reach {
        let shape: Shape
        let string: Int
        let frets: Int
    }

    /// The shapes that reach a string from another's landmark, the octave first, on the strings the neck has.
    private static func shapes(to string: Int, on neck: QuizNeck) -> [Reach] {
        let count = neck.strings.count
        let reach = { (shape: Shape, position: Int, frets: Int) -> Reach? in
            position < count ? Reach(shape: shape, string: count - 1 - position, frets: frets) : nil
        }
        switch position(string, on: neck) {
        case 2: return [reach(.octaveSkippingAString, 0, -2), reach(.sameNoteOnTheD, 1, 5)].compactMap { $0 }
        case 3: return [reach(.octaveSkippingAString, 1, -2), reach(.sameNoteOnTheG, 4, -4)].compactMap { $0 }
        case 4: return [reach(.sameNoteOnTheB, 5, -5), reach(.octaveOnTheB, 1, 2)].compactMap { $0 }
        default: return []
        }
    }

    /// The first shape whose landmark for `spot` is on the neck.
    private static func landmark(for spot: NeckSpot, through shapes: [Reach],
                                 on neck: QuizNeck) -> (shape: Shape, landmark: NeckSpot)? {
        for candidate in shapes {
            let landmark = NeckSpot(string: candidate.string, fret: spot.fret + candidate.frets)
            if isLandmark(landmark, on: neck) { return (candidate.shape, landmark) }
        }
        return nil
    }
}
