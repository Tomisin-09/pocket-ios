import Foundation
import os
import OSLog
import SwiftData

/// The store's logger: what `saveOrLog()` writes when a save fails.
enum StoreLog {
    static let log = Logger(subsystem: "click.decooperations.pocket", category: "store")
}

extension ModelContext {
    /// Save, and if it fails, say so in the device's log instead of throwing the error away.
    ///
    /// Until 1.6.1 nearly every save in the app was `try? context.save()`. If one failed (a full disk is
    /// the likely way), the change stayed on screen, was gone after the next launch, and nothing anywhere
    /// recorded it. This is the one way to save that carries on after a failure. It logs the error under
    /// the `store` category, with the file and line that saved, and returns whether the save worked. A
    /// caller with something to do on failure reads the result. The rest ignore it, as they ignored the
    /// error before, so swapping it in changes nothing a player sees.
    ///
    /// It only logs. Nothing leaves the device (ADR 0239). The error's domain and code are logged in the
    /// clear, so a sysdiagnose says what failed. Its description is marked private, because a SwiftData
    /// error can quote a model's values, and those are the player's.
    ///
    /// `.swiftlint.yml`'s `save_error_discarded` rule bans `try? ….save()`, so this stays the only way.
    @discardableResult
    func saveOrLog(fileID: StaticString = #fileID, line: UInt = #line) -> Bool {
        do {
            #if DEBUG
            if SaveFailureDrill.fails(in: "\(fileID)") { throw SaveFailureDrill.Failure() }
            #endif
            clearRowsThatFailed()
            try save()
            return true
        } catch {
            let site = "\(fileID):\(line)"
            let nsError = error as NSError
            StoreLog.log.error("""
                Save failed at \(site, privacy: .public): \(nsError.domain, privacy: .public) \
                \(nsError.code, privacy: .public): \(nsError.localizedDescription, privacy: .private)
                """)
            return false
        }
    }

    /// Lets go of the copies SwiftData keeps of new rows it couldn't write, so the save that follows writes each
    /// row once (ADR 0318 D10). Every save that fails leaves another copy, and the next that worked wrote them
    /// all: two failures and a *Try again* made three of a song. Any count clears them, once there's room for
    /// one, so it comes before the save and not after the failure. One row is enough, of a type that's about to
    /// be written, which the store is sure to hold.
    func clearRowsThatFailed() {
        func count<Model: PersistentModel>(_ row: Model) {
            var one = FetchDescriptor<Model>()
            one.fetchLimit = 1
            _ = try? fetchCount(one)
        }
        if let row = insertedModelsArray.first ?? changedModelsArray.first ?? deletedModelsArray.first { count(row) }
    }
}

extension ModelContainer {
    /// The same for SwiftData's own autosave, which on a full phone fails every few seconds with nothing of ours to
    /// catch it (ADR 0318 D10). The main context posts `willSave` before each save and `didSave` after one that
    /// worked. When the last never got there, the next counts first. Until one fails, this does nothing.
    ///
    /// Not on iOS 17, where a count inside a save has never been tried: `saveOrLog()` still counts there.
    @MainActor
    func clearRowsWhenAutosaveFails() {
        guard #available(iOS 18, *) else { return }
        let last = LastSave()
        let center = NotificationCenter.default
        center.addObserver(forName: ModelContext.willSave, object: mainContext, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                if last.failed { self?.mainContext.clearRowsThatFailed() }
                last.failed = true
            }
        }
        center.addObserver(forName: ModelContext.didSave, object: mainContext, queue: .main) { _ in
            MainActor.assumeIsolated { last.failed = false }
        }
    }
}

/// Whether the main context's last save failed. True from the moment it starts until it says it worked.
@MainActor
private final class LastSave {
    var failed = false
}

#if DEBUG
/// `-failSaveIn` (ADR 0318): the first save from the file a UI test names fails, once, so the test can
/// see *Couldn’t save* and then watch *Try again* work. Debug builds only, and only under `-uiTesting`
/// (`UITestRuntime.failingSaveFile`), so no build a player holds can fail a save on purpose.
enum SaveFailureDrill {
    struct Failure: Error {}

    private static let pending = OSAllocatedUnfairLock<String?>(initialState: UITestRuntime.failingSaveFile)

    /// Whether this save should fail. True once, for the named file, then never again.
    static func fails(in fileID: String) -> Bool {
        pending.withLock { file in
            guard file == fileID else { return false }
            file = nil
            return true
        }
    }
}
#endif
