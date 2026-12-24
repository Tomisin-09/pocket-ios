import SwiftUI
import WidgetKit

/// Red Moon's widgets and its Control Center buttons (ADR 0396): an extension with no store, no SwiftData and no audio.
/// It draws one small file the app writes (`WidgetSnapshot`), and a tap opens the app at a `WidgetDoor`.
@main
struct RedMoonWidgets: WidgetBundle {
    var body: some Widget {
        LastSongWidget()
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

/// The one timeline all three widgets draw from. The app asks for a new one when the snapshot changes; until then only
/// the day moves.
struct SnapshotProvider: TimelineProvider {
    private var kept: WidgetSnapshot? { WidgetSnapshot.folder().flatMap(WidgetSnapshot.read(from:)) }

    func placeholder(in context: Context) -> SnapshotEntry { SnapshotEntry(date: .now, snapshot: .example) }

    /// In the gallery, somebody who hasn't practised a song yet sees what one would look like.
    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        var snapshot = kept ?? WidgetSnapshot()
        if context.isPreview, snapshot.song == nil { snapshot.song = WidgetSnapshot.example.song }
        completion(SnapshotEntry(date: .now, snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let snapshot = kept ?? WidgetSnapshot()
        let entries = WidgetDay.changes(from: .now).map { SnapshotEntry(date: $0, snapshot: snapshot) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}
