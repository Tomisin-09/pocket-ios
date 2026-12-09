import Foundation

/// **‹Month›, in full** (ADR 0351 D1, D2): what a finished month's recap says, and when its card leads
/// the Practice log.
///
/// **Facts, never a verdict** (ADR 0070, 0186). Nothing here compares the month with another, there
/// is no *best*, and a month with no new tempos has a recap without that part, never a line saying
/// there were none. Every list is ordered by the month's minutes, the one ranking the log allows.
///
/// Pure, like the rest of `Core/Stats`: the view hands in the runs, the library's names and when
/// takes and notes were made.
enum MonthRecap {

    /// The card leads the log for this many days at the start of a month (D1).
    static let cardDays = 7

    /// The picture lists this many drills that reached a new tempo, then *and N more* (D2).
    static let shownTempos = 3

    /// A drill that reached a new tempo in the month: where the month started it, and where it left
    /// it. One line per drill and rhythm, however many times the month raised it.
    struct TempoLine: Identifiable, Equatable, Sendable {
        let id: String
        let name: String
        let from: Int
        let to: Int
    }

    /// When the takes and notes were made, so a month can count its own.
    struct Moments: Equatable, Sendable {
        var takes: [Date] = []
        var notes: [Date] = []
    }

    /// One month's recap.
    struct Summary: Equatable, Sendable {
        let month: DateInterval
        let seconds: Double
        /// Every new tempo in the month (`TempoRecord`), the count the month section shows.
        let newTempos: Int
        /// The drills that reached one, at most `shownTempos`, the month's most practised first.
        let tempos: [TempoLine]
        /// The drills past those shown: *and 2 more*.
        let moreTempos: Int
        /// The one or two songs in the library with the most time this month, by their names now.
        let playedMost: [String]
        let takes: Int
        let notes: Int

        /// The card's and the row's line (D1): *3 new tempos · 6 takes · 11 notes*, each part only
        /// when it isn't zero. A month with none of the three reads its time instead, so the line is
        /// never empty and never says *0*.
        var holds: String {
            let parts = [
                MonthRecap.count(newTempos, "new tempo", "new tempos"),
                MonthRecap.count(takes, "take", "takes"),
                MonthRecap.count(notes, "note", "notes")
            ].compactMap { $0 }
            return parts.isEmpty ? PracticeLog.HoursFigure(seconds: seconds).text : parts.joined(separator: " · ")
        }

        /// The picture's footer beside the time: *6 takes · 11 notes*, or `nil` when there were neither.
        var made: String? {
            let parts = [MonthRecap.count(takes, "take", "takes"),
                         MonthRecap.count(notes, "note", "notes")].compactMap { $0 }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        }
    }

    // MARK: - The recap

    /// The recap of `month`, or `nil` for a month with no practice, which has no recap.
    ///
    /// - Parameters:
    ///   - records: the whole log. A tempo is new against all of history (`TempoRecord`), not against
    ///     the month.
    static func summary(_ records: [SessionRecord], month: DateInterval, names: PracticeBreakdown.Names,
                        moments: Moments) -> Summary? {
        let inMonth = PracticeLog.records(in: month, from: records)
        guard !inMonth.isEmpty else { return nil }
        let entries = TempoRecord.entries(in: records, within: month)
        let lines = tempoLines(entries, month: inMonth, all: records, names: names)
        return Summary(month: month,
                       seconds: inMonth.reduce(0) { $0 + $1.durationSeconds },
                       newTempos: entries.count,
                       tempos: Array(lines.prefix(shownTempos)),
                       moreTempos: max(0, lines.count - shownTempos),
                       playedMost: playedMost(inMonth, names: names),
                       takes: moments.takes.filter(month.containsStart).count,
                       notes: moments.notes.filter(month.containsStart).count)
    }

    /// The month's new tempos, one line per drill and rhythm: from the best it had before the month's
    /// first new tempo to the month's last. Ordered by the month's minutes on the drill, then by when
    /// it first rose, so the list follows the practice and never the size of the jump: a bigger jump
    /// first would make the picture a table of bests (ADR 0186).
    ///
    /// The rhythm is named only when one drill has lines at two rhythms, since a tempo is comparable
    /// only within one (ADR 0121) and the two lines would otherwise read as one drill twice.
    static func tempoLines(_ entries: [TempoRecord.Entry], month: [SessionRecord], all: [SessionRecord],
                           names: PracticeBreakdown.Names) -> [TempoLine] {
        struct Key: Hashable { let unit: UUID; let perBeat: Int? }
        var order: [Key] = []
        var firsts: [Key: TempoRecord.Entry] = [:]
        var lasts: [Key: TempoRecord.Entry] = [:]
        for entry in entries.sorted(by: { $0.date < $1.date }) {
            let key = Key(unit: entry.unitUID, perBeat: entry.noteRate?.perBeat)
            if firsts[key] == nil {
                firsts[key] = entry
                order.append(key)
            }
            lasts[key] = entry
        }
        var secondsOn: [UUID: Double] = [:]
        for record in month where record.kind == .exercise {
            if let unit = record.unitUID { secondsOn[unit, default: 0] += record.durationSeconds }
        }
        let rhythmsPerUnit = Dictionary(grouping: order, by: \.unit).mapValues(\.count)

        let sorted = order.enumerated().sorted { lhs, rhs in
            let left = secondsOn[lhs.element.unit] ?? 0, right = secondsOn[rhs.element.unit] ?? 0
            return left != right ? left > right : lhs.offset < rhs.offset
        }
        return sorted.compactMap { _, key in
            guard let first = firsts[key], let last = lasts[key] else { return nil }
            var name = exerciseName(key.unit, all: all, names: names)
            if rhythmsPerUnit[key.unit, default: 0] > 1, let rate = first.noteRate {
                name += " · \(rate.compactLabel)"
            }
            return TempoLine(id: "\(key.unit.uuidString)-\(key.perBeat.map(String.init) ?? "none")",
                             name: name, from: first.previousBest, to: last.bpm)
        }
    }

    /// The name *What you played* gives an exercise: its name now, the name it was logged under once
    /// it has been deleted, or a placeholder when the log never knew.
    private static func exerciseName(_ unit: UUID, all: [SessionRecord], names: PracticeBreakdown.Names) -> String {
        if let live = names.exercises[unit] { return live.isEmpty ? "Untitled exercise" : live }
        let logged = all.last { $0.unitUID == unit && $0.unitLabel != nil }?.unitLabel
        return logged ?? "A deleted exercise"
    }

    /// *Played most* (D2): the two songs with the most time, counted as *By song* counts them
    /// (ADR 0295), and only songs still in the library: a picture to share names what the player
    /// still has, and *Song not recorded* is not a song.
    static func playedMost(_ month: [SessionRecord], names: PracticeBreakdown.Names) -> [String] {
        PracticeBreakdown.songRows(month, names: names)
            .filter { row in
                guard row.id.hasPrefix("song:") else { return false }
                return names.songs[String(row.id.dropFirst("song:".count))] != nil
            }
            .prefix(2)
            .map(\.title)
    }

    // MARK: - When it shows

    /// The month the card is for (D1): the one just ended, during the first `cardDays` days of the
    /// next, if it had any practice. Otherwise `nil`, and nothing counts down to it or marks it missed.
    static func cardMonth(_ records: [SessionRecord], now: Date, calendar: Calendar = .current) -> DateInterval? {
        guard calendar.component(.day, from: now) <= cardDays else { return nil }
        let current = PracticeLog.monthInterval(containing: now, calendar: calendar)
        guard let lastDay = calendar.date(byAdding: .day, value: -1, to: current.start) else { return nil }
        let previous = PracticeLog.monthInterval(containing: lastDay, calendar: calendar)
        return PracticeLog.records(in: previous, from: records).isEmpty ? nil : previous
    }

    /// Whether `month` is over, so it has a recap row under *More about* (Tomisin, 2026-12-09): the
    /// card is the first week's way in, the row is the way in after it.
    static func hasEnded(_ month: DateInterval, now: Date) -> Bool {
        month.end <= now
    }

    /// The picture's line under the month (D2): *on guitar*. `nil` when the player said *something
    /// else* or never said, rather than a guess.
    static func instrumentLine(_ plays: PlayedInstrument?) -> String? {
        switch plays {
        case .guitar: "on guitar"
        case .bass: "on bass"
        case .piano: "on keys"
        case .drums: "on drums"
        case .ukulele: "on ukulele"
        case .violin: "on violin"
        case .singing: "singing"
        case .producing: "producing"
        case .other, nil: nil
        }
    }

    private static func count(_ value: Int, _ one: String, _ many: String) -> String? {
        value > 0 ? "\(value) \(value == 1 ? one : many)" : nil
    }
}

private extension DateInterval {
    /// Half-open, as the log's windows are: a note at midnight on the 1st belongs to the new month.
    func containsStart(_ date: Date) -> Bool {
        start <= date && date < end
    }
}
