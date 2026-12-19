import XCTest
@testable import Pocket

/// Name the note (ADR 0378 D2): a dot on the neck, which note it is, and how the answer finds it (D4).
final class QuizNameTheNoteTests: XCTestCase {

    private func landmark(_ string: Int, _ fret: Int) -> NameTheNoteQuestion.Landmark {
        NameTheNoteQuestion(spot: NeckSpot(string: string, fret: fret), range: .allTwelve).landmark
    }

    func testItAsksOnlyTheRangesNotesBetweenItsFrets() {
        var generator = SeededGenerator(seed: 1)
        for range in NoteRange.allCases {
            var notes = Set<Int>()
            for _ in 0..<300 {
                let question = NameTheNoteQuestion.make(range: range, asked: [], using: &generator)
                XCTAssertTrue(range.frets.contains(question.spot.fret), "\(range): fret \(question.spot.fret)")
                XCTAssertTrue(QuizNeck.guitar.strings.contains(question.spot.string))
                XCTAssertTrue(range.pitchClasses.contains(question.pitchClass), "\(range)")
                XCTAssertEqual(question.choices, range.pitchClasses)
                XCTAssertEqual(question.range, range)
                notes.insert(question.pitchClass)
            }
            XCTAssertEqual(notes, Set(range.pitchClasses), "\(range): every note it asks about comes up")
        }
    }

    func testTheRangesAreTheMockupsFourSettings() {
        XCTAssertEqual(NoteRange.naturalsToFifth.frets, 0...5)
        XCTAssertEqual(NoteRange.naturalsFifthToTwelfth.frets, 5...12)
        XCTAssertEqual(NoteRange.allTwelve.frets, 0...12)
        XCTAssertEqual(NoteRange.gMajor.frets, 0...12)
        XCTAssertEqual(NoteRange.naturalsToFifth.pitchClasses, [0, 2, 4, 5, 7, 9, 11])
        XCTAssertEqual(NoteRange.allTwelve.pitchClasses, Array(0...11))
        XCTAssertEqual(NoteRange.gMajor.pitchClasses, [7, 9, 11, 0, 2, 4, 6], "G major's answers start on G")
    }

    func testItDoesntAskASpotTheRoundHasAskedWhileOneIsLeft() {
        var generator = SeededGenerator(seed: 2)
        var asked: [NeckSpot] = []
        // The naturals to the 5th fret are four on each string: 24 spots.
        for _ in 0..<24 {
            let question = NameTheNoteQuestion.make(range: .naturalsToFifth, asked: asked, using: &generator)
            XCTAssertFalse(asked.contains(question.spot), "\(question.spot) again with spots left")
            asked.append(question.spot)
        }
        let again = NameTheNoteQuestion.make(range: .naturalsToFifth, asked: asked, using: &generator)
        XCTAssertTrue(asked.contains(again.spot), "with every spot asked, one is asked again")
    }

    func testTheAnswerIsTheDotsNoteAndHearItPlaysItWhereItIs() {
        let spot = NeckSpot(string: 4, fret: 3)
        let question = NameTheNoteQuestion(spot: spot, range: .naturalsToFifth)
        XCTAssertEqual(question.pitchClass, 0, "the A string's 3rd fret is C")
        XCTAssertTrue(question.isRight(0))
        XCTAssertFalse(question.isRight(2))
        XCTAssertEqual(question.sound, .note(spot))
        XCTAssertEqual(NameTheNoteQuestion(spot: NeckSpot(string: 0, fret: 12), range: .allTwelve).pitchClass, 4)
    }

    func testTheAnswerFindsTheNoteFromOneThePlayerKnows() {
        XCTAssertEqual(landmark(5, 0), .openString)
        XCTAssertEqual(landmark(3, 12), .octave(above: NeckSpot(string: 3, fret: 0)))
        XCTAssertEqual(landmark(5, 5), .nextStringOpen(NeckSpot(string: 4, fret: 0)), "the low E's 5th is the open A")
        XCTAssertEqual(landmark(1, 5), .nextStringOpen(NeckSpot(string: 0, fret: 0)), "the B's 5th is the open high e")
        XCTAssertEqual(landmark(2, 4), .nextStringOpen(NeckSpot(string: 1, fret: 0)), "on the G it's the 4th fret")
        XCTAssertEqual(landmark(2, 5), .counted(from: NeckSpot(string: 2, fret: 0), through: [8, 9, 10, 11, 0]),
                       "the G's 5th, C, is counted up from the open G")
        XCTAssertEqual(landmark(0, 5), .counted(from: NeckSpot(string: 0, fret: 0), through: [5, 6, 7, 8, 9]),
                       "the high e has no string above it")
        XCTAssertEqual(landmark(5, 6), .counted(from: NeckSpot(string: 5, fret: 0), through: [5, 6, 7, 8, 9, 10]),
                       "to the 6th fret it counts up")
        XCTAssertEqual(landmark(5, 7), .counted(from: NeckSpot(string: 5, fret: 12), through: [3, 2, 1, 0, 11]),
                       "from the 7th it counts down from the 12th")
        XCTAssertEqual(landmark(4, 9), .counted(from: NeckSpot(string: 4, fret: 12), through: [8, 7, 6]))
    }
}
