import Foundation

/// **Goals** (ADR 0351 D6, D7): the month's *By goal* rows (ADR 0298) in the order the player ranked
/// the goals, each with when it last had time, and the middle day beside *Time most days*.
///
/// **One way of counting a goal** (D6). The time is `PracticeBreakdown.goalRows`' own, and *last
/// practised* is read from the same claims under the same rule: a run two goals could claim counts
/// toward the higher-ranked one, for its time and its date alike. So a goal never reads *No time in
/// November* beside a *last practised* that November's practice gave it. (The echo of the goal list
/// this replaces derived each goal alone and credited a shared drill to both, which was right for a
/// list with no time on it and would contradict one with time.)
///
/// **Facts, never a verdict** (ADR 0070, 0171 D7). No share, no bar, no target per goal: the order is
/// the player's own ranking, not the minutes, so the screen doesn't rank the goals by how they did.
///
/// Pure, like the rest of `Core/Stats`.
enum PracticeGoals {

    /// One row on the Goals screen.
    struct Line: Identifiable, Equatable, Sendable {
        let row: PracticeBreakdown.Row
        /// The goal's place in the player's list, 1 first, counted over every unmet goal so it matches
        /// the numbers on the Goals sheet's Long-term tab even when a goal above isn't listed this month. `nil`
        /// for a met goal and for *Free play*.
        let rank: Int?
        let isMet: Bool
        let isFreePlay: Bool
        /// When something this goal counts was last played, over the whole log, or `nil` for *not
        /// yet*. Always `nil` for *Free play*.
        let lastPlayed: Date?

        var id: String { row.id }
    }

    /// The month's rows: unmet goals in rank order, met goals after, *Free play* last. Which goals are
    /// listed is `goalRows`' rule (0298 D4): a goal with no time is listed once some of the month's
    /// practice happened after it was set, and a met goal only when it had time.
    ///
    /// - Parameters:
    ///   - month: the runs inside the month.
    ///   - all: the whole log, for *last practised*.
    static func lines(month: [SessionRecord], all: [SessionRecord],
                      names: PracticeBreakdown.Names) -> [Line] {
        let rows = PracticeBreakdown.goalRows(month, names: names)
        let byID = Dictionary(rows.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let latest = lastPlayed(all, names: names)

        var lines: [Line] = []
        var unmetRank = 0
        for goal in names.goals {
            if !goal.isMet { unmetRank += 1 }
            guard let row = byID[PracticeBreakdown.goalRowID(goal.id)] else { continue }
            lines.append(Line(row: row, rank: goal.isMet ? nil : unmetRank, isMet: goal.isMet,
                              isFreePlay: false, lastPlayed: latest[goal.id]))
        }
        if let freePlay = byID[PracticeBreakdown.freePlayRowID] {
            lines.append(Line(row: freePlay, rank: nil, isMet: false, isFreePlay: true, lastPlayed: nil))
        }
        return lines
    }

    /// When each goal last had time: the latest run it would be counted for, the higher-ranked goal
    /// taking a run two could claim (`goalRows`' rule, 0298 D3). A goal with no run is absent.
    static func lastPlayed(_ records: [SessionRecord], names: PracticeBreakdown.Names) -> [UUID: Date] {
        guard !names.goals.isEmpty else { return [:] }
        var latest: [UUID: Date] = [:]
        for record in records {
            guard let goal = names.goals.first(where: { $0.claims(record, names: names) }) else { continue }
            if let known = latest[goal.id], known >= record.startedAt { continue }
            latest[goal.id] = record.startedAt
        }
        return latest
    }

    /// The Goals row on the Practice log (ADR 0351 D4): "8 h 45 min on goals · 22 h 55 min free play",
    /// either half alone when the other is nothing, and `nil` for a month with no practice.
    static func summary(_ lines: [Line]) -> String? {
        let onGoals = lines.filter { !$0.isFreePlay }.reduce(0) { $0 + $1.row.seconds }
        let freePlay = lines.filter(\.isFreePlay).reduce(0) { $0 + $1.row.seconds }
        let parts = [
            onGoals > 0 ? "\(PracticeLog.HoursFigure(seconds: onGoals).text) on goals" : nil,
            freePlay > 0 ? "\(PracticeLog.HoursFigure(seconds: freePlay).text) free play" : nil
        ].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The middle day of the month's **practised** days, in seconds (D7): days with nothing on them
    /// aren't counted, so the figure can't report an absence. With an even count, the shorter of the
    /// two middle days, so it is always a day that happened, never an average of two (the rule the
    /// middle sitting keeps, `PracticeRhythm`). `nil` for a month with no practice.
    static func middleDaySeconds(_ records: [SessionRecord], in month: DateInterval,
                                 calendar: Calendar = .current) -> Double? {
        let played = PracticeLog.dailyBuckets(records, in: month, calendar: calendar)
            .filter(\.isActive)
            .map(\.seconds)
            .sorted()
        return played.isEmpty ? nil : played[(played.count - 1) / 2]
    }
}
