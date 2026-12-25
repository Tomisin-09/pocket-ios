import Foundation

/// A note's part in a chord, as the chord-tone quizzes and Triads name it (ADR 0378 D2).
enum ChordTone: String, CaseIterable, Codable, Sendable {
    case root, second, flatThird, third, fourth, fifth, flatSeventh, seventh

    /// Semitones above the root.
    var semitones: Int {
        switch self {
        case .root: 0
        case .second: 2
        case .flatThird: 3
        case .third: 4
        case .fourth: 5
        case .fifth: 7
        case .flatSeventh: 10
        case .seventh: 11
        }
    }

    /// The tone a note is, from how far above the root it sits in any octave; `nil` for a note that's none
    /// of these.
    init?(semitonesAboveRoot distance: Int) {
        let semitones = ((distance % 12) + 12) % 12
        guard let tone = Self.allCases.first(where: { $0.semitones == semitones }) else { return nil }
        self = tone
    }

    /// A chord's tones, root first: the answers a chord-tone question offers.
    static func of(_ quality: ChordGrip.Quality) -> [ChordTone] {
        quality.chordTones.compactMap { $0 < 12 ? ChordTone(semitonesAboveRoot: $0) : nil }
    }
}

/// Chord tones and Chord tones by ear (ADR 0378 D2): a chord's shape with one note ringed, its name above
/// it, and which tone of the chord the ringed note is. By ear, the chord plays and then the note, and the
/// neck shows with the answer.
struct ChordToneQuestion: Equatable, Sendable {
    /// The chord's root, as a pitch class.
    let root: Int
    let quality: ChordGrip.Quality
    /// The shape, high e first, `nil` where a string is left out: the band's (ADR 0362 D3), as it was when
    /// asked, so a missed question comes back as it was.
    let frets: [Int?]
    /// The ringed string.
    let ringed: Int

    /// The chords asked about: the mockup's twenty-six, every one an open shape or a low grip, and the
    /// suspended ones, on the roots whose shape is as low (ADR 0404 D5).
    static let chords: [(root: Int, quality: ChordGrip.Quality)] = [
        (0, .major), (7, .major), (2, .major), (9, .major), (4, .major), (5, .major), (10, .major),
        (9, .minor), (4, .minor), (2, .minor), (11, .minor), (6, .minor),
        (9, .dom7), (4, .dom7), (2, .dom7), (7, .dom7), (0, .dom7), (11, .dom7),
        (0, .maj7), (5, .maj7), (9, .maj7), (2, .maj7),
        (9, .min7), (4, .min7), (2, .min7), (11, .min7),
        (9, .sus2), (10, .sus2), (11, .sus2), (0, .sus2),
        (4, .sus4), (5, .sus4), (7, .sus4), (9, .sus4), (10, .sus4), (11, .sus4)
    ]

    var ringedSpot: NeckSpot {
        NeckSpot(string: ringed, fret: frets.indices.contains(ringed) ? frets[ringed] ?? 0 : 0)
    }

    /// The ringed note's tone.
    var tone: ChordTone {
        QuizNeck.guitar.midi(ringedSpot).flatMap { ChordTone(semitonesAboveRoot: $0 - root) } ?? .root
    }

    /// The answers offered: the chord's tones (D2).
    var choices: [ChordTone] { ChordTone.of(quality) }

    /// The tones the shape sounds. Where a shape leaves one out, as some leave out the 5th, the answer shows
    /// it faded.
    var tonesInShape: Set<ChordTone> {
        Set(frets.indices.compactMap { string in
            frets[string].flatMap { QuizNeck.guitar.midi(NeckSpot(string: string, fret: $0)) }
                .flatMap { ChordTone(semitonesAboveRoot: $0 - root) }
        })
    }

    func isRight(_ pick: ChordTone) -> Bool { pick == tone }

    /// The first of the seven frets the neck shows, as Two notes and Triads show theirs: at the nut where
    /// the whole shape fits, otherwise around it. The band's shapes reach past the 5th fret (D major 7 is
    /// x-5-7-6-7-5), so a neck fixed at the nut can leave the ringed note off it.
    var firstFret: Int { TwoNotesQuestion.window(around: frets.compactMap { $0 }) }

    /// What *Hear it* plays, and by ear what asks: the chord, then the ringed note.
    var sound: GuitarPhrase { QuizSound.chordThenNote(frets, ringedSpot) }

    /// What a tone's tile plays once the answer shows (Tomisin, on the phone, 2026-12-19: to hear the other
    /// tones): the chord, then that tone, as *Hear it* plays the ringed one. The answer's tile plays the ringed
    /// note; another plays the highest string that sounds its tone. `nil` for a tone the shape leaves out,
    /// which has no place on the neck.
    func sound(of tone: ChordTone) -> GuitarPhrase? {
        if tone == self.tone { return sound }
        let spot = frets.indices.lazy.compactMap { string -> NeckSpot? in
            guard let fret = frets[string] else { return nil }
            let spot = NeckSpot(string: string, fret: fret)
            let sounds = QuizNeck.guitar.midi(spot).flatMap { ChordTone(semitonesAboveRoot: $0 - root) }
            return sounds == tone ? spot : nil
        }.first
        return spot.map { QuizSound.chordThenNote(frets, $0) }
    }

    /// A chord of the kinds picked with one of its strings ringed, and never the chord just asked. A kind's tones are as
    /// likely as each other, so the tone is drawn before the chord: most shapes have two or three roots and one 3rd.
    /// Then a ringed note the round hasn't asked, while that tone has one.
    static func make(kinds: ChordKinds, asked: [ChordToneQuestion],
                     using generator: inout some RandomNumberGenerator) -> ChordToneQuestion {
        let pool = chords.filter { kinds.contains($0.quality) }.flatMap { chord in
            let frets = ProgressionResolver.shape(root: chord.root, quality: chord.quality).frets
            return frets.indices.filter { frets[$0] != nil }.map {
                ChordToneQuestion(root: chord.root, quality: chord.quality, frets: frets, ringed: $0)
            }
        }
            .filter { !($0.root == asked.last?.root && $0.quality == asked.last?.quality) }
        let kind = pool.randomElement(using: &generator)?.quality
        let ofThatKind = pool.filter { $0.quality == kind }
        let tone = Set(ofThatKind.map(\.tone)).sorted { $0.semitones < $1.semitones }.randomElement(using: &generator)
        let ringed = ofThatKind.filter { $0.tone == tone }, fresh = ringed.filter { !asked.contains($0) }
        return (fresh.isEmpty ? ringed : fresh).randomElement(using: &generator)
            ?? ChordToneQuestion(root: 0, quality: .major, frets: [0, 1, 0, 2, 3, nil], ringed: 3)
    }
}

/// The quality is kept by its raw value, as a progression's steps keep theirs.
extension ChordToneQuestion: Codable {
    private enum CodingKeys: String, CodingKey { case root, quality, frets, ringed }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let raw = try container.decode(String.self, forKey: .quality)
        guard let quality = ChordGrip.Quality(rawValue: raw) else {
            throw DecodingError.dataCorruptedError(forKey: .quality, in: container,
                                                   debugDescription: "No chord quality \(raw)")
        }
        try self.init(root: container.decode(Int.self, forKey: .root), quality: quality,
                      frets: container.decode([Int?].self, forKey: .frets),
                      ringed: container.decode(Int.self, forKey: .ringed))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(root, forKey: .root)
        try container.encode(quality.rawValue, forKey: .quality)
        try container.encode(frets, forKey: .frets)
        try container.encode(ringed, forKey: .ringed)
    }
}
