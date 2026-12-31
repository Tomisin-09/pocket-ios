import Foundation

/// The words around a round (ADR 0378 D3, D5): the list's Start button, the counter, and the end screen,
/// which says how many were right once, lists the missed questions, and says what Red Moon keeps.
extension QuizCopy {
    /// The list's bar: what Start will do, from how many quizzes a round would ask and its length. None is a mix with
    /// nothing ticked. A saved exercise's Start says the same (ADR 0380 D5).
    static func start(quizzes count: Int, length: Int, isTimed: Bool = false) -> String {
        count == 0 ? "Tick a puzzle to start" : "Start · " + round(quizzes: count, length: length, isTimed: isTimed)
    }

    /// What a round asks: "15 questions", "15 questions, mixed" from more than one puzzle, and "15 questions, mixed and
    /// timed" where it's timed (ADR 0435 D1). Start says it, and a saved exercise's caption and rows, where a drill's say
    /// its tempo (ADR 0380 D5).
    static func round(quizzes count: Int, length: Int, isTimed: Bool = false) -> String {
        let how = (count > 1 ? ["mixed"] : []) + (isTimed ? ["timed"] : [])
        return how.isEmpty ? "\(length) questions" : "\(length) questions, \(how.joined(separator: " and "))"
    }

    static let questionsLabel = "Questions"

    /// "3 / 15": where the round is. *Of* is for the end screen.
    static func counter(_ index: Int, of count: Int) -> String { "\(index + 1) / \(count)" }

    static let endTheRound = "End the round"
    /// The bar's button that turns the round on its side, and back (ADR 0404 D7).
    static let fullScreen = "Full screen"
    static let leaveFullScreen = "Leave full screen"
    /// On a question that's back, missed or answered slowly. It may have waited some rounds, or for the settings to ask
    /// it again.
    static let fromAnEarlierRound = "From an earlier round"
    static let next = "Next"
    static let seeTheRound = "See the round"
    static let hearIt = "Hear it"
    static let hearYours = "Hear yours"
    static let check = "Check"

    // MARK: - The end screen

    /// "Two notes · Every interval to the octave", or "Mixed, from 3 puzzles".
    static func endTitle(_ quizzes: [Quiz], settings: QuizSettings, on instrument: Instrument,
                         preference: NoteSpelling) -> String {
        guard quizzes.count != 1, !quizzes.isEmpty else {
            return quizzes.first.map {
                "\(name($0)) · \(value(of: $0, in: settings, on: instrument, preference: preference))"
            } ?? ""
        }
        return "Mixed, from \(quizzes.count) puzzles"
    }

    /// The count, shown once and kept nowhere (D5): "12" over "of 15", or, when nothing in the round could
    /// be right or wrong, how many were heard.
    static func score(right: Int, answered: Int, asked: Int) -> (number: String, words: String) {
        answered == 0 ? ("\(asked)", "heard, nothing hidden") : ("\(right)", "of \(answered)")
    }

    static let missedHeading = "The ones you missed"
    /// How many missed questions the end screen lists before *and 3 more*.
    static let missedShown = 5
    static func andMore(_ count: Int) -> String { "and \(count) more" }
    static let comeBackSooner = "These come back sooner in your next rounds."
    /// Under the count, where slow answers come back (ADR 0379 D3).
    static func slowComeBack(_ count: Int) -> String {
        count == 1 ? "One slow answer comes back too." : "\(count) slow answers come back too."
    }
    static let noneMissed = "None missed this round."
    /// After *Try these 4*, where getting one right straight away doesn't stop it coming back (ADR 0417 D5).
    static let noneMissedAgain = "None missed this time. They still come back in your next rounds."
    static let keepsMissedNotScore = "Red Moon keeps which questions you missed, not your score."
    static let anotherRound = "Another round"
    /// Beside *Another round*: a round of only the questions missed (ADR 0417 D5).
    static func tryMissed(_ count: Int) -> String { count == 1 ? "Try this one" : "Try these \(count)" }
    static let done = "Done"

    /// A missed question's row: what it was, and where.
    static func missed(_ question: QuizQuestion, // swiftlint:disable:this cyclomatic_complexity
                       preference: NoteSpelling) -> (name: String, detail: String) {
        let group = name(question.quiz.group)
        switch question {
        case .nameTheNote(let asked):
            return (note(asked.pitchClass, in: asked.options, preference: preference),
                    "\(group) · \(whereLine(asked).dropLast())")
        case .findTheNote(let asked):
            let scope = asked.isEveryPlace ? "every place, \(fretsWords(asked.options.asAsked(on: asked.neck)))"
                : lowerFirst(findSub(asked))
            return (name(of: asked, preference: preference), "\(group) · \(scope)")
        case .whichChord(let asked):
            let chord = chordName(root: asked.root, quality: asked.quality, preference: preference)
            return ("\(chord) · \(kindWord(asked.quality))", "\(group) · by ear, \(playsWords(asked.plays))")
        case .numbersInAKey(let asked):
            let key = keyName(asked.key, preference: preference)
            let named = Self.chord(asked.numeral, in: asked, preference: preference)
            let way = asked.asksFor == .chord ? "number to chord" : "chord to number"
            return ("\(numeral(asked.numeral)) in \(key) · \(named)", "\(group) · \(way)")
        case .twoNotes(let asked):
            let from = place(asked.root, on: asked.neck), to = place(asked.target, on: asked.neck)
            return (headline(asked, right: true), "\(group) · \(from) to \(to)")
        case .triads(let asked):
            let chord = chordName(root: asked.root, minor: asked.isMinor, preference: preference)
            let strings = list(asked.notes.map { string($0.string, on: asked.neck) }) + " strings"
            return ("\(chord) · \(headline(asked.inversion, right: true).lowercased())",
                    "\(group) · \(asked.asksFor == .find ? "to find on the " : "")\(strings)")
        case .stayInPosition(let asked):
            return ("\(asked.steps.numerals) in \(asked.key.label(preference: preference))",
                    "\(group) · \(letters(asked.strings)), \(fretsWords(asked.frets))")
        case .hearTheGap(let asked):
            return (gapHeadline(asked.interval, right: true), "\(group) · \(capitalised(direction(asked.direction)))")
        case .chordTones(let asked), .chordTonesByEar(let asked):
            return chordToneRow(asked, group: group, byEar: question.quiz == .chordTonesByEar, preference: preference)
        case .whichScale, .makeTheMode, .finishTheScale, .chordsInTheScale:
            return missedScale(question, group: group, preference: preference) ?? (name(question.quiz), group)
        case .fillTheGaps(let asked):
            return progressionRow(asked.steps, in: asked.key, group: group, preference: preference)
        case .whichProgression(let asked):
            return progressionRow(asked.steps, in: asked.key, group: group, preference: preference)
        }
    }

    private static func progressionRow(_ steps: [ProgressionStep], in key: ProgressionKey, group: String,
                                       preference: NoteSpelling) -> (name: String, detail: String) {
        (steps.numerals, "\(group) · \(chordsLine(steps, in: key, preference: preference).dropLast())")
    }

    private static func direction(_ direction: GapQuestion.Direction) -> String {
        switch direction {
        case .ascending: "going up"
        case .descending: "going down"
        case .together: "played together"
        }
    }

    private static func chordToneRow(_ asked: ChordToneQuestion, group: String, byEar: Bool,
                                     preference: NoteSpelling) -> (name: String, detail: String) {
        let chord = chordName(root: asked.root, quality: asked.quality, preference: preference)
        let spot = asked.ringedSpot
        let minor = ProgressionStep(0, asked.quality).isMinorFamily
        let spelled = note(of: asked.tone, root: asked.root, minor: minor, preference: preference)
        let fret = spot.fret == 0 ? "open" : "fret \(spot.fret)"
        let location = "\(string(spot.string, on: .guitar)) string, \(fret) (\(spelled))"
        return ("\(chord) · \(spoken(asked.tone))", "\(group) · \(byEar ? "by ear, " : "")\(location)")
    }
}
