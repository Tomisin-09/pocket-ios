import Foundation

/// What Chords in the scale says (ADR 0436): its questions, answers, row and sheet.
extension QuizCopy {
    // MARK: - Asking

    /// "Find the IV, F", "Which chord is ringed?", "Fill in C major".
    static func title(_ question: ChordInScaleQuestion, preference: NoteSpelling) -> String {
        switch question.asksFor {
        case .chord: "Find \(named(question, preference: preference))"
        case .number: "Which chord is ringed?"
        case .scale: "Fill in \(keyName(question.key, preference: preference))"
        }
    }

    /// "In C major, on the G, B and high E strings", and to fill in, "Around the IV, F, on the G, B and high E strings". To find a
    /// chord it ends "one on each": the scale often has one of the chord's notes twice on those strings, and only one of the two is
    /// where the chord is.
    static func sub(_ question: ChordInScaleQuestion, preference: NoteSpelling) -> String {
        let about = question.asksFor == .scale ? "Around \(named(question, preference: preference))"
            : inKey(question.progressionKey, preference: preference)
        let each = question.asksFor == .chord ? ", one\(tie)on\(tie)each" : ""
        return "\(about), \(lowerFirst(onStrings(question.strings, neck: question.neck)))\(each)"
    }

    /// "the IV, F".
    static func named(_ question: ChordInScaleQuestion, preference: NoteSpelling) -> String {
        "the \(numeral(question.numeral)), \(chord(question.numeral, in: question, preference: preference))"
    }

    /// A number's chord in the question's key: "F", "Dm".
    static func chord(_ numeral: Numeral, in question: ChordInScaleQuestion, preference: NoteSpelling) -> String {
        question.progressionKey.chordName(of: numeral.step, preference: preference)
    }

    // MARK: - Answering

    /// "The IV, F", or "Here's the IV, F". Asked for the number, as Numbers in a key has it: "IV", or "It's the IV". Filled in,
    /// "All 5 found", or "Here are all 5".
    static func headline(_ question: ChordInScaleQuestion, right: Bool, preference: NoteSpelling) -> String {
        switch question.asksFor {
        case .chord:
            let name = named(question, preference: preference)
            return right ? capitalised(name) : "Here's \(name)"
        case .number:
            let number = numeral(question.numeral)
            return right ? number : "It's the \(number)"
        case .scale:
            let count = question.missing.count
            return right ? "All \(count) found" : "Here are all \(count)"
        }
    }

    /// Under each, what the chord is made of and where that is in the scale: "F is F, A and C: the 4th, 6th and root of C
    /// major." The key is one thing, wherever a line ends.
    static func madeOf(_ question: ChordInScaleQuestion, preference: NoteSpelling) -> String {
        let spelling = ScaleSpelling.plain(root: question.key, for: [.major], preference: preference)
        let names = question.degrees.map { degree in
            spelling?.name(degree) ?? preference.name(pitchClass: (question.key + degree.semitones) % 12)
        }
        let places = list(question.degrees.map { ordinal($0.number) })
        let key = keyName(question.key, preference: preference).replacingOccurrences(of: " ", with: tie)
        let chord = chord(question.numeral, in: question, preference: preference)
        return "\(chord) is \(list(names)): the \(places) of \(key)."
    }

    // MARK: - On the neck

    /// What a fret is marked with: its name, what it is to the key's root, or with *Off* nothing until the answer, which names
    /// it.
    static func text(_ spot: NeckSpot, _ question: ChordInScaleQuestion, _ labels: ScaleNoteLabels, isAnswered: Bool,
                     preference: NoteSpelling) -> String {
        switch labels {
        case .note: noteName(spot, in: question.shape, on: question.neck, preference: preference)
        case .interval: mark(spot, in: question.shape, on: question.neck)
        case .off: isAnswered ? noteName(spot, in: question.shape, on: question.neck, preference: preference) : ""
        }
    }

    /// The same as VoiceOver says it, and that it's the root, which a square shows: "C, the root", "3rd", and with *Off*, "in the
    /// scale".
    static func spoken(_ spot: NeckSpot, _ question: ChordInScaleQuestion, _ labels: ScaleNoteLabels, isAnswered: Bool,
                       preference: NoteSpelling) -> String {
        let text = text(spot, question, labels, isAnswered: isAnswered, preference: preference)
        let isRoot = question.shape.degree(of: spot, on: question.neck)?.number == 1
        guard !text.isEmpty else {
            return isRoot ? "the root" : (question.isInTheScale(spot) ? "in the scale" : "a note")
        }
        if labels == .interval { return spoken(mark: text) }
        return isRoot ? "\(text), the root" : text
    }

    // MARK: - Its row and sheet

    /// The row's value: "All six chords, most common shape", and how it asks where that isn't all three ways: "Find the chord,
    /// I, IV and V, all five shapes".
    static func value(scaleChords settings: QuizSettings) -> String {
        let ways = settings.scaleChordsAsk
        return ((ways == .all ? [] : [value(ways)]) + [valueWord(settings.scaleChordNumbers),
                                                      valueWord(settings.scaleChordShapes)]).joined(separator: ", ")
    }

    /// One way as its chip says it, two by what they do: "Find and fill in".
    private static func value(_ asks: ScaleChordAsks) -> String {
        guard let first = asks.ways.first else { return "" }
        let others = asks.ways.dropFirst().map { lowerFirst(chip($0).top) }
        return others.isEmpty ? "\(chip(first).top) \(chip(first).bottom)" : "\(chip(first).top) and \(list(others))"
    }

    private static func valueWord(_ numbers: NumberSet) -> String {
        switch numbers {
        case .oneFourFive: "I, IV and V"
        case .addTheSix: "I, IV, V and vi"
        case .allSix: "All six chords"
        }
    }

    /// *Ask for*: a chip's two lines.
    static func chip(_ way: ChordInScaleQuestion.AsksFor) -> (top: String, bottom: String) {
        switch way {
        case .chord: ("Find", "the chord")
        case .number: ("Name", "the chord")
        case .scale: ("Fill in", "the scale")
        }
    }

    /// What VoiceOver says for one.
    static func spoken(_ way: ChordInScaleQuestion.AsksFor) -> String {
        switch way {
        case .chord: "Find the chord in the scale"
        case .number: "Name the chord that's ringed"
        case .scale: "Fill in the scale around the chord"
        }
    }

    /// *Labels*: the segment, and what VoiceOver says for it.
    static func segment(_ labels: ScaleNoteLabels) -> (text: String, spoken: String) {
        switch labels {
        case .note: ("Note", "Each note's name")
        case .interval: ("Interval", "What each note is to the root")
        case .off: ("Off", "No labels until the answer")
        }
    }

    /// Under *Shapes*, where some of the chords picked aren't whole in the shape picked, which is a bass's IV and vi in the most
    /// common one: "The IV and vi aren't whole in this shape on a bass, so they aren't asked. With all five shapes, they are."
    static func neverAskedLine(_ numerals: [Numeral]) -> String? {
        guard !numerals.isEmpty else { return nil }
        let names = list(numerals.map(numeral))
        return numerals.count == 1
            ? "The \(names) isn't whole in this shape on a bass, so it isn't asked. With all five shapes, it is."
            : "The \(names) aren't whole in this shape on a bass, so they aren't asked. With all five shapes, they are."
    }

    // MARK: - The end screen

    /// "IV in C major · F" over "Scales · to find on G-B-e".
    static func missedChord(_ asked: ChordInScaleQuestion, group: String,
                            preference: NoteSpelling) -> (name: String, detail: String) {
        let way = switch asked.asksFor {
        case .chord: "to find on"
        case .number: "to name on"
        case .scale: "the scale around it on"
        }
        let chord = chord(asked.numeral, in: asked, preference: preference)
        return ("\(numeral(asked.numeral)) in \(keyName(asked.key, preference: preference)) · \(chord)",
                "\(group) · \(way) \(letters(asked.strings))")
    }
}
