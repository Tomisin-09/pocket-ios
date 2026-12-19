import Foundation

/// Triads (ADR 0378 D2): a major or minor triad on three strings, its name above it, and whether it's in
/// root position or its 1st or 2nd inversion. The shapes are the triad drills' (`TriadShapes`, ADR 0313):
/// close voicings on the G-B-e, D-G-B or A-D-G strings, to the 12th fret, the three notes within three
/// frets of one another.
struct TriadQuestion: Equatable, Codable, Sendable {
    enum Inversion: Int, CaseIterable, Codable, Sendable {
        case root, first, second
    }

    /// The chord's root, as a pitch class.
    let root: Int
    let isMinor: Bool
    /// The three notes, low string to high.
    let notes: [NeckSpot]

    /// The most frets a shape spans, as the mockup had it.
    static let span = 3

    /// Each note's part in the chord, low string to high.
    var tones: [ChordTone] {
        notes.map { note in
            QuizNeck.guitar.midi(note).flatMap { ChordTone(semitonesAboveRoot: $0 - root) } ?? .root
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
    var sound: GuitarPhrase { QuizSound.arpeggioThenChord(notes) }

    /// A triad the round hasn't asked yet where it can find one: a string set, root, kind and inversion at
    /// random, and one of the shapes that has them.
    static func make(kinds: TriadKinds, asked: [TriadQuestion],
                     using generator: inout some RandomNumberGenerator) -> TriadQuestion {
        var last: TriadQuestion?
        for _ in 0..<400 {
            let strings = TriadStrings.allCases.randomElement(using: &generator) ?? .dgb
            let root = Int.random(in: 0...11, using: &generator)
            let minor = kinds == .majorAndMinor && Bool.random(using: &generator)
            let inversion = Int.random(in: 0...2, using: &generator)
            let shapes = TriadShapes.all(root: root, intervals: minor ? [0, 3, 7] : [0, 4, 7], on: strings,
                                         maxFret: QuizNeck.frets.upperBound)
                .filter { $0.inversion == inversion && $0.highestFret - $0.lowestFret <= span }
            guard let shape = shapes.randomElement(using: &generator) else { continue }
            let made = TriadQuestion(root: root, isMinor: minor,
                                     notes: zip(shape.strings, shape.frets).map { NeckSpot(string: $0, fret: $1) })
            last = made
            if !asked.contains(made) { return made }
        }
        return last ?? TriadQuestion(root: 0, isMinor: false, notes: [NeckSpot(string: 3, fret: 2),
                                                                      NeckSpot(string: 2, fret: 0),
                                                                      NeckSpot(string: 1, fret: 1)])
    }
}
