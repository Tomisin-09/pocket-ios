import Foundation

/// What Name the note and Find the note say (ADR 0378 D2, ADR 0379 D1–D4): the titles, how a note is named
/// in what the puzzle asks, the way to a place from a note the player knows, and the answers.
extension QuizCopy {
    // MARK: - A note's name

    /// The notes of a major key, from its tonic, each letter once: F♯ major has E♯ (ADR 0379 D1). The tonic
    /// is named as ADR 0123 has it, the player's preference deciding F♯ or G♭.
    static func keyNotes(_ tonic: Int, preference: NoteSpelling) -> [(pitchClass: Int, name: String)] {
        let key = ProgressionKey(tonic: tonic)
        return NoteOptions.majorScale.map { degree in
            ((tonic + degree) % 12, key.rootName(of: ProgressionStep(degree), preference: preference))
        }
    }

    /// A major key's name: "E♭ major".
    static func keyName(_ tonic: Int, preference: NoteSpelling) -> String {
        "\(ProgressionKey(tonic: tonic).tonicName(preference: preference)) major"
    }

    /// A note as the puzzle names its answer: in a key, the key's spelling; otherwise both names where it
    /// has two ("C♯ / D♭").
    static func note(_ pitchClass: Int, in options: NoteOptions, preference: NoteSpelling) -> String {
        if options.notes == .key, let name = keyNote(pitchClass, in: options, preference: preference) { return name }
        let chip = noteChip(pitchClass, in: options, preference: preference)
        return chip.flat.map { "\(chip.name) / \($0)" } ?? chip.name
    }

    /// A note on a dot or in a title: in a key, the key's spelling; otherwise the player's (ADR 0123).
    static func shortNote(_ pitchClass: Int, in options: NoteOptions, preference: NoteSpelling) -> String {
        keyNote(pitchClass, in: options, preference: preference) ?? preference.name(pitchClass: pitchClass)
    }

    /// The note Find the note asks for, by the name it's asked by: one of its two where the options mix them (ADR 0433
    /// D4), else the key's or the player's.
    static func name(of question: FindTheNoteQuestion, preference: NoteSpelling) -> String {
        shortNote(question.pitchClass, in: question.options, preference: question.spelling ?? preference)
    }

    /// A fret tapped in Find the note that wasn't the one: in a key as the key has it, whether or not it's one of the
    /// key's notes; otherwise as the note asked for is, or the player's way.
    static func strayName(_ spot: NeckSpot, _ question: FindTheNoteQuestion, preference: NoteSpelling) -> String {
        let options = question.options
        let preference = question.spelling ?? preference
        let spelling = options.notes == .key
            ? NoteSpelling.forKey(root: options.key, preference: preference) : preference
        return shortNote((question.neck.midi(spot) ?? 0) % 12, in: options, preference: spelling)
    }

    /// Name the note's chip: in a key, the key's name; otherwise the sharp, with the flat under it for one of
    /// the five between the naturals.
    static func noteChip(_ pitchClass: Int, in options: NoteOptions,
                         preference: NoteSpelling) -> (name: String, flat: String?) {
        if let name = keyNote(pitchClass, in: options, preference: preference) { return (name, nil) }
        let sharp = NoteSpelling.sharps.name(pitchClass: pitchClass)
        let flat = NoteSpelling.flats.name(pitchClass: pitchClass)
        return (sharp, sharp == flat ? nil : flat)
    }

    private static func keyNote(_ pitchClass: Int, in options: NoteOptions, preference: NoteSpelling) -> String? {
        guard options.notes == .key else { return nil }
        return keyNotes(options.key, preference: preference).first { $0.pitchClass == pitchClass }?.name
    }

    // MARK: - Name the note

    static let nameTheNoteTitle = "Name this note"

    /// Where the dot is: "The open A string." or "Fret 3 on the A string."
    static func whereLine(_ spot: NeckSpot, on neck: QuizNeck) -> String {
        let onString = string(spot.string, on: neck)
        return spot.fret == 0 ? "The open \(onString) string." : "Fret \(spot.fret) on the \(onString) string."
    }

    static func whereLine(_ question: NameTheNoteQuestion) -> String { whereLine(question.spot, on: question.neck) }

    static func headline(_ question: NameTheNoteQuestion, right: Bool, preference: NoteSpelling) -> String {
        let name = note(question.pitchClass, in: question.options, preference: preference)
        return right ? name : "It's \(name)"
    }

    /// Under a right answer that took a while, where slow answers come back (ADR 0379 D3).
    static let slowAnswer = "It took a while, so it comes back in a later round."

    // MARK: - The way to a place (ADR 0379 D2)

    /// How the answer finds a place from a note the player knows: an open string, a 12th fret or a dot, and
    /// at most one shape and one fret from it.
    static func routeLine(to spot: NeckSpot, on neck: QuizNeck) -> String {
        guard let route = NeckRoute(to: spot, on: neck) else { return "" }
        switch route.way {
        case .openString:
            return "The open strings, low to high: \(openStrings(on: neck))."
        case .octave:
            return "Fret 12 is the open string, an octave up."
        case .onADot:
            return "On a dot. " + dotsLine(spot.string, on: neck)
        case .besideLandmark:
            guard let landmark = route.landmarks.first else { return "" }
            if landmark.fret == 0 { return "One fret above the open \(string(spot.string, on: neck))." }
            let name = routeName(landmark, on: neck)
            if landmark.fret == 12 { return "One fret below \(name) at fret 12." }
            let side = landmark.fret < spot.fret ? "above" : "below"
            return "One fret \(side) \(name), the dot at \(landmark.fret)."
        case .shape(let shape, let then):
            guard let landmark = route.landmarks.first else { return "" }
            let move = then > 0 ? " Then one fret up." : (then < 0 ? " Then one fret down." : "")
            return landmarkPhrase(landmark, on: neck) + shapePhrase(shape) + move
        }
    }

    /// A string's dots by name: "The A string's dots: C at 3, D at 5, E at 7, F♯ at 9."
    static func dotsLine(_ string: Int, on neck: QuizNeck) -> String {
        let names = NeckRoute.dotFrets.sorted()
            .map { "\(routeName(NeckSpot(string: string, fret: $0), on: neck)) at \($0)" }
            .joined(separator: ", ")
        let isHighE = NeckRoute.position(string, on: neck) == 5
        guard !isHighE else { return "The high E's dots are the low E's: \(names)." }
        return "\(capitalised(own(string, on: neck))) dots: \(names)."
    }

    /// A landmark's note, by its sharp: the dots are learned by those names.
    private static func routeName(_ spot: NeckSpot, on neck: QuizNeck) -> String {
        NoteSpelling.sharps.name(pitchClass: (neck.midi(spot) ?? 0) % 12)
    }

    /// "the low E's", "the A string's".
    private static func own(_ string: Int, on neck: QuizNeck) -> String {
        let name = Self.string(string, on: neck)
        return name.hasPrefix("low ") || name.hasPrefix("high ") ? "the \(name)'s" : "the \(name) string's"
    }

    /// "The open low E", "G, the low E's dot at 3", "E, the A string's fret 12".
    private static func landmarkPhrase(_ landmark: NeckSpot, on neck: QuizNeck) -> String {
        if landmark.fret == 0 { return "The open \(string(landmark.string, on: neck))" }
        let place = landmark.fret == 12 ? "fret 12" : "dot at \(landmark.fret)"
        return "\(routeName(landmark, on: neck)), \(own(landmark.string, on: neck)) \(place)"
    }

    private static func shapePhrase(_ shape: NeckRoute.Shape) -> String {
        switch shape {
        case .octaveSkippingAString: ", an octave up: skip a string, two frets on."
        case .octaveOnTheB: ", an octave up on the B string: two frets back."
        case .sameNoteOnTheD: ", the same note on the D string: five frets back."
        case .sameNoteOnTheG: ", the same note on the G string: four frets on."
        case .sameNoteOnTheB: ", the same note on the B string: five frets on."
        }
    }

    /// The fret under a finger that's about to answer (ADR 0404 D2): "Fret 7", "Open".
    static func pressed(_ fret: Int) -> String { fret == 0 ? "Open" : "Fret \(fret)" }

    // MARK: - Find the note (ADR 0379 D4)

    static func findTitle(_ question: FindTheNoteQuestion, preference: NoteSpelling) -> String {
        let name = name(of: question, preference: preference)
        return question.isEveryPlace ? "Find every \(name)" : "Find \(name)"
    }

    /// Under the title: the string and the frets asked, or where every place is looked for. The whole neck needs
    /// no frets named.
    static func findSub(_ question: FindTheNoteQuestion) -> String {
        let asked = question.options.asAsked(on: question.neck)
        guard let spot = question.spot else {
            let frets = capitalised(fretsWords(asked))
            return asked.asksEveryString(on: question.neck)
                ? frets : "\(frets), \(stringsWords(asked, on: question.neck, lower: true))"
        }
        let onString = "On the \(string(spot.string, on: question.neck)) string"
        switch asked.frets {
        case .whole: return onString
        case .dots: return onString + "'s dots"
        case .open, .upTheNeck, .own: return onString + ", " + fretsWords(asked)
        }
    }

    /// Under the neck while one string waits for a tap.
    static func findHint(_ question: FindTheNoteQuestion) -> String {
        guard let spot = question.spot else { return "" }
        return "Tap a fret on the \(string(spot.string, on: question.neck)) string"
    }

    /// Every place, while it's looked for: "Found 2 of 5".
    static func found(_ count: Int, of total: Int) -> String { "Found \(count) of \(total)" }
    static let showTheRest = "Show the rest"

    /// Every place: "All 3 found", or "Here are all 3". One place, asked either way, is the note.
    static func findHeadline(_ question: FindTheNoteQuestion, right: Bool, preference: NoteSpelling) -> String {
        let count = question.places.count
        guard question.isEveryPlace, count > 1 else {
            let name = name(of: question, preference: preference)
            return right ? name : "Here's \(name)"
        }
        return right ? "All \(count) found" : "Here are all \(count)"
    }

    /// Under the answer where the two names are mixed: "C♯ and D♭ are the same note.", the one asked first.
    static func otherName(_ question: FindTheNoteQuestion) -> String? {
        guard let asked = question.spelling else { return nil }
        let names = [asked, asked.other].map { $0.name(pitchClass: question.pitchClass) }
        return "\(names[0]) and \(names[1]) are the same note."
    }

    /// How many other places the neck shows circled: "Every other G is circled." with every fret showing,
    /// "The other 2 on these frets are circled." with only some, and nothing where there's no other.
    static func others(_ count: Int, _ question: FindTheNoteQuestion, onEveryFret: Bool,
                       preference: NoteSpelling) -> String? {
        guard count > 0 else { return nil }
        if onEveryFret {
            return "Every other \(name(of: question, preference: preference)) is circled."
        }
        return count == 1 ? "The other one on these frets is circled."
            : "The other \(count) on these frets are circled."
    }

    /// Every place, by string and fret, low string first: "Low E 3, D 5, G 12."
    static func placesLine(_ places: [NeckSpot], on neck: QuizNeck) -> String {
        capitalised(places.map { place($0, on: neck) }.joined(separator: ", ")) + "."
    }

    /// How the places of one note line up across the neck: the octave shape.
    static func octaveLine(on neck: QuizNeck) -> String {
        neck.strings.count == 6
            ? "Skip a string for the octave: two frets on from the low E or A, three from the D or G."
            : "Skip a string for the octave: two frets on from the E or A."
    }

    /// "A 3", "G open", "low E 8".
    static func place(_ spot: NeckSpot, on neck: QuizNeck) -> String {
        "\(string(spot.string, on: neck)) \(spot.fret == 0 ? "open" : "\(spot.fret)")"
    }
}
