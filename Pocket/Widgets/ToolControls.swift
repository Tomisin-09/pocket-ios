import SwiftUI
import WidgetKit

/// The Metronome, a switch for Control Center, the Lock Screen and the Action button (ADR 0405). It's lit while the click
/// goes, with the tempo under its name, and Red Moon stays closed.
@available(iOS 18.0, *)
struct MetronomeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: ClickButton.control, provider: SnapshotValue()) { told in
            ControlWidgetToggle("Metronome", isOn: told.click.isGoing, action: ClickControlIntent()) { isOn in
                Label(isOn ? "\(told.click.bpm) BPM" : "Off", systemImage: "metronome")
            }
            .tint(WidgetLook(theme: told.theme).color(.metronome))
        }
        .displayName("Metronome")
        .description("Start and stop the click, at the tempo you last played.")
    }
}

/// What the switch draws from: the file the widgets do.
@available(iOS 18.0, *)
private struct SnapshotValue: ControlValueProvider {
    var previewValue: WidgetSnapshot { WidgetSnapshot() }

    func currentValue() async throws -> WidgetSnapshot {
        WidgetSnapshot.folder().flatMap(WidgetSnapshot.read(from:)) ?? WidgetSnapshot()
    }
}

/// The tuner, a button that opens it (ADR 0396 D5): it needs its screen.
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
