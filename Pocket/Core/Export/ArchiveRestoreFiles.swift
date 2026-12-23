import Foundation

/// Putting an archive's files back in the library — **after** their rows exist (ADR 0188 D7).
///
/// ADR 0182's `OrphanSweep.run` builds its referenced set from every row in the store, so a file
/// written into `Recordings/` or `References/` before its row exists is, for that window, an orphan by
/// the sweep's own definition — and *Reclaim space* is a button the player can press at any moment.
/// The ordering is therefore not a preference: `RestoreCoordinator` inserts and saves the rows, and
/// only then calls `write`.
///
/// **They come out of the zip before that, into the restore's own folder** (`stage`), where the sweep
/// never looks. `write` only has to move them, which takes no time and no room.
///
/// `nonisolated`, and it takes plain `[String: ZipEntry]` rather than the model graph, so inflating
/// and writing a library's worth of take audio happens off the main actor.
enum ArchiveRestoreFiles {

    /// What a file pass actually did.
    struct Outcome: Sendable, Equatable {
        /// Files written.
        var written: [String] = []
        /// Files already on disk, left alone.
        var skipped: [String] = []
        /// Files whose bytes would not come out of the zip, or would not write.
        var failed: [String] = []
        /// Whether one of those came out of the zip and then wouldn't write, as on a full phone.
        var couldNotWrite = false

        var isClean: Bool { failed.isEmpty }

        fileprivate mutating func add(_ other: Outcome) {
            written += other.written
            skipped += other.skipped
            failed += other.failed
            couldNotWrite = couldNotWrite || other.couldNotWrite
        }
    }

    /// Write what the library is missing out of `archive` into `folder`, before anything is added to the
    /// library. Says whether there was room for all of it.
    ///
    /// The files are the part of a restore that needs room and time, so they go first. Written after the
    /// rows, a recording that didn't fit, or that an app closed part-way never reached, was lost for good:
    /// its row was in the library by then, and the next restore of the same copy skipped it, and the
    /// recording with it. Now a phone without the room adds nothing, and restoring again is the retry.
    ///
    /// A file that won't come out of the zip isn't a reason to stop: its row lands without it, as a take
    /// does whose recording was never in the copy (`RestorePlan.takeAudioMissing`).
    nonisolated static func stage(_ archive: ReadArchive,
                                  in folder: URL,
                                  takesDirectory: URL?,
                                  attachmentsDirectory: URL?,
                                  fileManager: FileManager = .default) -> Bool {
        func missing(_ entries: [String: ZipEntry], from directory: URL?) -> [String: ZipEntry] {
            guard let directory else { return [:] }
            return entries.filter { !fileManager.fileExists(atPath: directory.appending(path: $0.key).path) }
        }
        return !write(takes: missing(archive.takeAudio, from: takesDirectory),
                      attachments: missing(archive.referenceImages, from: attachmentsDirectory),
                      from: archive.zip,
                      takesDirectory: folder.appending(path: stagedTakes, directoryHint: .isDirectory),
                      attachmentsDirectory: folder.appending(path: stagedAttachments, directoryHint: .isDirectory),
                      fileManager: fileManager).couldNotWrite
    }

    private static let stagedTakes = "takes"
    private static let stagedAttachments = "references"

    /// Write take audio and reference pictures out of `zip`, or move them from where `stage` put them.
    ///
    /// - Parameters:
    ///   - takes: entries to write into `takesDirectory`, keyed by leaf name.
    ///   - attachments: entries to write into `attachmentsDirectory`, keyed by leaf name.
    ///   - staged: the folder `stage` was given. A file that isn't in it comes out of the zip.
    ///   - takesDirectory: `RecordingStore.directory()` in the app, a throwaway container in tests.
    ///     `nil` writes none, which is what a caller with no container should do rather than guessing.
    nonisolated static func write(takes: [String: ZipEntry],
                                  attachments: [String: ZipEntry],
                                  from zip: ZipArchiveReader,
                                  staged: URL? = nil,
                                  takesDirectory: URL?,
                                  attachmentsDirectory: URL?,
                                  fileManager: FileManager = .default) -> Outcome {
        var outcome = write(takes, into: takesDirectory, from: zip,
                            staged: staged?.appending(path: stagedTakes), fileManager: fileManager)
        outcome.add(write(attachments, into: attachmentsDirectory, from: zip,
                          staged: staged?.appending(path: stagedAttachments), fileManager: fileManager))
        return outcome
    }

    /// One directory's worth.
    ///
    /// **An existing file is never overwritten.** A leaf name is `<uid>.<ext>` in both directories,
    /// minted once when the file was first stored, so a name already on disk is the same file — from an
    /// earlier restore of this archive, because its row was never gone, or because another row names it
    /// (a reference file attached in two places is one file, ADR 0264 D3). Overwriting would spend the
    /// time to reproduce a file that is already there, and would do it by truncating the real one first:
    /// the failure mode is a take destroyed by the operation that was restoring it.
    private nonisolated static func write(_ entries: [String: ZipEntry],
                                          into directory: URL?,
                                          from zip: ZipArchiveReader,
                                          staged: URL?,
                                          fileManager: FileManager) -> Outcome {
        var outcome = Outcome()
        guard let directory, !entries.isEmpty else { return outcome }
        guard (try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)) != nil else {
            return Outcome(failed: entries.keys.sorted(), couldNotWrite: true)
        }

        for name in entries.keys.sorted() {
            guard let entry = entries[name] else { continue }
            // The leaf is used as a path component, so it is checked here as well as at the reader.
            // `ZipArchiveReader` already rejects a traversal path, and this is the second lock on the
            // one operation in a restore that writes somewhere the player did not name.
            guard isSafeLeaf(name) else {
                outcome.failed.append(name)
                continue
            }
            let destination = directory.appending(path: name, directoryHint: .notDirectory)
            if fileManager.fileExists(atPath: destination.path) {
                outcome.skipped.append(name)
                continue
            }
            if let staged, (try? fileManager.moveItem(at: staged.appending(path: name), to: destination)) != nil {
                outcome.written.append(name)
                continue
            }
            guard let bytes = try? zip.data(for: entry) else {
                outcome.failed.append(name)
                continue
            }
            do {
                try bytes.write(to: destination, options: .atomic)
                outcome.written.append(name)
            } catch {
                outcome.failed.append(name)
                outcome.couldNotWrite = true
            }
        }
        return outcome
    }

    /// Whether a name is a plain leaf rather than a path.
    ///
    /// `appending(path:)` would happily interpret a `/` in a name as a directory separator, so a name
    /// that survived the reader by being relative and harmless-looking still has to be one component
    /// before it becomes a file.
    private nonisolated static func isSafeLeaf(_ name: String) -> Bool {
        !name.isEmpty && name != "." && name != ".."
            && !name.contains("/") && !name.contains("\\") && !name.contains("\0")
    }
}
