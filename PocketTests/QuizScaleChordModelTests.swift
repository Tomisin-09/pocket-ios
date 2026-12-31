import XCTest
@testable import Pocket

/// Chords in the scale on the round screen's own model (ADR 0436): what a tap finds, strikes or only plays in each of the three
/// ways it asks, the number that answers, and what *Show the rest* leaves.
@MainActor
final class QuizScaleChordModelTests: XCTestCase {
    private typealias Question = ChordInScaleQuestion

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    /// C major in its most common shape, from the 7th fret, and its F on the G, B and high E strings: 10, 10 and 8.
    private func fourInC(_ way: Question.AsksFor) -> Question {
        Question(.init(key: 0, position: 1, numeral: .four, strings: .gbe), asksFor: way, numbers: .allSix)
    }

    private func round(_ question: Question) -> QuizRoundModel {
        QuizRoundModel(items: [QuizRound.Item(question: .chordsInTheScale(question), isBack: false)],
                       quizzes: [.chordsInTheScale], settings: QuizSettings(), spelling: .sharps,
                       instrument: question.instrument, tapPause: .none)
    }

    /// How many phrases a tap plays. Each call to the guitar is numbered, so asking it before and after counts them.
    private func phrases(_ model: QuizRoundModel, playedBy tap: () -> Void) -> Int {
        let before = model.guitar.play(.note(spot(5, 0)))
        tap()
        return model.guitar.play(.note(spot(5, 0))) - before - 1
    }

    // MARK: - Finding the chord

    func testAChordIsFoundInAnyOrderAndEveryTapIsHeardOnce() {
        let asked = fourInC(.chord)
        XCTAssertEqual(asked.chord, [spot(2, 10), spot(1, 10), spot(0, 8)])
        for order in [asked.chord, asked.chord.reversed()] {
            let model = round(asked)
            for (index, note) in order.enumerated() {
                XCTAssertFalse(model.isAnswered)
                XCTAssertEqual(phrases(model) { model.tap(note) }, 1)
                XCTAssertEqual(model.found.count, index + 1)
            }
            XCTAssertTrue(model.isAnswered)
            XCTAssertTrue(model.wasRight)
            XCTAssertFalse(model.hasYours)
        }
    }

    func testANoteOfTheScaleThatIsntTheChordsIsStruckOnceAndMakesItAMiss() {
        let model = round(fourInC(.chord)), wrong = spot(1, 8)
        for _ in 0..<2 { XCTAssertEqual(phrases(model) { model.tap(wrong) }, 1) }
        XCTAssertEqual(model.strays, [wrong], "G isn't in F")
        for note in fourInC(.chord).chord { model.tap(note) }
        XCTAssertTrue(model.isAnswered)
        XCTAssertFalse(model.wasRight)
        XCTAssertFalse(model.hasYours, "a struck fret isn't a chord to hear")
    }

    func testATapOffItsStringsOrAfterTheAnswerIsOnlyHeard() {
        let model = round(fourInC(.chord))
        // On the low E: a C, which is F's own, and a B, which isn't.
        for off in [spot(5, 8), spot(5, 7)] { XCTAssertEqual(phrases(model) { model.tap(off) }, 1) }
        XCTAssertEqual(model.strays, [])
        for note in fourInC(.chord).chord { model.tap(note) }
        XCTAssertEqual(phrases(model) { model.tap(spot(1, 8)) }, 1)
        XCTAssertEqual(model.strays, [])
        XCTAssertTrue(model.wasRight, "answered once")
        model.choose(Numeral.one)
        XCTAssertNil(model.pickedNumeral, "its notes were what was asked for")
    }

    /// The chord's own note somewhere the shape hasn't it is right, and has nowhere to go.
    func testTheChordsOwnNoteOutsideTheShapeIsHeardAndNotStruck() throws {
        let (asked, extra) = try XCTUnwrap(Question.places(.allFive, on: .guitar).lazy.compactMap { place in
            let asked = Question(place, asksFor: .chord, numbers: .allSix)
            let lit = asked.strings.strings(on: asked.neck).flatMap { string in
                asked.frets.map { NeckSpot(string: string, fret: $0) }
            }
            return lit.first { asked.isInTheChord($0) && !asked.notes.contains($0) }.map { (asked, $0) }
        }.first, "no shape leaves one out")
        let model = round(asked)
        XCTAssertEqual(phrases(model) { model.tap(extra) }, 1)
        XCTAssertEqual(model.strays, [])
        XCTAssertEqual(model.found, [])
        for note in asked.chord { model.tap(note) }
        XCTAssertTrue(model.wasRight)
    }

    // MARK: - Naming it

    func testANumberAnswersOnceAndAWrongOneCanBeHeard() {
        let right = round(fourInC(.number))
        XCTAssertEqual(phrases(right) { right.tap(spot(2, 10)) }, 1, "a note of it, heard")
        XCTAssertEqual(right.found, [])
        right.showTheRest()
        XCTAssertFalse(right.isAnswered, "a number has nothing to give up")
        XCTAssertEqual(phrases(right) { right.choose(Numeral.four) }, 1)
        XCTAssertTrue(right.wasRight)
        XCTAssertFalse(right.hasYours)

        let wrong = round(fourInC(.number))
        wrong.choose(Numeral.two)
        XCTAssertTrue(wrong.isAnswered)
        XCTAssertFalse(wrong.wasRight)
        XCTAssertTrue(wrong.hasYours, "the ii, in the same key")
        XCTAssertEqual(phrases(wrong) { wrong.choose(Numeral.four) }, 1, "any of them, to hear")
        XCTAssertEqual(wrong.pickedNumeral, .two, "answered once")
    }

    // MARK: - Filling in the scale

    func testTheScaleIsFilledInAroundTheChord() {
        let asked = fourInC(.scale), model = round(asked)
        XCTAssertEqual(asked.missing.count, 5)
        XCTAssertEqual(phrases(model) { model.tap(asked.chord[0]) }, 1, "it's there already")
        XCTAssertEqual(model.strays, [])
        for (index, note) in asked.missing.reversed().enumerated() {
            XCTAssertFalse(model.isAnswered)
            XCTAssertEqual(phrases(model) { model.tap(note) }, 1)
            XCTAssertEqual(model.found.count, index + 1)
        }
        XCTAssertTrue(model.isAnswered)
        XCTAssertTrue(model.wasRight)
        let missed = round(asked)
        missed.tap(spot(0, 9))
        XCTAssertEqual(missed.strays, [spot(0, 9)], "C♯ isn't in C major")
        for note in asked.missing { missed.tap(note) }
        XCTAssertTrue(missed.isAnswered)
        XCTAssertFalse(missed.wasRight)
    }

    /// Given up, what was found stays found, and the answer plays.
    func testShowTheRestGivesUpAChordOrAScale() {
        for way in [Question.AsksFor.chord, .scale] {
            let asked = fourInC(way), model = round(asked)
            model.tap(asked.target[1])
            XCTAssertEqual(phrases(model) { model.showTheRest() }, 1)
            XCTAssertTrue(model.isAnswered)
            XCTAssertFalse(model.wasRight)
            XCTAssertEqual(model.found, [asked.target[1]])
        }
    }

    // MARK: - On a bass

    func testABasssIsFoundOnItsOwnStrings() throws {
        let place = try XCTUnwrap(Question.places(.mostCommon, on: .bass).first { $0.numeral == .five })
        let asked = Question(place, asksFor: .chord, numbers: .allSix, instrument: .bass), model = round(asked)
        XCTAssertEqual(asked.chord.map(\.string), [2, 1, 0], "its A, D and G")
        for note in asked.chord { XCTAssertEqual(phrases(model) { model.tap(note) }, 1) }
        XCTAssertTrue(model.wasRight)
    }
}
