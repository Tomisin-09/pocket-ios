import XCTest
@testable import Pocket

/// Hear the gap (ADR 0378 D2): two notes play, going up, going down or together, and which interval they
/// are. The notes are laid on the neck as a hand plays them, inside the recording (D6).
final class QuizGapTests: XCTestCase {

    private func notes(_ phrase: GuitarPhrase) -> [Int] { phrase.picks.compactMap { GuitarPhrase.midi($0.spot) } }

    func testItPlaysAnIntervalPickedTheWayItsSet() throws {
        var generator = SeededGenerator(seed: 9)
        let fewer = try XCTUnwrap(IntervalSet([5, 12]))
        for plays in GapPlays.allCases {
            for intervals in [QuizSettings().gapIntervals, .all, fewer] {
                var directions = Set<GapQuestion.Direction>()
                for _ in 0..<200 {
                    let made = GapQuestion.make(intervals: intervals, plays: plays, previous: nil, using: &generator)
                    XCTAssertTrue(intervals.semitones.contains(made.interval))
                    directions.insert(made.direction)
                    let range = made.direction == .descending ? GapQuestion.firstNotesDown : GapQuestion.firstNotesUp
                    XCTAssertTrue(range.contains(made.first))
                    XCTAssertEqual(made.choices.count, max(4, intervals.semitones.count))
                    XCTAssertTrue(made.choices.contains(made.interval))
                    XCTAssertEqual(made.choices, made.choices.sorted())
                    if intervals.semitones.count >= 4 { XCTAssertEqual(made.choices, intervals.semitones) }
                }
                let expected: Set<GapQuestion.Direction> = switch plays {
                case .ascending: [.ascending]
                case .descending: [.descending]
                case .both: [.ascending, .descending]
                case .together: [.together]
                }
                XCTAssertEqual(directions, expected, "\(plays)")
            }
        }
        XCTAssertEqual(QuizSettings().gapIntervals.semitones, [3, 4, 7, 12], "3rds, 5ths and the octave to start")
        XCTAssertEqual(QuizSettings().gapPlays, .both)
    }

    /// ADR 0404 D3: the interval is the answer, so the one just asked is as likely as any other, and it's from another
    /// note, so never the very same question.
    func testTheSameIntervalCanComeAgainButNeverTheVerySameQuestion() throws {
        var generator = SeededGenerator(seed: 10)
        for (picked, share) in [([3, 4], 0.4...0.6), ([3, 4, 7, 12], 0.15...0.35), ([12], 1...1)] {
            for plays in GapPlays.allCases {
                var previous: GapQuestion?
                var again = 0
                for _ in 0..<400 {
                    let made = GapQuestion.make(intervals: try XCTUnwrap(IntervalSet(picked)), plays: plays,
                                                previous: previous, using: &generator)
                    XCTAssertNotEqual(made.first, previous?.first)
                    if made.interval == previous?.interval { again += 1 }
                    previous = made
                }
                XCTAssertTrue(share.contains(Double(again) / 399), "\(picked), \(plays): \(again) of 399")
            }
        }
    }

    /// The answers offered are the intervals picked, made up to four, and never say which of them is right: they're the
    /// same four all round, a missed question's too.
    func testTheAnswersOfferedAreTheSameWhicheverIsRight() throws {
        let four = [([3, 4], [2, 3, 4, 5]), ([5, 12], [4, 5, 6, 12]), ([7], [5, 6, 7, 8]), ([1, 2, 3], [1, 2, 3, 4]),
                    ([12], [9, 10, 11, 12]), ([3, 4, 7, 12], [3, 4, 7, 12]), ([1, 3, 5, 7, 9], [1, 3, 5, 7, 9])]
        var generator = SeededGenerator(seed: 12)
        for (picked, offered) in four {
            let intervals = try XCTUnwrap(IntervalSet(picked))
            var right = Set<Int>()
            for _ in 0..<60 {
                let made = GapQuestion.make(intervals: intervals, plays: .both, previous: nil, using: &generator)
                XCTAssertEqual(made.choices, offered, "\(picked)")
                XCTAssertEqual(made.within(intervals, plays: .both), made)
                right.insert(made.interval)
            }
            XCTAssertEqual(right, Set(picked), "each of them comes up")
        }
    }

    func testTheNotesPlayInTheirOrderOnTwoStringsAsAHandPlaysThem() {
        let rising = GapQuestion(interval: 12, direction: .ascending, first: 45, choices: [3, 4, 7, 12])
        XCTAssertEqual(rising.sound.picks.map(\.spot), [NeckSpot(string: 4, fret: 0), NeckSpot(string: 2, fret: 2)],
                       "the open A, then the A an octave up on the G string")
        XCTAssertEqual(rising.sound, .interval(NeckSpot(string: 4, fret: 0), NeckSpot(string: 2, fret: 2)))
        let falling = GapQuestion(interval: 7, direction: .descending, first: 62, choices: [3, 4, 7, 12])
        XCTAssertEqual(notes(falling.sound), [62, 55], "going down, the higher first")
        let together = GapQuestion(interval: 4, direction: .together, first: 50, choices: [3, 4, 7, 12])
        XCTAssertEqual(notes(together.sound), [50, 54])
        XCTAssertEqual(together.sound.picks.map(\.time), [0, GuitarStrumming.downGap], "strummed, the lower first")
        XCTAssertTrue(together.isRight(4))
        XCTAssertFalse(together.isRight(3))
    }

    func testHearYoursPlaysThePickFromTheSameNoteTheSameWay() {
        let falling = GapQuestion(interval: 7, direction: .descending, first: 62, choices: [3, 4, 7, 12])
        XCTAssertEqual(notes(falling.sound(ofPick: 3)), [62, 59])
        let rising = GapQuestion(interval: 3, direction: .ascending, first: 57, choices: [3, 4, 7, 12])
        XCTAssertEqual(notes(rising.sound(ofPick: 12)), [57, 69])
    }

    func testTwoNotesAreLaidAsFewFretsApartAsTheyCanBeThenNearTheNut() {
        let pair = QuizNeck.guitar.pair(lower: 45, upper: 57)
        XCTAssertEqual(pair?.lower, NeckSpot(string: 4, fret: 0))
        XCTAssertEqual(pair?.upper, NeckSpot(string: 2, fret: 2))
        let second = QuizNeck.guitar.pair(lower: 45, upper: 46)
        XCTAssertEqual(second?.lower, NeckSpot(string: 5, fret: 5), "a minor 2nd needs the low E")
        XCTAssertEqual(second?.upper, NeckSpot(string: 4, fret: 1))
        XCTAssertNil(QuizNeck.guitar.pair(lower: 40, upper: 41), "nothing is below the low E")
    }

    func testTheAnswersShapeStartsAtTheAStringsFifthFret() {
        func shape(_ interval: Int) -> GapQuestion.Shape {
            GapQuestion(interval: interval, direction: .ascending, first: 50, choices: []).shape(on: .guitar)
        }
        XCTAssertEqual(shape(3), GapQuestion.Shape(root: NeckSpot(string: 4, fret: 5),
                                                   sameString: NeckSpot(string: 4, fret: 8),
                                                   nextString: NeckSpot(string: 3, fret: 3)))
        XCTAssertEqual(shape(7).nextString, NeckSpot(string: 3, fret: 7), "to the 5th, on the D string")
        XCTAssertEqual(shape(8).nextString, NeckSpot(string: 2, fret: 3), "past it, on the G")
        XCTAssertEqual(shape(7).sameString, NeckSpot(string: 4, fret: 12))
        XCTAssertNil(shape(12).sameString, "an octave up the A string is past the 12th")
        XCTAssertEqual(shape(12).nextString, NeckSpot(string: 2, fret: 7))
    }
}
