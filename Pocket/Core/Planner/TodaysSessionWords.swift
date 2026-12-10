import Foundation

/// **Today's goals are today's** (ADR 0354 D5). A goal set on the Goals sheet's *Today* tab shapes
/// the sittings of the day it was set and clears itself overnight: from the next calendar day it no
/// longer shapes a session, appears on the Today tab, or counts as a goal a new drill serves.
///
/// It is **hidden, not deleted.** The row stays in the store, so a backup still carries it and
/// nothing a player wrote is destroyed by the date changing. That is also why there is no *Clear*
/// button any more, and no *Met* list under the planner: the day clears the list, and a goal worth
/// keeping past today has its own way across, *Make long-term* (D6).
///
/// Midnight, in the player's own calendar, is the boundary. Pure and Foundation-only.
enum TodaysGoals {
    /// Whether a goal set at `dateAdded` is still today's at `now`.
    static func isToday(_ dateAdded: Date, now: Date, calendar: Calendar = .current) -> Bool {
        calendar.isDate(dateAdded, inSameDayAs: now)
    }
}

/// **The words under the question** (ADR 0354 D4): which goals the session about to be built
/// follows, said as a sentence rather than as a control's state. It is the planner's one statement
/// of every input Generate will consult, so it has to be true in each case the two switches allow,
/// including both off and both lists empty. Pure and Foundation-only.
enum SessionGoalSummary {
    /// The line for this sitting. `today` and `longTerm` are the **active** goals' titles, the
    /// long-term ones in rank order.
    static func line(today: [String], longTerm: [String], use: SessionGoalUse) -> String {
        let plan = use.plan(activeTodayCount: today.count, activeLongTermCount: longTerm.count)
        switch (plan.usesShortTerm, plan.usesLongTerm) {
        case (true, true):
            return "First \(todayPhrase(today)). Then your long-term goals, in order."
        case (true, false):
            return "Only \(todayPhrase(today))."
        case (false, true):
            return "Your long-term goals, in order, starting with \(longTerm[0])."
        case (false, false):
            return today.isEmpty && longTerm.isEmpty
                ? "No goals yet, so you\u{2019}ll get a quick session from what\u{2019}s due."
                : "No goals in use, so you\u{2019}ll get a quick session from what\u{2019}s due."
        }
    }

    /// *today's goal, Build speed* · *today's goals, Build speed and Train your ear*.
    static func todayPhrase(_ titles: [String]) -> String {
        titles.count == 1
            ? "today\u{2019}s goal, \(titles[0])"
            : "today\u{2019}s goals, \(list(titles))"
    }

    /// *A* · *A and B* · *A, B and C* · past three, *A, B and 2 more*, so a long day of goals can't
    /// turn the line into a paragraph.
    static func list(_ titles: [String], showing limit: Int = 3) -> String {
        guard titles.count > 1 else { return titles.first ?? "" }
        if titles.count > limit {
            let shown = titles.prefix(limit - 1).joined(separator: ", ")
            return "\(shown) and \(titles.count - (limit - 1)) more"
        }
        return titles.dropLast().joined(separator: ", ") + " and " + titles[titles.count - 1]
    }
}

extension SessionLength {
    /// What this length is built as, under its minutes on the question screen (ADR 0354 D2):
    /// *A warm-up and three blocks* · *A warm-up, six blocks and a play-through*. Away from the
    /// instrument there is no warm-up and no play-through to offer (ADR 0139 O3), so the line says
    /// only how many blocks of listening work.
    ///
    /// **A block here is a row of the session**, the word a routine card counts in (*4 blocks · 2
    /// rests*), so the number is the preset's `items`, not its planner `blocks` (the 15-minute
    /// containers those rows are dealt into). The first build said *one block* for Quick and then
    /// opened a session of four rows: a warm-up and three.
    ///
    /// It describes the shape the preset is **built as**; a library with no warm-up drill or nothing
    /// to play through gets less, and the session screen that follows shows exactly what came out.
    func outline(awayFromInstrument: Bool) -> String {
        let count = Self.blockWords(items)
        if awayFromInstrument {
            return "\(count.prefix(1).uppercased())\(count.dropFirst()) of listening work"
        }
        return includesPlay ? "A warm-up, \(count) and a play-through" : "A warm-up and \(count)"
    }

    /// *one block* · *three blocks* · *twelve blocks*. Spelled out to twelve, the most a preset builds.
    static func blockWords(_ count: Int) -> String {
        let words = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine",
                     "ten", "eleven", "twelve"]
        let number = words.indices.contains(count) ? words[count] : String(count)
        return "\(number) block\(count == 1 ? "" : "s")"
    }
}
