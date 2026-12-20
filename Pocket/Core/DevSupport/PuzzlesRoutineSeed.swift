#if DEBUG
import Foundation
import SwiftData

/// A routine of one **Puzzles** block, for the UI test that plays a saved round in a routine (ADR 0380 D5,
/// `SavePuzzlesUITests`): *Puzzles routine*, whose one block is *Puzzles test*, Name the note, ten questions,
/// two reps. So a test sees a round a rep, then the routine's own Done screen, with no tempo on it.
///
/// The simulator's store is shared by the whole suite, so both are found by name:
///
/// - under `-uiTesting -seedPuzzlesRoutine` they're put in, or put back as they were, whatever the last run
///   left;
/// - under `-uiTesting` alone they're **taken out**, so every other test finds the library it expects.
enum PuzzlesRoutineSeed {

    static let routineName = "Puzzles routine"
    static let exerciseName = "Puzzles test"
    static let length = 10
    static let reps = 2

    enum Action: Equatable { case seed, remove, none }

    /// What this launch does with the seed. Split out so it's tested: the removal is what keeps the rest of the
    /// suite clean, and nothing else would notice if it stopped.
    static func action(for arguments: [String]) -> Action {
        guard arguments.contains(UITestHooks.launchArgument) else { return .none }
        return arguments.contains(UITestHooks.puzzlesRoutineArgument) ? .seed : .remove
    }

    @MainActor
    static func apply(to context: ModelContext, arguments: [String] = CommandLine.arguments) {
        let action = action(for: arguments)
        guard action != .none else { return }
        // In memory, not a `#Predicate`: a library of a few, and no predicate trap to step in.
        let routines = ((try? context.fetch(FetchDescriptor<Routine>())) ?? []).filter { $0.name == routineName }
        let exercises = ((try? context.fetch(FetchDescriptor<Exercise>())) ?? []).filter { $0.name == exerciseName }
        guard action == .seed || !routines.isEmpty || !exercises.isEmpty else { return }
        routines.forEach(context.delete)
        exercises.forEach(context.delete)
        if action == .seed,
           let round = QuizExerciseContent(quizzes: [.nameTheNote], settings: QuizSettings(), length: length) {
            let exercise = Exercise(name: exerciseName, template: .quiz)
            exercise.setQuizContent(round)
            context.insert(exercise)
            // As the starter routines go in (`RoutinePresets`): the routine, then each block, linked both ways.
            let block = RoutineItem.item(exercise, order: 0)
            block.reps = reps
            let routine = Routine(name: routineName)
            routine.items = [block]
            context.insert(routine)
            block.routine = routine
            context.insert(block)
        }
        context.saveOrLog()
    }
}
#endif
