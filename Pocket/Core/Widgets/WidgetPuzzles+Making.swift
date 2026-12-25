import Foundation

/// **The app's side of the puzzle's widget** (ADR 0407 D2): its questions, made by the puzzles' own rules and put in their
/// own words. Never in the widgets, which hold no puzzle.
extension WidgetPuzzles {
    /// How many questions a deck holds. After the last the first comes round again, so a widget never runs out however long
    /// Red Moon stays closed.
    static let deckSize = 30

    /// What the questions are made from.
    struct Source {
        var settings = QuizSettings()
        var instrument = Instrument.guitar
        var spelling = NoteSpelling.default
        /// The Red Moon making them: an update makes new ones, in its own words.
        var version = ""
    }

    /// The puzzles this player can have here: all of them on the plan, and the free one without it. Until the App Store has
    /// answered, the ones they had.
    static func offered(planIsOn: Bool, isKnown: Bool, before: WidgetPuzzles?) -> [WidgetPuzzle] {
        if !isKnown, let had = before?.decks.map(\.puzzle), !had.isEmpty { return had }
        return WidgetPuzzle.allCases.filter { $0.quiz.isFree || planIsOn }
    }

    /// The decks as they should be now. One made from the same things stays until half of it has been asked, so opening
    /// Red Moon doesn't change the question on the Home Screen.
    static func refreshed(_ before: WidgetPuzzles?, answers: PuzzleAnswers, offering puzzles: [WidgetPuzzle],
                          from source: Source, using generator: inout some RandomNumberGenerator) -> WidgetPuzzles {
        var decks: [Deck] = []
        for puzzle in puzzles {
            let madeFrom = source.words(for: puzzle)
            if let deck = before?.decks.first(where: { $0.puzzle == puzzle && $0.madeFrom == madeFrom }),
               answers.used(of: deck) * 2 < deck.questions.count {
                decks.append(deck)
            } else {
                decks.append(Deck(puzzle: puzzle, madeFrom: madeFrom,
                                  questions: source.questions(for: puzzle, using: &generator)))
            }
        }
        return WidgetPuzzles(decks: decks)
    }
}

extension WidgetPuzzles {
    /// What a tap on the widget goes on with in Red Moon (ADR 0407 D4).
    struct Opened: Equatable {
        let quiz: Quiz
        /// The question it had up. `nil` when that's been answered already, on the widget.
        let question: QuizQuestion?
    }

    /// The question by its id, whichever is up now: the widget can be a moment behind, and what was tapped is what opens.
    /// `nil` when it has gone, or when its puzzle has a lock on it (`isLocked`: this player has no plan).
    func opened(_ id: UUID, answers: PuzzleAnswers, at now: Date, isLocked: Bool) -> Opened? {
        guard let deck = deck(with: id), let question = deck.questions.first(where: { $0.id == id }),
              deck.puzzle.quiz.isFree || !isLocked else { return nil }
        let showing = answers.showing(in: deck, at: now)
        let isAnswered = showing?.question.id == id && showing?.pick != nil
        return Opened(quiz: deck.puzzle.quiz,
                      question: isAnswered ? nil : try? JSONDecoder().decode(QuizQuestion.self, from: question.kept))
    }
}

extension WidgetPuzzle {
    var quiz: Quiz {
        switch self {
        case .nameTheNote: .nameTheNote
        case .twoNotes: .twoNotes
        case .numbersInAKey: .numbersInAKey
        }
    }
}

extension WidgetPuzzles.Source {
    /// Everything that changes a puzzle's questions, as one string to compare.
    func words(for puzzle: WidgetPuzzle) -> String {
        var set = QuizSettings()
        switch puzzle {
        case .nameTheNote: set.nameTheNote = settings.nameTheNote
        case .twoNotes: set.twoNotesIntervals = settings.twoNotesIntervals
        case .numbersInAKey: (set.numbers, set.numberKeys, set.numbersAsk) = (settings.numbers, settings.numberKeys,
                                                                             settings.numbersAsk)
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let kept = (try? encoder.encode(set)).flatMap { String(bytes: $0, encoding: .utf8) } ?? ""
        return [version, instrument.rawValue, spelling.rawValue, kept].joined(separator: " ")
    }

    /// Up to `deckSize` questions, never the same one twice running, nor the last and then the first. When the settings ask
    /// fewer than that they come round again, and one place on the neck is a deck of one.
    func questions(for puzzle: WidgetPuzzle,
                   using generator: inout some RandomNumberGenerator) -> [WidgetPuzzles.Question] {
        var made: [(asked: QuizQuestion, ready: WidgetPuzzles.Question)] = []
        // Those asked since they last came round.
        var lap: [QuizQuestion] = []
        // More tries than questions: Two notes also asks for taps on the neck, and those aren't for here.
        for _ in 0..<(WidgetPuzzles.deckSize * 8) where made.count < WidgetPuzzles.deckSize {
            var asked = QuizAsked()
            lap.forEach { asked.record($0) }
            let next = QuizMaker.question(for: puzzle.quiz, settings: settings, on: instrument, asked: asked,
                                          using: &generator)
            guard let ready = WidgetPuzzles.Question(next, spelling: spelling, using: &generator) else { continue }
            if lap.contains(where: next.isTheSame(as:)) {
                lap = lap.suffix(1)     // it repeats one only when it has asked them all
            } else {
                made.append((next, ready))
                lap.append(next)
            }
        }
        if made.count > 2, let first = made.first?.asked, let last = made.last?.asked, first.likeness(to: last) > 0 {
            made.removeLast()
        }
        return made.map(\.ready)
    }
}

extension WidgetPuzzles.Question {
    /// `nil` for a question the widget can't ask.
    init?(_ question: QuizQuestion, spelling: NoteSpelling, using generator: inout some RandomNumberGenerator) {
        guard let kept = try? JSONEncoder().encode(question) else { return nil }
        switch question {
        case .nameTheNote(let asked): self.init(asked, spelling: spelling, kept: kept, using: &generator)
        case .twoNotes(let asked) where asked.ask == .whichInterval: self.init(asked, kept: kept)
        case .numbersInAKey(let asked): self.init(asked, spelling: spelling, kept: kept, using: &generator)
        default: return nil
        }
    }

    private init(_ asked: NameTheNoteQuestion, spelling: NoteSpelling, kept: Data,
                 using generator: inout some RandomNumberGenerator) {
        let picks = Self.few(of: asked.choices, with: asked.pitchClass, using: &generator)
        let name = QuizCopy.shortNote(asked.pitchClass, in: asked.options, preference: spelling)
        let place = QuizCopy.whereLine(asked)
        self.init(id: UUID(), title: QuizCopy.nameTheNoteTitle,
                  neck: .init(asked.neck, live: Array(asked.neck.strings), dots: [
                      .init(string: asked.spot.string, fret: asked.spot.fret, role: .asked, answer: name)]),
                  spoken: place,
                  choices: picks.map { note in
                      let chip = QuizCopy.noteChip(note, in: asked.options, preference: spelling)
                      return .init(text: chip.name, under: chip.flat,
                                   spoken: QuizCopy.note(note, in: asked.options, preference: spelling))
                  },
                  answer: picks.firstIndex(of: asked.pitchClass) ?? 0,
                  right: QuizCopy.headline(asked, right: true, preference: spelling),
                  wrong: QuizCopy.headline(asked, right: false, preference: spelling),
                  line: place, kept: kept)
    }

    private init(_ asked: TwoNotesQuestion, kept: Data) {
        let words = asked.choices.map { QuizCopy.capitalised(QuizCopy.interval($0)) }
        self.init(id: UUID(), title: QuizCopy.title(asked),
                  neck: .init(asked.neck, live: asked.liveStrings, dots: [
                      .init(string: asked.root.string, fret: asked.root.fret, role: .root, answer: QuizCopy.degree(0)),
                      .init(string: asked.target.string, fret: asked.target.fret, role: .other,
                            answer: QuizCopy.degree(asked.interval))]),
                  spoken: "The root: \(Self.place(asked.root, on: asked.neck)) "
                      + "The other note: \(Self.place(asked.target, on: asked.neck))",
                  choices: words.map { .init(text: $0, spoken: $0) },
                  answer: asked.choices.firstIndex(of: asked.interval) ?? 0,
                  right: QuizCopy.headline(asked, right: true), wrong: QuizCopy.headline(asked, right: false),
                  kept: kept)
    }

    private init(_ asked: NumbersQuestion, spelling: NoteSpelling, kept: Data,
                 using generator: inout some RandomNumberGenerator) {
        let picks = Self.few(of: asked.choices, with: asked.numeral, using: &generator)
        let chord = { (number: Numeral) in QuizCopy.chord(number, in: asked, preference: spelling) }
        let isForChord = asked.asksFor == .chord
        let tile = WidgetPuzzles.Tile(text: isForChord ? QuizCopy.numeral(asked.numeral) : chord(asked.numeral),
                                      line: "in \(QuizCopy.keyName(asked.key, preference: spelling))")
        self.init(id: UUID(), title: QuizCopy.numbersTitle(asked), tile: tile, spoken: "\(tile.text) \(tile.line).",
                  choices: picks.map { number in
                      let words = isForChord ? chord(number) : QuizCopy.numeral(number)
                      return .init(text: words, spoken: words)
                  },
                  answer: picks.firstIndex(of: asked.numeral) ?? 0,
                  right: QuizCopy.headline(asked, right: true, preference: spelling),
                  wrong: QuizCopy.headline(asked, right: false, preference: spelling),
                  kept: kept)     // no line: the tile stays up, and says the other half
    }

    /// The right answer and three of the others, in the order the puzzle lines them up.
    private static func few<Answer: Equatable>(of answers: [Answer], with right: Answer,
                                               using generator: inout some RandomNumberGenerator) -> [Answer] {
        let others = answers.filter { $0 != right }.shuffled(using: &generator).prefix(3)
        return answers.filter { $0 == right || others.contains($0) }
    }

    /// "fret 3 on the A string.", inside a sentence.
    private static func place(_ spot: NeckSpot, on neck: QuizNeck) -> String {
        let line = QuizCopy.whereLine(spot, on: neck)
        return line.prefix(1).lowercased() + line.dropFirst()
    }
}

extension WidgetPuzzles.Neck {
    init(_ neck: QuizNeck, live: [Int], dots: [WidgetPuzzles.Dot]) {
        self.init(strings: neck.strings.map { QuizCopy.letter($0, on: neck) },
                  muted: neck.strings.filter { !live.contains($0) },
                  first: Self.first(showing: dots.map(\.fret)), dots: dots)
    }

    /// The first of the frets shown: the open strings where every note is by the 5th fret, and otherwise wherever puts the
    /// notes nearest the middle, short of the 12th going off the end. Two notes are never further apart than fits here
    /// (`TwoNotesQuestion.reach`).
    static func first(showing frets: [Int]) -> Int {
        let last = fretsShown - 1
        guard let low = frets.min(), let high = frets.max(), high > last else { return 0 }
        return min(low - (last - (high - low)) / 2, QuizNeck.frets.upperBound - last)
    }
}
