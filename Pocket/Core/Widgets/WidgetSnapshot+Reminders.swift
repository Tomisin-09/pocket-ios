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
        /// *6 blocks, about 8 minutes*, and the small widget's *6 blocks, ~8 min*.
        var size: String
        var shortSize: String
        /// Its blocks' symbols, in order.
        var symbols: [String]
        /// The days and the time, not the next date: so the widget can say which is next for as long as Red Moon stays
        /// closed, and in whatever time zone the phone is.
        var schedule: PracticeReminderPlan.Schedule
        /// When the widgets were first told those days and that time. Set at 18:25 for 18:00, it hasn't gone off today.
        var since: Date?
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

        /// Where a tap on the widget leads, and where its **Start** does (ADR 0406 D3).
        var page: WidgetDoor { .routine(routine.id) }
        var play: WidgetDoor { .startRoutine(routine.id) }
    }

    /// The last to go off in the past hour, or else the next to come.
    func showing(at now: Date, calendar: Calendar = .current) -> Showing? {
        let dated = routines.compactMap { routine in
            PracticeReminderPlan.nextFireDate(for: routine.schedule, after: Self.furthestBack(for: routine, at: now),
                                              calendar: calendar)
                .map { Showing(routine: routine, date: $0) }
        }
        return dated.filter { $0.date <= now }.max { $0.date < $1.date } ?? dated.min { $0.date < $1.date }
    }

    /// How far back one can have gone off and still be up: the hour, but not to before it was set.
    private static func furthestBack(for routine: WidgetSnapshot.RemindedRoutine, at now: Date) -> Date {
        max(now.addingTimeInterval(-stays), routine.since ?? .distantPast)
    }

    /// These, each saying since when its days and time have been what they are, going by the last file.
    func dated(from before: Self?, at now: Date) -> Self {
        var dated = self
        for place in routines.indices {
            let told = before?.routines.first { $0.id == routines[place].id }
            dated.routines[place].since = told?.schedule == routines[place].schedule ? told?.since : now
        }
        return dated
    }

    /// `now`, then each moment the widget says something else: one goes off, its hour is up, or it's midnight and *Tomorrow*
    /// is *Today*. Cut at `most`: iOS asks again when they run out.
    func changes(from now: Date, days: Int = 7, most: Int = 40, calendar: Calendar = .current) -> [Date] {
        let end = calendar.date(byAdding: .day, value: days, to: now) ?? now
        var moments = Set(WidgetDay.changes(from: now, days: days, calendar: calendar))
        for routine in routines {
            var last = Self.furthestBack(for: routine, at: now)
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
