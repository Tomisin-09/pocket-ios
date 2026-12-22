#if DEBUG
import Foundation
import SwiftData

/// A tapped practice reminder, for the UI test of where it lands (ADR 0186 D6, ADR 0382 D3). It leaves the
/// routine in `NotificationRouter`, which is what `AppDelegate` does with a real tap; everything from there
/// is the real path.
@MainActor
enum ReminderTapSeed {

    /// The seeded routine the reminder is for.
    static let routine = "Morning Routine"

    private static var tapped = false

    /// On the app's first return from the background, when the launch asks for it.
    static func tapOnReturnIfAsked(in context: ModelContext, arguments: [String] = CommandLine.arguments) {
        guard arguments.contains(UITestHooks.launchArgument),
              arguments.contains(UITestHooks.tapReminderOnReturnArgument), !tapped else { return }
        tapped = true
        let routines = (try? context.fetch(FetchDescriptor<Routine>())) ?? []
        guard let uid = routines.first(where: { $0.name == routine })?.uid else { return }
        NotificationRouter.shared.open(routineUID: uid)
    }
}
#endif
