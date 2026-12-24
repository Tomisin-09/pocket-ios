import Foundation

/// When a song was last practised, in a widget's words (ADR 0396 D3): *Today*, *Yesterday*, then *3 days ago*. A date
/// is a fact and may be shown; how many days were missed may not (0186 D11).
enum WidgetDay {
    static func words(for practised: Date, on day: Date, calendar: Calendar = .current) -> String {
        let from = calendar.startOfDay(for: practised), now = calendar.startOfDay(for: day)
        let days = calendar.dateComponents([.day], from: from, to: now).day ?? 0
        if days <= 0 { return "Today" }
        if days == 1 { return "Yesterday" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        formatter.calendar = calendar
        return formatter.localizedString(for: from, relativeTo: now)
    }

    /// Now, then each of the next midnights: when *Today* turns into *Yesterday*, and the widget is drawn again.
    static func changes(from now: Date, days: Int = 7, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return [now] + (1...days).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }
}
