import Foundation

/// What the puzzles say (ADR 0378, ADR 0379): each puzzle's name and the value line its row reads (D3, 0258),
/// the sheets' choices, and the names a round gives notes, intervals and strings. Pure, so the words are
/// tested where they're made. A round's titles and answers are in `QuizCopy+Answers`, `+Notes`, `+Triads` and
/// `+Chords`, the scale puzzles' in `+Scales` and `+ScaleChords`, the options' words in `+Options`, the end screen's
/// lines in `+Round`.
enum QuizCopy {
    // swiftlint:disable:next cyclomatic_complexity
    static func name(_ quiz: Quiz) -> String {
        switch quiz {
        case .nameTheNote: "Name the note"
        case .findTheNote: "Find the note"
        case .twoNotes: "Two notes"
        case .triads: "Triads"
        case .stayInPosition: "Stay in position"
        case .hearTheGap: "Hear the gap"
        case .chordTones: "Chord tones"
        case .chordTonesByEar: "Chord tones by ear"
        case .whichChord: "Which chord?"
        case .whichScale: "Which scale?"
        case .makeTheMode: "Make the mode"
        case .finishTheScale: "Finish the scale"
        case .chordsInTheScale: "Chords in the scale"
        case .numbersInAKey: "Numbers in a key"
        case .fillTheGaps: "Fill the gaps"
        case .whichProgression: "Which progression?"
        }
    }

    static func name(_ group: Quiz.Group) -> String {
        switch group {
        case .fretboard: "Fretboard"
        case .intervals: "Intervals"
        case .scales: "Scales"
        case .progressions: "Progressions"
        }
    }

    /// The list's first line, and with *Mix* on (ADR 0417 D1).
    static let pickOne = "Pick one, or turn on Mix for a few."
    static let tickToMix = "Tick a few to mix them."
    /// The button that lets more than one be ticked.
    static let mix = "Mix"

    /// What a row says under its name: the puzzle's setting (D3), on the player's neck.
    static func value(of quiz: Quiz, in settings: QuizSettings, on instrument: Instrument = .guitar,
                      preference: NoteSpelling = .default) -> String {
        [asks(quiz, in: settings, on: instrument, preference: preference), lookValue(quiz, in: settings)]
            .compactMap { $0 }.joined(separator: ", ")
    }

    /// What it asks, before how it's shown.
    private static func asks(_ quiz: Quiz, in settings: QuizSettings, // swiftlint:disable:this cyclomatic_complexity
                             on instrument: Instrument, preference: NoteSpelling) -> String {
        switch quiz {
        case .nameTheNote, .findTheNote:
            let find = quiz == .findTheNote
            return value(of: find ? settings.findTheNote : settings.nameTheNote, on: .of(instrument), find: find,
                         preference: preference)
        case .twoNotes:
            return intervals(settings.twoNotesIntervals, sameNote: settings.twoNotesSameNote, picks: twoNotesPicks)
        case .triads: return value(triads: settings, on: .of(instrument))
        case .stayInPosition: return value(stay: settings, on: .of(instrument))
        case .hearTheGap:
            return intervals(settings.gapIntervals, picks: gapPicks) + ", " + valueWord(settings.gapPlays)
        case .chordTones: return label(settings.chordToneKinds)
        case .chordTonesByEar: return label(settings.chordTonesByEarKinds)
        case .whichChord:
            let plays = settings.whichChordPlays
            return label(settings.whichChordKinds) + (plays == .both ? "" : ", " + playsWords(plays))
        case .whichScale: return whichScalesValue(settings.whichScales)
        case .makeTheMode:
            return value(modes: settings.modesToMake, from: settings.modeStart, settings.modeShapes)
        case .finishTheScale: return value(scales: settings.scalesToFinish, settings.finishShapes)
        case .chordsInTheScale: return value(scaleChords: settings)
        case .numbersInAKey: return label(settings.numbers) + ", " + valueWord(settings.numberKeys)
        case .fillTheGaps: return label(settings.fillChords) + ", " + valueWord(settings.hide)
        case .whichProgression: return commonProgressions
        }
    }

    static let commonProgressions = "Common progressions"

    // MARK: - The sheets' choices

    static func label(_ kinds: TriadKinds) -> String {
        switch kinds {
        case .majorAndMinor: "Major and minor"
        case .majorOnly: "Major only"
        case .minorOnly: "Minor only"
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
        /// Two notes: whether the pick has the same note too (ADR 0404 D4).
        var sameNote = false
        let text: String
        let spoken: String
        let value: String
    }

    static let twoNotesPicks = [
        QuickPick(intervals: .thirdsFourthsAndFifths, text: "3rds, 4ths, 5ths", spoken: "3rds, 4ths and 5ths",
                  value: "3rds, 4ths and 5ths"),
        QuickPick(intervals: .all, sameNote: true, text: "Every interval", spoken: "Every interval to the octave",
                  value: "Every interval to the octave")
    ]

    static let gapPicks = [
        QuickPick(intervals: .thirdsFifthsAndOctave, text: "3rds, 5ths, octave", spoken: "3rds, 5ths and the octave",
                  value: "3rds, 5ths, octave"),
        QuickPick(intervals: .all, text: "Every interval", spoken: "Every interval", value: "Every interval")
    ]

    /// A set as a row says it: its quick pick's words, up to three by name, or how many. Two notes' has the same
    /// note too where its chip is on (ADR 0404 D4).
    static func intervals(_ set: IntervalSet, sameNote: Bool = false, picks: [QuickPick]) -> String {
        if let pick = picks.first(where: { $0.intervals == set && $0.sameNote == sameNote }) { return pick.value }
        guard set.semitones.count + (sameNote ? 1 : 0) <= 3 else {
            return "\(set.semitones.count) intervals" + (sameNote ? " and the same note" : "")
        }
        return capitalised(list(((sameNote ? [0] : []) + set.semitones).map(interval)))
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

    /// "a", "a and b", "a, b and c".
    static func list(_ items: [String]) -> String {
        guard let last = items.last else { return "" }
        guard items.count > 1 else { return last }
        return items.dropLast().joined(separator: ", ") + " and " + last
    }

    static func capitalised(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
}
