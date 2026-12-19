import Foundation

/// How Which chord? plays its chord (ADR 0379 D5): strummed, picked a string at a time, or picked and then
/// strummed.
enum ChordPlays: String, CaseIterable, Codable, Sendable {
    case strummed, picked, both
}

/// Which chord? (ADR 0379 D5): a chord heard, and which of the kinds it is. The answer shows its shape, its
/// tones, and each kind played on the same root.
struct WhichChordQuestion: Equatable, Sendable {
    let root: Int
    let quality: ChordGrip.Quality
    /// The shape, high e first, `nil` where a string is left out: the band's (ADR 0362 D3), as it was when
    /// asked, so a missed question comes back as it was.
    let frets: [Int?]
    /// The kinds it was asked among: the answers.
    let kinds: ChordKinds
    let plays: ChordPlays

    /// The answers offered: the kinds, in the sheet's order.
    var choices: [ChordGrip.Quality] { kinds.qualities }

    func isRight(_ pick: ChordGrip.Quality) -> Bool { pick == quality }

    /// What asks, and what *Hear it* plays: the chord as the puzzle was set to play it.
    var sound: GuitarPhrase { QuizSound.chord(frets, plays: plays) }

    /// A kind's chip, once the answer shows, and *Hear yours*: that kind on the same root, played the same way.
    func sound(of kind: ChordGrip.Quality) -> GuitarPhrase {
        kind == quality ? sound
            : QuizSound.chord(ProgressionResolver.shape(root: root, quality: kind).frets, plays: plays)
    }

    /// The chord's tones, root first: the tiles under the answer.
    var tones: [ChordTone] { ChordTone.of(quality) }

    /// The tones the shape sounds; a shape that leaves one out shows it faded.
    var tonesInShape: Set<ChordTone> { Set(frets.indices.compactMap(tone(onString:))) }

    /// The tone a string sounds in the shape; `nil` for a string left out.
    func tone(onString string: Int) -> ChordTone? {
        guard frets.indices.contains(string), let fret = frets[string],
              let midi = QuizNeck.guitar.midi(NeckSpot(string: string, fret: fret)) else { return nil }
        return ChordTone(semitonesAboveRoot: midi - root)
    }

    /// A tone's tile: the chord strummed, then the highest string that sounds the tone. `nil` for one the
    /// shape leaves out.
    func sound(of tone: ChordTone) -> GuitarPhrase? {
        guard let string = frets.indices.first(where: { self.tone(onString: $0) == tone }),
              let fret = frets[string] else { return nil }
        return QuizSound.chordThenNote(frets, NeckSpot(string: string, fret: fret))
    }

    /// The first of the frets the answer's neck shows, as Chord tones shows its shapes.
    var firstFret: Int { TwoNotesQuestion.window(around: frets.compactMap { $0 }) }

    /// A chord of the kinds picked, never the one just asked, and one the round hasn't asked while there's
    /// another.
    static func make(kinds: ChordKinds, plays: ChordPlays, asked: [WhichChordQuestion],
                     using generator: inout some RandomNumberGenerator) -> WhichChordQuestion {
        let pool = ChordToneQuestion.chords.filter { kinds.qualities.contains($0.quality) }
        let isAsked = { (chord: (root: Int, quality: ChordGrip.Quality)) in
            asked.contains { $0.root == chord.root && $0.quality == chord.quality }
        }
        let previous = asked.last
        let notLast = pool.filter { !($0.root == previous?.root && $0.quality == previous?.quality) }
        let fresh = notLast.filter { !isAsked($0) }
        let chord = (fresh.isEmpty ? (notLast.isEmpty ? pool : notLast) : fresh).randomElement(using: &generator)
            ?? (root: 9, quality: .minor)
        return WhichChordQuestion(root: chord.root, quality: chord.quality,
                                  frets: ProgressionResolver.shape(root: chord.root, quality: chord.quality).frets,
                                  kinds: kinds, plays: plays)
    }
}

/// The quality is kept by its raw value, as a progression's steps keep theirs.
extension WhichChordQuestion: Codable {
    private enum CodingKeys: String, CodingKey { case root, quality, frets, kinds, plays }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let raw = try container.decode(String.self, forKey: .quality)
        guard let quality = ChordGrip.Quality(rawValue: raw) else {
            throw DecodingError.dataCorruptedError(forKey: .quality, in: container,
                                                   debugDescription: "No chord quality \(raw)")
        }
        try self.init(root: container.decode(Int.self, forKey: .root), quality: quality,
                      frets: container.decode([Int?].self, forKey: .frets),
                      kinds: container.decode(ChordKinds.self, forKey: .kinds),
                      plays: container.decode(ChordPlays.self, forKey: .plays))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(root, forKey: .root)
        try container.encode(quality.rawValue, forKey: .quality)
        try container.encode(frets, forKey: .frets)
        try container.encode(kinds, forKey: .kinds)
        try container.encode(plays, forKey: .plays)
    }
}
