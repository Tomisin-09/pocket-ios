#if DEBUG
import Foundation
import SwiftData

/// A tapped widget, for the UI test of where it lands (ADR 0396 D4). It answers with the address the widget itself
/// would carry; everything from the app being handed one is the real path.
@MainActor
enum WidgetTapSeed {
    static func addressAtLaunch(in context: ModelContext) -> URL? {
        address(after: UITestHooks.tapWidgetArgument, in: context)
    }

    static func addressOnReturn(in context: ModelContext) -> URL? {
        address(after: UITestHooks.tapWidgetOnReturnArgument, in: context)
    }

    enum Moment: String { case launch, leaving }

    /// The widget's ▶, which opens nothing: from here on it's the real press.
    static func startClickIfAsked(_ moment: Moment) {
        if value(after: UITestHooks.startClickOutsideArgument) == moment.rawValue { ClickSwitch.flip?(true) }
    }

    private static func value(after argument: String) -> String? {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: argument), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    private static func address(after argument: String, in context: ModelContext) -> URL? {
        switch value(after: argument) {
        case "metronome": return WidgetDoor.metronome.url
        case "tuner": return WidgetDoor.tuner.url
        case "song":
            return WidgetSnapshot(context: context, theme: .standard).song.flatMap { WidgetDoor.song($0.id).url }
        case "routine": return morningRoutine(in: context).flatMap { WidgetDoor.routine($0).url }
        case "start": return morningRoutine(in: context).flatMap { WidgetDoor.startRoutine($0).url }
        case "practice": return WidgetDoor.practice.url
        default: return nil
        }
    }

    /// The starter routine, which the reminder's widget would name once it had a reminder.
    private static func morningRoutine(in context: ModelContext) -> UUID? {
        let stored = (try? context.fetch(FetchDescriptor<Routine>())) ?? []
        return stored.first { $0.name == ReminderTapSeed.routines[0] }?.uid
    }
}
#endif
