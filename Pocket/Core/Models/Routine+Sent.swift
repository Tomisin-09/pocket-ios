import Foundation

/// A routine somebody sent (ADR 0393): yours to read and keep without the plan. Playing it is the plan's.
extension Routine {
    var wasReceived: Bool { receivedFrom != nil }

    /// Whether it opens as a page to read, in place of the wall. The one rule, asked by the gate alone.
    func opensToRead(planIsOff: Bool) -> Bool { planIsOff && wasReceived }

    /// Whether anything in it would play: a block whose unit still resolves.
    var hasPlayableBlock: Bool { items.contains { $0.kind.carriesUnit && $0.hasResolvableUnit } }

    /// What Practice lists above its wall, newest first.
    static func sent(_ routines: [Routine]) -> [Routine] {
        saved(routines).filter(\.wasReceived).sorted { $0.dateAdded > $1.dateAdded }
    }
}

/// Where a routine came from and when. The name is the sender's own word (ADR 0356 D4), so it only ever says where the
/// routine is from.
enum SentRoutineLine {
    /// On its page: *From Ade · added today*, or *Sent to you · added today* when the file gave no name.
    static func page(from sender: String?, added: Date, now: Date = .now, calendar: Calendar = .current,
                     locale: Locale = .current) -> String {
        "\(name(sender) ?? "Sent to you") · added \(day(added, now: now, calendar: calendar, locale: locale))"
    }

    /// Under *Sent to you*, whose heading has said the rest: *From Ade · added today*, or *Added today*.
    static func row(from sender: String?, added: Date, now: Date = .now, calendar: Calendar = .current,
                    locale: Locale = .current) -> String {
        let day = day(added, now: now, calendar: calendar, locale: locale)
        return name(sender).map { "\($0) · added \(day)" } ?? "Added \(day)"
    }

    private static func name(_ sender: String?) -> String? {
        guard let sender, !sender.isEmpty else { return nil }
        return "From \(sender)"
    }

    /// *today*, *yesterday*, *15 Dec*: lower-cased where it's a word, since it's inside a sentence.
    private static func day(_ added: Date, now: Date, calendar: Calendar, locale: Locale) -> String {
        let label = ShortDay.label(added, now: now, calendar: calendar, locale: locale)
        return ["Today", "Yesterday"].contains(label) ? label.lowercased() : label
    }
}
