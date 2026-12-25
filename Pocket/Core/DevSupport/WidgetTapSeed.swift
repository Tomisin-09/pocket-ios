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
        case "puzzle":
            return puzzle(.nameTheNote, in: context) { $0.line == "Fret 3 on the low E string." }
        case "planPuzzle": return puzzle(.twoNotes, in: context) { _ in true }
        default: return nil
        }
    }

    /// Where the puzzle's widget keeps its questions. CI doesn't sign what it builds, so there's no App Group there, and a UI
    /// test's widget has this folder instead. `WidgetRound` reads from here too, or the tap would arrive and find nothing.
    static var folder: URL? {
        if let shared = WidgetSnapshot.folder() { return shared }
        guard UITestRuntime.isActive else { return nil }
        return .temporaryDirectory.appending(path: "Widgets", directoryHint: .isDirectory)
    }

    /// One of `puzzle`'s questions, among those made as `WidgetHost` makes them.
    private static func puzzle(_ puzzle: WidgetPuzzle, in context: ModelContext,
                               where isWanted: (WidgetPuzzles.Question) -> Bool) -> URL? {
        var generator = SystemRandomNumberGenerator()
        let puzzles = WidgetPuzzles.refreshed(nil, answers: .init(), offering: [puzzle], from: .init(in: context),
                                              using: &generator)
        guard let folder, (try? puzzles.write(to: folder)) != nil else { return nil }
        return puzzles.decks[0].questions.first(where: isWanted).flatMap { WidgetDoor.puzzle($0.id).url }
    }

    /// The starter routine, which the reminder's widget would name once it had a reminder.
    private static func morningRoutine(in context: ModelContext) -> UUID? {
        let stored = (try? context.fetch(FetchDescriptor<Routine>())) ?? []
        return stored.first { $0.name == ReminderTapSeed.routines[0] }?.uid
    }
}
#endif
