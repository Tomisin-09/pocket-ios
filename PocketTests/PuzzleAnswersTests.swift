import XCTest
@testable import Pocket

/// Where the puzzle's widget is up to (ADR 0407 D3): what a tap on it changes, and what it shows.
final class PuzzleAnswersTests: XCTestCase {
    private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let notes = PuzzleAnswersTests.deck(.nameTheNote, count: 3)
    private let pairs = PuzzleAnswersTests.deck(.twoNotes, count: 2)
    private var puzzles: WidgetPuzzles { WidgetPuzzles(decks: [notes, pairs]) }

    private static func deck(_ puzzle: WidgetPuzzle, count: Int) -> WidgetPuzzles.Deck {
        let choices = ["F", "G", "A", "B"].map { WidgetPuzzles.Choice(text: $0, spoken: $0) }
        return .init(puzzle: puzzle, madeFrom: "", questions: (0..<count).map { index in
            .init(id: UUID(), title: "\(puzzle) \(index)", spoken: "", choices: choices, answer: 1, right: "G",
                  wrong: "It's G", kept: Data())
        })
    }

    /// The place in `deck` of the question that's up, and the answer tapped.
    private func shown(_ answers: PuzzleAnswers, in deck: WidgetPuzzles.Deck,
                       after seconds: TimeInterval = 0) -> [Int?] {
        let showing = answers.showing(in: deck, at: now + seconds)
        return [showing.flatMap { deck.index(of: $0.question.id) }, showing?.pick]
    }

    func testItStartsAtTheFirstAndTheFirstAnswerCounts() {
        var answers = PuzzleAnswers()
        XCTAssertEqual(shown(answers, in: notes), [0, nil])
        answers.answer(notes.questions[0].id, with: 7, in: puzzles, at: now)
        XCTAssertEqual(shown(answers, in: notes), [0, nil], "there's no eighth answer")
        answers.answer(notes.questions[0].id, with: 2, in: puzzles, at: now)
        XCTAssertEqual(shown(answers, in: notes), [0, 2])
        XCTAssertEqual(answers.showing(in: notes, at: now)?.isRight, false)
        answers.answer(notes.questions[0].id, with: 1, in: puzzles, at: now + 5)
        XCTAssertEqual(shown(answers, in: notes), [0, 2], "a second tap changed the answer")
        XCTAssertNil(answers.showing(in: .init(puzzle: .twoNotes, madeFrom: "", questions: []), at: now))
    }

    /// A **Next** tapped again before the widget has been drawn again is one, and after the last comes the first.
    func testNextGoesOnByOneAndRoundAgain() {
        var answers = PuzzleAnswers(), now = now
        for place in 0..<3 {
            answers.answer(notes.questions[place].id, with: 1, in: puzzles, at: now)
            XCTAssertEqual(answers.showing(in: notes, at: now)?.isRight, true)
            XCTAssertEqual(answers.used(of: notes), place)
            answers.next(after: notes.questions[place].id, in: puzzles, at: now + 1)
            answers.next(after: notes.questions[place].id, in: puzzles, at: now + 2)
            XCTAssertEqual(shown(answers, in: notes), [(place + 1) % 3, nil])
            now += 3
        }
    }

    /// The second tap of a double tap lands on what has just come up: **Next**, with the answer unread, or an answer to the
    /// question after. It's let go. A clock that's been set back since isn't a quick tap, or nothing would answer until then.
    func testTheSecondTapOfADoubleTapIsLetGo() {
        var answers = PuzzleAnswers()
        let first = notes.questions[0].id, second = notes.questions[1].id
        answers.answer(first, with: 1, in: puzzles, at: now)
        answers.next(after: first, in: puzzles, at: now + 0.4)
        XCTAssertEqual(shown(answers, in: notes, after: 0.4), [0, 1], "it went on from an answer nobody had read")
        answers.next(after: first, in: puzzles, at: now + 0.5)
        XCTAssertEqual(shown(answers, in: notes, after: 0.5), [1, nil], "a quick Next was let go")
        answers.answer(second, with: 1, in: puzzles, at: now + 0.9)
        XCTAssertEqual(shown(answers, in: notes, after: 0.9), [1, nil], "it answered a question nobody had read")
        answers.answer(second, with: 1, in: puzzles, at: now + 1)
        XCTAssertEqual(shown(answers, in: notes, after: 1), [1, 1])

        answers.next(after: second, in: puzzles, at: now - 60)
        XCTAssertEqual(shown(answers, in: notes, after: -60), [2, nil], "a clock set back held it up")
        answers.goOn(from: notes.questions[2].id, in: puzzles, at: now - 60)
        XCTAssertEqual(shown(answers, in: notes, after: -60), [0, nil], "Red Moon asks it now, which isn't a tap")
    }

    /// Once it has been all the way round, all of it has been asked, wherever it is now. That holds for one deck.
    func testADeckThatHasGoneRoundIsAllUsed() {
        for givesWay in [false, true] {
            var answers = PuzzleAnswers(), now = now
            for question in notes.questions {
                answers.answer(question.id, with: 1, in: puzzles, at: now)
                now += givesWay ? PuzzleAnswers.stays : 1
                if !givesWay { answers.next(after: question.id, in: puzzles, at: now) }
                now += 1
            }
            XCTAssertEqual(answers.showing(in: notes, at: now)?.question, notes.questions[0])
            answers.answer(notes.questions[0].id, with: 1, in: puzzles, at: now)
            XCTAssertEqual(answers.used(of: notes), 3, "gives way: \(givesWay)")
            answers.next(after: notes.questions[0].id, in: puzzles, at: now + 1)
            XCTAssertEqual(answers.used(of: notes), 3, "it forgot, one question on")
            XCTAssertEqual(answers.used(of: pairs), 0)

            let new = Self.deck(.nameTheNote, count: 3), later = WidgetPuzzles(decks: [new, pairs])
            answers.next(after: new.questions[0].id, in: later, at: now)
            XCTAssertEqual(answers.used(of: new), 1)
        }
    }

    /// An answer is up for an hour, and then the next question is there to answer, with nobody having tapped **Next**.
    func testAnAnswerGivesWayByItself() {
        var answers = PuzzleAnswers()
        XCTAssertEqual(answers.changes(in: notes, from: now), [now])
        answers.answer(notes.questions[2].id, with: 1, in: puzzles, at: now)
        XCTAssertEqual(shown(answers, in: notes), [0, nil], "it isn't the one that's up")
        answers.answer(notes.questions[0].id, with: 1, in: puzzles, at: now)
        XCTAssertEqual(answers.changes(in: notes, from: now + 60), [now + 60, now + 3_600])
        XCTAssertEqual(shown(answers, in: notes, after: 3_599), [0, 1])
        XCTAssertEqual(shown(answers, in: notes, after: 3_600), [1, nil])
        XCTAssertEqual(answers.changes(in: notes, from: now + 3_600), [now + 3_600])

        answers.next(after: notes.questions[0].id, in: puzzles, at: now + 4_000)
        XCTAssertEqual(shown(answers, in: notes, after: 4_000), [1, nil], "Next, drawn an hour ago, skipped one")
        answers.answer(notes.questions[1].id, with: 3, in: puzzles, at: now + 4_000)
        XCTAssertEqual(shown(answers, in: notes, after: 4_000), [1, 3])
        answers.next(after: notes.questions[0].id, in: puzzles, at: now + 4_001)
        XCTAssertEqual(shown(answers, in: notes, after: 4_001), [1, 3], "Next, for one that's gone, cleared an answer")

        answers.next(after: notes.questions[1].id, in: puzzles, at: now + 4_002)
        answers.answer(notes.questions[2].id, with: 1, in: puzzles, at: now + 4_003)
        XCTAssertEqual(shown(answers, in: notes, after: 7_602), [2, 1])
        XCTAssertEqual(shown(answers, in: notes, after: 7_603), [0, nil], "after the last comes the first")
    }

    /// Two widgets can ask two puzzles. When a deck is replaced its place goes with it, and nothing else does.
    func testEachPuzzleHasAPlaceOfItsOwn() {
        var answers = PuzzleAnswers()
        answers.next(after: notes.questions[0].id, in: puzzles, at: now)
        answers.answer(pairs.questions[0].id, with: 0, in: puzzles, at: now)
        XCTAssertEqual(shown(answers, in: notes), [1, nil])
        XCTAssertEqual(shown(answers, in: pairs), [0, 0])
        XCTAssertEqual(answers.places.count, 2)

        let new = Self.deck(.nameTheNote, count: 3), later = WidgetPuzzles(decks: [new, pairs])
        XCTAssertEqual(shown(answers, in: new), [0, nil])
        answers.answer(notes.questions[1].id, with: 1, in: later, at: now)
        XCTAssertEqual(shown(answers, in: new), [0, nil], "a tap on a question that has gone answered another")
        answers.answer(new.questions[0].id, with: 1, in: later, at: now)
        XCTAssertEqual(shown(answers, in: new), [0, 1])
        XCTAssertEqual(shown(answers, in: pairs), [0, 0])
        XCTAssertEqual(answers.places.count, 2, "the old deck's place was kept")
    }

    /// Without the plan there's one deck, and a widget set to another puzzle asks that.
    func testAPuzzleItCantHaveIsNameTheNote() {
        XCTAssertEqual(puzzles.deck(for: .twoNotes), pairs)
        XCTAssertEqual(puzzles.deck(for: .numbersInAKey), notes)
        XCTAssertNil(WidgetPuzzles(decks: []).deck(for: .nameTheNote))
    }

    /// What a button does, through the files it does it in. With no questions there's nothing to change.
    func testATapIsKeptInItsFile() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        let first = notes.questions[0].id
        PuzzleAnswers.change(in: folder) { $0.answer(first, with: 1, in: $1, at: self.now) }
        XCTAssertNil(PuzzleAnswers.read(from: folder))

        XCTAssertTrue(try puzzles.write(to: folder))
        XCTAssertFalse(try puzzles.write(to: folder), "written again with nothing new in it")
        PuzzleAnswers.change(in: folder) { $0.answer(first, with: 1, in: $1, at: self.now) }
        XCTAssertEqual(shown(try XCTUnwrap(PuzzleAnswers.read(from: folder)), in: notes), [0, 1])
        PuzzleAnswers.change(in: folder) { $0.next(after: first, in: $1, at: self.now + 1) }
        XCTAssertEqual(shown(try XCTUnwrap(PuzzleAnswers.read(from: folder)), in: notes), [1, nil])
        XCTAssertEqual(WidgetPuzzles.read(from: folder), puzzles, "the widget changed the app's file")
    }
}
