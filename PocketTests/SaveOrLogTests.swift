import SwiftData
import XCTest
@testable import Pocket

/// `ModelContext.saveOrLog()` (ADR 0318): a save that works reports it and reaches the store, and a save
/// that fails reports it without throwing. Then the callers that read the result, and the switch a UI
/// test fails a save with. Models with no relationships, inserted on their own, per the project's
/// test-host trap note.
@MainActor
final class SaveOrLogTests: XCTestCase {

    private func container() throws -> ModelContainer {
        try ModelContainer(for: CustomSkill.self, Routine.self, RoutineItem.self,
                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    /// A save that works returns true, and a second context on the same store sees what was saved.
    func testASaveThatWorksSaysSoAndReachesTheStore() throws {
        let store = try container()
        let context = ModelContext(store)
        context.insert(CustomSkill(name: "Hybrid picking"))
        XCTAssertTrue(context.saveOrLog())
        XCTAssertFalse(context.hasChanges)
        let other = ModelContext(store)
        XCTAssertEqual(try other.fetch(FetchDescriptor<CustomSkill>()).map(\.name), ["Hybrid picking"])
    }

    /// A save that fails returns false and doesn't throw, so a caller that ignores it carries on as
    /// `try?` let it. The change is still pending in the context, as it was after a failed `try?`.
    func testASaveThatFailsSaysSoWithoutThrowing() throws {
        let context = ModelContext(try ReadOnlyStore.container(for: [CustomSkill.self]))
        context.insert(CustomSkill(name: "Sweep picking"))
        XCTAssertFalse(context.saveOrLog())
        XCTAssertTrue(context.hasChanges)
    }

    /// What a restore relies on after its save fails (ADR 0318): `rollback()` leaves nothing pending, and
    /// nothing was stored. That no later save writes the rows is `testWhatWasRolledBackIsNeverWritten`'s.
    func testARollbackAfterAFailedSaveLeavesNothingToSave() throws {
        let store = try ReadOnlyStore.container(for: [CustomSkill.self])
        let context = ModelContext(store)
        context.insert(CustomSkill(name: "Economy picking"))
        XCTAssertFalse(context.saveOrLog())
        context.rollback()
        XCTAssertFalse(context.hasChanges)
        XCTAssertTrue(context.insertedModelsArray.isEmpty)
        XCTAssertEqual(try ModelContext(store).fetch(FetchDescriptor<CustomSkill>()).count, 0, "nothing stored")
    }

    /// *Save* on a temporary session says when it didn't save, so the screen can say so. In memory it's
    /// a saved routine either way, which is why a retry saves the context rather than calling this again.
    func testSavingATemporarySessionSaysWhenItFailed() throws {
        let saved = ModelContext(try container())
        let session = Routine(name: "Tuesday")
        session.isTemporary = true
        saved.insert(session)
        XCTAssertTrue(session.saveTemporary(in: saved))

        let refused = ModelContext(try ReadOnlyStore.container(for: [Routine.self, RoutineItem.self]))
        let other = Routine(name: "Wednesday")
        other.isTemporary = true
        refused.insert(other)
        XCTAssertFalse(other.saveTemporary(in: refused))
        XCTAssertFalse(other.isTemporary, "saved in memory, so the next save that works keeps it")
    }

    // MARK: - A save that failed, then one that works (D10)

    /// No room for two saves, then room. SwiftData kept a copy of each new row at every failure and wrote them
    /// all with the save that worked: three of each here, two of the loops on no song.
    func testWhatCouldNotBeSavedIsWrittenOnceWhenItCan() throws {
        let store = try FullPhone.store()
        let context = ModelContext(store)
        let song = Song(title: "Slow Bend", duration: 64, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        context.insert(song)
        XCTAssertTrue(context.saveOrLog())

        let loop = Loop(name: "Verse", start: 0.1, end: 0.2, speed: 1, repeats: 4)
        context.insert(loop)
        song.loops.append(loop)
        context.insert(Exercise(name: "Spider"))
        FullPhone.fill()
        let saves = [context.saveOrLog(), context.saveOrLog()]
        FullPhone.makeRoom()
        XCTAssertEqual(saves, [false, false])

        XCTAssertTrue(context.saveOrLog())
        let reader = ModelContext(store)
        XCTAssertEqual(try reader.fetch(FetchDescriptor<Loop>()).map { $0.song?.title }, ["Slow Bend"])
        XCTAssertEqual(try reader.fetch(FetchDescriptor<Exercise>()).map(\.name), ["Spider"])
    }

    /// A restore's rows, rolled back when they couldn't be saved. The next save of something else used to write
    /// them, without their files.
    func testWhatWasRolledBackIsNeverWritten() throws {
        let store = try FullPhone.store()
        let context = ModelContext(store)
        let kept = CustomSkill(name: "Hybrid picking")
        context.insert(kept)
        XCTAssertTrue(context.saveOrLog())

        context.insert(Exercise(name: "Spider"))
        FullPhone.fill()
        let saved = context.saveOrLog()
        FullPhone.makeRoom()
        XCTAssertFalse(saved)
        context.rollback()
        kept.name = "Sweep picking"         // an edit: there's nothing new to write
        XCTAssertTrue(context.saveOrLog())
        let reader = ModelContext(store)
        XCTAssertEqual(try reader.fetchCount(FetchDescriptor<Exercise>()), 0)
        XCTAssertEqual(try reader.fetch(FetchDescriptor<CustomSkill>()).map(\.name), ["Sweep picking"])
    }

    /// SwiftData's autosave calls `save()` itself, with nothing here to catch it. So does this.
    func testAnAutosaveWritesOnceWhatEarlierOnesCouldNot() throws {
        guard #available(iOS 18, *) else { throw XCTSkip("autosave is watched from iOS 18") }
        let store = try FullPhone.store()
        store.clearRowsWhenAutosaveFails()
        let context = store.mainContext
        context.autosaveEnabled = false
        context.insert(CustomSkill(name: "Hybrid picking"))
        try context.save()

        context.insert(Exercise(name: "Spider"))
        FullPhone.fill()
        let saves = (0..<2).map { _ in (try? context.save()) != nil }
        FullPhone.makeRoom()
        XCTAssertEqual(saves, [false, false])
        try context.save()
        XCTAssertEqual(try ModelContext(store).fetch(FetchDescriptor<Exercise>()).map(\.name), ["Spider"])
    }

    // MARK: - The switch a UI test fails a save with

    /// `-failSaveIn <file>` names a file only under `-uiTesting`, so no other launch fails a save.
    func testTheFailingSaveSwitchNeedsUITestingAndAFile() {
        let file = "Pocket/QuickJournalSheet.swift"
        XCTAssertEqual(UITestRuntime.parseFailSaveIn(in: ["app", "-uiTesting", "-failSaveIn", file]), file)
        XCTAssertNil(UITestRuntime.parseFailSaveIn(in: ["app", "-failSaveIn", file]), "not without -uiTesting")
        XCTAssertNil(UITestRuntime.parseFailSaveIn(in: ["app", "-uiTesting", "-failSaveIn"]), "not without a file")
        XCTAssertNil(UITestRuntime.parseFailSaveIn(in: ["app", "-uiTesting"]))
        XCTAssertNil(UITestRuntime.failingSaveFile, "the unit-test host names no file")
    }
}

/// A phone with no room left, for a test of a save that fails and then works. `ReadOnlyStore` never works again, and
/// `-failSaveIn` fails before SwiftData is asked, so neither shows what a failed save leaves behind (ADR 0318 D10).
/// While it's full, no file this process writes can grow past a kilobyte, and the store's write fails as it would there.
///
/// Core Data prints each of those failures as an error, and CI showed every one as a failed test. So nothing this
/// process prints to stderr is kept until `makeRoom()`. **Assert after it**, or a real failure isn't printed either.
@MainActor
enum FullPhone {
    private static var room = rlimit()
    private static var stderrKept: Int32 = -1

    static func fill() {
        signal(SIGXFSZ, SIG_IGN)        // or the first write past the limit ends the process
        getrlimit(RLIMIT_FSIZE, &room)
        var none = room
        none.rlim_cur = 1024
        setrlimit(RLIMIT_FSIZE, &none)
        fflush(stderr)
        stderrKept = dup(STDERR_FILENO)
        let nowhere = open("/dev/null", O_WRONLY)
        dup2(nowhere, STDERR_FILENO)
        close(nowhere)
    }

    static func makeRoom() {
        setrlimit(RLIMIT_FSIZE, &room)
        fflush(stderr)
        dup2(stderrKept, STDERR_FILENO)
        close(stderrKept)
    }

    /// A store with the app's models on disk, since one in memory writes no file.
    static func store() throws -> ModelContainer {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("FullPhone-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return try ModelContainer(for: Schema(PocketStore.models),
                                  configurations: ModelConfiguration(url: folder.appendingPathComponent("full.store")))
    }
}

/// A store that refuses saves, for a test of what a failed save does. SwiftData won't open an in-memory
/// store read-only, so this writes an empty store to a temporary file and opens it again with
/// `allowsSave: false`. The folder is left to the system's temporary-directory sweep.
enum ReadOnlyStore {
    @MainActor
    static func container(for types: [any PersistentModel.Type]) throws -> ModelContainer {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ReadOnlyStore-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("read-only.store")
        let schema = Schema(types)
        do {
            let writable = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url))
            try ModelContext(writable).save()
        }
        return try ModelContainer(for: schema,
                                  configurations: ModelConfiguration(schema: schema, url: url, allowsSave: false))
    }
}
