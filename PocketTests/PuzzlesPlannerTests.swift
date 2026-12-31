import SwiftData
import XCTest
@testable import Pocket

/// ADR 0380 D6: a saved round of puzzles in the planner. It needs no instrument, so an away session can hold
/// it without anything declared; it's priced by its questions, not by a ramp it never climbs; a focused one
/// fills its share with rounds, since a round can't be fitted; and a goal that lists its puzzles' skills
/// schedules it, while a knowledge skill nothing reaches offers to save one.
@MainActor
final class PuzzlesPlannerTests: XCTestCase {

    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private func puzzles(_ quizzes: Set<Quiz>, length: Int = 15) -> Exercise {
        let exercise = Exercise(name: "Saved puzzles", template: .quiz)
        guard let round = QuizExerciseContent(quizzes: quizzes, settings: QuizSettings(), length: length) else {
            XCTFail("no round from \(quizzes)")
            return exercise
        }
        exercise.setQuizContent(round)
        return exercise
    }

    /// In memory, with individual inserts, per the project's test-host trap note (as `PlannedMinutesTests`).
    private func makeContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Song.self, Loop.self, Marker.self, JournalEntry.self, Exercise.self,
            Routine.self, RoutineItem.self, configurations: config)
        return ModelContext(container)
    }

    // MARK: - Priced by its questions

    /// How many minutes a round of 10, 15 and 20 questions is taken to last.
    private func minutes(of quizzes: Set<Quiz>) -> [Int] {
        [10, 15, 20].map { PracticePlanner.puzzlesRoundMinutes(for: puzzles(quizzes, length: $0)) }
    }

    func testARoundIsPricedByItsQuestions() {
        XCTAssertEqual(minutes(of: [.nameTheNote]), [2, 3, 4])
        XCTAssertEqual(SessionEstimate.minutes(fromSeconds: 0), 1, "a block never reads as 0 min")
    }

    /// A question of Stay in position is a whole progression, at about 30 seconds. Mixed with another puzzle, each has
    /// half the questions.
    func testStayInPositionTakesLongerThanTheRest() {
        XCTAssertEqual(minutes(of: [.stayInPosition]), [5, 8, 10])
        XCTAssertEqual(SessionEstimate.seconds(forRound: puzzles([.stayInPosition, .triads], length: 10).quizContent),
                       210)
        XCTAssertEqual(Quiz.allCases.filter { SessionEstimate.secondsPerQuestion(of: $0) != 12 }, [.stayInPosition])
    }

    func testASavedRoundIsPricedByItsQuestionsNotARamp() {
        let round = puzzles([.nameTheNote], length: 20)
        XCTAssertEqual(PracticePlanner.estimatedMinutes(for: round), 4)
        XCTAssertEqual(PracticePlanner.estimatedMinutes(for: round, plannedMinutes: 12), 4,
                       "an allotment doesn't stretch a round: more time is more rounds")
        XCTAssertEqual(PracticePlanner.library(exercises: [round]).exercises.first?.estimatedMinutes, 4)
    }

    func testARoundThisBuildCantReadIsPricedAtTheStartingLength() {
        let unread = Exercise(name: "From later", template: .quiz)
        XCTAssertNil(unread.quizContent)
        XCTAssertEqual(PracticePlanner.estimatedMinutes(for: unread), 3)
    }

    // MARK: - A focused round fills its share with rounds

    func testRoundsFillAShareToTheNearestCount() {
        XCTAssertEqual(SessionEstimate.rounds(toFill: 9, roundMinutes: 3), 3)
        XCTAssertEqual(SessionEstimate.rounds(toFill: 5, roundMinutes: 3), 2)
        XCTAssertEqual(SessionEstimate.rounds(toFill: 4, roundMinutes: 3), 1)
        XCTAssertEqual(SessionEstimate.rounds(toFill: 1, roundMinutes: 4), 1, "at least one round")
        XCTAssertEqual(SessionEstimate.rounds(toFill: 10, roundMinutes: 0), 1)
    }

    func testAFocusedRoundFillsItsShareWithRoundsAndTheRoutineCountsThem() throws {
        let context = try makeContext()
        let round = puzzles([.nameTheNote], length: 15)
        let drill = Exercise(name: "Spider")
        context.insert(round)
        context.insert(drill)
        try context.save()
        let library = try context.fetch(FetchDescriptor<Exercise>())

        let blocks: [SessionBlock] = [
            .focus(PlannerUnitRef(round.uid, .exercise), minutes: 9, microRestEvery: 2, mode: .trainer),
            .focus(PlannerUnitRef(drill.uid, .exercise), minutes: 9, microRestEvery: 2, mode: .trainer)
        ]
        let session = PracticePlanner.materialise(blocks, name: "Session", exercises: library, into: context)
        XCTAssertEqual(session.orderedItems.map(\.reps), [3, 1], "a drill's ramp is fitted; a round can't be")
        XCTAssertEqual(session.orderedItems.map(\.plannedMinutes), [9, 9], "the share is still the block's ask")

        let alone = PracticePlanner.materialise(Array(blocks.prefix(1)), name: "Rounds", exercises: library,
                                                into: context)
        XCTAssertEqual(PracticePlanner.estimatedMinutes(forRoutine: alone), 9, "three rounds of three minutes")
    }

    func testAnUnbudgetedRoundIsOneRound() throws {
        let context = try makeContext()
        let round = puzzles([.twoNotes], length: 10)
        context.insert(round)
        try context.save()
        let routine = PracticePlanner.materialise([.warmUp(PlannerUnitRef(round.uid, .exercise), minutes: 6)],
                                                  name: "Session",
                                                  exercises: try context.fetch(FetchDescriptor<Exercise>()),
                                                  into: context)
        XCTAssertEqual(routine.orderedItems.map(\.reps), [1], "only a focused block has a share to fill")
    }

    // MARK: - Away from the instrument

    func testASavedRoundNeedsNoInstrumentWithoutDeclaringIt() {
        let round = puzzles([.twoNotes])
        XCTAssertFalse(round.awayFromInstrument, "nothing was declared")
        XCTAssertTrue(round.declaresAwayFromInstrument)
        XCTAssertEqual(PracticePlanner.library(exercises: [round]).exercises.first?.awayFromInstrument, true)
    }

    func testAnAwaySessionHoldsASavedRoundAndNotADrill() {
        let round = puzzles([.nameTheNote])
        let picking = Exercise.commandAnchored(name: "Alternate picking", command: 120, template: .picking)
        let blocks = PracticePlanner.planQuickSession(length: .quick, exercises: [round, picking],
                                                      constraint: .offGuitar, now: now)
        let units = blocks.compactMap { $0.unit?.uid }
        XCTAssertTrue(units.contains(round.uid), "the away session left out the saved round")
        XCTAssertFalse(units.contains(picking.uid), "the away session took a drill that wants the instrument")
    }

    // MARK: - Goals

    func testAGoalForNoteNamesReachesAndSchedulesASavedRound() {
        let round = puzzles([.nameTheNote, .findTheNote])
        let library = PracticePlanner.library(exercises: [round])
        let goal = PlannerGoal(weight: 1.0, skillIDs: ["know.notes"], targetSongUID: nil, isMet: false)
        XCTAssertEqual(CandidateDeriver.deriveCandidates(goals: [goal], library: library).map(\.unit.uid),
                       [round.uid])
        XCTAssertEqual(GoalReach.reach(skillIDs: ["know.notes", "know.intervals"], targetSongUID: nil,
                                       library: library).map(\.exercises), [1, 0],
                       "it reaches the skills its puzzles state, and no others")
    }

    func testAnAwayGoalSessionStillHoldsIt() {
        let round = puzzles([.twoNotes])
        let library = PracticePlanner.library(exercises: [round])
        let goal = PlannerGoal(weight: 1.0, skillIDs: ["know.intervals"], targetSongUID: nil, isMet: false)
        XCTAssertEqual(CandidateDeriver.deriveCandidates(goals: [goal], library: library, constraint: .offGuitar)
                        .map(\.unit.uid), [round.uid])
    }

    // MARK: - The goal editor's fix

    func testAKnowledgeSkillsFixOpensNewPuzzlesOnItsPuzzle() throws {
        let fix = try XCTUnwrap(SkillFixExercise(fix: .savePuzzles(.twoNotes), skillID: "know.intervals"))
        XCTAssertEqual(fix.template, .quiz)
        XCTAssertEqual(fix.puzzle, .twoNotes)
        XCTAssertEqual(fix.statedSkillIDs, [], "its skills come from its puzzles")

        let context = try makeContext()
        context.insert(Exercise(name: "Two notes"))
        try context.save()
        let seed = try XCTUnwrap(fix.puzzlesSeed(instrument: .bass, context: context))
        XCTAssertEqual(seed.template, .quiz)
        XCTAssertEqual(seed.instrument, .bass)
        XCTAssertEqual(seed.puzzles?.quizzes, [.twoNotes])
        XCTAssertEqual(seed.name, "Two notes 2", "named clear of the library")

        let drill = try XCTUnwrap(SkillFixExercise(fix: .makeExercise(.scales), skillID: "scale.major-minor"))
        XCTAssertNil(drill.puzzlesSeed(instrument: .guitar, context: context), "a drill's fix opens the drill form")

        // Without a seed, a puzzles fix would fall through to the drill form and make a round with no
        // puzzles in it, so every puzzle has to give one.
        for quiz in Quiz.allCases {
            let puzzlesFix = SkillFixExercise(template: .quiz, statedSkillIDs: [], puzzle: quiz)
            XCTAssertNotNil(puzzlesFix.puzzlesSeed(instrument: .guitar, context: context), "\(quiz)")
        }
    }

    func testTheListsSettingsAndLengthAreReadAsTheListReadsThem() throws {
        let suite = "PuzzlesPlannerTests.choices"
        let store = try XCTUnwrap(UserDefaults(suiteName: suite))
        store.removePersistentDomain(forName: suite)
        XCTAssertEqual(AppSettings.quizSettingsAndLength(store: store).length, 15, "unset is the starting length")
        XCTAssertEqual(AppSettings.quizSettingsAndLength(store: store).settings, QuizSettings())

        var settings = QuizSettings()
        settings.nameTheNote = .theDots
        store.set(QuizChoices.stored(settings), forKey: AppSettings.Key.quizSettings)
        store.set(20, forKey: AppSettings.Key.quizLength)
        XCTAssertEqual(AppSettings.quizSettingsAndLength(store: store).settings, settings)
        XCTAssertEqual(AppSettings.quizSettingsAndLength(store: store).length, 20)

        store.set(12, forKey: AppSettings.Key.quizLength)
        XCTAssertEqual(AppSettings.quizSettingsAndLength(store: store).length, 15, "a length the list doesn't offer")
        store.removePersistentDomain(forName: suite)
    }
}
