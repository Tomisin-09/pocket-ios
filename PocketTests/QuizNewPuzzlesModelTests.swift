import XCTest
@testable import Pocket

/// The three new puzzles on the round screen's own model (ADR 0379 D4–D6): Find the note's taps, on one string
/// and every place, *Show the rest*, and Which chord?'s and Numbers in a key's chips. Nothing plays here: the
/// guitar is never opened.
@MainActor
final class QuizNewPuzzlesModelTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    private func round(_ questions: [QuizQuestion]) -> QuizRoundModel {
        QuizRoundModel(items: questions.map { QuizRound.Item(question: $0, isBack: false) },
                       quizzes: Quiz.allCases.filter { quiz in questions.contains { $0.quiz == quiz } },
                       settings: QuizSettings(), spelling: .sharps, instrument: .guitar, tapPause: .none)
    }

    /// G, every place on the low E and A: fret 3 and fret 10.
    private var gLow: FindTheNoteQuestion {
        var options = NoteOptions.rootStrings
        options.asksFor = .everyPlace
        return FindTheNoteQuestion(pitchClass: 7, spot: nil, options: options)
    }

    func testOnOneStringATapOnThatStringAnswersOnceAndTheAnswerIsThePlaceAsked() {
        let gOnD = FindTheNoteQuestion(pitchClass: 7, spot: spot(3, 5), options: .everything)
        let model = round([.findTheNote(gOnD)])
        model.tap(spot(4, 10))
        XCTAssertFalse(model.isAnswered, "a G on another string plays, and the question waits")
        XCTAssertNil(model.findAnswer(gOnD))
        model.tap(spot(3, 4))
        XCTAssertTrue(model.isAnswered)
        XCTAssertFalse(model.wasRight)
        XCTAssertEqual(model.tapped, spot(3, 4))
        XCTAssertEqual(model.findAnswer(gOnD), spot(3, 5), "the place asked shows")
        XCTAssertTrue(model.hasYours)
        model.tap(spot(3, 5))
        XCTAssertEqual(model.tapped, spot(3, 4), "answered once")
        XCTAssertEqual(QuizRoundModel.answerAfterTap, 0.7, "the mockup's")
    }

    func testOnOneStringTheOctaveIsRightAndShowsWhereItWasTapped() {
        let lowE = FindTheNoteQuestion(pitchClass: 4, spot: spot(5, 0), options: .everything)
        let model = round([.findTheNote(lowE)])
        model.tap(spot(5, 12))
        XCTAssertTrue(model.wasRight)
        XCTAssertEqual(model.findAnswer(lowE), spot(5, 12))
        XCTAssertFalse(model.hasYours)
    }

    func testEveryPlaceIsRightWhenAllAreFoundWithNoneStruck() {
        let clean = round([.findTheNote(gLow)])
        clean.tap(spot(5, 3))
        clean.tap(spot(5, 3))
        XCTAssertEqual(clean.found, [spot(5, 3)], "a place is found once")
        XCTAssertFalse(clean.isAnswered)
        clean.tap(spot(4, 10))
        XCTAssertTrue(clean.isAnswered)
        XCTAssertTrue(clean.wasRight)
        XCTAssertEqual(clean.strays, [])

        let struck = round([.findTheNote(gLow)])
        struck.tap(spot(4, 9))
        struck.tap(spot(4, 9))
        XCTAssertEqual(struck.strays, [spot(4, 9)], "struck once")
        struck.tap(spot(5, 3))
        struck.tap(spot(4, 10))
        XCTAssertTrue(struck.isAnswered)
        XCTAssertFalse(struck.wasRight, "all found, but one struck")
        struck.tap(spot(5, 5))
        XCTAssertEqual(struck.strays.count, 1, "nothing changes once it's answered")
    }

    /// ADR 0404 D1: off the strings and frets set, a tap plays its note and counts for nothing.
    func testATapOutsideTheSettingsIsNeitherFoundNorStruck() {
        let every = round([.findTheNote(gLow)])
        every.tap(spot(3, 5))
        every.tap(spot(3, 6))
        XCTAssertEqual(every.found, [])
        XCTAssertEqual(every.strays, [], "a G and a G sharp on a string that isn't set")
        every.tap(spot(5, 3))
        every.tap(spot(4, 10))
        XCTAssertTrue(every.wasRight, "so it can still be right")

        let one = round([.findTheNote(FindTheNoteQuestion(pitchClass: 4, spot: spot(5, 0), options: .openPosition))])
        one.tap(spot(5, 12))
        XCTAssertFalse(one.isAnswered, "the octave is an E, past the frets set")
        one.tap(spot(5, 0))
        XCTAssertTrue(one.wasRight)
    }

    func testShowTheRestGivesUpEveryPlaceAndNothingElse() {
        let every = round([.findTheNote(gLow)])
        every.tap(spot(5, 3))
        every.showTheRest()
        XCTAssertTrue(every.isAnswered)
        XCTAssertFalse(every.wasRight)
        XCTAssertEqual(every.found, [spot(5, 3)], "what was found stays found")
        let one = round([.findTheNote(FindTheNoteQuestion(pitchClass: 7, spot: spot(3, 5), options: .everything))])
        one.showTheRest()
        XCTAssertFalse(one.isAnswered)
    }

    func testWhichChordAnswersWithAKindChipOnce() {
        let aMinor = WhichChordQuestion(root: 9, quality: .minor,
                                        frets: ProgressionResolver.shape(root: 9, quality: .minor).frets,
                                        kinds: .majorAndMinor, plays: .both)
        let model = round([.whichChord(aMinor)])
        model.choose(Numeral.four)
        XCTAssertFalse(model.isAnswered, "a number chip doesn't answer a chord")
        model.choose(ChordGrip.Quality.major)
        XCTAssertTrue(model.isAnswered)
        XCTAssertFalse(model.wasRight)
        XCTAssertEqual(model.pickedKind, .major)
        XCTAssertTrue(model.hasYours, "A major, played the same way")
        model.choose(ChordGrip.Quality.minor)
        XCTAssertEqual(model.pickedKind, .major, "answered once")
    }

    func testNumbersInAKeyAnswersWithANumberChip() {
        let four = NumbersQuestion(key: 4, numeral: .four, asksFor: .chord, numbers: .allSix)
        let right = round([.numbersInAKey(four)])
        right.choose(Numeral.four)
        XCTAssertTrue(right.wasRight)
        XCTAssertEqual(right.pickedNumeral, .four)
        XCTAssertFalse(right.hasYours)
        let wrong = round([.numbersInAKey(four)])
        wrong.choose(ChordGrip.Quality.major)
        XCTAssertFalse(wrong.isAnswered, "a kind chip doesn't answer a number")
        wrong.choose(Numeral.five)
        XCTAssertFalse(wrong.wasRight)
        XCTAssertTrue(wrong.hasYours, "E, then B")
    }
}
