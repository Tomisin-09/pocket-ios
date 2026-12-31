import SwiftData
import XCTest
@testable import Pocket

/// **A timed round, played** (ADR 0435), through the round screen's own model with every moment passed in: what its clock counts,
/// what the end says, and what's kept.
@MainActor
final class QuizTimedRoundModelTests: XCTestCase {

    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    private func makeStore() throws -> ModelContext {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    /// A Name the note question on the A string; fret 3 is C.
    private func note(_ fret: Int) -> NameTheNoteQuestion {
        NameTheNoteQuestion(spot: NeckSpot(string: 4, fret: fret), options: .everything)
    }

    private func items(_ frets: [Int]) -> [QuizRound.Item] {
        frets.map { QuizRound.Item(question: .nameTheNote(note($0)), isBack: false) }
    }

    private var timed: QuizTimedRound? { timed(.nameTheNote) }

    private func timed(_ quiz: Quiz) -> QuizTimedRound? {
        QuizTimedRound(quizzes: [quiz], settings: QuizSettings(), length: 15, instrument: .guitar)
    }

    private func round(_ frets: [Int], isTimed: Bool = true) -> QuizRoundModel {
        QuizRoundModel(items: items(frets), quizzes: [.nameTheNote], settings: QuizSettings(), spelling: .sharps,
                       instrument: .guitar, timed: isTimed ? timed : nil, startedAt: start, tapPause: .none)
    }

    /// Answer what's showing at `answered`, right or not, and go on at `next`.
    private func answer(_ model: QuizRoundModel, right: Bool = true, at answered: TimeInterval, next: TimeInterval,
                        in context: ModelContext) throws {
        guard case .nameTheNote(let asked) = try XCTUnwrap(model.question) else { return XCTFail("not a note") }
        model.choose(right ? asked.pitchClass : (asked.pitchClass + 1) % 12, at: at(answered))
        model.next(in: context, at: at(next))
    }

    func testItCountsTheAnsweringAndNotTheReadingAndAMissAddsFive() throws {
        let context = try makeStore(), model = round([3, 5, 7])
        model.begin(at: at(2))
        XCTAssertEqual(model.clock?.seconds(at: at(2)), 2, "it waited for the guitar, with its question there to read")
        try answer(model, at: 4, next: 30, in: context)                     // 4 to answer, 26 to read
        XCTAssertEqual(model.clock?.seconds(at: at(33)), 7)
        try answer(model, right: false, at: 40, next: 100, in: context)     // 10, missed
        XCTAssertEqual(model.clock?.seconds(at: at(100)), 19)
        XCTAssertNil(model.time, "nothing's said before the end")
        XCTAssertNil(QuizTimeKeeper.quickest(try XCTUnwrap(timed), in: context))
        try answer(model, at: 103, next: 200, in: context)                  // 3
        XCTAssertTrue(model.progress.isOver)
        XCTAssertEqual(model.time, QuizRoundTime(seconds: 22, misses: 1, before: nil))
        XCTAssertEqual(QuizTimeKeeper.quickest(try XCTUnwrap(timed), in: context), 22)
        XCTAssertFalse(context.hasChanges, "saved with the round")
    }

    /// The end says the time the clock last showed.
    func testTheEndSaysWhatTheClockSaid() throws {
        let context = try makeStore(), model = round([3, 5])
        try answer(model, at: 4.6, next: 10, in: context)
        model.choose(note(5).pitchClass, at: at(14.7))
        let shown = model.clock?.seconds(at: at(14.7))
        XCTAssertEqual(shown, 9)
        model.next(in: context, at: at(60))
        XCTAssertEqual(model.time?.seconds, shown)
    }

    func testItWaitsWhileRedMoonIsntInFront() throws {
        let context = try makeStore(), model = round([3, 5])
        model.goesAway(at: at(3))
        XCTAssertEqual(model.clock?.seconds(at: at(500)), 3, "a phone call costs nothing")
        model.comesBack(at: at(500))
        model.choose(note(3).pitchClass, at: at(502))
        XCTAssertEqual(model.clock?.seconds(at: at(502)), 5)

        model.goesAway(at: at(510))
        model.comesBack(at: at(600))
        XCTAssertEqual(model.clock?.isRunning, false, "back on an answer, it's still being read")
        model.next(in: context, at: at(610))
        model.choose(note(5).pitchClass, at: at(611))
        model.next(in: context, at: at(612))
        XCTAssertEqual(model.time?.seconds, 6)
        model.comesBack(at: at(700))
        XCTAssertEqual(model.clock?.isRunning, false, "and at the end there's nothing left to time")
    }

    /// Locked, or a call taken, before the guitar has opened: the guitar still opens, and the clock waits until Red Moon's back.
    func testLeavingWhileTheGuitarOpensCostsNothing() {
        let model = round([3, 5])
        model.goesAway(at: at(0.1))
        model.begin(at: at(0.4), plays: false)
        XCTAssertEqual(model.clock?.isRunning, false, "it runs with nobody there")
        model.comesBack(at: at(90))
        XCTAssertEqual(model.clock?.seconds(at: at(90)), 0)
        model.choose(note(3).pitchClass, at: at(92))
        XCTAssertEqual(model.clock?.seconds(at: at(92)), 2)
    }

    /// With the plan gone, another round of a mix is only its free puzzle's. That isn't the mix, and its time would never be beaten.
    func testAnotherRoundWithoutAllOfAMixsPuzzlesIsntTimed() throws {
        let context = try makeStore(), quizzes: [Quiz] = [.nameTheNote, .chordTones]
        var generator = SeededGenerator(seed: 7)
        func items(of quizzes: [Quiz]) -> [QuizRound.Item] {
            QuizRound.make(quizzes: quizzes, settings: QuizSettings(), length: 10, missed: [], on: .guitar,
                           using: &generator)
        }
        let mix = QuizTimedRound(quizzes: quizzes, settings: QuizSettings(), length: 10, instrument: .guitar)
        let model = QuizRoundModel(items: items(of: quizzes), quizzes: quizzes, settings: QuizSettings(),
                                   spelling: .sharps, instrument: .guitar, timed: mix, startedAt: start,
                                   tapPause: .none)
        XCTAssertNotNil(model.clock)
        model.restart(with: items(of: quizzes), at: start)
        XCTAssertNotNil(model.clock)
        model.restart(with: items(of: [.nameTheNote]), at: start)
        XCTAssertNil(model.clock)
        for second in 1...10 { try answer(model, at: TimeInterval(second), next: TimeInterval(second), in: context) }
        XCTAssertTrue(model.progress.isOver)
        XCTAssertNil(model.time)
        XCTAssertTrue(try context.fetch(FetchDescriptor<QuizBestTime>()).isEmpty)
    }

    func testTheEndSaysWhetherItBeatTheQuickest() throws {
        let context = try makeStore(), model = round([3])
        try answer(model, at: 20, next: 30, in: context)
        XCTAssertEqual(model.time, QuizRoundTime(seconds: 20, misses: 0, before: nil))

        for (seconds, before, isQuickest) in [(25, 20, false), (12, 20, true), (12, 12, false)] {
            model.restart(with: items([5]), at: start)
            XCTAssertNil(model.time, "the last round's time has gone")
            try answer(model, at: TimeInterval(seconds), next: 30, in: context)
            XCTAssertEqual(model.time, QuizRoundTime(seconds: seconds, misses: 0, before: before))
            XCTAssertEqual(model.time?.isQuickest, isQuickest)
        }
        XCTAssertEqual(try context.fetch(FetchDescriptor<QuizBestTime>()).map(\.seconds), [12])
    }

    /// *Try these 4* is a different round every time, so there's nothing for it to be quicker than.
    func testTryingTheMissedAgainIsntTimed() throws {
        let context = try makeStore(), model = round([3, 5])
        try answer(model, right: false, at: 20, next: 30, in: context)
        try answer(model, at: 32, next: 40, in: context)
        XCTAssertEqual(model.time?.seconds, 27)
        model.tryMissed(at: at(50))
        XCTAssertNil(model.clock)
        try answer(model, at: 51, next: 52, in: context)
        XCTAssertTrue(model.progress.isOver)
        XCTAssertNil(model.time)
        XCTAssertEqual(QuizTimeKeeper.quickest(try XCTUnwrap(timed), in: context), 27,
                       "one second would have beaten it")

        model.restart(with: items([7]), at: at(100))
        XCTAssertNotNil(model.clock, "another round is timed again")
    }

    func testARoundLeftEarlyKeepsNoTime() throws {
        let context = try makeStore(), model = round([3, 5, 7])
        try answer(model, at: 1, next: 2, in: context)
        try answer(model, at: 3, next: 4, in: context)
        model.goesAway(at: at(5))
        XCTAssertTrue(try context.fetch(FetchDescriptor<QuizBestTime>()).isEmpty)
    }

    func testOneThatIsntTimedHasNoClockAndKeepsNone() throws {
        let context = try makeStore(), model = round([3], isTimed: false)
        XCTAssertNil(model.clock)
        model.goesAway(at: at(1))
        model.comesBack(at: at(2))
        XCTAssertNil(model.clock)
        try answer(model, right: false, at: 3, next: 4, in: context)
        XCTAssertNil(model.time)
        XCTAssertTrue(try context.fetch(FetchDescriptor<QuizBestTime>()).isEmpty)
    }

    /// Wrong taps on the way are one miss, and so is *Show the rest*: five seconds, once.
    func testAMissAddsFiveOnceHoweverManyTapsItTook() {
        // Every G on the two lowest strings, up to fret 12.
        var options = NoteOptions(notes: .all, frets: .whole, strings: [0, 1])
        options.asksFor = .everyPlace
        let question = FindTheNoteQuestion(pitchClass: 7, spot: nil, options: options)
        for givesUp in [false, true] {
            let model = QuizRoundModel(items: [.init(question: .findTheNote(question), isBack: false)],
                                       quizzes: [.findTheNote], settings: QuizSettings(), spelling: .sharps,
                                       instrument: .guitar, timed: timed(.findTheNote), startedAt: start,
                                       tapPause: .none)
            [1, 2, 4].forEach { model.tap(NeckSpot(string: 5, fret: $0)) }
            XCTAssertEqual(model.strays.count, 3)
            XCTAssertEqual(model.clock?.misses, 0, "not until it's answered")
            if givesUp { model.showTheRest() } else { question.places.forEach { model.tap($0) } }
            XCTAssertTrue(model.isAnswered)
            XCTAssertFalse(model.wasRight)
            XCTAssertEqual(model.clock?.misses, 1, givesUp ? "Show the rest" : "every place, after three wrong taps")
            XCTAssertEqual(model.clock?.isRunning, false)
        }
    }
}
