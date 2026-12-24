import SwiftUI
import WidgetKit

/// The Metronome, a button for Control Center, the Lock Screen and the Action button (ADR 0396 D5). It opens Red Moon
/// with the click going, as the widget's ▶ does.
@available(iOS 18.0, *)
struct MetronomeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "MetronomeControl") {
            ControlWidgetButton(action: OpenToolIntent(.metronome)) {
                Label("Metronome", systemImage: "metronome")
            }
        }
        .displayName("Metronome")
        .description("Start the click at the tempo you last played.")
    }
}

@available(iOS 18.0, *)
struct TunerControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "TunerControl") {
            ControlWidgetButton(action: OpenToolIntent(.tuner)) {
                Label("Tuner", systemImage: "tuningfork")
            }
        }
        .displayName("Tuner")
        .description("Open the tuner, set as you left it.")
    }
}
