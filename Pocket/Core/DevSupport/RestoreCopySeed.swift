#if DEBUG
import Foundation
import SwiftData

/// What **Restore from a copy…** is handed in a UI test, in place of the system's file picker (ADR 0188 S3):
/// first a file that isn't an archive, then, twice, a copy holding one drill, *Restored drill*, and a take of it.
///
/// The copy is written by the code that writes a real one (`ArchiveBuilder`, `ArchiveWriter`), so what the
/// test drives from there is the real path: the read, *Restore this copy?*, the rows and the take's audio.
/// The picker is the system's own screen, different from one iOS to the next, and the suite doesn't drive it.
///
/// **Two copies, for the test's two restores**, one it makes fail and one that works. After them comes the file
/// that isn't an archive again. *Restore this copy?* used to close itself, and a test that could ask as often as
/// it liked might have found it open once and passed.
enum RestoreCopySeed {

    static let drillName = "Restored drill"

    /// A seventh of a megabyte, so the sizes on the page change whatever else is there. They're shown to a tenth.
    private static let takeLength: TimeInterval = 15

    @MainActor private static var handedOver = 0

    @MainActor
    static func isAsked(arguments: [String] = CommandLine.arguments) -> Bool {
        arguments.contains(UITestHooks.launchArgument) && arguments.contains(UITestHooks.restoreCopyArgument)
    }

    @MainActor
    static func next() -> URL? {
        handedOver += 1
        return handedOver == 2 || handedOver == 3 ? copy() : notAnArchive()
    }

    private static func notAnArchive() -> URL? {
        let file = FileManager.default.temporaryDirectory.appending(path: "Shopping.zip", directoryHint: .notDirectory)
        return (try? Data("eggs, strings, plectrums".utf8).write(to: file)) == nil ? nil : file
    }

    /// New ids each time, so the library never has it already and the restore always adds it.
    @MainActor
    private static func copy() -> URL? {
        let folder = FileManager.default.temporaryDirectory
        let uid = UUID()
        let fileName = RecordingStore.fileName(for: uid)
        let audio = folder.appending(path: fileName, directoryHint: .notDirectory)
        guard (try? SampleToneGenerator.writeSample(duration: takeLength, to: audio,
                                                    settings: TakeRecorder.settings)) != nil
        else { return nil }
        defer { try? FileManager.default.removeItem(at: audio) }

        let drill = Exercise(name: drillName)
        var source = ArchiveSource()
        source.exercises = [drill]
        source.recordings = [Recording(fileName: fileName, duration: takeLength, uid: uid, exercise: drill)]
        let archive = ArchiveBuilder.snapshot(from: source, appVersion: "UI test", includesTakeAudio: true)
        return try? ArchiveWriter.write(archive, takesDirectory: folder).zipURL
    }

    /// Take what the last test restored back out, on every UI-test launch, so the next one finds the library
    /// it expects. The takes first: deleting a drill leaves its takes behind with no owner.
    @MainActor
    static func removeLeftovers(from context: ModelContext, arguments: [String] = CommandLine.arguments) {
        guard arguments.contains(UITestHooks.launchArgument) else { return }
        let drills = ((try? context.fetch(FetchDescriptor<Exercise>())) ?? []).filter { $0.name == drillName }
        guard !drills.isEmpty else { return }
        for take in drills.flatMap(\.recordings) {
            try? RecordingStore.delete(fileName: take.fileName)
            context.delete(take)
        }
        drills.forEach(context.delete)
        context.saveOrLog()
    }
}
#endif
