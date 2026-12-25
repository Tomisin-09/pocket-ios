import SwiftUI
import WidgetKit

/// A question answered on the Home Screen, with Red Moon left closed (ADR 0407). Anywhere but its answers and **Next** goes on
/// with it in Red Moon.
struct PuzzleWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: WidgetPuzzles.widget, intent: PickPuzzleIntent.self,
                               provider: PuzzleProvider()) { PuzzleEntryView(entry: $0) }
        .configurationDisplayName("Puzzle")
        .description("Which note is it? On the plan, pick another puzzle.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct PuzzleEntry: TimelineEntry {
    let date: Date
    let showing: WidgetPuzzles.Showing?
    let look: WidgetLook
}

private struct PuzzleEntryView: View {
    let entry: PuzzleEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        PuzzleWidgetFace(showing: entry.showing, look: entry.look, isWide: family != .systemSmall)
            .containerBackground(for: .widget) { entry.look.color(.toolkitCardWash) }
            .widgetURL(entry.showing.flatMap { WidgetDoor.puzzle($0.question.id).url })
    }
}

/// Draws the question that's up. A tap on an answer or **Next** changes a file (`PuzzleAnswers`), and iOS asks for this again.
struct PuzzleProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PuzzleEntry { entry(nil, at: .now, instead: .example) }

    /// In the gallery, somebody whose Red Moon hasn't made any questions yet sees what one looks like.
    func snapshot(for pick: PickPuzzleIntent, in context: Context) async -> PuzzleEntry {
        entry(kept(pick.puzzle), at: .now, instead: context.isPreview ? .example : nil)
    }

    func timeline(for pick: PickPuzzleIntent, in context: Context) async -> Timeline<PuzzleEntry> {
        let now = Date.now
        guard let kept = kept(pick.puzzle) else {
            // Red Moon hasn't made any yet, or its files can't be read just now, as before a restarted phone is first unlocked.
            return Timeline(entries: [entry(nil, at: now)], policy: .after(now + 3_600))
        }
        let entries = kept.answers.changes(in: kept.deck, from: now).map { entry(kept, at: $0) }
        // Nothing else changes it but a tap, and Red Moon being left.
        return Timeline(entries: entries, policy: .never)
    }

    private typealias Kept = (deck: WidgetPuzzles.Deck, answers: PuzzleAnswers)

    private func kept(_ puzzle: WidgetPuzzle) -> Kept? {
        guard let folder = WidgetSnapshot.folder(), let deck = WidgetPuzzles.read(from: folder)?.deck(for: puzzle)
        else { return nil }
        return (deck, PuzzleAnswers.read(from: folder) ?? PuzzleAnswers())
    }

    private func entry(_ kept: Kept?, at date: Date, instead: WidgetPuzzles.Showing? = nil) -> PuzzleEntry {
        let theme = WidgetSnapshot.folder().flatMap(WidgetSnapshot.read(from:))?.theme ?? .standard
        return PuzzleEntry(date: date, showing: kept.flatMap { $0.answers.showing(in: $0.deck, at: date) } ?? instead,
                           look: WidgetLook(theme: theme))
    }
}
