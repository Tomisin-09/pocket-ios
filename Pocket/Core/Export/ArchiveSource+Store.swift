import Foundation
import SwiftData

/// Reading the whole store into an `ArchiveSource` (ADR 0181).
///
/// Its own file so `ArchiveBuilder` stays free of SwiftData. That is not tidiness: the builder holds
/// every rule about what may cross into an archive, and those rules are unit-tested over plain
/// uninserted models because inserting into a container traps in the XCTest host. The moment the
/// builder imports SwiftData, the temptation is to hand it a `ModelContext` and the tests stop being
/// possible.
extension ArchiveSource {

    /// Everything, in no particular order — `ArchiveBuilder.snapshot` sorts.
    ///
    /// Ten unsorted fetches rather than ten `@Query`s on the screen: an export is a one-shot read, and
    /// live queries would keep the whole library resident for as long as the Settings screen is open.
    ///
    /// **Top-level types only.** Loops, markers, blocks, moments and filed links all arrive through
    /// their owners, because that is how they are stored and how the archive nests them. `TakeNote` and
    /// `RoutineItem` are not fetched here for the same reason. References are the exception: one with
    /// no owner has nowhere to arrive through (ADR 0264 D7).
    @MainActor
    static func everything(in context: ModelContext) throws -> ArchiveSource {
        var source = ArchiveSource()
        source.songs = try context.fetch(FetchDescriptor<Song>())
        source.exercises = try context.fetch(FetchDescriptor<Exercise>())
        source.savedChords = try context.fetch(FetchDescriptor<SavedChord>())
        source.routines = try context.fetch(FetchDescriptor<Routine>())
        source.goals = try context.fetch(FetchDescriptor<Goal>())
        source.longTermGoals = try context.fetch(FetchDescriptor<LongTermGoal>())
        source.runs = try context.fetch(FetchDescriptor<PracticeRun>())
        source.journal = try context.fetch(FetchDescriptor<JournalEntry>())
        source.recordings = try context.fetch(FetchDescriptor<Recording>())
        source.folders = try context.fetch(FetchDescriptor<PracticeFolder>())
        source.customSkills = try context.fetch(FetchDescriptor<CustomSkill>())
        source.savedProgressions = try context.fetch(FetchDescriptor<SavedProgression>())
        source.writtenTabs = try context.fetch(FetchDescriptor<WrittenTab>())
        source.metronomePresets = try context.fetch(FetchDescriptor<MetronomePreset>())
        source.missedQuizQuestions = try context.fetch(FetchDescriptor<MissedQuizQuestion>())
        source.quizBestTimes = try context.fetch(FetchDescriptor<QuizBestTime>())
        // Every row, filtered in memory by the builder: never a `#Predicate` on an owner relationship
        // (`docs/swiftdata-gotchas.md`). Only the unfiled ones are written from this list (ADR 0264 D7).
        source.references = try context.fetch(FetchDescriptor<ReferenceLink>())
        // At most one, by design (ADR 0113) — but fetch rather than assume, so a store that somehow
        // holds two exports the first instead of trapping.
        source.profile = try context.fetch(FetchDescriptor<Profile>()).first
        return source
    }
}
