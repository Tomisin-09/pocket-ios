import XCTest
@testable import Pocket

/// Quick look's rules (ADR 0439): the stages of a look, which questions get one, and how the setting is kept.
final class QuizLookTests: XCTestCase {

    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)

    func testALookGoesFromShowItToABareNeck() {
        var looking = QuizLooking(.oneSecond)
        XCTAssertFalse(looking.canAnswer, "nothing has shown")
        looking.start()
        XCTAssertEqual(looking.stage, .looking)
        XCTAssertTrue(looking.canAnswer)
        looking.start()
        XCTAssertEqual(looking.looks, 1, "a second tap during a look isn't another")
        looking.hide()
        XCTAssertEqual(looking.stage, .looking, "covered first")
        looking.cover()
        looking.hide()
        XCTAssertEqual(looking.stage, .hidden)
        XCTAssertFalse(looking.lookedAgain)
        looking.start()
        XCTAssertTrue(looking.lookedAgain)
    }

    func testALookCutShortIsntCounted() {
        var looking = QuizLooking(.twoSeconds)
        looking.start()
        looking.interrupt()
        XCTAssertEqual(looking, QuizLooking(.twoSeconds), "the first is there to take again")
        looking.start()
        looking.cover()
        looking.interrupt()
        XCTAssertEqual(looking.stage, .hidden, "it had been seen")
        looking.start()
        looking.interrupt()
        XCTAssertEqual(looking.stage, .hidden)
        XCTAssertFalse(looking.lookedAgain)
    }

    func testOnlyAQuestionWhoseNotesAreAskedAboutGetsOne() {
        var settings = QuizSettings()
        for quiz in Quiz.allCases { settings.looks[quiz] = .oneSecond }
        var generator = SeededGenerator(seed: 5)
        var found = (looks: 0, none: 0)
        for quiz in Quiz.allCases {
            for item in QuizRound.make(quizzes: [quiz], settings: settings, length: 20, missed: [], using: &generator) {
                let expected = switch item.question {
                case .nameTheNote, .chordTones: true
                case .twoNotes(let asked): asked.ask == .whichInterval
                case .triads(let asked): asked.asksFor == .name
                default: false
                }
                XCTAssertEqual(settings.look(for: item.question) != nil, expected, "\(item.question)")
                if expected { found.looks += 1 } else { found.none += 1 }
                XCTAssertNil(QuizSettings().look(for: item.question), "off to start")
            }
        }
        XCTAssertGreaterThan(found.looks, 40)
        XCTAssertGreaterThan(found.none, 40)
    }

    // MARK: - Kept

    func testOffKeepsNothingSoOlderSettingsReadAsOff() throws {
        let kept = try JSONEncoder().encode(QuizSettings())
        let fields = try XCTUnwrap(JSONSerialization.jsonObject(with: kept) as? [String: Any])
        XCTAssertNil(fields["looks"])
        XCTAssertEqual(try JSONDecoder().decode(QuizSettings.self, from: kept), QuizSettings())
    }

    func testEachPuzzlesIsReadBackAndWhatThisBuildDoesntKnowIsLeftOut() throws {
        var settings = QuizSettings()
        settings.looks[.triads] = .halfSecond
        settings.looks[.nameTheNote] = .twoSeconds
        let kept = try JSONEncoder().encode(settings)
        XCTAssertEqual(try JSONDecoder().decode(QuizSettings.self, from: kept), settings)
        let looks = #"{"triads":"halfSecond","chordTones":"tenSeconds","whichScale":"oneSecond","new":"x"}"#
        let later = Data((#"{"looks":"# + looks + "}").utf8)
        let read = try JSONDecoder().decode(QuizSettings.self, from: later)
        var expected = QuizLooks()
        expected[.triads] = .halfSecond
        XCTAssertEqual(read.looks, expected)
    }

    // MARK: - A timed round

    func testEachLengthHasItsOwnQuickestTime() throws {
        func round(_ look: QuizLook?, asks: TriadsAsk = .both) throws -> QuizTimedRound {
            var settings = QuizSettings()
            settings.triadsAsk = asks
            settings.looks[.triads] = look
            return try XCTUnwrap(QuizTimedRound(quizzes: [.triads], settings: settings, length: 15,
                                                instrument: .guitar))
        }
        let rounds = try ([nil] + QuizLook.allCases.map(Optional.some)).map { try round($0) }
        for (one, first) in rounds.enumerated() {
            XCTAssertEqual(first.withoutLooks, rounds[0])
            for (other, second) in rounds.enumerated() where one != other { XCTAssertNotEqual(first, second) }
            XCTAssertEqual(try JSONDecoder().decode(QuizTimedRound.self, from: JSONEncoder().encode(first)), first)
        }
        XCTAssertEqual(try round(.oneSecond, asks: .find), try round(nil, asks: .find), "it has nothing to show")
    }

    // MARK: - Answers

    func testRightAfterAnotherLookCountsAndComesBack() {
        let question = QuizQuestion.nameTheNote(.init(spot: NeckSpot(string: 4, fret: 3), options: .everything))
        var progress = QuizRoundProgress(items: [.init(question: question, isBack: false)], startedAt: start)
        progress.answer(right: true, at: start, lookedAgain: true)
        progress.next(at: start)
        XCTAssertEqual([progress.right, progress.answered, progress.lookedAgain, progress.slow], [1, 1, 1, 0])
        XCTAssertTrue(progress.isAllRight)
        XCTAssertEqual(MissedQuestions.after(progress.outcomes, at: start, kept: []).map(\.question), [question])
    }

    func testWrongAfterAnotherLookIsMissed() {
        let question = QuizQuestion.nameTheNote(.init(spot: NeckSpot(string: 4, fret: 3), options: .everything))
        var progress = QuizRoundProgress(items: [.init(question: question, isBack: false)], startedAt: start)
        progress.answer(right: false, at: start, lookedAgain: true)
        XCTAssertEqual(progress.currentAnswer, .missed)
    }

    // MARK: - Words

    func testTheRowAndTheSheetSayIt() {
        var settings = QuizSettings()
        XCTAssertFalse(QuizCopy.value(of: .chordTones, in: settings).contains("look"))
        for quiz in QuizLooks.quizzes { settings.looks[quiz] = .oneSecond }
        for quiz in QuizLooks.quizzes {
            XCTAssertTrue(QuizCopy.value(of: quiz, in: settings).hasSuffix(", 1-\u{2060}second look"), "\(quiz)")
        }
        XCTAssertEqual(QuizCopy.lookLine(.triads, in: settings),
                       "The shape shows for a second, then you answer from memory. Only when you're naming it.")
        XCTAssertEqual(QuizCopy.lookLine(.twoNotes, in: settings),
                       "The notes show for a second, then you answer from memory. Only when it asks which interval.")
        settings.triadsAsk = .find
        XCTAssertFalse(QuizCopy.value(of: .triads, in: settings).contains("look"))
        XCTAssertEqual(QuizCopy.lookLine(.triads, in: settings), "Finding a triad has no shape to show.")
    }
}
