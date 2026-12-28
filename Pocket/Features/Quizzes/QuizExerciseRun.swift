import Foundation

/// A round played as a run of a saved Puzzles exercise (ADR 0380 D5): the exercise its end logs to and marks
/// practised, and the routine it's playing in, if any, for the log's attribution (ADR 0117).
struct QuizExerciseRun {
    let exercise: Exercise
    var routineUID: UUID?
}
