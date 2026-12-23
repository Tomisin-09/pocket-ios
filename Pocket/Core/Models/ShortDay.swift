import Foundation

/// A day in a word or two, for a note on a card: *Today*, *Yesterday*, *15 Dec*, with the year only when it isn't
/// this one. The Journal's own sections say the date in full.
enum ShortDay {
    static func label(_ date: Date, now: Date = .now, calendar: Calendar = .current,
                      locale: Locale = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) { return "Yesterday" }
        let day = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .day().month(.abbreviated)
        return date.formatted(calendar.isDate(date, equalTo: now, toGranularity: .year) ? day : day.year())
    }
}
