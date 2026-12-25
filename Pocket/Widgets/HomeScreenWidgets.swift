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

/// The routine a reminder is set for, on the plan (ADR 0406).
struct NextReminderWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextReminder", provider: SnapshotProvider { snapshot, now in
            snapshot.reminders?.changes(from: now) ?? [now]
        }, content: { NextReminderEntryView(entry: $0) })
            .configurationDisplayName("Next reminder")
            .description("Your next practice reminder and its routine. Part of the plan.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct NextReminderEntryView: View {
    let entry: SnapshotEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        ReminderWidgetFace(reminders: entry.snapshot.reminders, look: entry.look, now: entry.date,
                           isWide: family != .systemSmall)
            .containerBackground(for: .widget) { entry.look.color(.practiceCardWash) }
            .widgetURL(door.url)
    }

    /// Its routine's page, or where you'd pick one. Without the plan both are behind the wall.
    private var door: WidgetDoor {
        entry.snapshot.reminders?.showing(at: entry.date).map { .routine($0.routine.id) } ?? .practice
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
