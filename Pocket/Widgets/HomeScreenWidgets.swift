import SwiftUI
import WidgetKit

/// Goes back to the song practised last.
struct LastSongWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LastSong", provider: SnapshotProvider()) { LastSongEntryView(entry: $0) }
            .configurationDisplayName("Last song")
            .description("Go back to the song you practised last.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct LastSongEntryView: View {
    let entry: SnapshotEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        SongWidgetFace(song: entry.snapshot.song, look: entry.look, day: entry.date, isWide: family != .systemSmall)
            .containerBackground(for: .widget) { PocketColor.background.overlay(PocketColor.surfaceStandard) }
            .widgetURL(entry.snapshot.song.flatMap { WidgetDoor.song($0.id).url })
    }
}

/// Starts and stops the click, as it last played, without opening Red Moon (ADR 0405). Anywhere but its button opens the
/// Metronome, clicking.
struct MetronomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ClickButton.widget, provider: SnapshotProvider()) { entry in
            MetronomeWidgetFace(click: entry.snapshot.click, look: entry.look)
                .containerBackground(for: .widget) { entry.look.color(.metronomeCardWash) }
                .widgetURL(WidgetDoor.metronome.url)
        }
        .configurationDisplayName("Metronome")
        .description("Start and stop the click, at the tempo you last played.")
        .supportedFamilies([.systemSmall])
    }
}

struct TunerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Tuner", provider: SnapshotProvider()) { entry in
            TunerWidgetFace(tuner: entry.snapshot.tuner, look: entry.look)
                .containerBackground(for: .widget) { entry.look.color(.toolkitCardWash) }
                .widgetURL(WidgetDoor.tuner.url)
        }
        .configurationDisplayName("Tuner")
        .description("Open the tuner, set as you left it.")
        .supportedFamilies([.systemSmall])
    }
}
