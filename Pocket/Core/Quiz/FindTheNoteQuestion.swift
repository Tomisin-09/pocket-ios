import Foundation

/// Find the note (ADR 0379 D4): a note's name, and where it is. On one string, a tap on any fret of that string
/// with the note is right. Every place asks for each place the options ask the note at: a place found lights
/// green, a fret that isn't one is struck, and it's right when all are found with none struck.
struct FindTheNoteQuestion: Equatable, Codable, Sendable {
    /// The note, as a pitch class.
    let pitchClass: Int
    /// One string: the place it was drawn from, on the string to find it on. `nil` asks for every place.
    let spot: NeckSpot?
    /// What the puzzle was set to, so the note is spelled and the places are the same when it comes back.
    let options: NoteOptions
    var instrument: Instrument = .guitar

    var neck: QuizNeck { .of(instrument) }
    var isEveryPlace: Bool { spot == nil }

    /// Every place: the places the options ask the note at, low string first.
    var places: [NeckSpot] {
        options.askedPlaces(on: neck).filter { (neck.midi($0) ?? -1) % 12 == pitchClass }
    }

    /// Every place on the neck's first twelve frets the note is at, low string first: the rings the answer
    /// shows around the one found.
    var everywhere: [NeckSpot] {
        neck.strings.reversed().flatMap { string in
            QuizNeck.frets.map { NeckSpot(string: string, fret: $0) }
                .filter { (neck.midi($0) ?? -1) % 12 == pitchClass }
        }
    }

    /// One string: whether a tap answers, being on the string asked.
    func answers(_ tap: NeckSpot) -> Bool { tap.string == spot?.string }

    /// Whether a fret has the note.
    func isRight(_ tap: NeckSpot) -> Bool { (neck.midi(tap) ?? -1) % 12 == pitchClass }

    /// What *Hear it* plays: one string's place, or every place one after the other, low to high.
    var sound: GuitarPhrase {
        if let spot { return .note(neck.played(spot)) }
        return places.sorted { (neck.midi($0) ?? 0) < (neck.midi($1) ?? 0) }.enumerated()
            .reduce(GuitarPhrase()) { phrase, step in
                phrase.then(.note(neck.played(step.element)), after: Double(step.offset) * QuizSound.placesGap)
            }
    }

    /// A note the options ask, never the one just asked while there's another. One string: at a place on a
    /// string the round hasn't asked the note on yet. Every place: a note the round hasn't asked yet.
    static func make(options: NoteOptions, on instrument: Instrument = .guitar, asked: [FindTheNoteQuestion],
                     using generator: inout some RandomNumberGenerator) -> FindTheNoteQuestion {
        let neck = QuizNeck.of(instrument)
        let pool = options.askedPlaces(on: neck)
        let previous = asked.last?.pitchClass
        let pitchClass = { (spot: NeckSpot) in (neck.midi(spot) ?? 0) % 12 }
        if options.everyPlace {
            let notes = Array(Set(pool.map(pitchClass))).sorted()
            let fresh = notes.filter { note in note != previous && !asked.contains { $0.pitchClass == note } }
            let note = (fresh.isEmpty ? notes.filter { $0 != previous } : fresh).randomElement(using: &generator)
                ?? notes.first ?? 0
            return FindTheNoteQuestion(pitchClass: note, spot: nil, options: options, instrument: instrument)
        }
        let notLast = pool.filter { pitchClass($0) != previous }
        let fresh = notLast.filter { spot in
            !asked.contains { $0.spot?.string == spot.string && $0.pitchClass == pitchClass(spot) }
        }
        let spot = (fresh.isEmpty ? (notLast.isEmpty ? pool : notLast) : fresh).randomElement(using: &generator)
            ?? NeckSpot(string: neck.strings.upperBound - 1, fret: 0)
        return FindTheNoteQuestion(pitchClass: pitchClass(spot), spot: spot, options: options,
                                   instrument: instrument)
    }
}
