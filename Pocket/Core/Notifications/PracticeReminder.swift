import Foundation
import Observation
import SwiftData
import UserNotifications

/// The **side-effecting half** of the practice reminder (ADR 0186 D4): it owns the pending
/// notification requests and the stored schedules. Every *decision* is delegated to
/// `PracticeReminderPlan`, which is pure and unit-tested; this type carries them out, against a
/// `ReminderCentre` that is iOS or a test's stand-in for it (ADR 0409 D4).
///
/// It shares its shape with `DiagnosticsRecorder` (ADR 0183 D5), and with the trial reminder that
/// went with the paywall (ADR 0237), for the reason they all share: nothing here fails loudly. A
/// reminder that should not have fired looks like nothing at all until it lands on a device, and so
/// does one that never fires.
///
/// **Storage is `UserDefaults`, not SwiftData.** ADR 0186 adds no `@Model`, no field and no
/// migration — one schedule per routine, JSON under a `uid`-keyed name. A reminder is a setting, not
/// practice history, and keeping it out of the store is what lets this ship against a schema frozen
/// for review.
///
/// **Local notifications only.** No `aps-environment` and no push server: AGENTS.md forbids
/// entitlements the app doesn't exercise, and ADR 0113 keeps the app account-free, so there is no
/// address to mail. Server-side re-engagement is not declined here so much as structurally
/// unavailable.
@MainActor
@Observable
final class PracticeReminder {

    /// A routine's name and how many blocks it has, which is what its notification says.
    typealias Material = (name: String, blockCount: Int)

    private let defaults: UserDefaults

    /// iOS, or a test's stand-in for it. `nil` in previews and in tests of something else: nothing is asked, and nothing is
    /// scheduled.
    private let centre: (any ReminderCentre)?

    /// Where a routine's name and length come from when it isn't the one that's open. `nil` for one that's gone.
    @ObservationIgnored private let material: @MainActor (UUID) -> Material?

    /// **What iOS last said about notifications** (ADR 0186 D5), for every screen that shows a reminder and for the widget
    /// (ADR 0409 D3). `nil` until it's been read, and while iOS has its question up.
    private(set) var permission: NotificationPermission?
    @ObservationIgnored private var isAsking = false

    /// Whether the time would come and nothing ring, for the widget. `nil` until iOS has been read. Left with the question
    /// still up, Red Moon hasn't been allowed anything, so that's a yes.
    var isSilent: Bool? { permission.map { !$0.canDeliver } ?? (isAsking ? true : nil) }

    /// **The observable state, and the reason it is held in memory at all.**
    ///
    /// Everything here persists to `UserDefaults`, and the first version of this type read and wrote
    /// it there directly — no stored properties but two `let`s. That compiles, passes every unit
    /// test, and is **silently broken in the UI**: `@Observable` tracks *stored properties*, and
    /// writing to `UserDefaults` mutates none of them, so a view reading `schedule(for:)` in its
    /// body is never invalidated when a schedule changes. On device this looked like a lag — the
    /// weekday strip stayed after the toggle went off, and appeared only when some unrelated change
    /// happened to repaint the screen (device-verified 2026-09-02).
    ///
    /// So the dictionary is the read path and `UserDefaults` is the mirror, rather than the other
    /// way round. Loaded once at `init`, which also makes every read cheap enough to call from a
    /// `body`.
    private var schedules: [UUID: PracticeReminderPlan.Schedule]

    /// The days and time a routine's reminder **starts** at when it is first switched on
    /// (ADR 0186 D12) — set in Settings ▸ Practice, per ADR 0163's second door.
    ///
    /// A default, and nothing more: changing it never reaches a routine whose reminder is already
    /// set, because that would be the app rescheduling an appointment the player made. Its own
    /// `isOn` is meaningless and always stored as `false` — a global switch that armed every routine
    /// at once is not a thing this feature has.
    private(set) var defaultSchedule: PracticeReminderPlan.Schedule

    init(defaults: UserDefaults = .standard, centre: (any ReminderCentre)?,
         material: @escaping @MainActor (UUID) -> Material? = { _ in nil }) {
        self.defaults = defaults
        self.centre = centre
        self.material = material

        var loaded: [UUID: PracticeReminderPlan.Schedule] = [:]
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(Key.prefix) {
            guard let uid = UUID(uuidString: String(key.dropFirst(Key.prefix.count))),
                  let data = defaults.data(forKey: key),
                  let stored = try? JSONDecoder().decode(
                    PracticeReminderPlan.Schedule.self, from: data) else { continue }
            loaded[uid] = stored
        }
        self.schedules = loaded

        if let data = defaults.data(forKey: Key.defaultSchedule),
           let stored = try? JSONDecoder().decode(PracticeReminderPlan.Schedule.self, from: data) {
            self.defaultSchedule = stored
        } else {
            self.defaultSchedule = .unset
        }
    }

    // MARK: - Schedules

    private func storageKey(_ routineUID: UUID) -> String {
        "\(Key.prefix)\(routineUID.uuidString)"
    }

    private enum Key {
        static let prefix = "practiceReminder."
        /// Deliberately **outside** `prefix`, so the default can never be loaded as, or swept away
        /// with, a routine's own schedule.
        static let defaultSchedule = "practiceReminderDefault"
    }

    /// Set the starting position for a *new* reminder. Never touches one already set.
    func setDefaultSchedule(_ schedule: PracticeReminderPlan.Schedule) {
        var stored = schedule
        stored.isOn = false
        defaultSchedule = stored
        if let data = try? JSONEncoder().encode(stored) {
            defaults.set(data, forKey: Key.defaultSchedule)
        }
    }

    /// The schedule stored for a routine, or — when it has none — the player's default with `isOn`
    /// off, so switching the reminder on starts from the days and time they usually choose.
    ///
    /// A routine with no stored schedule and one that was explicitly switched off are the same thing
    /// as far as *firing* goes, on purpose: both mean nothing fires, and neither is a fact about the
    /// player worth keeping apart.
    func schedule(for routineUID: UUID) -> PracticeReminderPlan.Schedule {
        guard let stored = schedules[routineUID] else {
            var starting = defaultSchedule
            starting.isOn = false
            return starting
        }
        return stored
    }

    /// Whether any routine has a reminder switched on — drives the Settings row's summary, without
    /// that row needing to know how schedules are stored.
    func hasAnyReminder() -> Bool {
        schedules.values.contains(where: \.isOn)
    }

    /// Every routine whose reminder is on and will go off, for the reminder's widget (ADR 0406).
    var goingOff: [UUID: PracticeReminderPlan.Schedule] {
        schedules.filter { !PracticeReminderPlan.requests(for: $0.value, routineUID: $0.key).isEmpty }
    }

    /// Record what the player asked for, and bring the pending requests in line with it.
    ///
    /// - Parameters:
    ///   - name: the routine's name, for the notification's title (D7). Passed in on every call
    ///     rather than stored, so a **rename** is picked up the next time this runs — the content of
    ///     a pending request is fixed at schedule time and cannot be edited in place.
    ///   - blockCount: how many blocks it has, for the body. A fact about the material, in the same
    ///     grammar Jump back in uses.
    func setSchedule(_ schedule: PracticeReminderPlan.Schedule,
                     for routineUID: UUID,
                     name: String,
                     blockCount: Int) {
        // The dictionary first, so the view observing it invalidates; `UserDefaults` mirrors it.
        schedules[routineUID] = schedule
        if let data = try? JSONEncoder().encode(schedule) {
            defaults.set(data, forKey: storageKey(routineUID))
        }
        apply(schedule, routineUID: routineUID, name: name, blockCount: blockCount)
    }

    /// Re-apply a routine's stored schedule against its current name and block count. Idempotent —
    /// the identifiers are fixed, so this replaces rather than stacks — and cheap enough to call
    /// whenever the routine screen opens or saves, which is how a rename reaches a pending request.
    func refresh(routineUID: UUID, name: String, blockCount: Int) {
        apply(schedule(for: routineUID), routineUID: routineUID, name: name, blockCount: blockCount)
    }

    // MARK: - Cancelling (ADR 0186 D3)

    /// Drop a routine's reminders and forget its schedule. Called from the routine's delete path.
    ///
    /// Takes a `uid` rather than a `Routine`, which is what makes it callable from a delete closure
    /// that has already given up its model object — and from `reconcile`, where the routine is gone
    /// by definition.
    func cancel(routineUID: UUID) {
        schedules.removeValue(forKey: routineUID)
        defaults.removeObject(forKey: storageKey(routineUID))
        takeBack(routineUID)
    }

    /// **The sweep that actually holds** (ADR 0186 D3). Drops every pending request whose routine no
    /// longer resolves, and every stored schedule likewise.
    ///
    /// The delete path cancels too, and that is the version which looks correct in review and fails
    /// on a path nobody listed: a cascade delete or a future bulk action can remove a routine without routing through the row-delete handler. `getPendingNotificationRequests`
    /// is the only source of truth about what the **system** still holds — the app's own bookkeeping
    /// is exactly what would be wrong in that case.
    ///
    /// It matters because an orphan does not sit quietly in a list waiting to be found; it reaches
    /// the player on their lock screen, outside the
    /// app, naming something the app has already forgotten. This is ADR 0151 — *a take outlives its
    /// loop* — with the wreckage in a place the app cannot see.
    func reconcile(liveRoutineUIDs: Set<UUID>) async {
        // `Array(...)` snapshots the keys: `schedules.keys` is a live view over the dictionary, and
        // removing from it while iterating that view is mutation-during-iteration.
        for stored in Array(schedules.keys) where !liveRoutineUIDs.contains(stored) {
            schedules.removeValue(forKey: stored)
            defaults.removeObject(forKey: storageKey(stored))
        }
        guard let centre else { return }
        // The same pass clears the retired trial reminder (ADR 0237 D5): this is already a place that asks the
        // system what it is still holding, on every launch.
        let stale = PracticeReminderPlan.staleIdentifiers(pending: await centre.pending().map(\.identifier),
                                                          liveRoutineUIDs: liveRoutineUIDs)
        guard !stale.isEmpty else { return }
        centre.remove(stale)
    }

    // MARK: - Permission, and iOS holding what it should (ADR 0409)

    /// Read what iOS says, each time Red Moon comes forward: the Settings app can have changed it meanwhile. Read, never
    /// asked for (ADR 0186 D5): opening a screen is no request to be notified.
    func look() async {
        guard let centre else { return }
        let said = await centre.permission()
        guard !isAsking else { return }     // `ask` is about to know better
        permission = said
        await bringIntoStep()
    }

    /// **Ask iOS, where it would still ask** (ADR 0186 D5): as the player switches a reminder on, and from the note over one
    /// nobody has allowed. After a *no* it won't, and the note offers the Settings app.
    ///
    /// - Returns: the asking, for a test to wait for.
    @discardableResult
    func ask() -> Task<Void, Never>? {
        guard let centre, !isAsking else { return nil }
        isAsking = true
        // Now and not in the task, or the page draws its warning first, and Allow takes it straight back.
        if permission == .notDetermined { permission = nil }
        return Task {
            permission = await centre.ask()
            isAsking = false
            await bringIntoStep()
        }
    }

    /// **Have iOS hold every reminder that's on, and no other.**
    ///
    /// It keeps a request only if it may notify at the time it's handed over, and iOS 18 and 26 don't even report an error. So
    /// the first reminder anybody set, handed over as the switch went on and before they had tapped Allow, was dropped, and
    /// didn't ring until its routine was next opened. One set while notifications were off went the same way.
    ///
    /// It won't give one back while they're off, either, and doesn't say so. One switched off or moved in the meantime was
    /// there again at its old time once notifications were on.
    private func bringIntoStep() async {
        guard let centre, permission == .granted else { return }
        let pending = await centre.pending()
        for uid in PracticeReminderPlan.outOfStep(schedules, pending: pending) {
            let material = material(uid)
            if schedule(for: uid).isOn {
                // On, and gone from the library, is `reconcile`'s to clear up.
                guard let material else { continue }
                refresh(routineUID: uid, name: material.name, blockCount: material.blockCount)
            } else if schedules[uid] != nil || material == nil {
                // It was switched off, or its routine deleted. One with nothing stored and its routine still there is left:
                // the settings may not have been readable when Red Moon started, and nobody took it away.
                takeBack(uid)
            }
        }
    }

    // MARK: - The notifications themselves

    private func apply(_ schedule: PracticeReminderPlan.Schedule,
                       routineUID: UUID,
                       name: String,
                       blockCount: Int) {
        guard let centre else { return }
        // Clear every weekday first, so a day the player just unticked goes away without this having
        // to work out which days changed.
        takeBack(routineUID)

        for request in PracticeReminderPlan.requests(for: schedule, routineUID: routineUID) {
            var components = DateComponents()
            components.weekday = request.weekday
            components.hour = request.hour
            components.minute = request.minute
            // Repeating, so it counts **once** against iOS's 64-request ceiling however often it
            // fires: seven weekdays is seven requests, and there is no rolling re-arm to get wrong.
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            centre.add(UNNotificationRequest(identifier: request.identifier,
                                             content: content(name: name,
                                                              blockCount: blockCount,
                                                              routineUID: routineUID),
                                             trigger: trigger))
        }
    }

    /// Have iOS let go of a routine's requests, whichever days they're for.
    private func takeBack(_ routineUID: UUID) {
        centre?.remove(PracticeReminderPlan.weekdayRange.map {
            PracticeReminderPlan.identifier(routineUID: routineUID, weekday: $0)
        })
    }

    /// **Future tense, names the material, never narrates the player** (ADR 0186 D7).
    ///
    /// > Morning warm-up · 4 blocks
    ///
    /// Not "Time to practise!", not "Don't lose your progress", and never a second person past tense
    /// about failure. It says what is waiting, the way the routine's own card says it — which is
    /// also why there is no exclamation mark and no verb addressed to the reader.
    private func content(name: String, blockCount: Int, routineUID: UUID)
        -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = PracticeReminderPlan.title(for: name)
        content.body = blockCount == 1 ? "1 block" : "\(blockCount) blocks"
        content.sound = .default
        // The **`uid`**, never a `persistentModelID` (ADR 0090): this payload outlives launches, and
        // a `PersistentIdentifier` is not stable across the store's lifetime.
        content.userInfo = [Self.routineUIDKey: routineUID.uuidString]
        return content
    }

    /// The one key in a reminder's payload. `nonisolated` because it is an immutable constant with
    /// nothing to race on, so no reader has to be on this type's actor to look at it.
    nonisolated static let routineUIDKey = "routineUID"
}

extension PracticeReminder {
    /// The app's own: iOS itself, and what each notification says from the library.
    convenience init(routinesIn store: ModelContainer) {
        self.init(centre: SystemReminderCentre()) { Self.material(of: $0, in: store) }
    }

    static func material(of uid: UUID, in store: ModelContainer) -> Material? {
        let found = try? store.mainContext.fetch(FetchDescriptor<Routine>(predicate: #Predicate { $0.uid == uid }))
        return found?.first.map { ($0.name, $0.items.count) }
    }
}
