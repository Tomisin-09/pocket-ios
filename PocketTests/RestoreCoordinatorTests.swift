import SwiftData
import XCTest
@testable import Pocket

/// The door's own copy of the archive, and what happens to it (ADR 0188 S3).
///
/// An empty in-memory container is enough: `inspect` only *fetches*, and the project's test-host trap
/// is about inserting a graph. Nothing here inserts one.
///
/// **The class is deliberately not `@MainActor`; the test methods are.** A `@MainActor` class whose
/// `setUp`/`tearDown` hold a fixture is the shape that has failed CI five times
/// (`ci-swift6-xcode16-strictness`): an override cannot add isolation its superclass method lacks, so
/// the property silently inherits the class annotation and Xcode 16 rejects touching it from
/// `setUpWithError`. The fixture here is a `URL` and needs no actor, so it stays nonisolated and the
/// annotation goes where the main-actor work actually is — `PracticeAudioEngineTests`' idiom, proven
/// green on CI.
final class RestoreCoordinatorTests: XCTestCase {

    private var root: URL!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory
            .appending(path: "RestoreCoordinatorTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    @MainActor
    private func makeContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Song.self, Loop.self, Marker.self, JournalEntry.self, Exercise.self,
            Routine.self, RoutineItem.self, Recording.self, TakeNote.self, PracticeRun.self,
            Goal.self, LongTermGoal.self, SavedChord.self, SavedProgression.self, WrittenTab.self,
            MetronomePreset.self, MissedQuizQuestion.self, QuizBestTime.self, Profile.self,
            ReferenceLink.self,
            configurations: config)
        return ModelContext(container)
    }

    /// An archive on disk, written by the real exporter and left where a picker would hand it over.
    private func pickedArchive() throws -> URL {
        var archive = PracticeArchive(exportedAt: ArchiveFixture.date, appVersion: "1.2 (5)",
                                      includesTakeAudio: false)
        archive.exercises = [ArchiveFixture.exercise(uid: UUID())]
        let exported = try ArchiveWriter.write(archive, takesDirectory: nil,
                                               fileManager: .default, temporaryDirectory: root)
        // Move it out of the export's working directory, then take that directory away — a picked
        // file is not one this app is holding open.
        let picked = root.appending(path: "chosen.zip", directoryHint: .notDirectory)
        try FileManager.default.moveItem(at: exported.zipURL, to: picked)
        try FileManager.default.removeItem(at: exported.workingDirectory)
        return picked
    }

    @MainActor
    func testInspectingAnArchiveReportsWhatItWouldAdd() async throws {
        let context = try makeContext()
        guard case let .success(pending) = await RestoreCoordinator.inspect(try pickedArchive(), in: context) else {
            return XCTFail("a real export should open")
        }
        defer { RestoreCoordinator.discard(pending.workingDirectory) }

        XCTAssertEqual(pending.plan.landingCount, 1)
        XCTAssertEqual(pending.plan.lines.first?.kind, .exercises)
    }

    /// **The assertion that pins the reason the copy exists.** A picked file lives behind a security
    /// scope that closes when `inspect` returns, and `ZipArchiveReader` memory-maps what it opens —
    /// so a restore reading take audio *after* the player confirms would be reading a map into a file
    /// the app is no longer permitted to touch. Deleting the source here stands in for that: if the
    /// door were reading the picked file directly, everything below would fail.
    @MainActor
    func testTheArchiveStaysReadableAfterTheChosenFileIsGone() async throws {
        let context = try makeContext()
        let picked = try pickedArchive()

        guard case let .success(pending) = await RestoreCoordinator.inspect(picked, in: context) else {
            return XCTFail("a real export should open")
        }
        defer { RestoreCoordinator.discard(pending.workingDirectory) }

        try FileManager.default.removeItem(at: picked)
        XCTAssertFalse(FileManager.default.fileExists(atPath: picked.path), "precondition")

        let entry = try XCTUnwrap(pending.read.zip.entry(endingIn: "practice.json"))
        XCTAssertNoThrow(try pending.read.zip.data(for: entry),
                         "the door reads its own copy, not the file the player chose")
    }

    /// **A restore that can't save adds nothing** (ADR 0318). It says so, writes no file, and takes its
    /// rows back out of the context: left there, they could be saved later without their files, which is
    /// the state 0188 D7's order exists to rule out. The same archive restores into a store that saves.
    @MainActor
    func testARestoreThatCantSaveAddsNothing() async throws {
        let refusingStore = try ReadOnlyStore.container(for: PocketStore.models)
        let refusing = ModelContext(refusingStore)
        guard case let .success(pending) = await RestoreCoordinator.inspect(try pickedArchive(), in: refusing) else {
            return XCTFail("a real export should open")
        }
        defer { RestoreCoordinator.discard(pending.workingDirectory) }
        let outcome = await RestoreCoordinator.restore(pending, in: refusing, takesDirectory: root,
                                                       attachmentsDirectory: root)
        XCTAssertFalse(outcome.saved)
        XCTAssertEqual(outcome.rowsAdded, 0)
        XCTAssertEqual(outcome.takeFilesWritten, 0)
        XCTAssertFalse(refusing.hasChanges, "the rows came back out, so no later save can keep them")
        XCTAssertTrue(refusing.insertedModelsArray.isEmpty)
        // Read through a fresh context: the one that failed can't be trusted to say what's stored
        // (`SaveOrLogTests.testARollbackAfterAFailedSaveLeavesNothingToSave`).
        XCTAssertEqual(try ModelContext(refusingStore).fetch(FetchDescriptor<Exercise>()).count, 0)

        let saving = try makeContext()
        let restored = await RestoreCoordinator.restore(pending, in: saving, takesDirectory: root,
                                                        attachmentsDirectory: root)
        XCTAssertTrue(restored.saved)
        XCTAssertEqual(try saving.fetchCount(FetchDescriptor<Exercise>()), 1)
    }

    /// A copy with one drill, a take of it and a reference picture, as the real exporter writes it.
    private func pickedArchiveWithFiles() throws -> URL {
        let from = root.appending(path: "Before", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: from, withIntermediateDirectories: true)
        for name in ["take.m4a", "picture.jpg"] {
            try Data(repeating: 0x37, count: 5000).write(to: from.appending(path: name, directoryHint: .notDirectory))
        }
        let drill = UUID()
        var archive = PracticeArchive(exportedAt: ArchiveFixture.date, appVersion: "1.2 (5)", includesTakeAudio: true)
        archive.exercises = [ArchiveFixture.exercise(uid: drill, references: [
            ArchiveFixture.reference(uid: UUID(), attachmentFileName: "picture.jpg")
        ])]
        archive.takes = [ArchiveFixture.take(uid: UUID(), fileName: "take.m4a", exerciseUID: drill)]
        return try ArchiveWriter.write(archive, takesDirectory: from, attachmentsDirectory: from,
                                       temporaryDirectory: root).zipURL
    }

    /// **A phone with no room for the recordings adds nothing, and restoring again brings them** (0188 S3).
    /// The rows went in first, and they fitted, so the takes stayed without their sound: the next restore of
    /// the same copy skipped them as already here.
    @MainActor
    func testARestoreThatDoesNotFitAddsNothing() async throws {
        let library = root.appending(path: "After", directoryHint: .isDirectory)
        let context = try makeContext()
        guard case let .success(pending) = await RestoreCoordinator.inspect(try pickedArchiveWithFiles(), in: context)
        else { return XCTFail("a real export should open") }
        defer { RestoreCoordinator.discard(pending.workingDirectory) }

        FullPhone.fill()
        let refused = await RestoreCoordinator.restore(pending, in: context, takesDirectory: library,
                                                       attachmentsDirectory: library)
        FullPhone.makeRoom()
        XCTAssertFalse(refused.saved)
        XCTAssertEqual(refused.rowsAdded, 0)
        XCTAssertFalse(context.hasChanges)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Exercise>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Recording>()), 0)
        XCTAssertFalse(FileManager.default.fileExists(atPath: library.path), "no file either")

        let restored = await RestoreCoordinator.restore(pending, in: context, takesDirectory: library,
                                                        attachmentsDirectory: library)
        XCTAssertTrue(restored.saved)
        XCTAssertEqual(restored.rowsAdded, 2)
        XCTAssertEqual(restored.takeFilesWritten, 1, "the recording came with its row")
    }

    /// **A picture isn't a recording.** The files pass writes both, and the line a restore ends on says how many
    /// *recordings* came back: a copy with one take and one reference picture used to say two.
    @MainActor
    func testAReferencePictureIsNotCountedAsARecording() async throws {
        let library = root.appending(path: "After", directoryHint: .isDirectory)
        let context = try makeContext()
        guard case let .success(pending) = await RestoreCoordinator.inspect(try pickedArchiveWithFiles(), in: context)
        else { return XCTFail("a real export should open") }
        defer { RestoreCoordinator.discard(pending.workingDirectory) }
        let outcome = await RestoreCoordinator.restore(pending, in: context, takesDirectory: library,
                                                       attachmentsDirectory: library)

        XCTAssertEqual(outcome.takeFilesWritten, 1)
        XCTAssertEqual(outcome.rowsAdded, 2, "the drill and its take; a reference comes with its drill")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: library.path).sorted(),
                       ["picture.jpg", "take.m4a"], "both files came back, so there was a picture to miscount")
    }

    @MainActor
    func testDiscardingRemovesTheCopy() async throws {
        let context = try makeContext()
        guard case let .success(pending) = await RestoreCoordinator.inspect(try pickedArchive(), in: context) else {
            return XCTFail("a real export should open")
        }
        XCTAssertTrue(FileManager.default.fileExists(atPath: pending.workingDirectory.path))

        RestoreCoordinator.discard(pending.workingDirectory)
        XCTAssertFalse(FileManager.default.fileExists(atPath: pending.workingDirectory.path))
        RestoreCoordinator.discard(pending.workingDirectory)
    }

    /// A refused file must not leave a full-size copy of itself in `tmp/`, which the player cannot see
    /// or reclaim — `ArchiveWriter` takes the same care on its own error path.
    @MainActor
    func testARefusedFileLeavesNothingBehind() async throws {
        let context = try makeContext()
        let notAnArchive = root.appending(path: "notes.txt", directoryHint: .notDirectory)
        try Data("just some text".utf8).write(to: notAnArchive)

        let before = try countOfTemporaryRestoreDirectories()
        guard case let .failure(failure) = await RestoreCoordinator.inspect(notAnArchive, in: context) else {
            return XCTFail("a text file is not an archive")
        }
        XCTAssertEqual(failure, .notAnArchive)
        XCTAssertEqual(try countOfTemporaryRestoreDirectories(), before,
                       "a refused file leaves no working directory behind")
    }

    private func countOfTemporaryRestoreDirectories() throws -> Int {
        let contents = try FileManager.default.contentsOfDirectory(
            at: FileManager.default.temporaryDirectory, includingPropertiesForKeys: nil)
        return contents.filter { $0.lastPathComponent.hasPrefix("RedMoonRestore-") }.count
    }
}
