import Foundation

/// Triads (ADR 0378 D2): a major or minor triad on three strings, its name above it, and whether it's in
/// root position or its 1st or 2nd inversion. Or the other way round (ADR 0434 D1): the chord and the inversion are said,
/// and the player finds its three notes. The shapes are the triad drills' (`TriadShapes`, ADR 0313): close voicings on the
/// G-B-e, D-G-B or A-D-G strings, to the 12th fret, the three notes within three frets of one another. A bass has only the
/// A-D-G strings, played on the guitar's at the same frets (D12).
struct TriadQuestion: Equatable, Sendable {
    enum Inversion: Int, CaseIterable, Codable, Sendable {
        case root, first, second
    }

    /// What a question asks for: the inversion's name, the notes showing; or the notes, the inversion named.
    enum AsksFor: String, Codable, Sendable {
        case name, find
    }

    /// The chord's root, as a pitch class.
    let root: Int
    let isMinor: Bool
    /// The three notes, low string to high: shown, or there to be found.
    let notes: [NeckSpot]
    /// The neck it was asked on: a bass player's has four strings (D12).
    var instrument: Instrument = .guitar
    var asksFor: AsksFor = .name

    var neck: QuizNeck { .of(instrument) }

    /// The most frets a shape spans, as the mockup had it.
    static let span = 3

    /// Each note's part in the chord, low string to high.
    var tones: [ChordTone] {
        notes.map { note in
            neck.midi(note).flatMap { ChordTone(semitonesAboveRoot: $0 - root) } ?? .root
        }
    }

    /// Which tone is in the bass: the root in root position, the 3rd in the 1st inversion, the 5th in the 2nd.
    var inversion: Inversion {
        switch tones.first {
        case .third, .flatThird: .first
        case .fifth: .second
        default: .root
        }
    }

    var choices: [Inversion] { Inversion.allCases }

    func isRight(_ pick: Inversion) -> Bool { pick == inversion }

    /// What *Hear it* plays: the notes one at a time, low to high, then together.
    var sound: GuitarPhrase { QuizSound.arpeggioThenChord(notes.map(neck.played)) }

    /// What a note's tile plays once the answer shows, low to high as the tiles are: the three together, then
    /// that note. `nil` for a note the triad doesn't have.
    func sound(ofNote index: Int) -> GuitarPhrase? {
        guard notes.indices.contains(index) else { return nil }
        let played = notes.map(neck.played)
        return QuizSound.chordThenNote(played, played[index])
    }

    // MARK: - To find (ADR 0434 D1, D2)

    /// The strings it's on.
    var strings: TriadStrings { .of(notes, on: neck) ?? .adg }

    /// The stretches of neck a triad is looked for on, each the seven frets other puzzles show: the middle wherever it has the
    /// whole shape, and otherwise the end of the neck the shape's at. They're the same three whatever is asked, since a neck
    /// centred on its shape would say where it is.
    static let stretches = [3...9, 0...6, 6...12]

    /// The frets shown to find it on, and with its answer.
    var frets: ClosedRange<Int> {
        Self.stretches.first { stretch in notes.allSatisfy { stretch.contains($0.fret) } } ?? QuizNeck.frets
    }

    /// Where the answer can be: any fret shown of its three strings.
    var light: QuizNeckLight { QuizNeckLight(strings: Set(notes.map(\.string)), frets: Set(frets)) }

    /// Everywhere it can be played up to the 12th fret, the lowest first: this inversion on these strings, which is there twice
    /// where the open strings have it. No stretch shows both.
    var places: [[NeckSpot]] {
        Self.places(root: root, isMinor: isMinor, inversion: inversion, on: strings, neck: neck)
    }

    /// A triad's places in one inversion on three strings, the lowest first. A few have none: they'd need the 13th fret, or a
    /// note below the nut, and are never asked.
    static func places(root: Int, isMinor: Bool, inversion: Inversion, on strings: TriadStrings,
                       neck: QuizNeck) -> [[NeckSpot]] {
        TriadShapes.all(root: root, intervals: isMinor ? [0, 3, 7] : [0, 4, 7], on: strings,
                        maxFret: QuizNeck.frets.upperBound)
            .filter { $0.inversion == inversion.rawValue && $0.highestFret - $0.lowestFret <= span }
            .map { $0.notes(on: neck) }
            .filter { $0.count == 3 }
    }

    // MARK: - Asking

    /// A triad the round hasn't asked yet where it can find one: a string set, root, kind and inversion at
    /// random, and one of the shapes that has them. Never the triad just asked, the other way round either, since the answer
    /// before would be this one's.
    static func make(kinds: TriadKinds, asks: TriadsAsk = .name, strings: TriadStringSets = .all,
                     on instrument: Instrument = .guitar, asked: [TriadQuestion],
                     using generator: inout some RandomNumberGenerator) -> TriadQuestion {
        let neck = QuizNeck.of(instrument)
        let sets = strings.on(neck)
        let way = nextWay(asks, after: asked, using: &generator)
        var last: TriadQuestion?
        for _ in 0..<400 {
            let set = sets.randomElement(using: &generator) ?? .adg
            let root = Int.random(in: 0...11, using: &generator)
            let minor = kinds.minors.randomElement(using: &generator) ?? false
            let inversion = Inversion.allCases.randomElement(using: &generator) ?? .root
            guard let notes = places(root: root, isMinor: minor, inversion: inversion, on: set, neck: neck)
                .randomElement(using: &generator) else { continue }
            let made = TriadQuestion(root: root, isMinor: minor, notes: notes, instrument: instrument, asksFor: way)
            guard asked.last.map({ !made.isTheSameTriad(as: $0) }) ?? true else { continue }
            last = made
            if !asked.contains(made) { return made }
        }
        // C in root position on the A-D-G strings, which every neck has: major, or minor where that's all it asks about.
        let minor = kinds == .minorOnly
        let fallback = [NeckSpot(string: 4, fret: 3), NeckSpot(string: 3, fret: minor ? 1 : 2),
                        NeckSpot(string: 2, fret: 0)]
        return last ?? TriadQuestion(root: 0, isMinor: minor, notes: fallback.compactMap(neck.spot(playedAt:)),
                                     instrument: instrument, asksFor: way)
    }

    /// The way a round asks next. *Both ways* takes the one it has asked less, so it's half and half, and where they're even
    /// either.
    private static func nextWay(_ asks: TriadsAsk, after asked: [TriadQuestion],
                                using generator: inout some RandomNumberGenerator) -> AsksFor {
        let counts = asks.ways.map { way in asked.filter { $0.asksFor == way }.count }
        let ways = zip(asks.ways, counts).filter { $1 == counts.min() }.map(\.0)
        return ways.randomElement(using: &generator) ?? .name
    }

    /// The same chord in the same inversion on the same strings, whichever way it's asked and whichever octave it's in.
    func isTheSameTriad(as other: TriadQuestion) -> Bool {
        (root, isMinor, inversion, strings) == (other.root, other.isMinor, other.inversion, other.strings)
            && instrument == other.instrument
    }
}

/// A question kept before there were two ways has no key for it, and names the inversion. One that still does is written as
/// it always was, so an older build reads it too.
extension TriadQuestion: Codable {
    private enum CodingKeys: String, CodingKey { case root, isMinor, notes, instrument, asksFor }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(root: try container.decode(Int.self, forKey: .root),
                  isMinor: try container.decode(Bool.self, forKey: .isMinor),
                  notes: try container.decode([NeckSpot].self, forKey: .notes),
                  instrument: try container.decode(Instrument.self, forKey: .instrument),
                  asksFor: try container.decodeIfPresent(AsksFor.self, forKey: .asksFor) ?? .name)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(root, forKey: .root)
        try container.encode(isMinor, forKey: .isMinor)
        try container.encode(notes, forKey: .notes)
        try container.encode(instrument, forKey: .instrument)
        if asksFor != .name { try container.encode(asksFor, forKey: .asksFor) }
    }
}
