import Foundation

/// The words of Name the note's and Find the note's options (ADR 0379 D1): the row's value, the presets, and
/// the Notes, Frets and Strings pages, each row saying its value (ADR 0258).
extension QuizCopy {
    /// The row's value: "Naturals, frets 0 to 5", "All twelve, on the dots, low E and A". Find the note's
    /// starts with how it asks: "One string, naturals, frets 0 to 5".
    static func value(of options: NoteOptions, on neck: QuizNeck, find: Bool, preference: NoteSpelling) -> String {
        var parts = [notesWords(options, preference: preference), fretsWords(options)]
        if !options.asksEveryString(on: neck) { parts.append(stringsWords(options, on: neck, lower: true)) }
        let text = parts.joined(separator: ", ")
        guard find else { return text }
        return askForValue(options.asksFor) + ", " + lowerFirst(text)
    }

    /// "Naturals", "All twelve", "Sharps and flats", "In E♭ major"; and where a note is asked by both its names, "All
    /// twelve, ♯ and ♭ mixed".
    static func notesWords(_ options: NoteOptions, preference: NoteSpelling) -> String {
        switch options.notes {
        case .naturals: "Naturals"
        case .all: options.asksByBothNames ? "All twelve, ♯ and ♭ mixed" : "All twelve"
        case .sharpsAndFlats: options.asksByBothNames ? "Sharps and flats, mixed" : "Sharps and flats"
        case .key: "In \(keyName(options.key, preference: preference))"
        }
    }

    /// "frets 0 to 5", "whole neck", "on the dots".
    static func fretsWords(_ options: NoteOptions) -> String {
        switch options.frets {
        case .open: "frets 0 to 5"
        case .upTheNeck: "frets 5 to 12"
        case .whole: "whole neck"
        case .dots: "on the dots"
        case .own: "frets \(options.low) to \(options.high)"
        }
    }

    /// The Frets row's value: "0 to 5", "Whole neck", "The dots".
    static func fretsValue(_ options: NoteOptions) -> String {
        switch options.frets {
        case .open: "0 to 5"
        case .upTheNeck: "5 to 12"
        case .whole: "Whole neck"
        case .dots: "The dots"
        case .own: "\(options.low) to \(options.high)"
        }
    }

    /// The strings asked: a quick pick's name ("All six", "Low E and A", "Top three"), one string ("The D
    /// string"), or their names low to high ("Low E, D and B").
    static func stringsWords(_ options: NoteOptions, on neck: QuizNeck, lower: Bool) -> String {
        let asked = options.strings(on: neck)
        if let pick = stringPicks(on: neck).first(where: { Set($0.strings) == Set(asked) }) {
            return lower ? pick.lower : pick.name
        }
        let names = asked.reversed().map { string($0, on: neck) }
        let text = names.count == 1 ? "the \(names[0]) string" : list(names)
        return lower ? text : capitalised(text)
    }

    // MARK: - Quick picks

    /// A quick pick: its name as it starts a sentence and as it goes in one (a bass's "E and A" stays as it
    /// is), and its strings as the neck numbers them.
    struct StringPick {
        let name: String
        let lower: String
        let strings: [Int]
    }

    /// The strings the Strings page picks with one tap: every string, the two lowest, the top three.
    static func stringPicks(on neck: QuizNeck) -> [StringPick] {
        let all = Array(neck.strings)
        let lowTwo = Array(all.suffix(2))
        let lowTwoNames = list(lowTwo.reversed().map { string($0, on: neck) })
        let every = neck.strings.count == 6 ? "six" : "four"
        return [StringPick(name: "All \(every)", lower: "all \(every)", strings: all),
                StringPick(name: capitalised(lowTwoNames), lower: lowTwoNames, strings: lowTwo),
                StringPick(name: "Top three", lower: "top three", strings: Array(all.prefix(3)))]
    }

    /// The same picks, counted from the lowest string, as the options keep them.
    static func stringPickPositions(on neck: QuizNeck) -> [(name: String, positions: Set<Int>)] {
        stringPicks(on: neck).map { pick in
            (pick.name, Set(pick.strings.map { NeckRoute.position($0, on: neck) }))
        }
    }

    /// A preset's name and what it asks: "Open position" over "Naturals, frets 0 to 5".
    static func preset(_ preset: NoteOptions, on neck: QuizNeck) -> (name: String, detail: String) {
        let lowTwo = stringPicks(on: neck)[1]
        if preset.matches(.theDots) { return ("The dots", "All twelve, \(lowTwo.lower)") }
        if preset.matches(.rootStrings) { return ("Root strings", "\(lowTwo.name), whole neck") }
        if preset.matches(.everything) { return ("Everything", "All twelve, whole neck") }
        return ("Open position", "Naturals, frets 0 to 5")
    }

    // MARK: - The sheet

    static let startFromHeading = "Start from"
    static let askForHeading = "Ask for"
    static let keyHeading = "Key"
    static let notesTitle = "Notes"
    static let fretsTitle = "Frets"
    static let stringsTitle = "Strings"
    static let fromFret = "From fret"
    static let toFret = "To fret"
    static let slowComesBack = "Slow answers come back"
    static let slowComesBackDetail =
        "A right answer that takes a while comes back in a later round. There's no clock on screen."

    /// Find the note's switch under its notes (ADR 0433 D4).
    static let mixNames = "Mix sharps and flats"
    static let mixNamesDetail = "Asks for C♯ one time and D♭ the next."

    /// Find the note's *Ask for*: the segment, and what VoiceOver says for it.
    static func askFor(_ asksFor: NoteOptions.AskFor) -> (text: String, spoken: String) {
        switch asksFor {
        case .oneString: ("One string", "One string at a time")
        case .everyPlace: ("Every place", "Every place of a note")
        case .both: ("Both", "One string and every place, mixed")
        }
    }

    /// How its row starts.
    static func askForValue(_ asksFor: NoteOptions.AskFor) -> String {
        switch asksFor {
        case .oneString: "One string"
        case .everyPlace: "Every place"
        case .both: "Both ways"
        }
    }

    /// The small neck's caption: "24 places on the neck", or, where the frets hold none of the notes, what a
    /// round does instead (`NoteOptions.askedPlaces`).
    static func placesCaption(_ count: Int) -> String {
        switch count {
        case 0: "None of these notes are on these frets, so a round asks them along the whole of these strings."
        case 1: "1 place on the neck"
        default: "\(count) places on the neck"
        }
    }

    /// The Notes page's rows: the choice, and the notes it asks where they're few enough to list, the sharps
    /// and flats as the player spells them.
    static func notesRow(_ notes: NoteOptions.Notes, in options: NoteOptions,
                         preference: NoteSpelling) -> (name: String, value: String) {
        switch notes {
        case .naturals: ("Naturals", "C D E F G A B")
        case .all: ("All twelve", "")
        case .sharpsAndFlats:
            ("Only sharps and flats", [1, 3, 6, 8, 10].map(preference.name(pitchClass:)).joined(separator: " "))
        case .key: ("In a key", options.notes == .key ? keyName(options.key, preference: preference) : "")
        }
    }

    /// Under the keys: "E♭ major: E♭ F G A♭ B♭ C D".
    static func keyLine(_ tonic: Int, preference: NoteSpelling) -> String {
        "\(keyName(tonic, preference: preference)): "
            + keyNotes(tonic, preference: preference).map(\.name).joined(separator: " ")
    }

    /// The Frets page's rows: the choice, and its frets.
    static func fretsRow(_ frets: NoteOptions.Frets, in options: NoteOptions) -> (name: String, value: String) {
        switch frets {
        case .open: ("Open position", "0 to 5")
        case .upTheNeck: ("Up the neck", "5 to 12")
        case .whole: ("Whole neck", "0 to 12")
        case .dots: ("The dots", "3, 5, 7, 9, 12")
        case .own: ("Your own range", options.frets == .own ? "\(options.low) to \(options.high)" : "")
        }
    }

    /// A string on the Strings page: "High E", "B", "Low E".
    static func stringRow(_ string: Int, on neck: QuizNeck) -> String { capitalised(Self.string(string, on: neck)) }

    static func lowerFirst(_ text: String) -> String { text.prefix(1).lowercased() + text.dropFirst() }
}
