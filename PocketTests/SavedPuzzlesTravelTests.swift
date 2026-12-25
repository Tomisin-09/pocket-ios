import XCTest
@testable import Pocket

/// A saved round of puzzles leaving the phone and coming back (ADR 0380 D5, ADR 0378 D8). Its content is the
/// template's payload (0065 T4), so a backup and a share carry it with no change to either file. These pin
/// that they do: a backup brings it home whole, and a share lands it as its puzzles, previewed as a round
/// rather than as a drill with a feel and a tempo plan it doesn't have.
@MainActor
final class SavedPuzzlesTravelTests: XCTestCase {

    private static let date = Date(timeIntervalSince1970: 1_725_000_000)

    /// Two puzzles, settings away from their defaults and the longest round, so nothing in the comparison
    /// can pass by coming back as a default.
    private func savedRound() throws -> (exercise: Exercise, round: QuizExerciseContent) {
        var settings = QuizSettings()
        settings.triadKinds = .majorOnly
        settings.gapPlays = .descending
        let round = try XCTUnwrap(QuizExerciseContent(quizzes: [.triads, .hearTheGap], settings: settings, length: 20))
        let exercise = Exercise(name: "Mixed puzzles", template: .quiz)
        exercise.setQuizContent(round)
        return (exercise, round)
    }

    private func received(_ exercise: Exercise) throws -> ReceivedExercise {
        let file = SharedPracticeBuilder.exercise(exercise, appVersion: "1.7", name: nil, notes: nil,
                                                  exportedAt: Self.date)
        guard case let .exercise(value) = try ReceivedPracticeBuilder.evaluate(data: ArchiveCoding.encode(file)).get()
        else {
            XCTFail("the file didn't read as an exercise")
            throw NotAnExercise()
        }
        return value
    }

    private struct NotAnExercise: Error {}

    func testABackupBringsASavedRoundHomeWhole() throws {
        let (exercise, round) = try savedRound()
        XCTAssertFalse(exercise.skillIDs.isEmpty, "Works on was written from the puzzles")
        var source = ArchiveSource()
        source.exercises = [exercise]
        let written = ArchiveBuilder.snapshot(from: source, appVersion: "1.7", includesTakeAudio: false,
                                              exportedAt: Self.date)
        let read = try ArchiveBuilder.decode(ArchiveBuilder.encode(written))

        let landing = ArchiveRestoreWriter.materialize(read, existing: RestoreExistingKeys())
        let landed = try XCTUnwrap(landing.exercises.first)
        XCTAssertEqual(landed.uid, exercise.uid, "a restore keeps its uid, as every row's")
        XCTAssertEqual(landed.template, .quiz)
        XCTAssertEqual(landed.quizContent, round, "its puzzles, their settings and its length")
        XCTAssertFalse(landed.quizContentIsReadInPart, "nothing was lost on the way, so it can still be edited")
        XCTAssertEqual(landed.skillIDs, exercise.skillIDs, "Works on comes back with its puzzles")
    }

    func testASharedRoundIsPreviewedAsItsPuzzlesAndLandsAsThem() throws {
        let (exercise, round) = try savedRound()
        let value = try received(exercise)

        XCTAssertEqual(value.template, .quiz)
        XCTAssertEqual(value.puzzles, round)
        XCTAssertEqual(value.whatCrosses, "It arrives unpractised: its puzzles, their settings and its length come "
                       + "across, but the sender's own ratings, history, linked songs and reference links "
                       + "stay with them.")
        let landed = ReceivedPracticeBuilder.materialize(value).exercise
        XCTAssertEqual(landed.quizContent, round)
        XCTAssertNotEqual(landed.uid, exercise.uid, "a share lands as the receiver's own copy")
    }

    func testADrillIsStillPreviewedAsADrill() throws {
        let value = try received(Exercise(name: "Spider Walk"))

        XCTAssertNil(value.puzzles)
        XCTAssertEqual(value.whatCrosses, "It arrives unpractised: the drill, its rhythm and its tempo plan come "
                       + "across, but the sender's own ratings, history, linked songs and reference links "
                       + "stay with them.")
    }

    func testThePreviewNamesUpToThreePuzzlesAndCountsMore() {
        XCTAssertEqual(QuizCopy.sharedPuzzles([.twoNotes]), "Two notes")
        XCTAssertEqual(QuizCopy.sharedPuzzles([.nameTheNote, .twoNotes, .triads]),
                       "Name the note, Two notes and Triads")
        XCTAssertEqual(QuizCopy.sharedPuzzles(Quiz.allCases), "14 puzzles")
    }
}
