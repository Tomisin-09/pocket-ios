import Foundation

/// Name the note (ADR 0378 D2): a dot on the neck, and which note it is.
struct NameTheNoteQuestion: Equatable, Sendable {
    /// The dot.
    let spot: NeckSpot
    /// What the puzzle was set to (ADR 0379 D1), so the answers line up and are spelled as they were when it
    /// was asked, and the neck lights where it asked.
    let options: NoteOptions
    /// The neck it was asked on: a bass player's has four strings (ADR 0378 D12).
    var instrument: Instrument = .guitar

    var neck: QuizNeck { .of(instrument) }

    /// The note the dot is, as a pitch class.
    var pitchClass: Int { (neck.midi(spot) ?? 0) % 12 }

    /// The answers offered: the notes asked (D2).
    var choices: [Int] { options.pitchClasses }

    func isRight(_ pick: Int) -> Bool { pick == pitchClass }

    /// What *Hear it* plays: the note at its string and fret (D6), on a bass the guitar's string an
    /// octave up (D12).
    var sound: GuitarPhrase { .note(neck.played(spot)) }

    /// The way the answer shows to the note, from one the player already knows (ADR 0379 D2).
    var route: NeckRoute? { NeckRoute(to: spot, on: neck) }

    /// A place the options ask, at a spot the round hasn't asked yet while one is left, and never the one just
    /// asked while there's another.
    static func make(options: NoteOptions, on instrument: Instrument = .guitar, asked: [NeckSpot],
                     using generator: inout some RandomNumberGenerator) -> NameTheNoteQuestion {
        let neck = QuizNeck.of(instrument)
        let pool = options.askedPlaces(on: neck)
        let fresh = pool.filter { !asked.contains($0) }, notLast = pool.filter { $0 != asked.last }
        let spot = (fresh.isEmpty ? (notLast.isEmpty ? pool : notLast) : fresh).randomElement(using: &generator)
            ?? NeckSpot(string: neck.strings.upperBound - 1, fret: 0)
        return NameTheNoteQuestion(spot: spot, options: options, instrument: instrument)
    }
}

/// A question kept by slice 3 of ADR 0378 has the range it was asked from, not options: it reads back as the
/// same notes, frets and strings.
extension NameTheNoteQuestion: Codable {
    private enum CodingKeys: String, CodingKey { case spot, options, range, instrument }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let options: NoteOptions
        if let kept = try container.decodeIfPresent(NoteOptions.self, forKey: .options) {
            options = kept
        } else {
            options = try container.decode(NoteRange.self, forKey: .range).options
        }
        try self.init(spot: container.decode(NeckSpot.self, forKey: .spot), options: options,
                      instrument: container.decode(Instrument.self, forKey: .instrument))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(spot, forKey: .spot)
        try container.encode(options, forKey: .options)
        try container.encode(instrument, forKey: .instrument)
    }
}
