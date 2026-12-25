import Foundation

/// The day, in a widget's words. A date is a fact and may be shown; how many days were missed may not (0186 D11).
enum WidgetDay {
    /// When a song was last practised (ADR 0396 D3): *Today*, *Yesterday*, then *3 days ago*.
    static func words(for practised: Date, on day: Date, calendar: Calendar = .current) -> String {
        let from = noon(of: practised, in: calendar), now = noon(of: day, in: calendar)
        let days = calendar.dateComponents([.day], from: from, to: now).day ?? 0
        if days <= 0 { return "Today" }
        if days == 1 { return "Yesterday" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        formatter.calendar = calendar
        return formatter.localizedString(for: from, relativeTo: now)
    }

    /// When a reminder is for (ADR 0406): *Today 07:30*, *Tomorrow 07:30*, then the day, *Thursday 18:00*. A week ahead has
    /// today's name, so that one is *Next Thursday*. The small widget has room for *Thu*.
    static func words(forReminder date: Date, on day: Date, isShort: Bool = false, calendar: Calendar = .current,
                      locale: Locale = .current) -> String {
        let from = noon(of: day, in: calendar), until = noon(of: date, in: calendar)
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        let name = date.formatted(style.weekday(isShort ? .abbreviated : .wide))
        let said = switch calendar.dateComponents([.day], from: from, to: until).day ?? 0 {
        case ..<0: "Yesterday"      // at ten past midnight, for one at ten to
        case 0: "Today"
        case 1: "Tomorrow"
        case 2...6: name
        default: "Next \(name)"
        }
        return "\(said) \(date.formatted(style.hour().minute()))"
    }

    /// Now, then each of the next midnights: when *Today* turns into *Yesterday*, and the widget is drawn again.
    static func changes(from now: Date, days: Int = 7, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return [now] + (1...days).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
            .map(calendar.startOfDay(for:))
    }

    /// Days are counted from noon to noon. Where the clocks go forward at midnight, that day starts at one, 23 hours before the
    /// next, and from one start to the other the calendar counts no days at all.
    private static func noon(of date: Date, in calendar: Calendar) -> Date {
        calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
    }
}
