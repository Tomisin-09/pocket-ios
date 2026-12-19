import Foundation

/// A round's words, question by question (ADR 0378 D4): the title, and how the answer reads. The headline
/// always names the right answer; a wrong pick starts it with *It's* or *Here's*. Every answer explains
/// itself by showing, so the lines here are short.
extension QuizCopy {
    // MARK: - Name the note

    static let nameTheNoteTitle = "Name this note"

    /// Where the dot is: "The open A string." or "Fret 3 on the A string."
    static func whereLine(_ question: NameTheNoteQuestion) -> String {
        let onString = string(question.spot.string, on: question.neck)
        let fret = question.spot.fret
        return fret == 0 ? "The open \(onString) string." : "Fret \(fret) on the \(onString) string."
    }

    /// How to find it from a note the player knows (D4).
    static func howLine(_ question: NameTheNoteQuestion, spelling: NoteSpelling) -> String {
        let neck = question.neck
        switch question.landmark {
        case .openString:
            return "The open strings, low to high: \(openStrings(on: neck))."
        case .octave:
            return "Fret 12 is the open string, an octave up."
        case .nextStringOpen(let open):
            let next = string(open.string, on: neck)
            if question.spot.fret == 5 { return "Fret 5 here is the same note as the open \(next) string." }
            return "On the \(string(question.spot.string, on: neck)) string, fret \(question.spot.fret) is the same "
                + "note as the open \(next)."
        case .counted(let from, let through):
            let openName = spelling.name(pitchClass: neck.midi(NeckSpot(string: from.string, fret: 0)) ?? 0)
            let names = through.map { spelling.name(pitchClass: $0) }.joined(separator: ", ")
            return from.fret == 0
                ? "Up from the open \(openName): \(names)." : "Down from \(openName) at fret 12: \(names)."
        }
    }

    /// The spelling a Name the note question counts in: G major's sharps, or the player's own preference.
    static func spelling(for range: NoteRange, preference: NoteSpelling) -> NoteSpelling {
        range == .gMajor ? .sharps : preference
    }

    static func headline(_ question: NameTheNoteQuestion, right: Bool) -> String {
        let name = note(question.pitchClass, range: question.range)
        return right ? name : "It's \(name)"
    }

    // MARK: - Two notes

    static let twoNotesSub = "The square is the root."

    static func title(_ question: TwoNotesQuestion) -> String {
        let onString = string(question.answerString, on: question.neck)
        switch question.ask {
        case .whichInterval:
            return "Which interval?"
        case .put:
            return question.interval == 0
                ? "Put the same note on the \(onString) string"
                : "Put its \(interval(question.interval)) on the \(onString) string"
        case .move:
            return "Move its \(interval(question.from ?? 0)) to the \(interval(question.interval))"
        }
    }

    /// Under the neck while *Put* or *Move* waits for a tap.
    static func hint(_ question: TwoNotesQuestion) -> String {
        "Tap a fret on the \(string(question.answerString, on: question.neck)) string"
    }

    static func headline(_ question: TwoNotesQuestion, right: Bool) -> String {
        let interval = question.interval
        if right { return interval == 0 ? "Same note" : capitalised(Self.interval(interval)) }
        switch question.ask {
        case .whichInterval: return "It's \(article(interval)) \(Self.interval(interval))"
        case .put, .move: return interval == 0 ? "Here's the same note" : "Here's its \(Self.interval(interval))"
        }
    }

    /// Why the shape moves a fret where it crosses the G and B strings (D4).
    static let gbStepLine = "G and B are a 3rd apart, so the shape shifts up a fret."

    // MARK: - Triads

    static let triadsTitle = "Which inversion?"

    /// A triad's name, spelled for its key: "B♭", "F♯m".
    static func chordName(root: Int, minor: Bool, preference: NoteSpelling) -> String {
        ProgressionKey(tonic: root, isMinor: minor).label(preference: preference)
    }

    /// The chip, over two lines: "Root" over "position".
    static func chip(_ inversion: TriadQuestion.Inversion) -> (top: String, bottom: String) {
        switch inversion {
        case .root: ("Root", "position")
        case .first: ("1st", "inversion")
        case .second: ("2nd", "inversion")
        }
    }

    static func headline(_ inversion: TriadQuestion.Inversion, right: Bool) -> String {
        switch inversion {
        case .root: right ? "Root position" : "It's in root position"
        case .first: right ? "1st inversion" : "It's the 1st inversion"
        case .second: right ? "2nd inversion" : "It's the 2nd inversion"
        }
    }

    static let lowToHigh = "Low to high"

    // MARK: - Chord tones

    static let chordTonesTitle = "Which chord tone?"
    static let byEarCaption = "The chord, then one of its notes"

    /// A chord's name, spelled for its key: "A7", "Cmaj7", "Bm7".
    static func chordName(root: Int, quality: ChordGrip.Quality, preference: NoteSpelling) -> String {
        let step = ProgressionStep(0, quality)
        return ProgressionKey(tonic: root, isMinor: step.isMinorFamily).chordName(of: step, preference: preference)
    }

    /// A tone's chip, and the word a sentence uses: "Root", "♭3rd", "3rd", "5th", "♭7th", "7th".
    static func chip(_ tone: ChordTone) -> String {
        switch tone {
        case .root: "Root"
        case .flatThird: "♭3rd"
        case .third: "3rd"
        case .fifth: "5th"
        case .flatSeventh: "♭7th"
        case .seventh: "7th"
        }
    }

    /// A tone as a dot or a tile marks it: R, ♭3, 3, 5, ♭7, 7.
    static func mark(_ tone: ChordTone) -> String { degree(tone.semitones) }

    /// The tone in a sentence: "the root", "the ♭3rd".
    static func spoken(_ tone: ChordTone) -> String { tone == .root ? "the root" : "the \(chip(tone))" }

    static func headline(_ tone: ChordTone, right: Bool) -> String {
        right ? capitalised(spoken(tone)) : "It's \(spoken(tone))"
    }

    /// A tone's note, spelled from its chord's root: the 3rd of D is F♯, never G♭.
    static func note(of tone: ChordTone, root: Int, minor: Bool, preference: NoteSpelling) -> String {
        ProgressionKey(tonic: root, isMinor: minor)
            .rootName(of: ProgressionStep(tone.semitones), preference: preference)
    }

    // MARK: - Hear the gap

    static let gapTitle = "Name the interval"

    static func playCaption(_ direction: GapQuestion.Direction) -> String {
        switch direction {
        case .ascending: "Hear it · going up"
        case .descending: "Hear it · going down"
        case .together: "Hear it · played together"
        }
    }

    static func gapHeadline(_ interval: Int, right: Bool) -> String {
        right ? capitalised(Self.interval(interval)) : "It's \(article(interval)) \(Self.interval(interval))"
    }

    static func fretsApart(_ interval: Int) -> String { interval == 1 ? "1 fret apart." : "\(interval) frets apart." }

    static let shapeCaption = "The shape, from a root on the A string"

    /// The answer's shape in words: along the string where it fits, then across to the next string up.
    static func shapeLine(_ question: GapQuestion, on neck: QuizNeck) -> String {
        let shape = question.shape(on: neck)
        var sentences: [String] = []
        if let same = shape.sameString {
            sentences.append("Same string: \(frets(same.fret - shape.root.fret)) up.")
        }
        let offset = shape.nextString.fret - shape.root.fret
        let move = offset == 0 ? "the same fret" : (offset < 0 ? "\(frets(-offset)) back" : "\(frets(offset)) up")
        sentences.append("On the \(string(shape.nextString.string, on: neck)) string: \(move).")
        switch question.direction {
        case .ascending: break
        case .descending: sentences.append("Going down, read it from the top note.")
        case .together: sentences.append("Together, it's a double-stop.")
        }
        return sentences.joined(separator: " ")
    }

    private static func frets(_ count: Int) -> String { count == 1 ? "1 fret" : "\(count) frets" }

    // MARK: - Progressions

    static let fillTitle = "Name the chords"
    static let findHomeFirst = "Find home first"
    static let whichTitle = "Which progression?"
    static let listenTitle = "Hear it"

    static func chordsCaption(_ count: Int) -> String { count == 1 ? "Hear it · 1 chord" : "Hear it · \(count) chords" }

    /// The key, as the line under the title says it: "In G major", "In A minor".
    static func inKey(_ key: ProgressionKey, preference: NoteSpelling) -> String {
        "In \(key.tonicName(preference: preference)) \(key.isMinor ? "minor" : "major")"
    }

    static func headline(_ steps: [ProgressionStep], right: Bool) -> String {
        right ? steps.numerals : "It's \(steps.numerals)"
    }

    /// The chords by name in the key: "In G: Em – C – G – D." or "In A minor: Am – G – F – E."
    static func chordsLine(_ steps: [ProgressionStep], in key: ProgressionKey, preference: NoteSpelling) -> String {
        let names = steps.map { key.chordName(of: $0, preference: preference) }.joined(separator: " – ")
        return "In \(key.tonicName(preference: preference))\(key.isMinor ? " minor" : ""): \(names)."
    }

    /// A common progression's description, as the band's *Use a progression* gives it.
    static func description(ofTemplate id: String?) -> String? {
        id.flatMap { id in ProgressionTemplate.catalog.first { $0.id == id }?.detail }
    }
}
