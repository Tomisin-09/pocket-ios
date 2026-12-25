import SwiftData
import SwiftUI

/// Home's **routine** work, split out of `HomeView` to keep that file under the 400-line cap: the two
/// things Home does for practice reminders (ADR 0186) that nowhere else can. (The recent-routines rail
/// that also lived here moved to the Practice hub's Routines shelf, ADR 0257 D4.)
///
/// **Why the reminder work is here and not in `PracticeReminder`.** Both jobs need to turn a `uid`
/// into a routine, which needs a `ModelContext`. `PracticeReminder` is deliberately given only
/// `uid`s: it schedules and cancels, and knows nothing about the store. Home is the first screen in
/// the app and already owns the container, so it is where the two meet.
extension HomeView {

    // MARK: - Reminders (ADR 0186)

    /// Resolve what a tap asked for, a reminder's routine or something just sent (ADR 0399), and push it.
    ///
    /// Called from both `onChange` (a tap while the app is running) and `onAppear` (a **cold**
    /// launch, where the delegate is handed the tap before any view exists) — one path, so the
    /// launch case cannot be the one that was never tested.
    ///
    /// **The uid is consumed whether or not it resolves.** An unresolved uid means the routine is
    /// gone: Home says nothing and leaves whatever is open alone, which is D3's failure mode after the
    /// sweep has been missed, and D6 requires it to degrade quietly rather than trap. Leaving it
    /// unconsumed would retry the same dead lookup on every appear.
    ///
    /// **It takes the place of whatever is open, and asks first when that would lose something**
    /// (ADR 0387): an edit, a tab being written, a routine being played. There's nothing to do for someone
    /// already in its routine, reading, editing or playing it: a reminder comes at the time you practise. With one
    /// of its blocks open over it, the tap goes back to the routine.
    func openWhatWasTapped() {
        switch notificationRouter.consume() {
        case .routine(let uid): openRoutine(uid)
        case .exercise(let uid): openExercise(uid)
        case nil: return
        }
    }

    func openRoutine(_ uid: UUID) {
        guard let routine = storedRoutine(uid), !root.isBusy(with: uid) else { return }
        root.leaveFromOutside { openingRoutine = routine }
    }

    func storedRoutine(_ uid: UUID) -> Routine? {
        let all = (try? context.fetch(FetchDescriptor<Routine>())) ?? []
        return all.first { $0.uid == uid }
    }

    private func openExercise(_ uid: UUID) {
        let found = try? context.fetch(FetchDescriptor<Exercise>(predicate: #Predicate { $0.uid == uid }))
        guard let exercise = found?.first else { return }
        root.leaveFromOutside { openingExercise = exercise }
    }

    /// The launch sweep (D3): drop every pending reminder whose routine no longer exists.
    ///
    /// The delete path cancels too, and that is the version which looks correct in review and fails
    /// on a path nobody listed — a cascade delete, a future bulk action. This one
    /// asks the *system* what it is still holding, which is the only source of truth about a request
    /// that has already left the app.
    ///
    /// **A failed fetch does nothing, rather than sweeping.** `reconcile` takes the set of live
    /// routines and cancels everything outside it, so an empty result from a store that simply
    /// failed to read would cancel every reminder the player has. Same reason the caller awaits
    /// seeding first: a store mid-population also looks like a store with no routines in it.
    func sweepOrphanedReminders() async {
        guard let all = try? context.fetch(FetchDescriptor<Routine>()) else { return }
        await practiceReminder.reconcile(liveRoutineUIDs: Set(all.map(\.uid)))
    }
}
