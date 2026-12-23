import SwiftData
import XCTest
@testable import Pocket

/// What's made, changed or deleted is saved as it happens (ADR 0318 D9), so an app closed straight after still
/// has it. The song player's are in `SavedAsItsMadeTests+SongPlayer`.
///
/// Every test asks a **second** context on the same store, which sees only what has been saved. The first one
/// has no autosave, so a save that isn't there turns these red and is never only late.
@MainActor
final class SavedAsItsMadeTests: XCTestCase {

    private(set) var container: ModelContainer!
    private(set) var context: ModelContext!
    /// Kept for the test's length: a model's relationships can only be read while its context is alive.
    private var readers: [ModelContext] = []

    /// Opened in the test, not in `setUp`: the class is `@MainActor` and `XCTestCase.setUp` is not, which CI's
    /// Swift 6 compiler refuses.
    func openStore() throws {
        container = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        context = ModelContext(container)
    }

    /// What the store holds, read by a context that has never seen the models being written.
    func saved<Model: PersistentModel>(_ type: Model.Type) throws -> [Model] {
        let reader = ModelContext(container)
        readers.append(reader)
        return try reader.fetch(FetchDescriptor<Model>())
    }

    // MARK: - Copies

    func testACopiedExerciseIsSavedWithItsSongs() throws {
        try openStore()
        let song = Song(title: "Slow Bend", duration: 64, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        let drill = Exercise(name: "Spider", currentTempo: 72, commandTempo: 96)
        context.insert(song)
        context.insert(drill)
        drill.linkedSongs = [song]
        try context.save()

        drill.duplicate(named: "Spider copy", in: context)
        let copy = try XCTUnwrap(saved(Exercise.self).first { $0.name == "Spider copy" }, "the copy isn't saved")
        XCTAssertEqual(copy.commandTempo, 96)
        XCTAssertEqual(copy.linkedSongs.map(\.title), ["Slow Bend"], "and what it's for came too")
    }

    func testACopiedRoutineIsSavedWithItsBlocks() throws {
        try openStore()
        let drill = Exercise(name: "Spider")
        let routine = Routine(name: "Morning")
        context.insert(drill)
        context.insert(routine)
        routine.items = [RoutineItem.item(drill, kind: .warmup, order: 0), RoutineItem.rest(order: 1)]
        try context.save()

        routine.duplicate(named: "Morning copy", in: context)
        let copy = try XCTUnwrap(saved(Routine.self).first { $0.name == "Morning copy" }, "the copy isn't saved")
        XCTAssertEqual(copy.orderedItems.map(\.kind), [.warmup, .rest])
        XCTAssertEqual(copy.orderedItems.first?.exercise?.name, "Spider", "its block has the exercise")
        XCTAssertEqual(try saved(Exercise.self).count, 1, "which isn't copied")
    }

    // MARK: - Folders

    func testAFolderIsSavedAtEveryStep() throws {
        try openStore()
        let drill = Exercise(name: "Spider")
        let routine = Routine(name: "Morning")
        context.insert(drill)
        context.insert(routine)
        try context.save()

        let folder = try XCTUnwrap(PracticeFolderStore.createFolder(named: "Warm-ups", at: "", in: context))
        XCTAssertEqual(try saved(PracticeFolder.self).map(\.path), ["Warm-ups"], "a new folder")
        PracticeFolderStore.file(drill, into: folder, in: context)
        XCTAssertEqual(try saved(Exercise.self).map(\.folders), [["Warm-ups"]], "an exercise put in it")
        PracticeFolderStore.file(routine, into: folder, in: context)
        XCTAssertEqual(try saved(Routine.self).map(\.folders), [["Warm-ups"]], "a routine put in it")

        let renamed = try XCTUnwrap(PracticeFolderStore.rename(folder, toSegment: "Openers", in: context))
        XCTAssertEqual(try saved(PracticeFolder.self).map(\.path), ["Openers"], "its new name")
        XCTAssertEqual(try saved(Exercise.self).map(\.folders), [["Openers"]])

        PracticeFolderStore.unfile(drill, from: renamed, in: context)
        XCTAssertEqual(try saved(Exercise.self).map(\.folders), [[]], "the exercise taken out")
        PracticeFolderStore.unfile(routine, from: renamed, in: context)
        XCTAssertEqual(try saved(Routine.self).map(\.folders), [[]], "the routine taken out")

        PracticeFolderStore.deleteFolder(renamed, in: context)
        XCTAssertEqual(try saved(PracticeFolder.self).count, 0, "the folder gone")
        XCTAssertEqual(try saved(Exercise.self).count, 1, "and nothing that was in it")
    }

    // MARK: - Chords

    func testAChordIsSavedOnce() throws {
        try openStore()
        let shape = ChordVoicing("Cadd9", frets: [3, 3, 0, 2, 3, nil])
        SavedChord.keep(shape, among: [], in: context)
        XCTAssertEqual(try saved(SavedChord.self).map(\.name), ["Cadd9"])
        SavedChord.keep(shape, among: try context.fetch(FetchDescriptor<SavedChord>()), in: context)
        XCTAssertEqual(try saved(SavedChord.self).count, 1, "the same shape again")
    }

    // MARK: - The song map

    func testWhatTheSongMapWritesIsSaved() throws {
        try openStore()
        let song = Song(title: "Slow Bend", duration: 64, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        context.insert(song)
        try context.save()

        let gap = SongMap.Gap(layer: .notes, start: 8, end: 16, name: "Verse notes")
        let verse = try XCTUnwrap(SongMapWriter.make(gap, in: song, context: context))
        XCTAssertEqual(try saved(Loop.self).map(\.name), ["Verse notes"], "a piece made in a gap")
        XCTAssertEqual(try saved(Loop.self).first?.song?.title, "Slow Bend")

        SongMapWriter.setRepeats(verse.uid, .sectionEnd, in: song, context: context)
        XCTAssertEqual(try saved(Loop.self).map(\.repeatsToSectionEnd), [true], "how far it repeats")

        verse.transcription = PieceTranscription(taps: [.init(seconds: 9, label: .pitchClass(0)),
                                                        .init(seconds: 11, label: .pitchClass(7))])
        try context.save()
        let grid = SongMapInput.Grid(downbeats: Array(stride(from: 0, to: 64, by: 2)), barSeconds: 2)
        let target = SongMapCopy.Target(start: 24, end: 32, title: "Chorus", place: nil, name: "Chorus notes",
                                        alongside: [])
        let copies = SongMapWriter.copy(verse, into: [target], grid: grid, in: song, context: context)
        let copy = try XCTUnwrap(copies.first)
        XCTAssertEqual(try saved(Loop.self).count, 2, "a copy")

        let taps = { try self.saved(Loop.self).first { $0.uid == copy.uid }?.transcription?.taps.map(\.seconds) }
        let placed = try taps()
        let before = try XCTUnwrap(SongMapWriter.shift(copy.uid, by: 1, grid: grid, in: song, context: context))
        XCTAssertNotEqual(try taps(), placed, "the copy moved a beat")
        SongMapWriter.restore(before, to: copy.uid, in: song, context: context)
        XCTAssertEqual(try taps(), placed, "and moved back")

        SongMapWriter.takeBack([copy.uid], from: song, context: context)
        XCTAssertEqual(try saved(Loop.self).map(\.name), ["Verse notes"], "the copy taken back")
    }
}
