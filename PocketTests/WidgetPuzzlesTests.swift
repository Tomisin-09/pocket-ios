import XCTest
@testable import Pocket

/// The questions the puzzle's widget is given (ADR 0407 D1, D2, D4): asked as the puzzles are set, in their own words.
final class WidgetPuzzlesTests: XCTestCase {
    private var generator = SeededGenerator(seed: 7)

    private func questions(_ puzzle: WidgetPuzzle, _ settings: QuizSettings = QuizSettings(),
                           on instrument: Instrument = .guitar) -> [WidgetPuzzles.Question] {
        WidgetPuzzles.Source(settings: settings, instrument: instrument, spelling: .sharps)
            .questions(for: puzzle, using: &generator)
    }

    private func kept(_ question: WidgetPuzzles.Question) throws -> QuizQuestion {
        try JSONDecoder().decode(QuizQuestion.self, from: question.kept)
    }

    /// Any way Name the note can be set: four answers, the right one among them, and the note where its dot is.
    func testNameTheNoteOffersFourOfTheNotesItAsks() throws {
        for options in QuizNameTheNoteTests.optionsToTry {
            var settings = QuizSettings()
            settings.nameTheNote = options
            let places = options.askedPlaces(on: .guitar)
            let made = questions(.nameTheNote, settings)
            XCTAssertFalse(made.isEmpty, "\(options)")
            for question in made {
                guard case .nameTheNote(let asked) = try kept(question) else { return XCTFail("not Name the note") }
                XCTAssertTrue(places.contains(asked.spot), "\(options): \(asked.spot)")
                XCTAssertEqual(question.choices.count, 4)
                XCTAssertEqual(Set(question.choices.map(\.spoken)).count, 4, "the same answer twice")
                XCTAssertEqual(question.choices[question.answer].spoken, question.right)
                XCTAssertEqual(question.wrong, "It's \(question.right)")
                let dot = try XCTUnwrap(question.neck?.dots.first)
                XCTAssertEqual([dot.string, dot.fret], [asked.spot.string, asked.spot.fret])
                XCTAssertEqual(question.line, QuizCopy.whereLine(asked))
            }
        }
    }

    /// The answers go up from C, as the puzzle's own row does: the right one isn't always in the same place.
    func testTheAnswersKeepThePuzzlesOrder() {
        let order = ["C", "D", "E", "F", "G", "A", "B"]
        let made = questions(.nameTheNote)
        for question in made {
            let places = question.choices.compactMap { order.firstIndex(of: $0.text) }
            XCTAssertEqual(places.count, 4)
            XCTAssertEqual(places, places.sorted())
        }
        XCTAssertEqual(Set(made.map(\.answer)), [0, 1, 2, 3])
    }

    /// *Which interval?* is the one of its three questions that four answers answer.
    func testTwoNotesAsksOnlyWhichInterval() throws {
        for question in questions(.twoNotes) {
            guard case .twoNotes(let asked) = try kept(question) else { return XCTFail("not Two notes") }
            XCTAssertEqual(asked.ask, .whichInterval)
            XCTAssertEqual(question.choices.count, 4)
            XCTAssertEqual(question.choices[question.answer].text, question.right)
            let neck = try XCTUnwrap(question.neck)
            XCTAssertEqual(neck.dots.map(\.role), [.root, .other])
            XCTAssertEqual(neck.muted.count, 4)
            XCTAssertFalse(neck.dots.contains { neck.muted.contains($0.string) })
        }
    }

    func testNumbersInAKeyOffersFourOfItsSix() throws {
        var settings = QuizSettings()
        settings.numbers = .allSix
        let made = questions(.numbersInAKey, settings)
        XCTAssertEqual(Set(made.map(\.title)), ["Name the chord", "Name the number"], "both ways, as it's set")
        for question in made {
            XCTAssertEqual(question.choices.count, 4)
            XCTAssertEqual(question.choices[question.answer].text, question.right)
            XCTAssertTrue(try XCTUnwrap(question.tile).line.hasPrefix("in "))
            XCTAssertNil(question.neck)
        }
        settings.numbers = .oneFourFive
        XCTAssertEqual(Set(questions(.numbersInAKey, settings).map(\.choices.count)), [3])
    }

    /// Every note shows, short of the end of the neck, and the open strings only where the nut does.
    func testEveryNoteIsInTheFretsShown() throws {
        var settings = QuizSettings()
        settings.nameTheNote = .everything
        for instrument in Instrument.allCases {
            let made = questions(.nameTheNote, settings, on: instrument) + questions(.twoNotes, on: instrument)
            for question in made {
                let neck = try XCTUnwrap(question.neck), last = neck.first + WidgetPuzzles.Neck.fretsShown - 1
                XCTAssertEqual(neck.strings.count, instrument == .bass ? 4 : 6)
                XCTAssertLessThanOrEqual(last, 12)
                XCTAssertTrue(neck.dots.allSatisfy { (neck.first...last).contains($0.fret) }, "\(neck)")
            }
        }
        XCTAssertGreaterThan(WidgetPuzzles.Neck.fretsShown, TwoNotesQuestion.reach, "two notes can be too far apart")
        let first = WidgetPuzzles.Neck.first(showing:)
        XCTAssertEqual([[0], [5], [0, 5], [6], [7], [12], [1, 6], [3, 8], [8, 12]].map(first),
                       [0, 0, 0, 4, 5, 7, 1, 3, 7])
    }

    /// **Next** that shows the same question looks like a button that did nothing.
    func testTheSameQuestionNeverComesTwiceRunning() throws {
        var few = QuizSettings()
        few.nameTheNote = NoteOptions(notes: .naturals, frets: .open, strings: [0])     // four places
        for (puzzle, settings) in [(WidgetPuzzle.nameTheNote, few), (.nameTheNote, QuizSettings()),
                                   (.twoNotes, QuizSettings()), (.numbersInAKey, QuizSettings())] {
            for _ in 0..<20 {
                let made = try questions(puzzle, settings).map(kept)
                XCTAssertGreaterThan(made.count, 25, "\(puzzle)")
                for (question, next) in zip(made, made.dropFirst() + made.prefix(1)) {
                    XCTAssertEqual(next.likeness(to: question), 0, "\(puzzle): \(question)")
                }
            }
        }
    }

    /// Two places take turns. When there's only one, the deck is that one question, not thirty of it.
    func testOnePlaceIsADeckOfOne() {
        var settings = QuizSettings()
        var few = NoteOptions(notes: .naturals, frets: .own, strings: [0])
        few.setOwn(low: 6, high: 8)     // on the low E: B♭, B and C
        settings.nameTheNote = few
        XCTAssertEqual(few.askedPlaces(on: .guitar).count, 2)
        XCTAssertGreaterThan(questions(.nameTheNote, settings).count, 25)
        few.setOwn(low: 4, high: 6)     // G♯, A and B♭
        settings.nameTheNote = few
        XCTAssertEqual(few.askedPlaces(on: .guitar).count, 1)
        XCTAssertEqual(questions(.nameTheNote, settings).count, 1)
    }

    // MARK: - When new ones are made

    func testADeckStaysUntilItsPuzzleIsSetAnotherWay() {
        var source = WidgetPuzzles.Source(version: "1")
        let all = WidgetPuzzle.allCases, answers = PuzzleAnswers()
        let made = WidgetPuzzles.refreshed(nil, answers: answers, offering: all, from: source, using: &generator)
        XCTAssertEqual(made.decks.map(\.puzzle), all)
        /// Which decks are new, once `source` is what it is now.
        func new() -> [WidgetPuzzle] {
            let now = WidgetPuzzles.refreshed(made, answers: answers, offering: all, from: source, using: &generator)
            return zip(now.decks, made.decks).filter { $0 != $1 }.map(\.0.puzzle)
        }
        XCTAssertEqual(new(), [])
        source.settings.gapPlays = .together            // another puzzle's
        XCTAssertEqual(new(), [])
        source.settings.nameTheNote = .everything
        XCTAssertEqual(new(), [.nameTheNote])
        source.settings.twoNotesIntervals = .thirdsFourthsAndFifths
        XCTAssertEqual(new(), [.nameTheNote, .twoNotes])
        source.settings.numbersAsk = .chord
        XCTAssertEqual(new(), all)
        source = WidgetPuzzles.Source(version: "2")
        XCTAssertEqual(new(), all, "an update kept the old one's words")
        source = WidgetPuzzles.Source(instrument: .bass, version: "1")
        XCTAssertEqual(new(), all, "a guitar's neck for a bass player")
        source = WidgetPuzzles.Source(spelling: NoteSpelling.default == .flats ? .sharps : .flats, version: "1")
        XCTAssertEqual(new(), all, "the notes are spelled as they were")
    }

    /// Opening Red Moon doesn't change the question on the Home Screen, until half of them have been.
    func testADeckIsMadeAgainWhenHalfOfItIsUsed() {
        let source = WidgetPuzzles.Source()
        let made = WidgetPuzzles.refreshed(nil, answers: .init(), offering: [.nameTheNote], from: source,
                                           using: &generator)
        let questions = made.decks[0].questions
        var answers = PuzzleAnswers()
        for place in 0..<(questions.count / 2) {
            XCTAssertEqual(WidgetPuzzles.refreshed(made, answers: answers, offering: [.nameTheNote], from: source,
                                                   using: &generator), made, "after \(place)")
            answers.goOn(from: questions[place].id, in: made, at: .now)
        }
        XCTAssertNotEqual(WidgetPuzzles.refreshed(made, answers: answers, offering: [.nameTheNote], from: source,
                                                  using: &generator), made)

        // Red Moon stayed closed until they had all been and the first was back.
        for question in questions[(questions.count / 2)...] { answers.goOn(from: question.id, in: made, at: .now) }
        XCTAssertEqual(answers.showing(in: made.decks[0], at: .now)?.question, questions[0])
        XCTAssertNotEqual(WidgetPuzzles.refreshed(made, answers: answers, offering: [.nameTheNote], from: source,
                                                  using: &generator), made, "the same thirty, a second time")
    }

    // MARK: - The plan

    /// Name the note is free here as it is in the app, and nobody on the plan loses a puzzle to a slow App Store.
    func testWithoutThePlanItsNameTheNote() {
        let had = WidgetPuzzles(decks: WidgetPuzzle.allCases.map { .init(puzzle: $0, madeFrom: "", questions: []) })
        for before in [nil, had] {
            XCTAssertEqual(WidgetPuzzles.offered(planIsOn: true, isKnown: true, before: before), WidgetPuzzle.allCases)
            XCTAssertEqual(WidgetPuzzles.offered(planIsOn: false, isKnown: true, before: before), [.nameTheNote])
        }
        XCTAssertEqual(WidgetPuzzles.offered(planIsOn: false, isKnown: false, before: had), WidgetPuzzle.allCases)
        XCTAssertEqual(WidgetPuzzles.offered(planIsOn: false, isKnown: false, before: nil), [.nameTheNote])
    }

    /// What the widget's settings call each puzzle is what its row says, and they say which are on the plan.
    func testItsSettingsNameThePuzzlesAsTheListDoes() throws {
        for puzzle in WidgetPuzzle.allCases {
            XCTAssertEqual(puzzle.quiz.rawValue, puzzle.rawValue)
            let shown = try XCTUnwrap(WidgetPuzzle.caseDisplayRepresentations[puzzle])
            XCTAssertEqual(String(localized: shown.title), QuizCopy.name(puzzle.quiz))
            XCTAssertEqual(shown.subtitle.map { String(localized: $0) }, puzzle.quiz.isFree ? nil : "Part of the plan")
        }
    }

    // MARK: - Going on in Red Moon

    /// What was tapped is what opens, even from a widget that's a moment behind. One answered there isn't asked again.
    func testItOpensOnTheQuestionTapped() throws {
        let puzzles = WidgetPuzzles.refreshed(nil, answers: .init(), offering: [.nameTheNote, .twoNotes], from: .init(),
                                              using: &generator)
        let deck = puzzles.decks[1], now = Date.now
        var answers = PuzzleAnswers()
        for question in deck.questions.prefix(2) {
            let opened = try XCTUnwrap(puzzles.opened(question.id, answers: answers, at: now, isLocked: false))
            XCTAssertEqual(opened.quiz, .twoNotes)
            XCTAssertEqual(opened.question, try kept(question))
        }
        answers.answer(deck.questions[0].id, with: 0, in: puzzles, at: now)
        XCTAssertEqual(puzzles.opened(deck.questions[0].id, answers: answers, at: now, isLocked: false),
                       .init(quiz: .twoNotes, question: nil))
        XCTAssertNil(puzzles.opened(UUID(), answers: answers, at: now, isLocked: false))
    }

    /// The plan ended after the widget was drawn. Name the note opens all the same, being free.
    func testAPuzzleWithALockOnItDoesntOpen() throws {
        let puzzles = WidgetPuzzles.refreshed(nil, answers: .init(), offering: WidgetPuzzle.allCases, from: .init(),
                                              using: &generator)
        let first = try puzzles.decks.map { try XCTUnwrap($0.questions.first).id }
        let opened = { (isLocked: Bool) in
            first.map { puzzles.opened($0, answers: .init(), at: .now, isLocked: isLocked)?.quiz }
        }
        XCTAssertEqual(opened(true), [.nameTheNote, nil, nil])
        XCTAssertEqual(opened(false), [.nameTheNote, .twoNotes, .numbersInAKey])
    }
}
