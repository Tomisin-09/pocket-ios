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
    /// The identifier of every request it's holding.
    func pending() async -> [String]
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

    func pending() async -> [String] { await Self.pendingIdentifiers() }

    func add(_ request: UNNotificationRequest) { UNUserNotificationCenter.current().add(request) }

    func remove(_ identifiers: [String]) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    private nonisolated static func pendingIdentifiers() async -> [String] {
        await UNUserNotificationCenter.current().pendingNotificationRequests().map(\.identifier)
    }
}
