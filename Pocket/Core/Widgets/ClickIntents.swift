import AppIntents

/// **The wire from a button outside Red Moon to its click** (ADR 0405 D2). The buttons are built into the widgets, and the
/// click is in the app. iOS runs an intent that plays audio in the app itself, starting it in the background when it's
/// closed, so all an intent does is pull this. The app connects it as it launches. In the widgets nothing does.
@MainActor
enum ClickSwitch {
    static var flip: ((_ on: Bool) -> Void)?
}

/// The names iOS knows the click's two buttons by. The widgets give them, and the app says them to have one drawn again.
enum ClickButton {
    static let widget = "Metronome"
    static let control = "MetronomeControl"
}

/// The Metronome widget's ▶ and ■. That's its only caller, so it isn't offered to Shortcuts or Siri (ADR 0396 D5).
struct SwitchClickIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Start or stop the click"
    static let isDiscoverable = false

    @Parameter(title: "Clicking")
    var isOn: Bool

    init() {}

    init(on isOn: Bool) { self.isOn = isOn }

    @MainActor
    func perform() async throws -> some IntentResult {
        ClickSwitch.flip?(isOn)
        return .result()
    }
}

/// The same for Control Center, the Lock Screen and the Action button, whose switches say what they were moved to.
@available(iOS 18.0, *)
struct ClickControlIntent: SetValueIntent, AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Start or stop the click"
    static let isDiscoverable = false

    @Parameter(title: "Clicking")
    var value: Bool

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        ClickSwitch.flip?(value)
        return .result()
    }
}
