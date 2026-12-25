import XCTest
@testable import Pocket

/// Two notes (ADR 0378 D2): *Which interval?*, *Put its 5th on the A string* and *Move its 4th to the 5th*,
/// two notes on two strings within the hand's reach, seven frets showing.
final class QuizTwoNotesTests: XCTestCase {

    private let guitar = QuizNeck.guitar
    /// C3 on the A string, and G3, its 5th, on the D string.
    private let root = NeckSpot(string: 4, fret: 3)
    private let fifth = NeckSpot(string: 3, fret: 5)

    private func question(_ ask: TwoNotesQuestion.Ask, from: Int? = nil) -> TwoNotesQuestion {
        TwoNotesQuestion(ask: ask, root: root, interval: 7, from: from, target: fifth,
                         choices: ask == .whichInterval ? [5, 6, 7, 8] : [])
    }

    func testTheOtherNoteIsOnAnotherStringWithinReachAtTheIntervalAsked() throws {
        var generator = SeededGenerator(seed: 3)
        let sets = [IntervalSet.all, .thirdsFourthsAndFifths] + [1, 6, 12].compactMap { IntervalSet([$0]) }
        for intervals in sets {
            for _ in 0..<300 {
                let made = TwoNotesQuestion.make(intervals: intervals, sameNote: true, asked: [], using: &generator)
                let rootNote = try XCTUnwrap(guitar.midi(made.root)), note = try XCTUnwrap(guitar.midi(made.target))
                XCTAssertEqual(note - rootNote, made.interval)
                XCTAssertNotEqual(made.root.string, made.target.string)
                XCTAssertLessThanOrEqual(abs(made.target.fret - made.root.fret), TwoNotesQuestion.reach)
                XCTAssertTrue(intervals.semitones.contains(made.interval) || (made.ask == .put && made.interval == 0))
                let frets = [made.root.fret, made.target.fret] + (made.start.map { [$0.fret] } ?? [])
                XCTAssertTrue(frets.allSatisfy { (made.firstFret...made.firstFret + 6).contains($0) }, "\(made)")
                XCTAssertTrue((0...6).contains(made.firstFret), "the 12th is the last fret shown")
            }
        }
    }

    func testMoveIsAskedOnlyWhenTwoPickedIntervalsAreAtMostFourFretsApart() throws {
        XCTAssertTrue(try XCTUnwrap(IntervalSet([3, 7])).canMove, "four frets apart")
        XCTAssertFalse(try XCTUnwrap(IntervalSet([3, 8])).canMove, "five apart")
        XCTAssertFalse(try XCTUnwrap(IntervalSet([7])).canMove)
        var generator = SeededGenerator(seed: 4)
        let apart = try XCTUnwrap(IntervalSet([1, 12]))
        let madeApart = (0..<300).map { _ in
            TwoNotesQuestion.make(intervals: apart, sameNote: true, asked: [], using: &generator)
        }
        XCTAssertEqual(Set(madeApart.map(\.ask)), [.whichInterval, .put])
        let made = (0..<300).map { _ in
            TwoNotesQuestion.make(intervals: .all, sameNote: true, asked: [], using: &generator)
        }
        XCTAssertEqual(Set(made.map(\.ask)), [.whichInterval, .put, .move])
        for move in made where move.ask == .move {
            let from = try XCTUnwrap(move.from), start = try XCTUnwrap(move.start)
            XCTAssertNotEqual(from, move.interval)
            XCTAssertLessThanOrEqual(abs(move.interval - from), 4)
            XCTAssertEqual(start.string, move.target.string)
            XCTAssertEqual(try XCTUnwrap(guitar.midi(start)) - (guitar.midi(move.root) ?? 0), from)
            let frets = [move.root.fret, start.fret, move.target.fret]
            XCTAssertLessThanOrEqual((frets.max() ?? 0) - (frets.min() ?? 0), TwoNotesQuestion.reach)
        }
    }

    func testPutNowAndThenAsksForTheSameNoteAndNothingElseDoes() {
        var generator = SeededGenerator(seed: 5)
        let made = (0..<1500).map { _ in
            TwoNotesQuestion.make(intervals: .all, sameNote: true, asked: [], using: &generator)
        }
        let puts = made.filter { $0.ask == .put }
        let same = puts.filter { $0.interval == 0 }.count
        XCTAssertGreaterThan(same, 0)
        XCTAssertLessThan(same, puts.count / 3, "about one put in seven")
        XCTAssertFalse(made.contains { $0.ask != .put && $0.interval == 0 })
    }

    /// ADR 0404 D4: the same note is a chip of its own, so with it off nothing asks for it, whatever's picked.
    func testTheSameNoteIsAskedOnlyWhereItsChipIsOn() throws {
        var generator = SeededGenerator(seed: 12)
        for intervals in [IntervalSet.all, .thirdsFourthsAndFifths] + [7, 12].compactMap({ IntervalSet([$0]) }) {
            var withIt = 0
            for _ in 0..<400 {
                let off = TwoNotesQuestion.make(intervals: intervals, sameNote: false, asked: [], using: &generator)
                XCTAssertTrue(intervals.semitones.contains(off.interval), "\(off)")
                if TwoNotesQuestion.make(intervals: intervals, sameNote: true, asked: [],
                                         using: &generator).interval == 0 { withIt += 1 }
            }
            XCTAssertGreaterThan(withIt, 0, "\(intervals)")
        }
        XCTAssertTrue(QuizSettings().twoNotesSameNote, "on to start, with every interval")
    }

    func testWhichIntervalOffersTheNearestPickedThenTheNearestOfTheRest() throws {
        var generator = SeededGenerator(seed: 6)
        XCTAssertEqual(try XCTUnwrap(IntervalSet([3, 7])).choices(around: 7, using: &generator), [3, 6, 7, 8])
        XCTAssertEqual(try XCTUnwrap(IntervalSet([12])).choices(around: 12, using: &generator), [9, 10, 11, 12])
        let fourths = try XCTUnwrap(IntervalSet([1, 2, 5, 11, 12]))
        XCTAssertEqual(fourths.choices(around: 12, using: &generator), [2, 5, 11, 12], "the picked come first")
        var fourthChoices = Set<Int>()
        for _ in 0..<50 {
            let choices = IntervalSet.all.choices(around: 7, using: &generator)
            XCTAssertEqual(choices.count, 4)
            XCTAssertTrue([6, 7, 8].allSatisfy(choices.contains))
            fourthChoices.formUnion(Set(choices).subtracting([6, 7, 8]))
        }
        XCTAssertEqual(fourthChoices, [5, 9], "the two equally near are taken at random")
    }

    func testATapAnswersOnlyOnTheAnswerStringAndNotWhereTheNoteStarted() {
        let move = question(.move, from: 5)
        XCTAssertEqual(move.start, NeckSpot(string: 3, fret: 3), "its 4th, F3")
        XCTAssertEqual(move.shown, move.start)
        XCTAssertFalse(move.answers(NeckSpot(string: 3, fret: 3)), "where the note started only plays")
        XCTAssertFalse(move.answers(NeckSpot(string: 2, fret: 0)), "another string only plays")
        XCTAssertTrue(move.answers(NeckSpot(string: 3, fret: 4)))
        XCTAssertTrue(move.isRight(tapped: fifth))
        XCTAssertFalse(move.isRight(tapped: NeckSpot(string: 3, fret: 4)))
        XCTAssertEqual(move.interval(of: NeckSpot(string: 3, fret: 4)), 6, "a wrong tap shows what it was")
        XCTAssertEqual(move.interval(of: NeckSpot(string: 3, fret: 0)), 2)
        XCTAssertEqual(move.interval(of: NeckSpot(string: 5, fret: 0)), -8, "below the root it's negative")
        let put = question(.put)
        XCTAssertNil(put.shown)
        XCTAssertTrue(put.answers(NeckSpot(string: 3, fret: 3)), "put has no start to skip")
        let which = question(.whichInterval)
        XCTAssertEqual(which.shown, fifth)
        XCTAssertFalse(which.answers(fifth), "which interval is answered from the four")
        XCTAssertTrue(which.isRight(7))
        XCTAssertFalse(which.isRight(5))
        XCTAssertFalse(put.isRight(7), "put is answered with a tap")
        XCTAssertEqual(which.liveStrings, [4, 3])
    }

    /// ADR 0404 D2: a finger on any string means that fret of the string asked. The root is there to be heard, and
    /// where a note starts can't be where it goes, so a tap on either only plays.
    func testAFingerOnAnyStringMeansThatFretOfTheStringAsked() {
        let put = question(.put)
        XCTAssertEqual([put.root, put.target], [root, fifth])
        for string in guitar.strings {
            XCTAssertEqual(put.meant(by: NeckSpot(string: string, fret: 6)), NeckSpot(string: 3, fret: 6), "\(string)")
        }
        XCTAssertNil(put.meant(by: root), "the root itself")
        XCTAssertEqual(put.meant(by: NeckSpot(string: root.string, fret: root.fret + 1)),
                       NeckSpot(string: 3, fret: root.fret + 1), "the rest of the root's string")
        let move = question(.move, from: 5)
        XCTAssertNil(move.meant(by: NeckSpot(string: 3, fret: 3)), "where the 4th is already")
        XCTAssertEqual(move.meant(by: NeckSpot(string: 0, fret: 5)), fifth)
        XCTAssertNil(question(.whichInterval).meant(by: fifth), "that one's answered from the four")
    }

    /// Why the shape moves, said the way it moves: up to a higher string, down to a lower one.
    func testTheGAndBLineSaysWhichWay() {
        func across(_ root: NeckSpot, _ target: NeckSpot) -> TwoNotesQuestion {
            TwoNotesQuestion(ask: .put, root: root, interval: 7, from: nil, target: target, choices: [])
        }
        let onG = NeckSpot(string: 2, fret: 5), onB = NeckSpot(string: 1, fret: 5)
        let why = "G and B are a 3rd apart, so the shape shifts"
        XCTAssertEqual(QuizCopy.gbStepLine(across(onG, onB)), "\(why) up a fret.")
        XCTAssertEqual(QuizCopy.gbStepLine(across(onB, onG)), "\(why) down a fret.")
    }

    func testSevenFretsShowTheNotesAsNearTheMiddleAsTheNeckAllows() {
        XCTAssertEqual(TwoNotesQuestion.window(around: [3, 5]), 0)
        XCTAssertEqual(TwoNotesQuestion.window(around: [0, 6]), 0)
        XCTAssertEqual(TwoNotesQuestion.window(around: [7, 9]), 5)
        XCTAssertEqual(TwoNotesQuestion.window(around: [2, 7]), 2)
        XCTAssertEqual(TwoNotesQuestion.window(around: [10, 12]), 6, "never past the 12th")
    }

    func testTheShapeMovesAFretWhereItCrossesTheGAndB() {
        XCTAssertTrue(guitar.crossesTheOddStep(2, 1))
        XCTAssertTrue(guitar.crossesTheOddStep(0, 4))
        XCTAssertFalse(guitar.crossesTheOddStep(5, 2), "the E, A, D and G are 4ths apart")
        XCTAssertFalse(guitar.crossesTheOddStep(1, 0))
        XCTAssertFalse(QuizNeck(openMidi: [43, 38, 33, 28]).crossesTheOddStep(0, 3), "a bass is 4ths throughout")
        XCTAssertFalse(question(.put).crossesTheGBStep)
        let across = TwoNotesQuestion(ask: .put, root: NeckSpot(string: 3, fret: 2), interval: 7, from: nil,
                                      target: NeckSpot(string: 1, fret: 0), choices: [])
        XCTAssertTrue(across.crossesTheGBStep)
    }

    func testHearItPlaysTheTwoAndHearYoursPlaysThePick() {
        XCTAssertEqual(question(.put).sound, QuizSound.twoNotes(root, fifth))
        XCTAssertEqual(question(.put).sound(ofTap: NeckSpot(string: 3, fret: 4)),
                       QuizSound.twoNotes(root, NeckSpot(string: 3, fret: 4)))
        XCTAssertEqual(question(.whichInterval).sound(ofPick: 5),
                       QuizSound.twoNotes(root, NeckSpot(string: 3, fret: 3)), "its 4th, on the answer string")
        XCTAssertEqual(question(.whichInterval).sound(ofPick: 12),
                       QuizSound.twoNotes(root, NeckSpot(string: 3, fret: 10)))
    }
}
