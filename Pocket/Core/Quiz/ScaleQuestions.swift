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

/// A note one scale has and another has a fret higher or lower: natural minor's ♭6, which is a 6 in Dorian.
struct ScaleChange: Equatable, Hashable, Sendable {
    let from: ScaleDegree
    let to: ScaleDegree

    /// The frets it moves: 1 is up one.
    var shift: Int { to.shift - from.shift }
}

/// Make the mode (ADR 0404 D6): a scale the player knows, drawn as its shape, and what moves a fret to make a mode of
/// it. That's one note from the scale nearest the mode, and up to four from major (ADR 0422 D1). Any place a note is in
/// the shape is right.
struct MakeTheModeQuestion: Equatable, Codable, Sendable {
    let root: Int
    /// What it becomes: Dorian, Phrygian, Lydian or Mixolydian, or from major, natural minor.
    let mode: GuitarScale
    /// Which of the five shapes it's drawn in.
    let position: Int
    var instrument: Instrument = .guitar
    /// Major, where it starts from that and natural minor is nearer. Nothing where it starts from the nearest, as one
    /// kept from before there was a choice does.
    var startsAs: GuitarScale?

    var neck: QuizNeck { .of(instrument) }

    /// What it starts as: major, or natural minor.
    var scale: GuitarScale { startsAs ?? Self.start(of: mode) }

    var shape: ScaleShape { ScaleShape(root: root, scale: scale, position: position) }

    /// The shape's notes, low to high.
    var notes: [NeckSpot] { shape.notes(on: neck) }

    /// The notes that move, low to high.
    var changes: [ScaleChange] { Self.changes(from: scale, to: mode) }

    /// Whether more than one moves, so a tap finds a note and doesn't answer (ADR 0422 D2).
    var findsEach: Bool { changes.count > 1 }

    /// Each place in the shape a note moves from, and how it does.
    var moves: [NeckSpot: ScaleChange] {
        let shape = shape, neck = neck, changes = changes
        let moving = shape.notes(on: neck).compactMap { spot -> (NeckSpot, ScaleChange)? in
            let degree = shape.degree(of: spot, on: neck)
            return changes.first { $0.from == degree }.map { (spot, $0) }
        }
        return Dictionary(moving) { first, _ in first }
    }

    /// The places the notes that move are at, low to high.
    var places: [NeckSpot] {
        let moves = moves
        return notes.filter { moves[$0] != nil }
    }

    /// The places they move to.
    var movedPlaces: [NeckSpot] {
        moves.map { spot, change in NeckSpot(string: spot.string, fret: spot.fret + change.shift) }
    }

    /// Where a place moves to.
    func moved(_ spot: NeckSpot) -> NeckSpot {
        NeckSpot(string: spot.string, fret: spot.fret + (moves[spot]?.shift ?? 0))
    }

    /// A note that moves, where it was and then where it goes.
    func sound(moving spot: NeckSpot) -> GuitarPhrase {
        GuitarPhrase.note(neck.played(spot)).then(.note(neck.played(moved(spot))), after: QuizSound.noteMoves)
    }

    /// Whether a tap answers: only a note of the shape can move.
    func answers(_ tap: NeckSpot) -> Bool { notes.contains(tap) }

    func isRight(_ tap: NeckSpot) -> Bool { places.contains(tap) }

    /// What *Hear it* plays: the scale, then the mode, over an organ that holds their root (ADR 0418 D7).
    var sound: GuitarPhrase { QuizSound.scale(scale, thenMode: mode, root: root) }

    /// Major for a mode with a major 3rd, natural minor for the others.
    static func start(of mode: GuitarScale) -> GuitarScale { mode.degrees.contains(4) ? .major : .naturalMinor }

    /// The degrees a scale and a mode of seven notes each have a fret apart.
    static func changes(from scale: GuitarScale, to mode: GuitarScale) -> [ScaleChange] {
        zip(ScaleDegree.of(scale), ScaleDegree.of(mode)).filter { $0 != $1 }.map { ScaleChange(from: $0, to: $1) }
    }

    /// A mode of those picked, never the one just asked while there's another, in a shape and key the round hasn't
    /// had it in while there's one, where the notes that move stay between the nut and the 12th fret.
    static func make(modes: ScaleSet, from start: ModeStart = .nearest, shapes: ScaleShapes,
                     on instrument: Instrument = .guitar, asked: [MakeTheModeQuestion],
                     using generator: inout some RandomNumberGenerator) -> MakeTheModeQuestion {
        let others = modes.scales.filter { $0 != asked.last?.mode }
        let mode = (others.isEmpty ? modes.scales : others).randomElement(using: &generator) ?? .dorian
        let pool = questions(mode, from: start, shapes, on: instrument)
        let fresh = pool.filter { !asked.contains($0) }
        return (fresh.isEmpty ? pool.filter { $0 != asked.last } : fresh).randomElement(using: &generator)
            ?? pool.first ?? MakeTheModeQuestion(root: 9, mode: mode, position: 5, instrument: instrument, from: start)
    }

    /// Every question the settings allow about a mode.
    static func questions(_ mode: GuitarScale, from start: ModeStart = .nearest, _ shapes: ScaleShapes,
                          on instrument: Instrument) -> [MakeTheModeQuestion] {
        ScaleShape.drawable(start.scale(for: mode), shapes, with: mode, on: .of(instrument)).map { shape in
            MakeTheModeQuestion(root: shape.root, mode: mode, position: shape.position, instrument: instrument,
                                from: start)
        }
        .filter { made in
            Set(made.moves.values) == Set(made.changes)
                && made.movedPlaces.allSatisfy { QuizNeck.frets.contains($0.fret) }
        }
    }
}

extension MakeTheModeQuestion {
    /// From what the player has set. Lydian and Mixolydian are nearest to major, so they're the same question either
    /// way, and one missed from one start comes back from the other.
    init(root: Int, mode: GuitarScale, position: Int, instrument: Instrument = .guitar, from start: ModeStart) {
        let scale = start.scale(for: mode)
        self.init(root: root, mode: mode, position: position, instrument: instrument,
                  startsAs: scale == Self.start(of: mode) ? nil : scale)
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

    /// What *Hear it* plays: the finished shape, low to high, over an organ that holds its root (ADR 0422 D4).
    var sound: GuitarPhrase { QuizSound.shape(notes, root: root, on: neck) }

    /// What a mode has that major or natural minor hasn't. It's what makes it that mode, so it's always left out, in
    /// every place the shape has it: with one still there, the answer would be on the neck (ADR 0422 D3).
    static func own(_ scale: GuitarScale) -> Set<ScaleDegree> {
        guard ScaleSet.toMake.contains(scale) else { return [] }
        return Set(MakeTheModeQuestion.changes(from: MakeTheModeQuestion.start(of: scale), to: scale).map(\.to))
    }

    /// A scale of those picked, never the one just asked while there's another, in a shape and key the round hasn't
    /// had it in while there's one, three of its notes left out at random, a mode's own first.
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
        let notes = shape.notes(on: neck), own = own(scale)
        let isOwn = { (spot: NeckSpot) in shape.degree(of: spot, on: neck).map(own.contains) ?? false }
        let any = notes.filter { shape.degree(of: $0, on: neck)?.number != 1 }.shuffled(using: &generator)
        let left = Set((any.filter(isOwn) + any.filter { !isOwn($0) }).prefix(howManyMissing))
        return FinishTheScaleQuestion(root: shape.root, scale: scale, position: shape.position,
                                      missing: notes.filter(left.contains), instrument: instrument)
    }
}
