import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Where a restore has got to: `RestoreHost` moves it along, and `RestoreSection` says it.
enum RestorePhase: Equatable {
    case idle
    case reading
    case restoring
    case done(RestoreOutcome)

    /// What a finished restore did. The page measures its sizes again when this changes.
    var outcome: RestoreOutcome? {
        guard case let .done(outcome) = self else { return nil }
        return outcome
    }
}

/// What a restore puts over **Your data**: the file picker, *Restore this copy?* and its two alerts (ADR
/// 0188 S3).
///
/// **It hangs on the page, never on `RestoreSection`.** SwiftUI hands what hangs on a `Section` to its rows,
/// its header and its footer alike, so a `.sheet` there has several presenters for one item. That's how this
/// was built until pocket-582: *Restore this copy?* closed itself about a second after it opened, on iOS 18.5
/// and 26.5, and no copy could be restored (`docs/swiftdata-gotchas.md`).
private struct RestoreHost: ViewModifier {
    @Binding var phase: RestorePhase
    @Binding var isChoosing: Bool

    @Environment(\.modelContext) private var context

    @State private var pending: PendingRestore?
    @State private var failure: String?
    /// The restore's save failed, so nothing was added (ADR 0318).
    @State private var notSaved = false
    /// Held beside `pending` because cleanup has to outlive it: `.sheet(item:)` nils its binding
    /// before `onDismiss` runs, so a discard expressed in terms of `pending` would find nothing.
    @State private var working: URL?

    func body(content: Content) -> some View {
        content
            .modifier(CopyPicker(isChoosing: $isChoosing, picked: open))
            // `onDismiss` runs after the sheet has closed — after `restore` if the player confirmed, and
            // straight away if they cancelled — so it is the one place that catches both endings. The
            // copy in `tmp/` is a second full-size archive, and `tmp/` is not somewhere a player can see
            // or reclaim; `ExportSection` throws its export away on exactly the same reasoning.
            .sheet(item: $pending, onDismiss: discardPending) { arrival in
                ArchiveRestorePreviewSheet(pending: arrival) {
                    // The phase is set **synchronously**, before the task is spawned, because the sheet
                    // dismisses itself on the next line and `onDismiss` must be able to see that a
                    // restore is in flight. Setting it inside the task would leave a window where the
                    // cleanup below deletes the archive the write is still reading.
                    phase = .restoring
                    Task { await restore(arrival) }
                }
            }
            .onDisappear { discardPending() }
            .alert("Couldn’t open that archive", isPresented: presenting($failure)) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(failure ?? "")
            }
            .alert("Couldn’t restore", isPresented: $notSaved) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(Self.notSavedMessage)
            }
    }

    private func open(_ picked: Result<URL, any Error>) {
        switch picked {
        case let .success(url): Task { await inspect(url) }
        case .failure: failure = RestoreFailure.notAnArchive.message
        }
    }

    private func inspect(_ url: URL) async {
        phase = .reading
        switch await RestoreCoordinator.inspect(url, in: context) {
        case let .success(arrival):
            phase = .idle
            working = arrival.workingDirectory
            pending = arrival
        case let .failure(reason):
            phase = .idle
            failure = reason.message
        }
    }

    static let notSavedMessage = "Nothing was added. If this device is nearly full, freeing up some space "
        + "and restoring again should fix it."

    /// `pending` is deliberately **not** cleared here. The sheet dismisses itself, and
    /// `.sheet(item:)` nils the binding as it goes; doing both would set the same state twice while
    /// the dismissal is animating. `RoutineReceiveHost` leaves it to the sheet for the same reason.
    ///
    /// The files are written out of the zip **after** the rows are saved (D7), so the archive has to
    /// stay on disk for the whole of this — which is why the discard is here and not in `onDismiss`.
    private func restore(_ arrival: PendingRestore) async {
        let outcome = await RestoreCoordinator.restore(arrival, in: context)
        guard outcome.saved else {
            // Not *Couldn’t save*'s "it's still here": a restore that can't save takes its rows back out,
            // so there is nothing here to try again on (ADR 0318). Restoring again is the retry.
            phase = .idle
            notSaved = true
            RestoreCoordinator.discard(arrival.workingDirectory)
            working = nil
            return
        }
        phase = .done(outcome)
        RestoreCoordinator.discard(arrival.workingDirectory)
        working = nil
    }

    /// Delete the door's copy of the archive when the sheet closed **without** a restore.
    ///
    /// A restore in flight is still reading that copy, and cleans up after itself when it finishes.
    /// Deleting it here as well would be racing the one operation this door exists to complete.
    private func discardPending() {
        guard phase != .restoring, let working else { return }
        RestoreCoordinator.discard(working)
        self.working = nil
    }

    /// A `Bool` binding that clears the message when the alert closes — the same helper shape
    /// `RoutineReceiveHost` uses, kept local so neither owns the other's state.
    private func presenting(_ message: Binding<String?>) -> Binding<Bool> {
        Binding(get: { message.wrappedValue != nil },
                set: { if !$0 { message.wrappedValue = nil } })
    }
}

/// The system's file picker, for a zip.
private struct CopyPicker: ViewModifier {
    @Binding var isChoosing: Bool
    let picked: (Result<URL, any Error>) -> Void

    func body(content: Content) -> some View {
        #if DEBUG
        // A UI test that asks is handed its files without the picker (`RestoreCopySeed`).
        if RestoreCopySeed.isAsked() {
            content.onChange(of: isChoosing) { _, choosing in
                guard choosing, let file = RestoreCopySeed.next() else { return }
                isChoosing = false
                picked(.success(file))
            }
        } else {
            picker(over: content)
        }
        #else
        picker(over: content)
        #endif
    }

    /// A zip, because that is what an archive is. `.data` is not offered as a fallback: a picker
    /// that accepts anything is a picker that reports "not an archive" at a player who was allowed
    /// to choose a photo.
    private func picker(over content: Content) -> some View {
        content.fileImporter(isPresented: $isChoosing, allowedContentTypes: [.zip], onCompletion: picked)
    }
}

extension View {
    /// Give a page what a restore needs: the picker it opens on `isChoosing`, the sheet and the alerts.
    /// Goes on the page's `Form`, not on a section in it (`RestoreHost`).
    func restoresACopy(phase: Binding<RestorePhase>, isChoosing: Binding<Bool>) -> some View {
        modifier(RestoreHost(phase: phase, isChoosing: isChoosing))
    }
}
