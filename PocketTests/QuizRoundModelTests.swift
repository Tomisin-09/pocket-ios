import SwiftData
import XCTest
@testable import Pocket

/// **What a round leaves behind** (ADR 0378 D5, D10), driven through the round screen's own model: a round
/// that reaches its end logs its time, at most a minute a question, and keeps what was missed; one left
/// early logs nothing and keeps nothing. Nothing plays here: the guitar is never opened.
@MainActor
final class QuizRoundModelTests: XCTestCase {

    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(for: PracticeRun.self, MissedQuizQuestion.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    private func question(_ fret: Int) -> NameTheNoteQuestion {
        NameTheNoteQuestion(spot: NeckSpot(string: 4, fret: fret), options: .everything)
    }

    private func round(_ frets: [Int], at date: Date) -> QuizRoundModel {
        QuizRoundModel(items: frets.map { QuizRound.Item(question: .nameTheNote(question($0)), isBack: false) },
                       quizzes: [.nameTheNote], settings: QuizSettings(), spelling: .sharps,
                       instrument: .guitar, startedAt: date, tapPause: .none)
    }

    /// Answer the question showing, right or not, and move on at `seconds` past `start`.
    private func answer(_ model: QuizRoundModel, right: Bool, movingOnAt seconds: TimeInterval,
                        in context: ModelContext) throws {
        guard case .nameTheNote(let asked) = try XCTUnwrap(model.question) else {
            return XCTFail("not a Name the note question")
        }
        model.choose(right ? asked.pitchClass : (asked.pitchClass + 1) % 12)
        XCTAssertTrue(model.isAnswered)
        XCTAssertEqual(model.wasRight, right)
        model.next(in: context, at: start.addingTimeInterval(seconds))
    }

    private func runs(_ context: ModelContext) throws -> [PracticeRun] {
        try context.fetch(FetchDescriptor<PracticeRun>())
    }

    func testAFinishedRoundLogsItsTimeAMinuteAQuestionAtMostAndKeepsWhatWasMissed() throws {
        let context = try makeContext()
        let model = round([3, 5, 7], at: start)
        try answer(model, right: true, movingOnAt: 20, in: context)
        try answer(model, right: false, movingOnAt: 200, in: context)
        XCTAssertTrue(try runs(context).isEmpty, "nothing is logged before the end")
        try answer(model, right: true, movingOnAt: 230, in: context)

        XCTAssertTrue(model.progress.isOver)
        let run = try XCTUnwrap(try runs(context).first)
        XCTAssertEqual(try runs(context).count, 1)
        XCTAssertEqual(run.kind, .quiz)
        XCTAssertEqual(run.startedAt, start)
        XCTAssertEqual(run.durationSeconds, 20 + 60 + 30, accuracy: 0.001,
                       "the second question's three minutes count as one")
        XCTAssertNil(run.unitUID, "a list round is nobody's unit, so it counts under Free play")
        XCTAssertEqual(MissedQuizKeeper.kept(in: context).map(\.question), [.nameTheNote(question(5))])

        model.next(in: context, at: start.addingTimeInterval(300))
        XCTAssertEqual(try runs(context).count, 1, "the end is logged once")
    }

    func testARoundLeftEarlyLogsNothingAndKeepsNothing() throws {
        let context = try makeContext()
        let model = round([3, 5, 7], at: start)
        try answer(model, right: false, movingOnAt: 20, in: context)
        try answer(model, right: false, movingOnAt: 40, in: context)
        model.guitar.close()

        XCTAssertFalse(model.progress.isOver)
        XCTAssertTrue(try runs(context).isEmpty)
        XCTAssertTrue(MissedQuizKeeper.kept(in: context).isEmpty, "two missed, but the round never ended")
    }

    /// Fifteen puzzles don't fit in ten questions, and the end says how many came up.
    func testTheEndCountsThePuzzlesThatCameUp() {
        let model = QuizRoundModel(items: [QuizRound.Item(question: .nameTheNote(question(3)), isBack: false)],
                                   quizzes: [.nameTheNote, .triads], settings: QuizSettings(), spelling: .sharps,
                                   instrument: .guitar, startedAt: start, tapPause: .none)
        XCTAssertEqual(model.askedQuizzes, [.nameTheNote])
        XCTAssertEqual(model.quizzes, [.nameTheNote, .triads], "another round still asks from both")
    }

    func testAnotherRoundLogsAgain() throws {
        let context = try makeContext()
        let model = round([3], at: start)
        try answer(model, right: true, movingOnAt: 40, in: context)
        XCTAssertEqual(try runs(context).count, 1)

        model.restart(with: [QuizRound.Item(question: .nameTheNote(question(8)), isBack: false)],
                      at: start.addingTimeInterval(100))
        XCTAssertFalse(model.progress.isOver)
        try answer(model, right: true, movingOnAt: 145, in: context)
        XCTAssertEqual(try runs(context).map(\.durationSeconds).sorted(), [40, 45])
    }

    // MARK: - Trying the missed again (ADR 0417 D5)

    func testTheMissedAreTriedAgainAndGettingOneRightStraightAwayDoesntStopItComingBack() throws {
        let context = try makeContext()
        let model = round([3, 5, 7], at: start)
        try answer(model, right: false, movingOnAt: 10, in: context)
        model.tryMissed()
        XCTAssertEqual(model.progress.items.count, 3, "not before the end")
        try answer(model, right: true, movingOnAt: 20, in: context)
        try answer(model, right: false, movingOnAt: 30, in: context)
        XCTAssertFalse(model.isRetry)

        model.tryMissed(at: start.addingTimeInterval(100))
        XCTAssertTrue(model.isRetry)
        XCTAssertFalse(model.progress.isOver)
        XCTAssertFalse(model.isAnswered)
        let asked = model.progress.items.map(\.question)
        XCTAssertEqual(asked.count, 2)
        for fret in [3, 7] { XCTAssertTrue(asked.contains(.nameTheNote(question(fret))), "\(fret)") }
        try answer(model, right: true, movingOnAt: 110, in: context)
        try answer(model, right: true, movingOnAt: 120, in: context)
        XCTAssertTrue(model.progress.missed.isEmpty)
        XCTAssertEqual(try runs(context).map(\.durationSeconds).sorted(), [20, 30], "it's logged, as any round is")
        XCTAssertEqual(MissedQuizKeeper.kept(in: context).count, 2, "both are still to come back")

        model.tryMissed(at: start.addingTimeInterval(130))
        XCTAssertTrue(model.progress.isOver, "none was missed, so there's nothing to try")

        model.restart(with: [QuizRound.Item(question: .nameTheNote(question(3)), isBack: true)],
                      at: start.addingTimeInterval(200))
        XCTAssertFalse(model.isRetry)
        try answer(model, right: true, movingOnAt: 210, in: context)
        XCTAssertEqual(MissedQuizKeeper.kept(in: context).map(\.question), [.nameTheNote(question(7))],
                       "right in a later round, it's done")
    }

    func testOneMissedAgainIsKeptAsMissedThen() throws {
        let context = try makeContext()
        let model = round([3], at: start)
        try answer(model, right: false, movingOnAt: 10, in: context)
        model.tryMissed(at: start.addingTimeInterval(100))
        try answer(model, right: false, movingOnAt: 110, in: context)
        let kept = MissedQuizKeeper.kept(in: context)
        XCTAssertEqual(kept.map(\.question), [.nameTheNote(question(3))], "once, not twice")
        XCTAssertEqual(kept.map(\.missed), [start.addingTimeInterval(110)])
        XCTAssertEqual(model.progress.missed.count, 1, "and it can be tried again from here")
    }

    // MARK: - Comparing by ear (ADR 0417 D4)

    /// Whether a tap plays something, from the guitar's own count of what it was asked to play.
    private func plays(_ model: QuizRoundModel, _ tap: () -> Void) -> Bool {
        let before = model.guitar.play(.note(NeckSpot(string: 0, fret: 0)))
        tap()
        return model.guitar.play(.note(NeckSpot(string: 0, fret: 0))) > before + 1
    }

    func testHearTheGapsIntervalsPlayOnceItsAnsweredAndTheAnswerStays() {
        let gap = GapQuestion(interval: 7, direction: .ascending, first: 45, choices: [3, 4, 7, 12])
        let model = QuizRoundModel(items: [QuizRound.Item(question: .hearTheGap(gap), isBack: false)],
                                   quizzes: [.hearTheGap], settings: QuizSettings(), spelling: .sharps,
                                   instrument: .guitar, startedAt: start, tapPause: .none)
        model.choose(4)
        XCTAssertTrue(model.isAnswered)
        XCTAssertFalse(model.wasRight)
        for interval in gap.choices {
            XCTAssertTrue(plays(model) { model.choose(interval) }, "\(interval)")
        }
        XCTAssertEqual(model.pick, 4, "answered once")
        XCTAssertFalse(model.wasRight)
    }

    func testANotesNameDoesNothingMoreOnceItsAnswered() {
        let model = round([3], at: start)
        model.choose(question(3).pitchClass)
        XCTAssertTrue(model.wasRight)
        XCTAssertFalse(plays(model) { model.choose((question(3).pitchClass + 1) % 12) })
        XCTAssertTrue(model.wasRight)
    }

    // MARK: - A guide over an answer (ADR 0418 D2)

    /// A guide opening over a progression quiets it: no chord stays lit, and none lights for what was stopped.
    func testAGuideOpeningLeavesNoChordLit() async throws {
        let model = round([3], at: start), note = GuitarPhrase.note(NeckSpot(string: 0, fret: 0))
        func playChords() -> QuizGuitar.Heard {
            let before = model.guitar.play(note)
            model.play(note, chords: [0, 1, 2])
            return QuizGuitar.Heard(play: before + 1, startsAt: .now)
        }
        model.light(from: playChords())
        for _ in 0..<200 where model.lit == nil { try await Task.sleep(for: .milliseconds(5)) }
        XCTAssertEqual(model.lit, 0)
        model.hush()
        XCTAssertNil(model.lit)
        try await Task.sleep(for: .seconds(GuitarPhrase.chordSeconds + 0.2))
        XCTAssertNil(model.lit, "the second chord lit under the guide")

        let stopped = playChords()
        model.hush()
        model.light(from: stopped)
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertNil(model.lit, "it lit for what had been stopped")
    }

    // MARK: - A saved exercise's round (ADR 0380 D5)

    private func savedRound(_ frets: [Int], of exercise: Exercise, in routine: UUID?) -> QuizRoundModel {
        QuizRoundModel(items: frets.map { QuizRound.Item(question: .nameTheNote(question($0)), isBack: false) },
                       quizzes: [.nameTheNote], settings: QuizSettings(), spelling: .sharps, instrument: .guitar,
                       run: QuizExerciseRun(exercise: exercise, routineUID: routine), startedAt: start,
                       tapPause: .none)
    }

    func testASavedExercisesRoundLogsAsARunOfItAndMarksItPractisedAtItsEnd() throws {
        let context = try makeContext()
        let exercise = Exercise(name: "Fretboard puzzles", template: .quiz)
        let routine = UUID()
        let model = savedRound([3, 5], of: exercise, in: routine)
        try answer(model, right: false, movingOnAt: 20, in: context)
        XCTAssertNil(exercise.lastPracticed, "practised at its end, not before")
        try answer(model, right: true, movingOnAt: 50, in: context)

        let run = try XCTUnwrap(try runs(context).first)
        XCTAssertEqual(try runs(context).count, 1)
        XCTAssertEqual(run.kind, .exercise, "a run of the exercise, not Free play's")
        XCTAssertEqual(run.unitUID, exercise.uid)
        XCTAssertEqual(run.routineUID, routine)
        XCTAssertEqual(run.unitLabel, "Fretboard puzzles")
        XCTAssertNil(run.tempoBPM, "a round has no tempo")
        XCTAssertEqual(run.durationSeconds, 50, accuracy: 0.001)
        XCTAssertEqual(exercise.lastPracticed, start.addingTimeInterval(50))
        XCTAssertEqual(MissedQuizKeeper.kept(in: context).map(\.question), [.nameTheNote(question(3))],
                       "its missed questions are kept as any round's are")
        XCTAssertNil(exercise.mastery, "the score never rates it")
    }

    func testASavedExercisesRoundLeftEarlyLogsNothingAndIsntPractised() throws {
        let context = try makeContext()
        let exercise = Exercise(name: "Fretboard puzzles", template: .quiz)
        let model = savedRound([3, 5], of: exercise, in: nil)
        try answer(model, right: true, movingOnAt: 20, in: context)
        model.guitar.close()

        XCTAssertTrue(try runs(context).isEmpty)
        XCTAssertNil(exercise.lastPracticed)
    }
}
