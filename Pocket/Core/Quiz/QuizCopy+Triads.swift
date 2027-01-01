import Foundation

/// What Triads says when it asks for the shape, and what Stay in position says (ADR 0434). Naming the inversion is in
/// `QuizCopy+Answers`, with the rest of a round's words.
extension QuizCopy {
    // MARK: - Triads' settings

    /// *Ask for*: the segment, and what VoiceOver says for it.
    static func segment(_ ask: TriadsAsk) -> (text: String, spoken: String) {
        switch ask {
        case .both: ("Both ways", "Naming it and finding it, mixed")
        case .name: ("Name it", "Name the inversion shown")
        case .find: ("Find it", "Find the triad on the neck")
        }
    }

    /// The row's value: "Both ways, major and minor", and the strings where they aren't all of them: "Find it, major
    /// only, D-G-B". A bass has one set, and nothing to say about it.
    static func value(triads settings: QuizSettings, on neck: QuizNeck) -> String {
        let sets = settings.triadStrings.on(neck)
        let parts = [segment(settings.triadsAsk).text, lowerFirst(label(settings.triadKinds))]
        let strings = sets.count == TriadStrings.on(neck).count ? [] : [list(sets.map(letters))]
        return (parts + strings).joined(separator: ", ")
    }

    /// A set of strings by its letters, "G-B-e". A line can't end after one of the hyphens, as it did on the smallest phones.
    static func letters(_ strings: TriadStrings) -> String {
        strings.label.replacingOccurrences(of: "-", with: "-\u{2060}")
    }

    // MARK: - Find a triad

    /// "G's 2nd inversion", "Em in root position".
    static func named(_ triad: TriadQuestion, preference: NoteSpelling) -> String {
        let chord = chordName(root: triad.root, minor: triad.isMinor, preference: preference)
        switch triad.inversion {
        case .root: return "\(chord) in root position"
        case .first: return "\(chord)'s 1st inversion"
        case .second: return "\(chord)'s 2nd inversion"
        }
    }

    static func findTitle(_ triad: TriadQuestion, preference: NoteSpelling) -> String {
        "Find \(named(triad, preference: preference))"
    }

    /// A set of strings as VoiceOver says it: "D, G and B strings".
    static func spoken(_ strings: TriadStrings, on neck: QuizNeck) -> String {
        "\(capitalised(list(strings.strings(on: neck).map { string($0, on: neck) }))) strings"
    }

    /// "On the D, G and B strings".
    static func onStrings(_ strings: TriadStrings, neck: QuizNeck) -> String {
        "On the \(list(strings.strings(on: neck).map { string($0, on: neck) })) strings"
    }

    static func findHeadline(_ triad: TriadQuestion, right: Bool, preference: NoteSpelling) -> String {
        right ? capitalised(named(triad, preference: preference)) : "Here's \(named(triad, preference: preference))"
    }

    /// Under an answer that's on the neck twice, for the one that isn't shown: "It's also up at fret 12.", "It's also on the
    /// open strings."
    static func alsoLine(_ triad: TriadQuestion) -> String? {
        guard let other = triad.places.first(where: { $0 != triad.notes }), let lowest = other.map(\.fret).min() else {
            return nil
        }
        let isOpen = other.allSatisfy { $0.fret == 0 }
        return isOpen ? "It's also on the open strings." : "It's also up at fret \(lowest)."
    }

    // MARK: - Stay in position

    /// "Find the C chord", and then the next one.
    static func stayTitle(_ question: StayInPositionQuestion, _ place: Int, preference: NoteSpelling) -> String {
        "Find the \(chord(place, of: question, preference: preference)) chord"
    }

    /// One of its chords by name: "Am".
    static func chord(_ place: Int, of question: StayInPositionQuestion, preference: NoteSpelling) -> String {
        guard question.steps.indices.contains(place) else { return "" }
        return question.key.chordName(of: question.steps[place], preference: preference)
    }

    /// Under the numerals once it's answered: "Four-chord loop, in C major", or only its key.
    static func stayName(_ question: StayInPositionQuestion, preference: NoteSpelling) -> String {
        let key = inKey(question.key, preference: preference)
        return description(ofTemplate: question.template).map { "\($0), \(lowerFirst(key))" } ?? key
    }

    static let whereHeading = "Where"
    static let anywhere = "Anywhere"
    static let oneSpot = "One spot"

    /// Under *One spot*'s stepper: "Frets 3 to 7."
    static func spotLine(_ frets: ClosedRange<Int>) -> String { capitalised(fretsWords(frets)) + "." }

    /// "In C major, on the G, B and high E strings, frets 3 to 7".
    static func sub(_ question: StayInPositionQuestion, preference: NoteSpelling) -> String {
        [inKey(question.key, preference: preference),
         lowerFirst(onStrings(question.strings, neck: question.neck)), fretsWords(question.frets)]
            .joined(separator: ", ")
    }

    /// "frets 3 to 7", "frets 0 to 4": one thing, wherever a line ends.
    static func fretsWords(_ frets: ClosedRange<Int>) -> String {
        "frets\(tie)\(frets.lowerBound)\(tie)to\(tie)\(frets.upperBound)"
    }

    /// The row's value: "Common progressions, G-B-e, anywhere".
    static func value(stay settings: QuizSettings, on neck: QuizNeck) -> String {
        let strings = StayInPositionQuestion.strings(settings.stayStrings, on: neck)
        var parts = [label(settings.stayChords)]
        if TriadStrings.on(neck).count > 1 { parts.append(letters(strings)) }
        parts.append(settings.stayFrom.map { fretsWords(StayInPositionQuestion.frets(from: $0, on: strings)) }
                        ?? lowerFirst(anywhere))
        if settings.stayKeys == .all { parts.append(valueWord(settings.stayKeys)) }
        return parts.joined(separator: ", ")
    }

    /// Its guide's button.
    static let hearAllFour = "Hear all four"

    static func stayHeadline(_ question: StayInPositionQuestion, right: Bool) -> String {
        right ? "All \(question.steps.count) found" : "Here are all \(question.steps.count)"
    }

    /// How little the hand moved: "From chord to chord, no string moves more than 2 frets."
    static func furthestLine(_ furthest: Int) -> String {
        furthest == 0 ? "From chord to chord, nothing moves."
            : "From chord to chord, no string moves more than \(frets(furthest))."
    }
}
