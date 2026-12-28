import Foundation

/// The scales a scale puzzle asks about (ADR 0404 D6): each on or off, and never none.
struct ScaleSet: Equatable, Hashable, Sendable {
    /// In the order the app lists its scales, each once.
    let scales: [GuitarScale]

    /// `nil` when it holds none.
    init?(_ scales: some Sequence<GuitarScale>) {
        let picked = Set(scales)
        guard !picked.isEmpty else { return nil }
        self.init(checked: GuitarScale.allCases.filter(picked.contains))
    }

    private init(checked scales: [GuitarScale]) { self.scales = scales }

    /// Which scale? asks about major and its modes, two of them at least, and starts on the four met first.
    static let toHear = ScaleSet(checked: [.major, .naturalMinor, .dorian, .phrygian, .lydian, .mixolydian, .locrian])
    static let firstToHear = ScaleSet(checked: [.major, .naturalMinor, .dorian, .mixolydian])
    /// Make the mode's: the four that are one note away from major or natural minor, and all it makes from major,
    /// natural minor among them (ADR 0422 D1).
    static let toMake = ScaleSet(checked: [.dorian, .phrygian, .lydian, .mixolydian])
    static let toMakeFromMajor = ScaleSet(checked: [.naturalMinor] + toMake.scales)
    /// Finish the scale's: major, natural minor and their pentatonics, which it starts on, and the four modes (ADR 0422
    /// D3).
    static let firstToFinish = ScaleSet(checked: [.minorPentatonic, .majorPentatonic, .major, .naturalMinor])
    static let toFinish = ScaleSet(checked: firstToFinish.scales + toMake.scales)

    func contains(_ scale: GuitarScale) -> Bool { scales.contains(scale) }

    /// The set with one scale turned on or off; `nil` where that would leave none.
    func flipping(_ scale: GuitarScale) -> ScaleSet? {
        ScaleSet(contains(scale) ? scales.filter { $0 != scale } : scales + [scale])
    }

    /// The set as a puzzle can use it, of the scales it `offers`: `nil` where fewer than it needs are left, as
    /// after a scale from a later build.
    func kept(from offers: ScaleSet, atLeast fewest: Int = 1) -> ScaleSet? {
        let kept = scales.filter(offers.contains)
        return kept.count < fewest ? nil : ScaleSet(kept)
    }
}

/// Kept as the scales' own raw values, those this build doesn't know left out.
extension ScaleSet: Codable {
    init(from decoder: Decoder) throws {
        let scales = try decoder.singleValueContainer().decode([String].self)
            .compactMap(GuitarScale.init(rawValue:))
        guard let set = ScaleSet(scales) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "No scale this build knows"))
        }
        self = set
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(scales.map(\.rawValue))
    }
}

/// What Make the mode starts from (ADR 0422 D1): for each mode the scale it's nearest to, a note away, or major for all
/// of them.
enum ModeStart: String, CaseIterable, Codable, Sendable {
    case nearest, major

    /// What it can make. From the nearest scale, natural minor is what two of them start as.
    var offers: ScaleSet { self == .nearest ? .toMake : .toMakeFromMajor }

    func scale(for mode: GuitarScale) -> GuitarScale {
        self == .nearest ? MakeTheModeQuestion.start(of: mode) : .major
    }
}

/// What the notes on a scale puzzle's neck are marked with (ADR 0422 D5): their names, or what each is to the root. The
/// words are the ones an exercise's *Labels* use (`FretLabelMode`).
enum NeckLabels: String, CaseIterable, Codable, Sendable {
    case note, interval
}

/// Which of a scale's five shapes a puzzle draws (ADR 0404 D6): the one learned first, from the root on the low
/// E string, or any of the five.
enum ScaleShapes: String, CaseIterable, Codable, Sendable {
    case mostCommon, allFive
}

/// One scale's shape on the neck: the box the app's own scale exercises draw (`CAGEDShape`).
struct ScaleShape: Equatable, Hashable, Sendable {
    /// The root, a pitch class.
    let root: Int
    let scale: GuitarScale
    /// 1 to 5, as a scale exercise numbers its boxes.
    let position: Int

    /// The shape's notes on a neck, low to high: on a bass, those on the guitar's four lowest strings, which are
    /// its own. A note the guitar has on its B string is on the G string too, four frets up, and where the shape
    /// reaches that far it's there: the B in the open shapes that share G major's notes, which would be left out.
    func notes(on neck: QuizNeck) -> [NeckSpot] {
        let box = CAGEDShape.filteredBox(position: position, root: root, source: scale.boxSource,
                                         degrees: scale.degrees)
        let notes = box.compactMap { neck.spot(playedAt: NeckSpot(string: $0.string, fret: $0.fret)) }
        guard neck.strings.count < QuizNeck.guitar.strings.count, let reach = notes.map(\.fret).max() else {
            return notes
        }
        let fromTheB = box.filter { $0.string == 1 && $0.fret + 4 <= reach }
            .compactMap { neck.spot(playedAt: NeckSpot(string: 2, fret: $0.fret + 4)) }
        return notes + fromTheB.filter { !notes.contains($0) }
    }

    /// A note's place in the scale; `nil` for one the scale doesn't have.
    func degree(of spot: NeckSpot, on neck: QuizNeck) -> ScaleDegree? {
        guard let note = neck.midi(spot) else { return nil }
        return ScaleDegree.of(scale).first { (root + $0.semitones) % 12 == note % 12 }
    }

    /// The shape from the root on the low E string, which players learn first (ADR 0091).
    static func mostCommon(_ scale: GuitarScale, root: Int) -> ScaleShape {
        ScaleShape(root: root, scale: scale,
                   position: CAGEDShape.flagshipPosition(root: root, source: scale.boxSource, degrees: scale.degrees))
    }

    /// The shapes a puzzle can draw: in every key where the notes have plain names, `with` another scale's too,
    /// and where the shape stays between the nut and the 12th fret.
    static func drawable(_ scale: GuitarScale, _ shapes: ScaleShapes, with other: GuitarScale? = nil,
                         on neck: QuizNeck) -> [ScaleShape] {
        (0...11).filter { ScaleSpelling.plain(root: $0, for: [scale] + (other.map { [$0] } ?? [])) != nil }
            .flatMap { root in
                shapes == .mostCommon ? [mostCommon(scale, root: root)]
                    : (1...scale.positionCount).map { ScaleShape(root: root, scale: scale, position: $0) }
            }
            .filter { shape in
                let notes = shape.notes(on: neck)
                return !notes.isEmpty && notes.allSatisfy { QuizNeck.frets.contains($0.fret) }
            }
    }
}
