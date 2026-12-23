import XCTest
@testable import Pocket

/// What the routine player says about a block, in its list beside a run on an iPad and under *Up next* (ADR 0382
/// D4): the words the routine's own row uses, and a length priced as the block runs. Built through the player,
/// from in-memory models, as `RoutineSessionPlayerTests` does.
@MainActor
final class RoutineStageRowTests: XCTestCase {

    private func stage(_ item: RoutineItem) throws -> RoutineStage {
        let routine = Routine()
        routine.items = [item]
        return try XCTUnwrap(RoutineSessionPlayer(routine: routine).stages.first)
    }

    private func loop() -> Loop {
        let loop = Loop(name: "Turnaround", start: 0.1, end: 0.2, speed: 1, repeats: 4)
        loop.song = Song(title: "Slow Bend", artist: "Jack Trader", duration: 200,
                         ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        return loop
    }

    // MARK: - The line and the icon

    func testAnExerciseSaysItsCommandAndReach() throws {
        let exercise = Exercise(name: "Spider Walk", commandTempo: 80, template: .warmup)
        let row = try stage(.item(exercise))
        XCTAssertEqual(row.title, "Spider Walk")
        XCTAssertEqual(row.detailLine, exercise.commandProgressLabel)
        XCTAssertEqual(row.symbolName, ExerciseTemplate.warmup.iconName)
    }

    func testAFreeformExerciseWithNoClickSaysNothing() throws {
        let row = try stage(.item(Exercise(name: "Noodle", template: .freeform)))
        XCTAssertNil(row.detailLine)
        XCTAssertNil(row.lengthLabel(), "and has no end of its own")
    }

    /// Each of a loop's modes, as `RoutineItemRow` words it.
    func testALoopNamesItsModeBeforeItsSong() throws {
        let trainer = try stage(.item(loop())), ear = try stage(.earLoopItem(loop()))
        let improvise = try stage(.improviseLoopItem(loop()))
        XCTAssertEqual(trainer.detailLine, "Slow Bend")
        XCTAssertEqual(ear.detailLine, "Active listening · Slow Bend")
        XCTAssertEqual(improvise.detailLine, "Improvise · Slow Bend")
        XCTAssertEqual([trainer, ear, improvise].map(\.symbolName), ["repeat", "ear", "guitars"])
    }

    func testASongAndARest() throws {
        let song = Song(title: "Binta", artist: "", duration: 215,
                        ref: SongRef(id: "s2", source: .localFile, bookmark: nil))
        let played = try stage(.item(song))
        XCTAssertEqual(played.detailLine, "Play-along")
        XCTAssertEqual(played.symbolName, "music.note")
        XCTAssertEqual(played.lengthLabel(), "3 min 35 s")

        let rest = try stage(.rest())
        XCTAssertNil(rest.detailLine)
        XCTAssertEqual(rest.symbolName, "pause.fill")
        XCTAssertEqual(rest.lengthLabel(rest: 20), "20 s")
    }

    // MARK: - The length

    /// The length is the run's: the staircase's own, and the staircase fitted to the block's minutes in a
    /// session the app built, which is what the run screen plays (ADR 0129).
    func testARampIsPricedAsItRuns() throws {
        let exercise = Exercise(name: "Spider Walk", commandTempo: 80)
        let natural = SessionEstimate.seconds(forRamp: exercise.ramp, beatsPerBar: exercise.beatsPerBar)
        XCTAssertEqual(try stage(.item(exercise)).seconds(), natural)

        let block = RoutineItem.item(exercise)
        block.plannedMinutes = 6
        let fitted = SessionEstimate.fitted(exercise.ramp, toMinutes: 6, beatsPerBar: exercise.beatsPerBar,
                                            phrase: exercise.phrase)
        let planned = try XCTUnwrap(try stage(block).seconds())
        XCTAssertEqual(planned, SessionEstimate.seconds(forRamp: fitted, beatsPerBar: exercise.beatsPerBar))
        XCTAssertNotEqual(planned, natural)
    }

    /// The rows and the routine's own length can't disagree: rounded to minutes, each block is what
    /// `PracticePlanner` adds up.
    func testEveryBlockIsPricedAsTheRoutineIs() throws {
        let quiz = Exercise(name: "Name the note", template: .quiz)
        quiz.setQuizContent(try XCTUnwrap(QuizExerciseContent(quizzes: [.nameTheNote], settings: QuizSettings(),
                                                              length: 15)))
        let planned = RoutineItem.item(loop())
        planned.plannedMinutes = 4
        let song = Song(title: "Binta", duration: 215, ref: SongRef(id: "s2", source: .localFile, bookmark: nil))
        let items: [RoutineItem] = [.item(Exercise(name: "Spider Walk", commandTempo: 80)), .item(quiz), .item(loop()),
                                    planned, .earLoopItem(loop()), .improviseLoopItem(loop()), .item(song)]
        for item in items {
            // One routine for both: a block belongs to one, so a second would take it from the first.
            let routine = Routine()
            routine.items = [item]
            let row = try XCTUnwrap(RoutineSessionPlayer(routine: routine).stages.first)
            let seconds = try XCTUnwrap(row.seconds(), "\(row.title) has no length")
            XCTAssertEqual(SessionEstimate.minutes(fromSeconds: seconds),
                           PracticePlanner.estimatedMinutes(forRoutine: routine), row.title)
        }
    }

    /// A loop whose song isn't here has nothing to measure.
    func testALoopWithNoSongHasNoLength() throws {
        XCTAssertNil(try stage(.item(Loop(name: "Riff", start: 0.1, end: 0.2, speed: 1, repeats: 4))).lengthLabel())
    }

    func testABlockThatRepeatsSaysHowOften() throws {
        let block = RoutineItem.item(Exercise(name: "Spider Walk", commandTempo: 80))
        let once = try XCTUnwrap(try stage(block).lengthLabel())
        block.reps = 3
        XCTAssertEqual(try stage(block).lengthLabel(), "3 × \(once)")

        let open = RoutineItem.item(Exercise(name: "Noodle", template: .freeform))
        open.reps = 2
        XCTAssertEqual(try stage(open).lengthLabel(), "×2")
    }
}
