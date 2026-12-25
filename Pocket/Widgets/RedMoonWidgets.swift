import SwiftUI
import WidgetKit

/// Red Moon's widgets and its Control Center buttons (ADR 0396): an extension with no store, no SwiftData and no audio.
/// It draws two small files the app writes (`WidgetSnapshot`, `WidgetPuzzles`), and a tap opens the app at a `WidgetDoor`.
@main
struct RedMoonWidgets: WidgetBundle {
    var body: some Widget {
        LastSongWidget()
        NextReminderWidget()
        PuzzleWidget()
        MetronomeWidget()
        TunerWidget()
        if #available(iOS 18.0, *) {
            MetronomeControl()
            TunerControl()
        }
    }
}

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot

    var look: WidgetLook { WidgetLook(theme: snapshot.theme) }
}

/// The timeline the widgets draw from. The app asks for a new one when the snapshot changes.
struct SnapshotProvider: TimelineProvider {
    /// When what's drawn changes by itself: with the day, unless a widget says otherwise.
    var changes: @Sendable (WidgetSnapshot, Date) -> [Date] = { _, now in WidgetDay.changes(from: now) }

    private var kept: WidgetSnapshot? { WidgetSnapshot.folder().flatMap(WidgetSnapshot.read(from:)) }

    func placeholder(in context: Context) -> SnapshotEntry { SnapshotEntry(date: .now, snapshot: .example) }

    /// In the gallery, somebody who hasn't practised a song or set a reminder yet sees what one would look like. The lock is
    /// theirs, not the example's.
    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        var snapshot = kept ?? WidgetSnapshot()
        if context.isPreview {
            if snapshot.song == nil { snapshot.song = WidgetSnapshot.example.song }
            if snapshot.reminders?.routines.isEmpty != false {
                snapshot.reminders = .example(isLocked: snapshot.reminders?.isLocked == true)
            }
        }
        completion(SnapshotEntry(date: .now, snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let snapshot = kept ?? WidgetSnapshot()
        let entries = changes(snapshot, .now).map { SnapshotEntry(date: $0, snapshot: snapshot) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}
