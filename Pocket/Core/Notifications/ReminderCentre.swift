import UserNotifications

/// **iOS's side of a reminder** (ADR 0409 D4): whether Red Moon may notify, and the requests it's holding until their time.
///
/// A protocol so that a test can be iOS. `PracticeReminder` was tested only with iOS left out, which is how it could hand over
/// a reminder that iOS then dropped, and nobody noticed.
@MainActor
protocol ReminderCentre {
    func permission() async -> NotificationPermission
    /// Ask, where iOS would still ask. What it says afterwards.
    func ask() async -> NotificationPermission
    /// Every request it's holding. None while notifications are off, though it hasn't let go of them (ADR 0409 D1).
    func pending() async -> [PracticeReminderPlan.Request]
    func add(_ request: UNNotificationRequest)
    func remove(_ identifiers: [String])
}

/// The real one.
///
/// **It keeps no `UNUserNotificationCenter`** (ADR 0186 D4). Holding the centre on a `@MainActor` type puts it in that actor's
/// isolation region, and it isn't `Sendable` in the SDK CI builds against (Xcode 16) though it is in a newer one, so passing it
/// into an async context **compiles clean locally and fails CI** with *"sending risks causing data races"*. So it's reached for
/// at each use, and every `await` that touches it is `nonisolated static`.
struct SystemReminderCentre: ReminderCentre {
    func permission() async -> NotificationPermission { await NotificationAuthorization.current() }

    func ask() async -> NotificationPermission { await NotificationAuthorization.request() }

    func pending() async -> [PracticeReminderPlan.Request] { await Self.pendingRequests() }

    func add(_ request: UNNotificationRequest) { UNUserNotificationCenter.current().add(request) }

    func remove(_ identifiers: [String]) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    private nonisolated static func pendingRequests() async -> [PracticeReminderPlan.Request] {
        await UNUserNotificationCenter.current().pendingNotificationRequests().map(PracticeReminderPlan.Request.init)
    }
}

extension PracticeReminderPlan.Request {
    /// One as iOS has it. Anything of Red Moon's that isn't a weekday's reminder has a name and no time.
    init(_ held: UNNotificationRequest) {
        let time = (held.trigger as? UNCalendarNotificationTrigger)?.dateComponents
        self.init(identifier: held.identifier,
                  weekday: time?.weekday ?? 0, hour: time?.hour ?? 0, minute: time?.minute ?? 0)
    }
}
