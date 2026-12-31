import Foundation

/// Which ways Chords in the scale asks (ADR 0436 D2): each on or off, and never none.
struct ScaleChordAsks: Equatable, Hashable, Sendable {
    /// In the order the sheet has them, each once.
    let ways: [ChordInScaleQuestion.AsksFor]

    /// `nil` when it holds none.
    init?(_ ways: some Sequence<ChordInScaleQuestion.AsksFor>) {
        let picked = Set(ways)
        guard !picked.isEmpty else { return nil }
        self.init(checked: ChordInScaleQuestion.AsksFor.allCases.filter(picked.contains))
    }

    private init(checked ways: [ChordInScaleQuestion.AsksFor]) { self.ways = ways }

    static let all = ScaleChordAsks(checked: ChordInScaleQuestion.AsksFor.allCases)

    func contains(_ way: ChordInScaleQuestion.AsksFor) -> Bool { ways.contains(way) }

    /// With one way turned on or off; `nil` where that would leave none.
    func flipping(_ way: ChordInScaleQuestion.AsksFor) -> ScaleChordAsks? {
        ScaleChordAsks(contains(way) ? ways.filter { $0 != way } : ways + [way])
    }
}

/// Kept as the ways' own raw values, those this build doesn't know left out.
extension ScaleChordAsks: Codable {
    init(from decoder: Decoder) throws {
        let ways = try decoder.singleValueContainer().decode([String].self)
            .compactMap(ChordInScaleQuestion.AsksFor.init(rawValue:))
        guard let asks = ScaleChordAsks(ways) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "No way of asking this build knows"))
        }
        self = asks
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(ways.map(\.rawValue))
    }
}

/// What the notes of Chords in the scale are marked with (ADR 0436 D4): their names, what each is to the key's root, or
/// nothing, so the shape is all there is to go by.
enum ScaleNoteLabels: String, CaseIterable, Codable, Sendable {
    case note, interval, off
}

/// Chords in the scale (ADR 0436): a major key's scale in one of its shapes, and one of the key's own chords inside it, a
/// triad on three neighbouring strings. Every note of the chord is one of the scale's, so the two are learned as one shape.
struct ChordInScaleQuestion: Equatable, Codable, Sendable {
    /// What a question asks for (D2): the chord's three notes, the scale showing; its number, the three ringed; or the rest of
    /// the scale on those strings, only the chord showing.
    enum AsksFor: String, CaseIterable, Codable, Sendable {
        case chord, number, scale
    }

    /// The major key's tonic, a pitch class.
    let key: Int
    /// Which of the scale's five shapes it's in.
    let position: Int
    let numeral: Numeral
    let strings: TriadStrings
    let asksFor: AsksFor
    /// The numbers it was asked among: the answers, where it asks for one.
    let numbers: NumberSet
    var instrument: Instrument = .guitar

    var neck: QuizNeck { .of(instrument) }
    var progressionKey: ProgressionKey { ProgressionKey(tonic: key) }
    var shape: ScaleShape { ScaleShape(root: key, scale: .major, position: position) }

    // MARK: - On the neck

    /// The whole shape, low to high.
    var notes: [NeckSpot] { shape.notes(on: neck) }

    /// The frets the shape covers: what the neck shows, and where every answer is.
    var frets: ClosedRange<Int> { Self.frets(of: notes) }

    static func frets(of notes: [NeckSpot]) -> ClosedRange<Int> {
        (notes.map(\.fret).min() ?? QuizNeck.frets.lowerBound)...(notes.map(\.fret).max() ?? QuizNeck.frets.upperBound)
    }

    /// The three strings, where the answer is.
    var light: QuizNeckLight { QuizNeckLight(strings: Set(strings.strings(on: neck)), frets: Set(frets)) }

    /// The chord's three notes in the shape, low string to high. It's there once: nothing else on these strings and frets is the
    /// same chord, which the tests hold for every place there is.
    var chord: [NeckSpot] { Self.table(on: instrument).chords[place] ?? [] }

    /// The rest of the shape on the three strings: what's looked for where only the chord shows. Five notes or six.
    var missing: [NeckSpot] {
        let chord = Set(chord), lit = Set(strings.strings(on: neck))
        return notes.filter { lit.contains($0.string) && !chord.contains($0) }
    }

    /// Whether a fret's note is one of the scale's.
    func isInTheScale(_ spot: NeckSpot) -> Bool { shape.degree(of: spot, on: neck) != nil }

    /// Whether a fret's note is one of the chord's, in the place asked or not.
    func isInTheChord(_ spot: NeckSpot) -> Bool { tone(of: spot) != nil }

    /// A fret's part in the chord.
    func tone(of spot: NeckSpot) -> ChordTone? {
        guard let note = neck.midi(spot), let intervals = numeral.step.quality.triadIntervals else { return nil }
        let above = ((note - progressionKey.rootPitchClass(of: numeral.step)) % 12 + 12) % 12
        return intervals.contains(above) ? ChordTone(semitonesAboveRoot: above) : nil
    }

    /// What the chord's notes are in the scale, its root first: the IV is the 4th, the 6th and the root.
    var degrees: [ScaleDegree] { Self.degrees(of: numeral) }

    static func degrees(of numeral: Numeral) -> [ScaleDegree] {
        let intervals = numeral.step.quality.triadIntervals ?? []
        return intervals.compactMap { above in
            ScaleDegree.of(.major).first { $0.semitones == (numeral.semitones + above) % 12 }
        }
    }

    // MARK: - Answering

    /// The answers offered, where it asks for the number: the ones picked, less any that these shapes never ask about, as a
    /// bass's most common shape has two of. An answer that can't be right is only one fewer to guess from.
    func choices(in shapes: ScaleShapes) -> [Numeral] {
        let never = Self.neverAsked(numbers, shapes, on: instrument)
        return numbers.numerals.filter { !never.contains($0) }
    }

    func isRight(_ pick: Numeral) -> Bool { pick == numeral }

    /// The notes to find, where it asks for some.
    var target: [NeckSpot] {
        switch asksFor {
        case .chord: chord
        case .scale: missing
        case .number: []
        }
    }

    /// What a tap comes to, with these found already. The chord has one note on each string, so a note of it on a string that holds
    /// another of them is heard and never struck: it's right, and its place is on another string. So is a note of the scale the
    /// shape hasn't there, while the scale is what's looked for.
    func look(at spot: NeckSpot, found: [NeckSpot]) -> ShapeHunt.Tap {
        if found.contains(spot) { return .heard }
        if target.contains(spot) { return .found }
        return (asksFor == .scale ? isInTheScale(spot) : isInTheChord(spot)) ? .heard : .wrong
    }

    // MARK: - Its sound (D5)

    /// What *Hear it* plays: the key's I, so the chord is heard in its key, and then the chord where it is in the scale.
    var sound: GuitarPhrase { sound(of: numeral) }

    /// A chord of the key heard the same way: the one asked where it is, and any other on the same strings, as near to it as it
    /// can be.
    func sound(of pick: Numeral) -> GuitarPhrase {
        let strum = GuitarPhrase.shape(played(pick))
        guard pick != .one else { return strum }
        return QuizSound.progression([Numeral.one.step], in: progressionKey)
            .then(strum, after: GuitarPhrase.chordSeconds)
    }

    /// A chord as the guitar plays it on these strings: each string's fret, high e first.
    private func played(_ pick: Numeral) -> [Int?] {
        let all = { (numeral: Numeral) -> [TriadShape] in
            TriadShapes.all(root: progressionKey.rootPitchClass(of: numeral.step),
                            intervals: numeral.step.quality.triadIntervals ?? [], on: strings,
                            maxFret: Self.highestHeard)
        }
        let place = chord, own = all(numeral).first { $0.notes(on: neck) == place }
        let shape = pick == numeral ? own : TriadShapes.nearest(to: own, among: all(pick))
        return ChordVoicing.openMidi.indices.map { string in
            shape.flatMap { shape in shape.strings.firstIndex(of: string).map { shape.frets[$0] } }
        }
    }

    /// Past the neck a puzzle shows, so a chord near its end has one beside it.
    private static let highestHeard = 15

    // MARK: - Asking

    /// A key's chord in one of its scale's shapes, on three strings: what a question is about, whichever way it asks.
    struct Place: Hashable, Sendable {
        let key: Int
        let position: Int
        let numeral: Numeral
        let strings: TriadStrings
    }

    var place: Place { Place(key: key, position: position, numeral: numeral, strings: strings) }

    init(_ place: Place, asksFor: AsksFor, numbers: NumberSet, instrument: Instrument = .guitar) {
        key = place.key
        position = place.position
        numeral = place.numeral
        strings = place.strings
        self.asksFor = asksFor
        self.numbers = numbers
        self.instrument = instrument
    }

    /// Every place there is to ask about, in every key with plain names, in the shapes picked. About one chord in five has none on
    /// a set of strings, its three notes there lying across two shapes, and it's never asked.
    static func places(_ shapes: ScaleShapes, on instrument: Instrument) -> [Place] {
        shapes == .allFive ? table(on: instrument).every : table(on: instrument).mostCommon
    }

    /// Every place on a neck and the chord there, worked out once: a round looks through them at each question, and the neck asks
    /// for its chord as it's drawn and at each tap.
    private struct Table {
        private(set) var every: [Place] = []
        private(set) var mostCommon: [Place] = []
        private(set) var chords: [Place: [NeckSpot]] = [:]

        init(on neck: QuizNeck) {
            for shape in ScaleShape.drawable(.major, .allFive, on: neck) {
                let notes = shape.notes(on: neck), key = ProgressionKey(tonic: shape.root)
                let isCommon = shape == .mostCommon(.major, root: shape.root)
                for numeral in NumberSet.allSix.numerals {
                    for strings in TriadStrings.on(neck) {
                        let chord = ChordInScaleQuestion.chord(numeral, in: key, among: notes, on: strings, neck: neck)
                        guard !chord.isEmpty else { continue }
                        let place = Place(key: shape.root, position: shape.position, numeral: numeral, strings: strings)
                        chords[place] = chord
                        every.append(place)
                        if isCommon { mostCommon.append(place) }
                    }
                }
            }
        }
    }

    private static let onGuitar = Table(on: .guitar)
    private static let onBass = Table(on: .bass)
    private static func table(on instrument: Instrument) -> Table { instrument == .bass ? onBass : onGuitar }

    /// The numbers picked that these shapes haven't whole on this neck, which only a bass in the most common shape has: with one
    /// set of three strings to ask on, its IV and vi are across two shapes.
    static func neverAsked(_ numbers: NumberSet, _ shapes: ScaleShapes, on instrument: Instrument) -> [Numeral] {
        let asked = Set(places(shapes, on: instrument).map(\.numeral))
        return numbers.numerals.filter { !asked.contains($0) }
    }

    /// A number evenly from those picked, then a place it has, and the way it has asked least. Never the chord just asked in its
    /// key, nor a place the round has had, while there's another.
    static func make(numbers: NumberSet, asks: ScaleChordAsks, shapes: ScaleShapes,
                     on instrument: Instrument = .guitar, asked: [ChordInScaleQuestion],
                     using generator: inout some RandomNumberGenerator) -> ChordInScaleQuestion {
        let had = Set(asked.map(\.place)), last = asked.last
        let every = places(shapes, on: instrument).filter { numbers.numerals.contains($0.numeral) }
        let others = every.filter { ($0.key, $0.numeral) != (last?.key, last?.numeral) }
        let pool = [others.filter { !had.contains($0) }, others, every].first { !$0.isEmpty } ?? []
        let numeral = numbers.numerals.filter { number in pool.contains { $0.numeral == number } }
            .randomElement(using: &generator)
        let place = pool.filter { $0.numeral == numeral }.randomElement(using: &generator)
            ?? Place(key: 0, position: 1, numeral: .one, strings: .dgb)
        return ChordInScaleQuestion(place, asksFor: nextWay(asks, after: asked, using: &generator),
                                    numbers: numbers, instrument: instrument)
    }

    /// The way it has asked least, so a round is shared between them, as Triads' and Find the note's are.
    private static func nextWay(_ asks: ScaleChordAsks, after asked: [ChordInScaleQuestion],
                                using generator: inout some RandomNumberGenerator) -> AsksFor {
        let counts = asks.ways.map { way in asked.filter { $0.asksFor == way }.count }
        let ways = zip(asks.ways, counts).filter { $1 == counts.min() }.map(\.0)
        return ways.randomElement(using: &generator) ?? .chord
    }

    // MARK: - Where a chord is

    /// A chord's three notes among a shape's, one to a string; none where the shape hasn't them all there. It never has them
    /// twice, which the tests hold for every key.
    private static func chord(_ numeral: Numeral, in key: ProgressionKey, among notes: [NeckSpot],
                              on strings: TriadStrings, neck: QuizNeck) -> [NeckSpot] {
        triads(numeral, in: key, on: strings, frets: frets(of: notes), neck: neck)
            .first { $0.allSatisfy(notes.contains) } ?? []
    }

    /// Every way to play it on these strings inside these frets, each low string to high.
    private static func triads(_ numeral: Numeral, in key: ProgressionKey, on strings: TriadStrings,
                               frets: ClosedRange<Int>, neck: QuizNeck) -> [[NeckSpot]] {
        guard let intervals = numeral.step.quality.triadIntervals else { return [] }
        return TriadShapes.fitting(root: key.rootPitchClass(of: numeral.step), intervals: intervals, on: strings,
                                   in: frets)
            .map { $0.notes(on: neck) }.filter { $0.count == 3 }
    }
}
