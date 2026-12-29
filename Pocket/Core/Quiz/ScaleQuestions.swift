import Foundation

/// Which scale? (ADR 0404 D6): a scale climbs an octave over an organ that holds its root (ADR 0418 D4), and which it
/// is. It's asked in every key where all seven fit the recording.
struct WhichScaleQuestion: Equatable, Codable, Sendable {
    /// The root, a pitch class.
    let root: Int
    let scale: GuitarScale
    /// The scales it was asked among: the answers.
    let scales: ScaleSet

    var choices: [GuitarScale] { scales.scales }

    func isRight(_ pick: GuitarScale) -> Bool { pick == scale }

    /// What asks, and what *Hear it* plays.
    var sound: GuitarPhrase { sound(of: scale) }

    /// A scale's chip, once the answer shows, and *Hear yours*: that scale on the same root.
    func sound(of pick: GuitarScale) -> GuitarPhrase { QuizSound.scaleOverADrone(pick, root: root) }

    /// The roots every one of the seven can be played from.
    static let roots: [Int] = (0...11).filter { root in
        ScaleSet.toHear.scales.allSatisfy { QuizSound.climb($0, root: root) != nil }
    }

    /// A scale of those picked, the one just asked as likely as any other, as in Hear the gap: here too what's asked
    /// is the answer. It's on a root the round hasn't had with any scale, while there is one, and never on the last: a
    /// root that only came back with another scale would give that one away.
    static func make(scales: ScaleSet, asked: [WhichScaleQuestion],
                     using generator: inout some RandomNumberGenerator) -> WhichScaleQuestion {
        let scale = scales.scales.randomElement(using: &generator) ?? .major
        let fresh = roots.filter { root in !asked.contains { $0.root == root } }
        let root = (fresh.isEmpty ? roots.filter { $0 != asked.last?.root } : fresh)
            .randomElement(using: &generator) ?? 9
        return WhichScaleQuestion(root: root, scale: scale, scales: scales)
    }
}

/// Make the mode (ADR 0404 D6): a scale the player knows, drawn as its shape, and the one note that moves a fret
/// to make a mode of it. Any place that note is in the shape is right.
struct MakeTheModeQuestion: Equatable, Codable, Sendable {
    let root: Int
    /// What it becomes: Dorian, Phrygian, Lydian or Mixolydian.
    let mode: GuitarScale
    /// Which of the five shapes it's drawn in.
    let position: Int
    var instrument: Instrument = .guitar

    var neck: QuizNeck { .of(instrument) }

    /// What it starts as: major, or natural minor.
    var scale: GuitarScale { Self.start(of: mode) }

    var shape: ScaleShape { ScaleShape(root: root, scale: scale, position: position) }

    /// The shape's notes, low to high.
    var notes: [NeckSpot] { shape.notes(on: neck) }

    /// The degree that moves, as the scale has it and as the mode does.
    var change: (from: ScaleDegree, to: ScaleDegree) { Self.change(to: mode) }

    /// The places the note that moves is at.
    var places: [NeckSpot] { notes.filter { shape.degree(of: $0, on: neck) == change.from } }

    /// Where a place moves to.
    func moved(_ spot: NeckSpot) -> NeckSpot {
        NeckSpot(string: spot.string, fret: spot.fret + change.to.shift - change.from.shift)
    }

    /// Whether a tap answers: only a note of the shape can move.
    func answers(_ tap: NeckSpot) -> Bool { notes.contains(tap) }

    func isRight(_ tap: NeckSpot) -> Bool { places.contains(tap) }

    /// What *Hear it* plays: the scale, then the mode, over an organ that holds their root (ADR 0418 D7).
    var sound: GuitarPhrase { QuizSound.scale(scale, thenMode: mode, root: root) }

    /// Major for a mode with a major 3rd, natural minor for the others.
    static func start(of mode: GuitarScale) -> GuitarScale { mode.degrees.contains(4) ? .major : .naturalMinor }

    /// The one degree a mode has that the scale it's made from doesn't.
    static func change(to mode: GuitarScale) -> (from: ScaleDegree, to: ScaleDegree) {
        let pairs = zip(ScaleDegree.of(start(of: mode)), ScaleDegree.of(mode))
        let root = ScaleDegree(number: 1, shift: 0)
        return pairs.first { $0 != $1 }.map { (from: $0, to: $1) } ?? (from: root, to: root)
    }

    /// A mode of those picked, never the one just asked while there's another, in a shape and key the round hasn't
    /// had it in while there's one, where the note that moves stays between the nut and the 12th fret.
    static func make(modes: ScaleSet, shapes: ScaleShapes, on instrument: Instrument = .guitar,
                     asked: [MakeTheModeQuestion],
                     using generator: inout some RandomNumberGenerator) -> MakeTheModeQuestion {
        let others = modes.scales.filter { $0 != asked.last?.mode }
        let mode = (others.isEmpty ? modes.scales : others).randomElement(using: &generator) ?? .dorian
        let pool = questions(mode, shapes, on: instrument)
        let fresh = pool.filter { !asked.contains($0) }
        return (fresh.isEmpty ? pool.filter { $0 != asked.last } : fresh).randomElement(using: &generator)
            ?? pool.first ?? MakeTheModeQuestion(root: 9, mode: mode, position: 5, instrument: instrument)
    }

    /// Every question the settings allow about a mode.
    static func questions(_ mode: GuitarScale, _ shapes: ScaleShapes, on instrument: Instrument)
        -> [MakeTheModeQuestion] {
        ScaleShape.drawable(start(of: mode), shapes, with: mode, on: .of(instrument))
            .map { MakeTheModeQuestion(root: $0.root, mode: mode, position: $0.position, instrument: instrument) }
            .filter { made in
                !made.places.isEmpty && made.places.allSatisfy { QuizNeck.frets.contains(made.moved($0).fret) }
            }
    }
}

/// Finish the scale (ADR 0404 D6): a scale's shape with three notes missing, never a root, and where they go. A
/// place found lights green; a fret that isn't in the scale is struck; any other note of the scale just plays,
/// since a shape leaves out a note it has on the next string.
struct FinishTheScaleQuestion: Equatable, Codable, Sendable {
    let root: Int
    let scale: GuitarScale
    /// Which of the five shapes it's drawn in.
    let position: Int
    /// The places left out, low to high.
    let missing: [NeckSpot]
    var instrument: Instrument = .guitar

    static let howManyMissing = 3

    var neck: QuizNeck { .of(instrument) }
    var shape: ScaleShape { ScaleShape(root: root, scale: scale, position: position) }

    /// The whole shape, low to high.
    var notes: [NeckSpot] { shape.notes(on: neck) }

    /// The notes it starts with.
    var given: [NeckSpot] { notes.filter { !missing.contains($0) } }

    /// Whether a fret's note is one of the scale's.
    func isInTheScale(_ spot: NeckSpot) -> Bool { shape.degree(of: spot, on: neck) != nil }

    /// What *Hear it* plays: the finished shape, low to high.
    var sound: GuitarPhrase { GuitarPhrase.line(notes.map(neck.played), every: QuizSound.shapeGap) }

    /// A scale of those picked, never the one just asked while there's another, in a shape and key the round hasn't
    /// had it in while there's one, three of its notes left out at random.
    static func make(scales: ScaleSet, shapes: ScaleShapes, on instrument: Instrument = .guitar,
                     asked: [FinishTheScaleQuestion],
                     using generator: inout some RandomNumberGenerator) -> FinishTheScaleQuestion {
        let others = scales.scales.filter { $0 != asked.last?.scale }
        let scale = (others.isEmpty ? scales.scales : others).randomElement(using: &generator) ?? .minorPentatonic
        let neck = QuizNeck.of(instrument)
        let pool = ScaleShape.drawable(scale, shapes, on: neck)
        let fresh = pool.filter { shape in !asked.contains { $0.shape == shape } }
        let shape = (fresh.isEmpty ? pool.filter { $0 != asked.last?.shape } : fresh).randomElement(using: &generator)
            ?? pool.first ?? .mostCommon(scale, root: 9)
        let notes = shape.notes(on: neck)
        let left = Set(notes.filter { shape.degree(of: $0, on: neck)?.number != 1 }.shuffled(using: &generator)
            .prefix(howManyMissing))
        return FinishTheScaleQuestion(root: shape.root, scale: scale, position: shape.position,
                                      missing: notes.filter(left.contains), instrument: instrument)
    }
}
