import Foundation

/// Triads (ADR 0378 D2): a major or minor triad on three strings, its name above it, and whether it's in
/// root position or its 1st or 2nd inversion. The shapes are the triad drills' (`TriadShapes`, ADR 0313):
/// close voicings on the G-B-e, D-G-B or A-D-G strings, to the 12th fret, the three notes within three
/// frets of one another. A bass has only the A-D-G strings, played on the guitar's at the same frets (D12).
struct TriadQuestion: Equatable, Codable, Sendable {
    enum Inversion: Int, CaseIterable, Codable, Sendable {
        case root, first, second
    }

    /// The chord's root, as a pitch class.
    let root: Int
    let isMinor: Bool
    /// The three notes, low string to high.
    let notes: [NeckSpot]
    /// The neck it was asked on: a bass player's has four strings (D12).
    var instrument: Instrument = .guitar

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

    /// A triad the round hasn't asked yet where it can find one: a string set, root, kind and inversion at
    /// random, and one of the shapes that has them.
    static func make(kinds: TriadKinds, on instrument: Instrument = .guitar, asked: [TriadQuestion],
                     using generator: inout some RandomNumberGenerator) -> TriadQuestion {
        let neck = QuizNeck.of(instrument)
        let sets = TriadStrings.on(neck)
        var last: TriadQuestion?
        for _ in 0..<400 {
            let strings = sets.randomElement(using: &generator) ?? .adg
            let root = Int.random(in: 0...11, using: &generator)
            let minor = kinds == .majorAndMinor && Bool.random(using: &generator)
            let inversion = Int.random(in: 0...2, using: &generator)
            let shapes = TriadShapes.all(root: root, intervals: minor ? [0, 3, 7] : [0, 4, 7], on: strings,
                                         maxFret: QuizNeck.frets.upperBound)
                .filter { $0.inversion == inversion && $0.highestFret - $0.lowestFret <= span }
            guard let shape = shapes.randomElement(using: &generator) else { continue }
            let notes = zip(shape.strings, shape.frets)
                .compactMap { neck.spot(playedAt: NeckSpot(string: $0, fret: $1)) }
            guard notes.count == 3 else { continue }
            let made = TriadQuestion(root: root, isMinor: minor, notes: notes, instrument: instrument)
            last = made
            if !asked.contains(made) { return made }
        }
        // C major in root position on the A-D-G strings, which every neck has.
        let fallback = [NeckSpot(string: 4, fret: 3), NeckSpot(string: 3, fret: 2), NeckSpot(string: 2, fret: 0)]
        return last ?? TriadQuestion(root: 0, isMinor: false, notes: fallback.compactMap(neck.spot(playedAt:)),
                                     instrument: instrument)
    }
}

extension TriadStrings {
    /// The sets of three strings a neck has: all of them on a guitar, and only the A, D and G on a bass (ADR 0378 D12).
    static func on(_ neck: QuizNeck) -> [TriadStrings] {
        allCases.filter { set in
            set.strings.allSatisfy { neck.spot(playedAt: NeckSpot(string: $0, fret: 0)) != nil }
        }
    }
}
