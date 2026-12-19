import XCTest
@testable import Pocket

/// A round (ADR 0378 D3, D5, D9): the ticked quizzes mixed, each an even share, no quiz twice running, and up
/// to five missed questions back inside their quizzes' shares.
final class QuizRoundTests: XCTestCase {

    private func round(_ quizzes: [Quiz], length: Int = 15, missed: [MissedQuestion] = [],
                       seed: UInt64) -> [QuizRound.Item] {
        var generator = SeededGenerator(seed: seed)
        return QuizRound.make(quizzes: quizzes, settings: QuizSettings(), length: length, missed: missed,
                              using: &generator)
    }

    private func note(_ fret: Int) -> QuizQuestion {
        .nameTheNote(NameTheNoteQuestion(spot: NeckSpot(string: 5, fret: fret), options: .everything))
    }

    private func gap(_ interval: Int) -> QuizQuestion {
        .hearTheGap(GapQuestion(interval: interval, direction: .ascending, first: 45, choices: [3, 4, 7, 12]))
    }

    private func missed(_ question: QuizQuestion, at seconds: TimeInterval) -> MissedQuestion {
        MissedQuestion(question: question, missed: Date(timeIntervalSinceReferenceDate: seconds))
    }

    func testTheElevenPuzzlesKeepTheirNamesAndOnlyNameTheNoteIsFree() {
        XCTAssertEqual(Quiz.allCases.map(\.rawValue), ["nameTheNote", "findTheNote", "twoNotes", "triads",
                                                       "hearTheGap", "chordTones", "chordTonesByEar", "whichChord",
                                                       "numbersInAKey", "fillTheGaps", "whichProgression"],
                       "a missed question is kept under these")
        XCTAssertEqual(Quiz.allCases.map(\.group), [.fretboard, .fretboard, .fretboard, .fretboard, .intervals,
                                                    .intervals, .intervals, .intervals, .progressions, .progressions,
                                                    .progressions])
        XCTAssertEqual(Quiz.allCases.filter(\.isFree), [.nameTheNote], "ADR 0379 D7: the new three are on the plan")
        XCTAssertEqual(Quiz.allCases.filter(\.playsWhenAsked),
                       [.hearTheGap, .chordTonesByEar, .whichChord, .fillTheGaps, .whichProgression])
    }

    func testARoundAsksTheTickedQuizzesAndWithoutThePlanOnlyTheFreeOne() {
        let all = Set(Quiz.allCases)
        XCTAssertEqual(QuizRound.quizzes(ticked: all, hasPlan: true), Quiz.allCases)
        XCTAssertEqual(QuizRound.quizzes(ticked: all, hasPlan: false), [.nameTheNote])
        XCTAssertEqual(QuizRound.quizzes(ticked: [.triads, .nameTheNote], hasPlan: true), [.nameTheNote, .triads])
        XCTAssertEqual(QuizRound.quizzes(ticked: [.triads], hasPlan: false), [], "the tick stays, but no round")
        XCTAssertEqual(QuizRound.quizzes(ticked: [], hasPlan: true), [])
        XCTAssertEqual(round([], seed: 1), [])
        XCTAssertEqual(round([.triads], length: 0, seed: 1), [])
        XCTAssertEqual(QuizRound.lengths, [10, 15, 20])
        XCTAssertEqual(QuizRound.startingLength, 15)
        XCTAssertTrue(round([.nameTheNote], seed: 2).allSatisfy { $0.question.quiz == .nameTheNote })
    }

    func testEachQuizGetsAnEvenShareAndNoQuizAsksTwiceRunning() {
        var generator = SeededGenerator(seed: 20)
        for trial in 0..<48 {
            let count = 1 + trial % 8
            let quizzes = Array(Quiz.allCases.shuffled(using: &generator).prefix(count))
            let length = QuizRound.lengths[trial % 3]
            let items = round(quizzes, length: length, seed: UInt64(trial))
            XCTAssertEqual(items.count, length)
            let counts = quizzes.map { quiz in items.filter { $0.question.quiz == quiz }.count }
            XCTAssertLessThanOrEqual((counts.max() ?? 0) - (counts.min() ?? 0), 1, "\(quizzes): \(counts)")
            XCTAssertFalse(items.contains(where: \.isBack))
            if count > 1 {
                XCTAssertFalse(zip(items, items.dropFirst()).contains { $0.question.quiz == $1.question.quiz },
                               "\(quizzes)")
            }
        }
    }

    func testTheOneMoreShareGoesToEitherQuiz() {
        let shares = Set((0..<20).map { seed in
            round([.nameTheNote, .triads], seed: UInt64(seed)).filter { $0.question.quiz == .nameTheNote }.count
        })
        XCTAssertEqual(shares, [7, 8])
    }

    func testUpToFiveMissedComeBackTheLongestWaitingFirst() {
        let kept = [missed(note(1), at: 50), missed(gap(3), at: 10), missed(note(2), at: 20), missed(gap(4), at: 30),
                    missed(note(3), at: 40), missed(gap(5), at: 60), missed(note(4), at: 70)]
        let items = round([.nameTheNote, .hearTheGap], length: 10, missed: kept, seed: 3)
        let back = items.filter(\.isBack).map(\.question)
        XCTAssertEqual(back.count, 5)
        for question in [gap(3), note(2), gap(4), note(3), note(1)] {
            XCTAssertTrue(back.contains(question), "\(question)")
        }
        let onlyNotes = round(QuizRound.quizzes(ticked: Set(Quiz.allCases), hasPlan: false), missed: kept, seed: 4)
        XCTAssertEqual(onlyNotes.filter(\.isBack).count, 4, "without the plan, only Name the note's come back")
    }

    func testMissedQuestionsComeBackInsideTheirQuizsShareSoTheMixStaysEven() {
        let kept = (0..<6).map { missed(note($0), at: Double($0)) } + [missed(gap(7), at: 100)]
        let quizzes: [Quiz] = [.nameTheNote, .triads, .hearTheGap, .chordTones]
        for seed in UInt64(0)..<10 {
            let items = round(quizzes, length: 10, missed: kept, seed: seed)
            let notes = items.filter { $0.question.quiz == .nameTheNote }
            XCTAssertTrue(notes.allSatisfy(\.isBack), "its share is all missed ones")
            XCTAssertTrue([2, 3].contains(notes.count))
            for oldest in 0..<notes.count { XCTAssertTrue(notes.contains { $0.question == note(oldest) }) }
            XCTAssertTrue(items.contains { $0.isBack && $0.question == gap(7) })
            let counts = quizzes.map { quiz in items.filter { $0.question.quiz == quiz }.count }
            XCTAssertLessThanOrEqual((counts.max() ?? 0) - (counts.min() ?? 0), 1, "\(counts)")
        }
    }

    func testTheSpreadNeverRepeatsAQuizWhileAnotherHasQuestionsLeft() {
        let items = [note(1), note(2), note(3), gap(3)].map { QuizRound.Item(question: $0, isBack: false) }
        var generator = SeededGenerator(seed: 5)
        let order = QuizRound.spread(items, using: &generator).map(\.question.quiz)
        XCTAssertEqual(order, [.nameTheNote, .hearTheGap, .nameTheNote, .nameTheNote], "the most left goes first")
    }

    func testTheSameSeedMakesTheSameRound() {
        let kept = [missed(note(1), at: 1), missed(gap(3), at: 2), missed(gap(4), at: 3)]
        XCTAssertEqual(round(Quiz.allCases, length: 20, missed: kept, seed: 99),
                       round(Quiz.allCases, length: 20, missed: kept, seed: 99))
    }
}
