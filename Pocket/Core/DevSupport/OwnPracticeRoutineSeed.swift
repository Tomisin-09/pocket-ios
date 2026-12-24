#if DEBUG
import Foundation
import SwiftData

/// Two routines of one block each, for the UI tests that leave words half written in them (ADR 0400,
/// `HalfWrittenWordsUITests`): *Own practice routine*, whose block is *Your own practice*, and *Short run routine*, whose
/// block is a drill that's over in half a minute, by itself.
///
/// Put in under `-uiTesting -seedOwnPracticeRoutine` and taken out under `-uiTesting` alone, as `PuzzlesRoutineSeed` is
/// and for its reason. What a test wrote in their Journals goes with them, or every run would leave a note behind.
enum OwnPracticeRoutineSeed {

    static let routineName = "Own practice routine"
    static let exerciseName = "Own practice test"
    static let shortRoutineName = "Short run routine"
    static let shortDrillName = "Short run test"

    /// What this launch does with the seed. Split out so it's tested, as the Puzzles routine's is.
    static func action(for arguments: [String]) -> PuzzlesRoutineSeed.Action {
        guard arguments.contains(UITestHooks.launchArgument) else { return .none }
        return arguments.contains(UITestHooks.ownPracticeRoutineArgument) ? .seed : .remove
    }

    @MainActor
    static func apply(to context: ModelContext, arguments: [String] = CommandLine.arguments) {
        let action = action(for: arguments)
        guard action != .none else { return }
        // In memory, not a `#Predicate`: a library of a few, and no predicate trap to step in.
        let routines = ((try? context.fetch(FetchDescriptor<Routine>())) ?? []).filter {
            [routineName, shortRoutineName].contains($0.name)
        }
        let exercises = ((try? context.fetch(FetchDescriptor<Exercise>())) ?? []).filter {
            [exerciseName, shortDrillName].contains($0.name)
        }
        let notes = ((try? context.fetch(FetchDescriptor<JournalEntry>())) ?? []).filter { note in
            [exerciseName, shortDrillName].contains { note.ownerLabelAtEntry?.hasPrefix($0) == true }
                || [routineName, shortRoutineName].contains(note.routineNameAtEntry)
        }
        guard action == .seed || !(routines.isEmpty && exercises.isEmpty && notes.isEmpty) else { return }
        notes.forEach(context.delete)
        routines.forEach(context.delete)
        exercises.forEach(context.delete)
        if action == .seed {
            let reading = Exercise(name: exerciseName, template: .freeform, notes: "Read two pages.")
            seed(routineName, of: reading, to: context)
            // Fifteen bars at 120, with nothing before them or after.
            let drill = Exercise(name: shortDrillName, currentTempo: 120, commandTempo: 120)
            drill.applyRunShape(RunShape(includeWarmup: false, includeReach: false, includeBackoff: false, dwell: 15))
            seed(shortRoutineName, of: drill, to: context)
        }
        context.saveOrLog()
    }

    @MainActor
    private static func seed(_ name: String, of exercise: Exercise, to context: ModelContext) {
        context.insert(exercise)
        let block = RoutineItem.item(exercise, order: 0)
        let routine = Routine(name: name)
        routine.items = [block]
        context.insert(routine)
        block.routine = routine
        context.insert(block)
    }
}
#endif
