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
                       missed: [MissedQuestion] = [], first: QuizQuestion? = nil, seed: UInt64) -> [QuizRound.Item] {
        var generator = SeededGenerator(seed: seed)
        return QuizRound.make(quizzes: quizzes, settings: settings ?? asksThemAll, length: length, missed: missed,
                              startingWith: first, using: &generator)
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

    func testTheSixteenPuzzlesKeepTheirNamesAndOnlyNameTheNoteIsFree() {
        XCTAssertEqual(Quiz.allCases.map(\.rawValue), ["nameTheNote", "findTheNote", "twoNotes", "triads",
                                                       "stayInPosition",
                                                       "hearTheGap", "chordTones", "chordTonesByEar", "whichChord",
                                                       "whichScale", "makeTheMode", "finishTheScale",
                                                       "chordsInTheScale",
                                                       "numbersInAKey", "fillTheGaps", "whichProgression"],
                       "a missed question is kept under these")
        XCTAssertEqual(Quiz.allCases.map(\.group), [.fretboard, .fretboard, .fretboard, .fretboard, .fretboard,
                                                    .intervals, .intervals, .intervals, .intervals, .scales, .scales,
                                                    .scales, .scales, .progressions, .progressions, .progressions])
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

    /// ADR 0417 D5: *Try these 5* asks what was missed and nothing else, each of them once, in an order of its own.
    func testTryingTheMissedAgainAsksEachOfThemOnce() {
        let missed = [note(1), note(2), note(3), gap(3), gap(4)]
        var orders = Set<[Int]>()
        for seed in UInt64(0)..<40 {
            var generator = SeededGenerator(seed: seed)
            let items = QuizRound.again(missed, using: &generator)
            let order = items.compactMap { item in missed.firstIndex(of: item.question) }
            XCTAssertEqual(order.sorted(), Array(missed.indices))
            XCTAssertEqual(items.count, missed.count)
            XCTAssertFalse(items.contains(where: \.isBack), "they all are, so none says it's from an earlier round")
            XCTAssertFalse(zip(items, items.dropFirst()).contains { $0.question.quiz == $1.question.quiz })
            orders.insert(order)
        }
        XCTAssertGreaterThan(orders.count, 5, "not always as they were missed")
        var generator = SeededGenerator(seed: 1)
        XCTAssertEqual(QuizRound.again([gap(3)], using: &generator).map(\.question), [gap(3)])
        XCTAssertEqual(QuizRound.again([], using: &generator), [])
    }

    func testTheSpreadNeverRepeatsAQuizWhileAnotherHasQuestionsLeft() {
        let items = [note(1), note(2), note(3), gap(3)].map { QuizRound.Item(question: $0, isBack: false) }
        var generator = SeededGenerator(seed: 5)
        let order = QuizRound.spread(items, using: &generator).map(\.question.quiz)
        XCTAssertEqual(order, [.nameTheNote, .hearTheGap, .nameTheNote, .nameTheNote], "the most left goes first")
    }

    /// What a player meets, spelled out here rather than by the code that keeps two of them apart: the same words are
    /// the same question to them.
    private func shown(_ question: QuizQuestion) -> String { // swiftlint:disable:this cyclomatic_complexity
        switch question {
        case .nameTheNote(let asked): "the note at \(asked.spot)"
        case .findTheNote(let asked): "\(asked.pitchClass) on \(asked.spot.map { "\($0.string)" } ?? "every string")"
        case .twoNotes(let asked):
            "\(asked.ask) \(asked.interval) of \(asked.root) at \(asked.target) from \(asked.from ?? 0)"
        case .triads(let asked): "\(asked.root) at \(asked.notes)"
        case .stayInPosition(let asked):
            "\(asked.steps.numerals) in \(asked.tonic) on \(asked.strings) from \(asked.lowest)"
        case .hearTheGap(let asked): "\(asked.interval) \(asked.direction) from \(asked.first)"
        case .chordTones(let asked), .chordTonesByEar(let asked): "\(asked.root) \(asked.quality) \(asked.ringed)"
        case .whichChord(let asked): "\(asked.root) \(asked.quality)"
        case .whichScale(let asked): "\(asked.root) \(asked.scale)"
        case .makeTheMode(let asked): "\(asked.root) \(asked.mode) in shape \(asked.position)"
        case .finishTheScale(let asked): "\(asked.root) \(asked.scale) in shape \(asked.position)"
        case .chordsInTheScale(let asked): "\(asked.place), its \(asked.asksFor)"
        case .numbersInAKey(let asked): "\(asked.numeral) in \(asked.key), its \(asked.asksFor)"
        case .fillTheGaps(let asked): "\(asked.steps) in \(asked.tonic) without \(asked.hidden)"
        case .whichProgression(let asked): "\(asked.steps) in \(asked.tonic)"
        }
    }

    /// What a question says it's about; `nil` in a puzzle where that's the answer, or that only shows it.
    private func about(_ question: QuizQuestion) -> String? {
        switch question {
        case .findTheNote(let asked): "\(asked.pitchClass)"
        case .triads(let asked): "\(asked.root) \(asked.isMinor) \(asked.inversion) on \(asked.strings)"
        case .stayInPosition(let asked): "\(asked.steps)"
        case .chordTones(let asked), .chordTonesByEar(let asked): "\(asked.root) \(asked.quality)"
        case .makeTheMode(let asked): "\(asked.mode)"
        case .finishTheScale(let asked): "\(asked.scale)"
        case .chordsInTheScale(let asked): "\(asked.numeral) in \(asked.key)"
        case .numbersInAKey(let asked): "\(asked.numeral) in \(asked.key)"
        case .fillTheGaps(let asked): "\(asked.steps)"
        default: nil
        }
    }

    private func pairs(_ items: [QuizRound.Item]) -> [(first: QuizQuestion, second: QuizQuestion)] {
        zip(items, items.dropFirst()).map { (first: $0.question, second: $1.question) }
    }

    /// ADR 0404 D3, for every puzzle: a round of one never asks the very same question twice running, nor one about the
    /// same note, chord, mode, scale or progression where it says which, with a missed one back among them or not.
    func testNoPuzzleAsksTheSameThingTwiceRunning() {
        for quiz in Quiz.allCases {
            for seed in UInt64(0)..<4 {
                let new = round([quiz], length: 20, seed: seed)
                let oneBack = round([quiz], length: 15, missed: [missed(new[0].question, at: 1)], seed: seed + 50)
                XCTAssertEqual(oneBack.filter(\.isBack).count, 1, "\(quiz)")
                for pair in pairs(new) + pairs(oneBack) {
                    XCTAssertNotEqual(shown(pair.first), shown(pair.second), "\(quiz)")
                    if let subject = about(pair.first) { XCTAssertNotEqual(subject, about(pair.second), "\(quiz)") }
                }
            }
        }
    }

    /// The same with very little to ask, so a round runs out and starts over: F and G on the D string, one interval,
    /// one kind of chord, two scales to hear, one to make or finish in its most common shape, and three chords in one.
    func testAPuzzleThatRunsOutStillAsksSomethingElseNext() {
        var little = QuizSettings()
        little.nameTheNote = NoteOptions(notes: .naturals, frets: .own, strings: [2])
        little.nameTheNote.setOwn(low: 3, high: 5)
        little.findTheNote = little.nameTheNote
        little.twoNotesIntervals = IntervalSet([12]) ?? .all
        little.twoNotesSameNote = false
        little.gapIntervals = IntervalSet([7]) ?? .all
        little.gapPlays = .ascending
        little.triadKinds = .majorOnly
        little.triadStrings = TriadStringSets([.dgb]) ?? .all
        little.stayFrom = 0
        little.chordToneKinds = ChordKinds([.sus2]) ?? .all
        little.whichScales = ScaleSet([.major, .lydian]) ?? .toHear
        little.modesToMake = ScaleSet([.dorian]) ?? .toMake
        little.scalesToFinish = ScaleSet([.minorPentatonic]) ?? .toFinish
        little.scaleChordNumbers = .oneFourFive
        little.scaleChordsAsk = ScaleChordAsks([.chord]) ?? .all
        XCTAssertEqual(little.nameTheNote.askedPlaces(on: .guitar).count, 2)
        for quiz in [Quiz.nameTheNote, .findTheNote, .twoNotes, .triads, .stayInPosition, .hearTheGap, .chordTones,
                     .whichScale, .makeTheMode, .finishTheScale, .chordsInTheScale] {
            for seed in UInt64(0)..<6 {
                let new = round([quiz], settings: little, length: 20, seed: seed)
                let kept = new.prefix(3).enumerated().map { missed($1.question, at: Double($0)) }
                let someBack = round([quiz], settings: little, length: 20, missed: kept, seed: seed + 50)
                XCTAssertEqual([new.count, someBack.count], [20, 20])
                for pair in pairs(new) + pairs(someBack) {
                    XCTAssertNotEqual(shown(pair.first), shown(pair.second), "\(quiz), seed \(seed)")
                }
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
            XCTAssertFalse(pairs(order).contains { about($0.first) == about($0.second) }, "\(seed)")
            places.formUnion(order.indices.filter { order[$0].isBack })
        }
        XCTAssertGreaterThan(places.count, 5, "anywhere in the round: \(places.sorted())")

        // Nor straight after the question the round starts with (ADR 0407 D4).
        let opening = QuizRound.Item(question: find(4, on: 4), isBack: false)
        for seed in UInt64(0)..<60 {
            var generator = SeededGenerator(seed: seed)
            let order = QuizRound.spread([back[1]] + new, after: opening, using: &generator)
            XCTAssertEqual(order.first, opening)
            XCTAssertEqual(order.count, 8)
            XCTAssertFalse(order[1].isBack, "E, and then E")
        }
    }

    func testTheSameSeedMakesTheSameRound() {
        let kept = [missed(note(1), at: 1), missed(gap(3), at: 2), missed(gap(4), at: 3)]
        XCTAssertEqual(round(Quiz.allCases, length: 20, missed: kept, seed: 99),
                       round(Quiz.allCases, length: 20, missed: kept, seed: 99))
    }
}

/// A round that starts with a question it's given, as one gone on with from the widget does.
extension QuizRoundTests {
    /// A round gone on with from the widget (ADR 0407 D4): its question comes first, the round is as long as any other,
    /// and nothing is asked twice running while there's something else to ask, however few places are picked.
    func testARoundCanStartWithAQuestionHoweverFewThereAre() {
        func places(_ low: Int, _ high: Int, on strings: Set<Int>) -> NoteOptions {
            var few = NoteOptions(notes: .naturals, frets: .own, strings: strings)
            few.setOwn(low: low, high: high)
            return few
        }
        let picked = [1: places(4, 6, on: [0]), 2: places(6, 8, on: [0]), 4: places(0, 5, on: [0]),
                      8: places(0, 5, on: [0, 1]), 10: places(0, 7, on: [0, 1])]
        for (count, options) in picked {
            XCTAssertEqual(options.askedPlaces(on: .guitar).count, count)
            var settings = QuizSettings()
            settings.nameTheNote = options
            for length in QuizRound.lengths {
                for seed in UInt64(0)..<12 {
                    let first = round([.nameTheNote], settings: settings, length: 1, seed: seed + 100)[0].question
                    let items = round([.nameTheNote], settings: settings, length: length, first: first, seed: seed)
                    XCTAssertEqual(items.count, length, "\(count) places")
                    XCTAssertEqual(items.first, .init(question: first, isBack: false))
                    let again = zip(items, items.dropFirst()).filter { $1.question.likeness(to: $0.question) > 0 }
                    XCTAssertEqual(again.count, count == 1 ? length - 1 : 0, "\(count) places, \(length) long")
                    if count >= length {
                        XCTAssertEqual(items.filter { $0.question.isTheSame(as: first) }.count, 1, "asked twice")
                    }
                }
            }
        }
    }

    /// The same for every puzzle, and in a round of several, where it's one of its own puzzle's share.
    func testARoundOfAnyPuzzlesCanStartWithAQuestion() {
        for quiz in Quiz.allCases {
            for seed in UInt64(0)..<8 {
                let first = round([quiz], length: 1, seed: seed + 100)[0].question
                for quizzes in [[quiz], [quiz, .triads, .nameTheNote], Quiz.allCases] {
                    let items = round(quizzes, length: 10, first: first, seed: seed)
                    XCTAssertEqual(items.count, 10, "\(quiz)")
                    XCTAssertEqual(items.first?.question, first)
                    let counts = Set(quizzes).map { quiz in items.filter { $0.question.quiz == quiz }.count }
                    XCTAssertLessThanOrEqual((counts.max() ?? 0) - (counts.min() ?? 0), 1, "\(quizzes): \(counts)")
                    for (item, next) in zip(items, items.dropFirst()) {
                        XCTAssertEqual(next.question.likeness(to: item.question), 0, "\(quiz): \(next.question)")
                        if counts.count > 1 { XCTAssertNotEqual(next.question.quiz, item.question.quiz) }
                    }
                }
            }
        }
    }

    /// A widget can have been drawn before the puzzle was set another way, or another instrument picked. What wouldn't be
    /// asked now isn't asked first either. What would be is asked as the widget had it, among the same answers.
    func testARoundDoesntStartWithWhatItWouldntAsk() {
        let openPosition = QuizSettings()
        let onABass = QuizQuestion.nameTheNote(NameTheNoteQuestion(spot: NeckSpot(string: 3, fret: 1),
                                                                   options: .everything, instrument: .bass))
        for (first, isAsked) in [(note(1), true), (note(2), false), (note(7), false), (onABass, false)] {
            for seed in UInt64(0)..<8 {
                let items = round([.nameTheNote], settings: openPosition, first: first, seed: seed)
                XCTAssertEqual(items.count, 15)
                XCTAssertEqual(items.first?.question == first, isAsked, "\(first)")
                XCTAssertEqual(items.contains { $0.question == first }, isAsked, "\(first)")
            }
        }
    }

    /// One missed before says so when it's the first, comes back once, and is one of the five that may: the one that has
    /// waited longest, which would have come back anyway, and one that wouldn't have yet.
    func testAMissedQuestionThatStartsTheRoundIsOneOfTheFive() {
        let kept = (1...7).map { missed(note($0), at: Double($0)) }
        for seed in UInt64(0)..<8 {
            for first in [1, 6] {
                let items = round([.nameTheNote], missed: kept, first: note(first), seed: seed)
                XCTAssertEqual(items.count, 15)
                XCTAssertEqual(items.first?.isBack, true, "it forgot it was missed before")
                XCTAssertEqual(items.filter { $0.question.isTheSame(as: note(first)) }.count, 1, "\(first) comes twice")
                let back = items.filter(\.isBack).map(\.question)
                XCTAssertEqual(back.count, 5)
                for oldest in (1...7).filter({ $0 != first }).prefix(4) {
                    XCTAssertTrue(back.contains(where: note(oldest).isTheSame(as:)), "\(oldest)")
                }
            }
            XCTAssertEqual(round([.nameTheNote], missed: kept, first: note(9), seed: seed).filter(\.isBack).count, 5)
        }
    }
}
