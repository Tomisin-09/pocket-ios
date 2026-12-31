import Foundation

/// Find the note (ADR 0379 D4): a note's name, and where it is. On one string, a tap on any fret set on that
/// string with the note is right. Every place asks for each place the options ask the note at: a place found
/// lights green, a fret that isn't one is struck, and it's right when all are found with none struck.
struct FindTheNoteQuestion: Equatable, Codable, Sendable {
    /// The note, as a pitch class.
    let pitchClass: Int
    /// One string: the place it was drawn from, on the string to find it on. `nil` asks for every place.
    let spot: NeckSpot?
    /// What the puzzle was set to, so the note is spelled and the places are the same when it comes back.
    let options: NoteOptions
    var instrument: Instrument = .guitar
    /// Which of its two names it's asked by, where the options mix them (ADR 0433 D4), so it's D♭ again when it comes
    /// back. `nil` is the player's own way, or the key's.
    var spelling: NoteSpelling?

    var neck: QuizNeck { .of(instrument) }
    var isEveryPlace: Bool { spot == nil }

    /// Every place: the places the options ask the note at, low string first.
    var places: [NeckSpot] {
        options.askedPlaces(on: neck).filter { (neck.midi($0) ?? -1) % 12 == pitchClass }
    }

    /// Every place on the neck's first twelve frets the note is at, low string first: the rings the answer
    /// shows around the one found.
    var everywhere: [NeckSpot] { neck.places(of: pitchClass) }

    /// The other places the answer's neck shows the note at, between the frets it shows. Each is circled, the one
    /// the way to the answer starts from among them.
    func others(than answer: NeckSpot, within frets: ClosedRange<Int>) -> [NeckSpot] {
        everywhere.filter { frets.contains($0.fret) && $0 != answer }
    }

    /// Where the answer can be: the frets set, on the string asked, or on every string set.
    var light: QuizNeckLight {
        let all = options.light(on: neck)
        return spot.map { QuizNeckLight(strings: [$0.string], frets: all.frets) } ?? all
    }

    /// Whether a tap counts: only where the answer can be, so a fret outside the settings is never right or wrong
    /// (ADR 0404 D1).
    func answers(_ tap: NeckSpot) -> Bool { light.contains(tap) }

    /// The fret a finger means (ADR 0404 D2): on one string, the one level with it there, wherever on the neck the
    /// finger is; for every place, the one it's on. `nil` where that isn't one of those asked: a tap plays what it's on.
    func meant(by touched: NeckSpot) -> NeckSpot? {
        let meant = spot.map { NeckSpot(string: $0.string, fret: touched.fret) } ?? touched
        return answers(meant) ? meant : nil
    }

    /// Whether a fret has the note.
    func isRight(_ tap: NeckSpot) -> Bool { (neck.midi(tap) ?? -1) % 12 == pitchClass }

    /// What *Hear it* plays: one string's place, or every place one after the other, low to high.
    var sound: GuitarPhrase {
        if let spot { return .note(neck.played(spot)) }
        return QuizSound.lowToHigh(places, on: neck)
    }

    /// A note the options ask, never the one just asked while there's another. One string: at a place on a
    /// string the round hasn't asked the note on yet. Every place: a note the round hasn't asked that way yet.
    static func make(options: NoteOptions, on instrument: Instrument = .guitar, asked: [FindTheNoteQuestion],
                     using generator: inout some RandomNumberGenerator) -> FindTheNoteQuestion {
        let neck = QuizNeck.of(instrument)
        let pool = options.askedPlaces(on: neck)
        let previous = asked.last?.pitchClass
        let pitchClass = { (spot: NeckSpot) in (neck.midi(spot) ?? 0) % 12 }
        if asksEveryPlace(options.asksFor, after: asked, using: &generator) {
            let notes = Array(Set(pool.map(pitchClass))).sorted()
            let fresh = notes.filter { note in
                note != previous && !asked.contains { $0.isEveryPlace && $0.pitchClass == note }
            }
            let note = (fresh.isEmpty ? notes.filter { $0 != previous } : fresh).randomElement(using: &generator)
                ?? notes.first ?? 0
            return FindTheNoteQuestion(pitchClass: note, spot: nil, options: options, instrument: instrument,
                                       spelling: name(for: note, options: options, asked: asked, using: &generator))
        }
        let notLast = pool.filter { pitchClass($0) != previous }
        let fresh = notLast.filter { spot in
            !asked.contains { $0.spot?.string == spot.string && $0.pitchClass == pitchClass(spot) }
        }
        // Where the settings hold only one note, its other places.
        let elsewhere = pool.filter { $0 != asked.last?.spot }
        let spot = [fresh, notLast, elsewhere, pool].first { !$0.isEmpty }?.randomElement(using: &generator)
            ?? NeckSpot(string: neck.strings.upperBound - 1, fret: 0)
        let note = pitchClass(spot)
        return FindTheNoteQuestion(pitchClass: note, spot: spot, options: options, instrument: instrument,
                                   spelling: name(for: note, options: options, asked: asked, using: &generator))
    }

    /// Which name a note's asked by, where the options mix the two: the other one from the last time the round asked it,
    /// and for a note it hasn't, the way it has asked less, so a round is half and half.
    private static func name(for note: Int, options: NoteOptions, asked: [FindTheNoteQuestion],
                             using generator: inout some RandomNumberGenerator) -> NoteSpelling? {
        guard options.asksByBothNames, NoteSpelling.hasTwoNames(note) else { return nil }
        if let last = asked.last(where: { $0.pitchClass == note && $0.spelling != nil })?.spelling { return last.other }
        let sharps = asked.filter { $0.spelling == .sharps }.count, flats = asked.filter { $0.spelling == .flats }.count
        guard sharps == flats else { return sharps < flats ? .sharps : .flats }
        return Bool.random(using: &generator) ? .sharps : .flats
    }

    /// Whether the next question asks for every place. *Both* takes the way the round has asked less, so it's
    /// half and half, and where they're even the one it didn't just ask, so the same question can't come twice running
    /// where there's one note to find (ADR 0404 D3).
    private static func asksEveryPlace(_ asksFor: NoteOptions.AskFor, after asked: [FindTheNoteQuestion],
                                       using generator: inout some RandomNumberGenerator) -> Bool {
        switch asksFor {
        case .oneString: return false
        case .everyPlace: return true
        case .both:
            let every = asked.filter(\.isEveryPlace).count
            let oneString = asked.count - every
            guard every == oneString else { return every < oneString }
            return asked.last.map { !$0.isEveryPlace } ?? Bool.random(using: &generator)
        }
    }
}
