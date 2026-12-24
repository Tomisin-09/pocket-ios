import AppIntents

/// What the Control Center buttons do (ADR 0396 D5): open Red Moon at the Metronome, clicking, or at the tuner.
///
/// Compiled into the app and into the widgets, which is what lets a button open the app: iOS brings the app forward
/// and runs this in it. Two buttons are its only callers, so it isn't offered to Shortcuts or Siri.
struct OpenToolIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open a tool"
    static let isDiscoverable = false

    @Parameter(title: "Tool")
    var target: ControlTool

    init() {}

    init(_ tool: ControlTool) { target = tool }

    @MainActor
    func perform() async throws -> some IntentResult {
        WidgetDoors.shared.open(target.door)
        return .result()
    }
}

enum ControlTool: String, AppEnum {
    case metronome, tuner

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Tool")
    static let caseDisplayRepresentations: [ControlTool: DisplayRepresentation] = [
        .metronome: "Metronome",
        .tuner: "Tuner"
    ]

    var door: WidgetDoor {
        switch self {
        case .metronome: .metronome
        case .tuner: .tuner
        }
    }
}
