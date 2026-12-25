import XCTest
@testable import Pocket

/// A round (ADR 0378 D3, D5, D9): the ticked quizzes mixed, each an even share, no quiz twice running, and up
/// to five missed questions back inside their quizzes' shares.
final class QuizRoundTests: XCTestCase {

    /// Settings that would ask every missed question here.
    private var asksThemAll: QuizSettings {
        var settings = QuizSettings()
        settings.nameTheNote = .everything
        settings.gapIntervals = .all
        settings.gapPlays = .ascending
        return settings
    }

    private func round(_ quizzes: [Quiz], settings: QuizSettings? = nil, length: Int = 15,
                       missed: [MissedQuestion] = [], seed: UInt64) -> [QuizRound.Item] {
        var generator = SeededGenerator(seed: seed)
        return QuizRound.make(quizzes: quizzes, settings: settings ?? asksThemAll, length: length, missed: missed,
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

    func testTheFourteenPuzzlesKeepTheirNamesAndOnlyNameTheNoteIsFree() {
        XCTAssertEqual(Quiz.allCases.map(\.rawValue), ["nameTheNote", "findTheNote", "twoNotes", "triads",
                                                       "hearTheGap", "chordTones", "chordTonesByEar", "whichChord",
                                                       "whichScale", "makeTheMode", "finishTheScale",
                                                       "numbersInAKey", "fillTheGaps", "whichProgression"],
                       "a missed question is kept under these")
        XCTAssertEqual(Quiz.allCases.map(\.group), [.fretboard, .fretboard, .fretboard, .fretboard, .intervals,
                                                    .intervals, .intervals, .intervals, .scales, .scales, .scales,
                                                    .progressions, .progressions, .progressions])
        XCTAssertEqual(Quiz.allCases.filter(\.isFree), [.nameTheNote], "the scales are on the plan too (ADR 0404 D6)")
        XCTAssertEqual(Quiz.allCases.filter(\.playsWhenAsked),
                       [.hearTheGap, .chordTonesByEar, .whichChord, .whichScale, .fillTheGaps, .whichProgression])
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
            XCTAssertTrue(back.contains(where: question.isTheSame(as:)), "\(question)")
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
            XCTAssertTrue(items.contains { $0.isBack && $0.question.isTheSame(as: gap(7)) })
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

    /// ADR 0404 D3, for every puzzle: a round of one never asks the same note, interval, chord, scale or progression
    /// twice running, nor does one with a missed question back among the new ones.
    func testNoPuzzleAsksTheSameThingTwiceRunning() {
        for quiz in Quiz.allCases {
            for seed in UInt64(0)..<4 {
                let new = round([quiz], length: 20, seed: seed)
                let oneBack = round([quiz], length: 15, missed: [missed(new[0].question, at: 1)], seed: seed + 50)
                XCTAssertEqual(oneBack.filter(\.isBack).count, 1, "\(quiz)")
                for items in [new, oneBack] {
                    let again = zip(items, items.dropFirst()).filter { $1.question.repeats($0.question) }
                    XCTAssertTrue(again.isEmpty, "\(quiz): \(again.map(\.1.question))")
                }
            }
        }
    }

    /// The same with very little to ask, so a round runs out and starts over: F and G on the D string, two scales,
    /// and the sus2 chords alone.
    func testAPuzzleThatRunsOutStillAsksSomethingElseNext() {
        var little = QuizSettings()
        little.nameTheNote = NoteOptions(notes: .naturals, frets: .own, strings: [2])
        little.nameTheNote.setOwn(low: 3, high: 5)
        little.findTheNote = little.nameTheNote
        little.findTheNote.asksFor = .both
        little.gapIntervals = IntervalSet([4, 7]) ?? .all
        little.chordToneKinds = ChordKinds([.sus2]) ?? .all
        little.whichScales = ScaleSet([.major, .lydian]) ?? .toHear
        little.modesToMake = ScaleSet([.dorian, .lydian]) ?? .toMake
        little.scalesToFinish = ScaleSet([.major, .minorPentatonic]) ?? .toFinish
        XCTAssertEqual(little.nameTheNote.askedPlaces(on: .guitar).count, 2)
        for quiz in [Quiz.nameTheNote, .findTheNote, .hearTheGap, .chordTones, .whichScale, .makeTheMode,
                     .finishTheScale] {
            for seed in UInt64(0)..<4 {
                let items = round([quiz], settings: little, length: 20, seed: seed)
                XCTAssertEqual(items.count, 20)
                XCTAssertFalse(zip(items, items.dropFirst()).contains { $1.question.repeats($0.question) }, "\(quiz)")
            }
        }
    }

    /// The new questions keep the order they were made in. A missed one lands anywhere among them but beside one it
    /// would repeat: a C between Cs and Ds has only the end after the last D, or a place by the E.
    func testAMissedQuestionIsDroppedInAwayFromOneItWouldRepeat() {
        func find(_ pitchClass: Int, on string: Int) -> QuizQuestion {
            .findTheNote(FindTheNoteQuestion(pitchClass: pitchClass, spot: NeckSpot(string: string, fret: 3),
                                             options: .everything))
        }
        let new = [0, 2, 0, 2, 0, 2].map { QuizRound.Item(question: find($0, on: 4), isBack: false) }
        let back = [find(0, on: 1), find(4, on: 2)].map { QuizRound.Item(question: $0, isBack: true) }
        var places = Set<Int>()
        for seed in UInt64(0)..<60 {
            var generator = SeededGenerator(seed: seed)
            let order = QuizRound.spread(back + new, using: &generator)
            XCTAssertEqual(order.filter { !$0.isBack }, new, "in the order they were made")
            XCTAssertEqual(order.filter(\.isBack).count, 2)
            XCTAssertFalse(zip(order, order.dropFirst()).contains { $1.question.repeats($0.question) }, "\(seed)")
            places.formUnion(order.indices.filter { order[$0].isBack })
        }
        XCTAssertGreaterThan(places.count, 5, "anywhere in the round: \(places.sorted())")
    }

    func testTheSameSeedMakesTheSameRound() {
        let kept = [missed(note(1), at: 1), missed(gap(3), at: 2), missed(gap(4), at: 3)]
        XCTAssertEqual(round(Quiz.allCases, length: 20, missed: kept, seed: 99),
                       round(Quiz.allCases, length: 20, missed: kept, seed: 99))
    }
}
