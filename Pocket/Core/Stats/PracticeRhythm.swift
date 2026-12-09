import Foundation

/// **When you play** (ADR 0351 D5): a month's practice by part of the day, by weekday, and by how long
/// a sitting ran.
///
/// Facts about when the minutes fell, never a verdict on them (ADR 0070). Minutes and counts only:
/// no share, no comparison with another month, and no "best". A headline names the biggest part only
/// when one part is strictly the biggest, because *Evenings, mostly* over a tie would be a choice the
/// numbers didn't make.
///
/// Pure, like the rest of `Core/Stats`: the calendar is passed in, so a test decides what hour and
/// weekday a run fell on, not the machine running it.
enum PracticeRhythm {

    // MARK: - Parts of the day

    /// A part of the day. A run counts in the part it **started** in, so a run from 11:50 to 12:20 is
    /// a morning run. Splitting it across the boundary would be more exact and no more useful: the
    /// question is when you sit down to play.
    enum PartOfDay: CaseIterable, Sendable {
        case morning
        case afternoon
        case evening
        case late

        init(hour: Int) {
            switch hour {
            case 5..<12: self = .morning
            case 12..<17: self = .afternoon
            case 17..<22: self = .evening
            default: self = .late
            }
        }

        var name: String {
            switch self {
            case .morning: "Morning"
            case .afternoon: "Afternoon"
            case .evening: "Evening"
            case .late: "Late"
            }
        }

        /// The hours it covers, as the screen prints them under the name.
        var hours: String {
            switch self {
            case .morning: "5am–12"
            case .afternoon: "12–5pm"
            case .evening: "5–10pm"
            case .late: "after 10pm"
            }
        }

        /// The headline when this part holds the most minutes.
        var headline: String {
            switch self {
            case .morning: "Mornings, mostly"
            case .afternoon: "Afternoons, mostly"
            case .evening: "Evenings, mostly"
            case .late: "Late at night, mostly"
            }
        }
    }

    // MARK: - Sitting lengths

    /// How long a sitting ran, bucketed on its **rounded** minutes, the figure the screen prints, so a
    /// sitting of 9 min 40 s that reads "10 min" is never counted as *Under 10 min*.
    enum SittingLength: CaseIterable, Sendable {
        case underTen
        case tenToTwenty
        case twentyToForty
        case fortyOrMore

        init(minutes: Int) {
            switch minutes {
            case ..<10: self = .underTen
            case 10..<20: self = .tenToTwenty
            case 20..<40: self = .twentyToForty
            default: self = .fortyOrMore
            }
        }

        var name: String {
            switch self {
            case .underTen: "Under 10 min"
            case .tenToTwenty: "10–20 min"
            case .twentyToForty: "20–40 min"
            case .fortyOrMore: "40 min or more"
            }
        }
    }

    // MARK: - The month

    struct PartShare: Equatable, Identifiable, Sendable {
        let part: PartOfDay
        let seconds: Double
        var id: PartOfDay { part }
    }

    /// One weekday's minutes over the month: every Monday together, every Tuesday together.
    struct WeekdayShare: Equatable, Identifiable, Sendable {
        /// The calendar's weekday number: 1 is Sunday, whatever day the week starts on.
        let weekday: Int
        let seconds: Double
        var id: Int { weekday }
    }

    struct LengthCount: Equatable, Identifiable, Sendable {
        let length: SittingLength
        let count: Int
        var id: SittingLength { length }
    }

    struct Month: Equatable, Sendable {
        /// All four parts, in the order of the day, including the empty ones: an empty part is an
        /// answer too.
        let parts: [PartShare]
        /// All seven weekdays, in the calendar's own week order (`firstWeekday`), as the month grid is.
        let weekdays: [WeekdayShare]
        /// All four lengths, shortest first.
        let lengths: [LengthCount]
        /// The month's sittings: runs with no gap longer than `PracticeLog.sittingGap`.
        let sittingCount: Int
        /// The middle sitting's minutes. With an even count, the shorter of the two middle sittings,
        /// so the figure is always one a sitting actually ran, never an average of two.
        let middleSittingMinutes: Int?

        var isEmpty: Bool { sittingCount == 0 }

        /// The part of the day with the most minutes, or `nil` when the top two tie.
        var busiestPart: PartOfDay? {
            PracticeRhythm.strictlyLargest(parts.map { ($0.part, $0.seconds) })
        }

        /// The weekday with the most minutes, or `nil` when the top two tie.
        var busiestWeekday: Int? {
            PracticeRhythm.strictlyLargest(weekdays.map { ($0.weekday, $0.seconds) })
        }

        var partHeadline: String? { busiestPart?.headline }

        /// "Sundays, mostly", in the calendar's language for the day's name.
        func weekdayHeadline(calendar: Calendar = .current) -> String? {
            guard let weekday = busiestWeekday,
                  calendar.standaloneWeekdaySymbols.indices.contains(weekday - 1) else { return nil }
            return "\(calendar.standaloneWeekdaySymbols[weekday - 1])s, mostly"
        }

        var lengthHeadline: String? {
            middleSittingMinutes.map { "\($0) min, the middle sitting" }
        }

        /// The row on the Practice log (ADR 0351 D4): "Evenings, mostly · 24 min a sitting", either
        /// half alone when the other has nothing to say, and `nil` for a month with no practice.
        var summary: String? {
            guard !isEmpty else { return nil }
            let parts = [partHeadline, middleSittingMinutes.map { "\($0) min a sitting" }].compactMap { $0 }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        }
    }

    /// The month's rhythm, over the runs that started inside `interval` (the same half-open window the
    /// month's figures use, `PracticeLog.records(in:from:)`).
    static func month(_ records: [SessionRecord],
                      in interval: DateInterval,
                      calendar: Calendar = .current) -> Month {
        let windowed = PracticeLog.records(in: interval, from: records)

        var partSeconds: [PartOfDay: Double] = [:]
        var weekdaySeconds: [Int: Double] = [:]
        for record in windowed {
            let hour = calendar.component(.hour, from: record.startedAt)
            partSeconds[PartOfDay(hour: hour), default: 0] += record.durationSeconds
            weekdaySeconds[calendar.component(.weekday, from: record.startedAt), default: 0]
                += record.durationSeconds
        }

        let sittings = PracticeLog.sittings(windowed)
        var lengthCounts: [SittingLength: Int] = [:]
        for sitting in sittings {
            lengthCounts[SittingLength(minutes: sitting.minutes), default: 0] += 1
        }
        let sortedMinutes = sittings.map(\.minutes).sorted()
        let middle = sortedMinutes.isEmpty ? nil : sortedMinutes[(sortedMinutes.count - 1) / 2]

        return Month(
            parts: PartOfDay.allCases.map { PartShare(part: $0, seconds: partSeconds[$0] ?? 0) },
            weekdays: weekOrder(calendar).map { WeekdayShare(weekday: $0, seconds: weekdaySeconds[$0] ?? 0) },
            lengths: SittingLength.allCases.map { LengthCount(length: $0, count: lengthCounts[$0] ?? 0) },
            sittingCount: sittings.count,
            middleSittingMinutes: middle)
    }

    /// The seven weekday numbers starting from the calendar's `firstWeekday`, the order the month grid
    /// draws its columns in.
    static func weekOrder(_ calendar: Calendar) -> [Int] {
        (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }

    /// The key with the most minutes, compared on **rounded** minutes, the figure the screen prints:
    /// two parts that both read "40 min" are a tie, whatever their seconds say. `nil` when nothing was
    /// played or the top two tie.
    static func strictlyLargest<Key>(_ entries: [(Key, Double)]) -> Key? {
        let ranked = entries
            .map { (key: $0.0, minutes: PracticeLog.minutes($0.1)) }
            .sorted { $0.minutes > $1.minutes }
        guard let top = ranked.first, top.minutes > 0 else { return nil }
        if ranked.count > 1, ranked[1].minutes == top.minutes { return nil }
        return top.key
    }
}
