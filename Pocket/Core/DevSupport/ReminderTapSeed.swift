#if DEBUG
import Foundation
import SwiftData

/// A tapped practice reminder, for the UI test of where it lands (ADR 0186 D6, ADR 0382 D3). It leaves the
/// routine in `NotificationRouter`, which is what `AppDelegate` does with a real tap; everything from there
/// is the real path.
@MainActor
enum ReminderTapSeed {

    /// Whose reminder each return taps: the starter routine's on the first, and on every later one the routine
    /// `-seedPuzzlesRoutine` puts in. Without that argument there's no second routine, so only the first is tapped.
    static let routines = ["Morning Routine", PuzzlesRoutineSeed.routineName]

    private static var returns = 0

    /// On each of the app's returns from the background, when the launch asks for it.
    static func tapOnReturnIfAsked(in context: ModelContext, arguments: [String] = CommandLine.arguments) {
        guard arguments.contains(UITestHooks.launchArgument),
              arguments.contains(UITestHooks.tapReminderOnReturnArgument) else { return }
        let name = routines[min(returns, routines.count - 1)]
        returns += 1
        let stored = (try? context.fetch(FetchDescriptor<Routine>())) ?? []
        guard let uid = stored.first(where: { $0.name == name })?.uid else { return }
        NotificationRouter.shared.open(routineUID: uid)
    }
}
#endif
