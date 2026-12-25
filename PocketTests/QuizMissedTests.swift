import XCTest
@testable import Pocket

/// What a quiz keeps (ADR 0378 D5): each missed question, enough to ask it again, and when it was missed.
/// Never a score.
final class QuizMissedTests: XCTestCase {

    private func note(_ fret: Int, string: Int = 5) -> QuizQuestion {
        .nameTheNote(NameTheNoteQuestion(spot: NeckSpot(string: string, fret: fret), options: .everything))
    }

    private func gap(_ interval: Int) -> QuizQuestion {
        .hearTheGap(GapQuestion(interval: interval, direction: .ascending, first: 45, choices: [3, 4, 7, 12]))
    }

    private func at(_ seconds: TimeInterval) -> Date { Date(timeIntervalSinceReferenceDate: seconds) }

    private func kept(_ question: QuizQuestion, _ seconds: TimeInterval) -> MissedQuestion {
        MissedQuestion(question: question, missed: at(seconds))
    }

    private func outcome(_ question: QuizQuestion, _ wasRight: Bool?) -> MissedQuestions.Outcome {
        MissedQuestions.Outcome(question: question, wasRight: wasRight)
    }

    /// Settings that would ask every question here, so only the shares and the waiting decide.
    private var asksThemAll: QuizSettings {
        var settings = QuizSettings()
        settings.nameTheNote = .everything
        settings.gapIntervals = .all
        settings.gapPlays = .ascending
        return settings
    }

    private func back(_ missed: [MissedQuestion], within shares: [Quiz: Int]) -> [QuizQuestion] {
        var generator = SeededGenerator(seed: 29)
        return MissedQuestions.comingBack(from: missed, within: shares, settings: asksThemAll, using: &generator)
    }

    /// Whether they're these questions, in this order, whatever each is offered among.
    private func assertSame(_ got: [QuizQuestion], _ expected: [QuizQuestion], _ message: String = "",
                            file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(got.count, expected.count, message, file: file, line: line)
        XCTAssertTrue(zip(got, expected).allSatisfy { $0.isTheSame(as: $1) }, "\(message): \(got)", file: file,
                      line: line)
    }

    func testAQuestionAnsweredRightGoesAndOneMissedIsKeptAsMissedThen() {
        let after = MissedQuestions.after([outcome(note(1), true), outcome(note(2), false), outcome(note(3), false),
                                           outcome(note(4), true)],
                                          at: at(100), kept: [kept(note(1), 10), kept(note(2), 20)])
        XCTAssertEqual(after.count, 2)
        XCTAssertFalse(after.contains { $0.question == note(1) }, "answered right, so gone")
        XCTAssertEqual(after.filter { $0.question == note(2) }.map(\.missed), [at(100)], "missed again: once, now")
        XCTAssertEqual(after.filter { $0.question == note(3) }.map(\.missed), [at(100)], "newly missed: kept")
        XCTAssertFalse(after.contains { $0.question == note(4) }, "right the first time: never kept")
    }

    /// The end's list says a missed question comes back, and it's shown with the round, so it does: right later in the same
    /// round doesn't take it away again. Asked twice and missed twice, it's kept once.
    func testOneMissedAndThenRightInTheSameRoundStillComesBack() {
        let twice = [outcome(note(1), false), outcome(note(2), true), outcome(note(1), true)]
        XCTAssertEqual(MissedQuestions.after(twice, at: at(100), kept: []), [kept(note(1), 100)])
        XCTAssertEqual(MissedQuestions.after(twice.reversed(), at: at(100), kept: [kept(note(1), 10)]),
                       [kept(note(1), 100)], "whichever came first")
        let slow = MissedQuestions.Outcome(question: note(3), wasRight: true, wasSlow: true)
        XCTAssertEqual(MissedQuestions.after([slow, outcome(note(3), true)], at: at(100), kept: []),
                       [kept(note(3), 100)])
        XCTAssertEqual(MissedQuestions.after([outcome(note(1), false), outcome(note(1), false)], at: at(100), kept: []),
                       [kept(note(1), 100)])
    }

    func testNothingToGetRightLeavesWhatsKeptAsItWas() {
        let before = [kept(gap(7), 10)]
        XCTAssertEqual(MissedQuestions.after([outcome(gap(7), nil)], at: at(100), kept: before), before)
        XCTAssertEqual(MissedQuestions.after([outcome(gap(5), nil)], at: at(100), kept: before), before)
    }

    func testEachQuizKeepsItsFiftyNewest() {
        let notes = (0..<60).map { kept(note($0 % 13, string: $0 / 13), Double($0)) }
        let gaps = [kept(gap(3), -5)]
        let after = MissedQuestions.after([], at: at(100), kept: gaps + notes)
        let keptNotes = after.filter { $0.question.quiz == .nameTheNote }
        XCTAssertEqual(MissedQuestions.keptPerQuiz, 50)
        XCTAssertEqual(keptNotes.count, 50)
        XCTAssertEqual(Set(keptNotes.map(\.missed)), Set((10..<60).map { at(Double($0)) }), "the 50 newest")
        XCTAssertTrue(after.contains(gaps[0]), "another quiz's count apart")
        let oneMore = MissedQuestions.after([outcome(gap(12), false)], at: at(100), kept: after)
        XCTAssertEqual(oneMore.count, 52)
    }

    func testARoundBringsBackItsQuizzesOldestFirstUpToFiveWithinEachShare() {
        let missed = [kept(note(1), 50), kept(gap(3), 10), kept(note(2), 20), kept(gap(4), 30), kept(note(3), 40),
                      kept(gap(5), 60), kept(note(4), 70)]
        assertSame(back(missed, within: [.nameTheNote: 8, .hearTheGap: 7]),
                   [gap(3), note(2), gap(4), note(3), note(1)])
        assertSame(back(missed, within: [.nameTheNote: 15]), [note(2), note(3), note(1), note(4)],
                   "the round's quizzes only")
        assertSame(back(missed, within: [.nameTheNote: 2, .hearTheGap: 13]),
                   [gap(3), note(2), gap(4), note(3), gap(5)], "no more of a quiz's than its share")
        XCTAssertEqual(back(missed, within: [:]), [])
        let sameTime = [kept(note(5), 5), kept(note(6), 5)]
        assertSame(back(sameTime, within: [.nameTheNote: 15]), [note(5), note(6)])
        assertSame(back(sameTime + sameTime, within: [.nameTheNote: 15]), [note(5), note(6)],
                   "a question comes back once")
    }

    func testEveryKindOfQuestionIsKeptAndReadBackAsItWas() throws {
        var generator = SeededGenerator(seed: 30)
        var asked = QuizAsked()
        let questions = (0..<10).flatMap { _ in
            Quiz.allCases.map { quiz in
                let question = QuizMaker.question(for: quiz, settings: QuizSettings(), asked: asked, using: &generator)
                asked.record(question)
                return question
            }
        }
        XCTAssertEqual(Array(questions.map(\.quiz).prefix(Quiz.allCases.count)), Quiz.allCases)
        let before = questions.enumerated().map { kept($1, Double($0)) }
        let read = try JSONDecoder().decode([MissedQuestion].self, from: JSONEncoder().encode(before))
        XCTAssertEqual(read, before)
        XCTAssertEqual(read.map(\.question.sound), before.map(\.question.sound), "it's asked again as it was")
    }

    func testAKeptQuestionReadsAsItsQuizAndItsQuestion() throws {
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(gap(7))) as? [String: Any])
        XCTAssertEqual(object["quiz"] as? String, "hearTheGap")
        let question = try XCTUnwrap(object["question"] as? [String: Any])
        XCTAssertEqual(question["interval"] as? Int, 7)
        XCTAssertEqual(question["direction"] as? String, "ascending")
    }

    func testAQuizOrChordTypeItDoesntKnowIsAnErrorNotAGuess() throws {
        let unknownQuiz = Data(#"{"quiz":"nameTheChord","question":{}}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(QuizQuestion.self, from: unknownQuiz))
        let unknownType = Data(#"{"root":0,"quality":"hexachord","frets":[0,1,0,2,3,null],"ringed":3}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(ChordToneQuestion.self, from: unknownType))
        let known = Data(#"{"root":0,"quality":"major","frets":[0,1,0,2,3,null],"ringed":3}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(ChordToneQuestion.self, from: known),
                       ChordToneQuestion(root: 0, quality: .major, frets: [0, 1, 0, 2, 3, nil], ringed: 3))
    }
}
