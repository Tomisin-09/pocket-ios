import Foundation

extension WidgetSnapshot {
    /// What the reminder's widget draws (ADR 0406).
    struct Reminders: Codable, Equatable, Sendable {
        /// Every routine with a reminder on, by name.
        var routines: [RemindedRoutine] = []
        /// The plan is off: the routine is still named, under a lock (0186 D10).
        var isLocked = false
        /// Notifications are off for Red Moon, so the time comes and nothing rings.
        var isSilent = false
    }

    struct RemindedRoutine: Codable, Equatable, Sendable {
        /// The routine a tap opens, by its `uid`.
        var id: UUID
        var name: String
        /// *6 blocks, about 7 minutes*, and the small widget's *6 blocks, ~7 min*.
        var size: String
        var shortSize: String
        /// Its blocks' symbols, in order.
        var symbols: [String]
        /// The days and the time, not the next date: so the widget can say which is next for as long as Red Moon stays
        /// closed, and in whatever time zone the phone is.
        var schedule: PracticeReminderPlan.Schedule
    }
}

/// **Which reminder shows, and until when** (ADR 0406 D2). Like `PracticeReminderPlan`, it's handed the days and the time the
/// player picked and nothing else, so it can't learn whether anybody practised (0186 D1).
extension WidgetSnapshot.Reminders {
    /// How long one stays up after its time. That's when you sit down to it, and the widget would otherwise have moved on.
    static let stays: TimeInterval = 3_600

    struct Showing: Equatable {
        let routine: WidgetSnapshot.RemindedRoutine
        let date: Date
    }

    /// The last to go off in the past hour, or else the next to come.
    func showing(at now: Date, calendar: Calendar = .current) -> Showing? {
        let dated = routines.compactMap { routine in
            PracticeReminderPlan.nextFireDate(for: routine.schedule, after: now.addingTimeInterval(-Self.stays),
                                              calendar: calendar)
                .map { Showing(routine: routine, date: $0) }
        }
        return dated.filter { $0.date <= now }.max { $0.date < $1.date } ?? dated.min { $0.date < $1.date }
    }

    /// `now`, then each moment the widget says something else: one goes off, its hour is up, or it's midnight and *Tomorrow*
    /// is *Today*. Cut at `most`: iOS asks again when they run out.
    func changes(from now: Date, days: Int = 7, most: Int = 40, calendar: Calendar = .current) -> [Date] {
        let end = calendar.date(byAdding: .day, value: days, to: now) ?? now
        var moments = Set(WidgetDay.changes(from: now, days: days, calendar: calendar))
        for routine in routines {
            var last = now.addingTimeInterval(-Self.stays)
            while let next = PracticeReminderPlan.nextFireDate(for: routine.schedule, after: last, calendar: calendar),
                  next < end {
                moments.formUnion([next, next.addingTimeInterval(Self.stays)])
                last = next
            }
        }
        return Array(moments.filter { $0 >= now }.sorted().prefix(most))
    }

    /// Whether the widget wears its lock, or its silent bell. Until the App Store or iOS has answered it's as it was: nobody
    /// who has paid should meet a lock, and a press on the Metronome's widget starts Red Moon without asking iOS anything.
    static func answered(_ answer: Bool?, before: Bool?) -> Bool { answer ?? before ?? false }
}
