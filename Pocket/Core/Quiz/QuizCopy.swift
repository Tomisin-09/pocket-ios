import Foundation

/// What the quizzes say (ADR 0378): each quiz's name and the value line its row reads (D3, 0258), the
/// sheets' choices, and the names a round gives notes, intervals and strings. Pure, so the words are tested
/// where they're made. A round's titles and answers are in `QuizCopy+Answers`, the end screen's lines in
/// `QuizCopy+Round`.
enum QuizCopy {
    static func name(_ quiz: Quiz) -> String {
        switch quiz {
        case .nameTheNote: "Name the note"
        case .twoNotes: "Two notes"
        case .triads: "Triads"
        case .hearTheGap: "Hear the gap"
        case .chordTones: "Chord tones"
        case .chordTonesByEar: "Chord tones by ear"
        case .fillTheGaps: "Fill the gaps"
        case .whichProgression: "Which progression?"
        }
    }

    static func name(_ group: Quiz.Group) -> String {
        switch group {
        case .fretboard: "Fretboard"
        case .intervals: "Intervals"
        case .progressions: "Progressions"
        }
    }

    /// The list's first line.
    static let intro = "Tick one, or tick a few to mix them."

    /// What a row says under its name: the quiz's setting (D3).
    static func value(of quiz: Quiz, in settings: QuizSettings) -> String {
        switch quiz {
        case .nameTheNote: label(settings.noteRange)
        case .twoNotes: intervals(settings.twoNotesIntervals, picks: twoNotesPicks)
        case .triads: label(settings.triadKinds)
        case .hearTheGap: intervals(settings.gapIntervals, picks: gapPicks) + ", " + valueWord(settings.gapPlays)
        case .chordTones: label(settings.chordToneKinds)
        case .chordTonesByEar: label(settings.chordTonesByEarKinds)
        case .fillTheGaps: label(settings.fillChords) + ", " + valueWord(settings.hide)
        case .whichProgression: commonProgressions
        }
    }

    static let commonProgressions = "Common progressions"

    // MARK: - The sheets' choices

    static func label(_ range: NoteRange) -> String {
        switch range {
        case .naturalsToFifth: "Naturals, frets 0–5"
        case .naturalsFifthToTwelfth: "Naturals, frets 5–12"
        case .allTwelve: "All twelve, whole neck"
        case .gMajor: "Notes of G major"
        }
    }

    static func label(_ kinds: TriadKinds) -> String {
        switch kinds {
        case .majorAndMinor: "Major and minor"
        case .majorOnly: "Major only"
        }
    }

    static func label(_ kinds: ChordKinds) -> String {
        switch kinds {
        case .majorAndMinor: "Major and minor"
        case .sevenths: "Sevenths"
        case .allFive: "All five kinds"
        }
    }

    static func label(_ chords: FillChords) -> String {
        switch chords {
        case .common: commonProgressions
        case .oneFourFive: "I, IV and V"
        case .addTheSix: "Add the vi"
        case .allSix: "All six"
        }
    }

    /// *How it plays*: the segment, and what VoiceOver says for it.
    static func segment(_ plays: GapPlays) -> (text: String, spoken: String) {
        switch plays {
        case .ascending: ("Up", "Going up")
        case .descending: ("Down", "Going down")
        case .both: ("Both", "Up and down, mixed")
        case .together: ("Together", "Played together")
        }
    }

    /// *Hide*: the segment, and what VoiceOver says for it.
    static func segment(_ hide: Hide) -> (text: String, spoken: String) {
        switch hide {
        case .listenOnly: ("None", "Hide none")
        case .one: ("1", "Hide 1")
        case .two: ("2", "Hide 2")
        case .three: ("3", "Hide 3")
        case .all: ("All", "Hide all")
        }
    }

    static let intervalsHeading = "Intervals"
    static let howItPlaysHeading = "How it plays"
    static let chordsHeading = "Chords"
    static let hideHeading = "Hide"

    static func valueWord(_ plays: GapPlays) -> String {
        switch plays {
        case .ascending: "going up"
        case .descending: "going down"
        case .both: "both ways"
        case .together: "together"
        }
    }

    static func valueWord(_ hide: Hide) -> String {
        switch hide {
        case .listenOnly: "nothing hidden"
        case .one, .two, .three: "hide \(hide.rawValue)"
        case .all: "all hidden"
        }
    }

    // MARK: - Intervals

    /// A set of intervals the sheet picks with one tap: the segment, what VoiceOver says for it, and what
    /// the row says while it's the set.
    struct QuickPick: Equatable, Sendable {
        let intervals: IntervalSet
        let text: String
        let spoken: String
        let value: String
    }

    static let twoNotesPicks = [
        QuickPick(intervals: .thirdsFourthsAndFifths, text: "3rds, 4ths, 5ths", spoken: "3rds, 4ths and 5ths",
                  value: "3rds, 4ths and 5ths"),
        QuickPick(intervals: .all, text: "Every interval", spoken: "Every interval to the octave",
                  value: "Every interval to the octave")
    ]

    static let gapPicks = [
        QuickPick(intervals: .thirdsFifthsAndOctave, text: "3rds, 5ths, octave", spoken: "3rds, 5ths and the octave",
                  value: "3rds, 5ths, octave"),
        QuickPick(intervals: .all, text: "Every interval", spoken: "Every interval", value: "Every interval")
    ]

    /// A set as a row says it: its quick pick's words, up to three by name, or how many.
    static func intervals(_ set: IntervalSet, picks: [QuickPick]) -> String {
        if let pick = picks.first(where: { $0.intervals == set }) { return pick.value }
        guard set.semitones.count <= 3 else { return "\(set.semitones.count) intervals" }
        return capitalised(list(set.semitones.map(interval)))
    }

    /// An interval's name, in a sentence: "minor 3rd", "tritone", "octave"; "same note" for none.
    static func interval(_ semitones: Int) -> String {
        let names = ["same note", "minor 2nd", "major 2nd", "minor 3rd", "major 3rd", "4th", "tritone", "5th",
                     "minor 6th", "major 6th", "minor 7th", "major 7th", "octave"]
        return names.indices.contains(semitones) ? names[semitones] : "\(semitones) semitones"
    }

    /// What a note is to the root, as a dot is labelled: R, ♭2, 2 … 7, and 8 for the octave. A note below
    /// the root or past the octave is named by its place in the octave.
    static func degree(_ semitones: Int) -> String {
        let marks = ["R", "♭2", "2", "♭3", "3", "4", "♭5", "5", "♭6", "6", "♭7", "7"]
        if semitones == 12 { return "8" }
        return marks[((semitones % 12) + 12) % 12]
    }

    /// "a" or "an", for an interval's name.
    static func article(_ semitones: Int) -> String { semitones == 12 ? "an" : "a" }

    // MARK: - Strings and notes

    /// A string as a sentence names it: "high E", "B", "G", "D", "A" and "low E" on a guitar, where two
    /// strings share a name; a bass's G, D, A and E.
    static func string(_ string: Int, on neck: QuizNeck) -> String {
        guard neck.strings.contains(string) else { return "" }
        let letter = NoteSpelling.sharps.name(pitchClass: neck.openMidi[string])
        let alike = neck.strings.filter { NoteSpelling.sharps.name(pitchClass: neck.openMidi[$0]) == letter }
        guard alike.count > 1 else { return letter }
        return string == alike.first ? "high \(letter)" : (string == alike.last ? "low \(letter)" : letter)
    }

    /// A string's letter beside the neck: lower case for the high e, as the app's necks have it.
    static func letter(_ string: Int, on neck: QuizNeck) -> String {
        let name = Self.string(string, on: neck)
        return name.hasPrefix("high ") ? name.dropFirst(5).lowercased() : String(name.split(separator: " ").last ?? "")
    }

    /// The open strings, low to high: "E A D G B E".
    static func openStrings(on neck: QuizNeck) -> String {
        neck.strings.reversed().map { NoteSpelling.sharps.name(pitchClass: neck.openMidi[$0]) }.joined(separator: " ")
    }

    /// A note as Name the note names its answer: a natural's letter; both names when it asks all twelve
    /// ("C♯ / D♭"); G major's own F♯.
    static func note(_ pitchClass: Int, range: NoteRange) -> String {
        let chip = noteChip(pitchClass, range: range)
        return chip.flat.map { "\(chip.name) / \($0)" } ?? chip.name
    }

    /// Name the note's chip: the name, and under it the flat where it asks all twelve and the note is one
    /// of the five between the naturals.
    static func noteChip(_ pitchClass: Int, range: NoteRange) -> (name: String, flat: String?) {
        let sharp = NoteSpelling.sharps.name(pitchClass: pitchClass)
        let flat = NoteSpelling.flats.name(pitchClass: pitchClass)
        return (sharp, range == .allTwelve && sharp != flat ? flat : nil)
    }

    /// "a", "a and b", "a, b and c".
    static func list(_ items: [String]) -> String {
        guard let last = items.last else { return "" }
        guard items.count > 1 else { return last }
        return items.dropLast().joined(separator: ", ") + " and " + last
    }

    static func capitalised(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
}
