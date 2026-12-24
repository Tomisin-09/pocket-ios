import SwiftData
import XCTest
@testable import Pocket

/// *Save as exercise* (ADR 0380 D2): what New puzzles opens on, and what Create makes of it through the one
/// insert path, `NewExercisePlan.finalise(in:)`. A real in-memory container, as `ExercisePlanFinaliseTests`
/// uses, since what's checked is what was stored.
@MainActor
final class QuizExerciseSeedTests: XCTestCase {

    private func round(_ quizzes: Set<Quiz>, length: Int = 15) throws -> QuizExerciseContent {
        try XCTUnwrap(QuizExerciseContent(quizzes: quizzes, settings: QuizSettings(), length: length))
    }

    private func plan(_ name: String, template: ExerciseTemplate, quiz: QuizExerciseContent?) -> NewExercisePlan {
        NewExercisePlan(name: name, command: 90, signature: .standard, template: template, instrument: .guitar,
                        strum: nil, fretboard: nil, chords: nil, strumChords: nil, songs: [], quiz: quiz)
    }

    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(for: Exercise.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    func testTheSeedIsAPuzzlesExerciseOnTheNeckNamedFromItsPuzzles() throws {
        let saved = try round([.nameTheNote, .findTheNote], length: 20)
        let seed = NewExerciseSeed.puzzles(saved, instrument: .bass, among: ["Spider", "Fretboard puzzles"])
        XCTAssertEqual(seed.template, .quiz)
        XCTAssertEqual(seed.instrument, .bass, "the neck puzzles ask on the player's neck")
        XCTAssertEqual(seed.name, "Fretboard puzzles 2")
        XCTAssertEqual(seed.puzzles, saved)
        XCTAssertNil(seed.triads)
    }

    func testATriadsSeedHasNoPuzzles() throws {
        let seed = try XCTUnwrap(NewExerciseSeed.practiceAsTriads(name: "Verse", steps: [ProgressionStep(0)],
                                                                  tonic: 0))
        XCTAssertNil(seed.puzzles)
        XCTAssertNotNil(seed.triads)
    }

    /// Create keeps the round, and works on what its puzzles do whatever the plan stated (D3).
    func testCreateKeepsTheRoundAndWorksOnItsPuzzles() throws {
        let context = try makeContext()
        let saved = try round([.hearTheGap, .whichProgression], length: 10)
        var mixed = plan("Mixed puzzles", template: .quiz, quiz: saved)
        mixed.skillIDs = ["know.notes"]
        XCTAssertNotNil(mixed.finalise(in: context))
        try context.save()

        let stored = try XCTUnwrap(context.fetch(FetchDescriptor<Exercise>()).first)
        XCTAssertEqual(stored.name, "Mixed puzzles")
        XCTAssertEqual(stored.template, .quiz)
        XCTAssertEqual(stored.quizContent, saved)
        XCTAssertEqual(Set(stored.skillIDs), ["know.intervals", "ear.relative-pitch"])
    }

    func testEveryOtherPlanCarriesNoRound() throws {
        let context = try makeContext()
        let drill = try XCTUnwrap(plan("Spider", template: .picking, quiz: nil).finalise(in: context))
        XCTAssertNil(drill.quizContent)
        XCTAssertEqual(drill.skillIDs, [])
    }

    /// The UI test's routine of one Puzzles block (`PuzzlesRoutineSeed`) is put in only when a launch asks, and
    /// every other UI-test launch takes it out, so the rest of the suite finds the library it expects.
    func testThePuzzlesRoutineSeedIsTakenOutUnlessAsked() {
        XCTAssertEqual(PuzzlesRoutineSeed.action(for: ["-uiTesting", "-seedPuzzlesRoutine"]), .seed)
        XCTAssertEqual(PuzzlesRoutineSeed.action(for: ["-uiTesting"]), .remove)
        XCTAssertEqual(PuzzlesRoutineSeed.action(for: ["-seedPuzzlesRoutine"]), .none, "only under a UI test")
    }

    /// The same for the two routines words are left half written in (`OwnPracticeRoutineSeed`), and what was written in
    /// them goes with them.
    func testTheOwnPracticeRoutinesAreTakenOutWithTheirNotes() throws {
        let asked = ["-uiTesting", "-seedOwnPracticeRoutine"]
        XCTAssertEqual(OwnPracticeRoutineSeed.action(for: asked), .seed)
        XCTAssertEqual(OwnPracticeRoutineSeed.action(for: ["-seedOwnPracticeRoutine"]), .none, "only under a UI test")
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        func left() throws -> [Int] {
            [try context.fetchCount(FetchDescriptor<Routine>()), try context.fetchCount(FetchDescriptor<Exercise>()),
             try context.fetchCount(FetchDescriptor<JournalEntry>())]
        }
        OwnPracticeRoutineSeed.apply(to: context, arguments: asked)
        for drill in try context.fetch(FetchDescriptor<Exercise>()) {
            JournalWriter.add(to: .exercise(drill), text: "Half a page", kind: .note, into: context)
        }
        try context.save()
        XCTAssertEqual(try left(), [2, 2, 2])
        OwnPracticeRoutineSeed.apply(to: context, arguments: ["-uiTesting"])
        XCTAssertEqual(try left(), [0, 0, 0])
    }
}
