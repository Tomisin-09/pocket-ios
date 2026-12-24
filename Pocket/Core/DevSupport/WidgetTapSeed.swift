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

    private static func address(after argument: String, in context: ModelContext) -> URL? {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: argument), arguments.indices.contains(index + 1) else { return nil }
        switch arguments[index + 1] {
        case "metronome": return WidgetDoor.metronome.url
        case "tuner": return WidgetDoor.tuner.url
        case "song":
            return WidgetSnapshot(context: context, theme: .standard).song.flatMap { WidgetDoor.song($0.id).url }
        default: return nil
        }
    }
}
#endif
