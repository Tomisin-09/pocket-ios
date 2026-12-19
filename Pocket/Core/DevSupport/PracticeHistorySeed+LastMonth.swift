#if DEBUG
import Foundation
import SwiftData

extension PracticeHistorySeed {

    /// Practice in **last month** that reached a new tempo, whatever else the store holds. For the UI test
    /// of a finished month's recap (ADR 0351 D1, D2), which opens on Tempos only when the month reached one.
    ///
    /// Checking only that last month had runs wasn't enough. `-seedHistory` writes six weeks back from
    /// today, so after about the middle of a month it fills last month as well, and whether those days
    /// reach a new tempo depends on the date. On 2026-12-19 they didn't, and the recap opened on Month,
    /// which is what D2 says it should do.
    static let lastMonthLaunchArgument = "-seedLastMonth"

    /// Write three runs of one exercise into last month if launched with `-seedLastMonth`.
    @MainActor
    static func seedLastMonthIfAsked(into context: ModelContext, now: Date = .now) {
        guard CommandLine.arguments.contains(lastMonthLaunchArgument) else { return }
        seedLastMonth(into: context, now: now)
    }

    /// Three runs of one exercise on the 3rd, 10th and 17th of last month, unless last month already
    /// reached a new tempo. Each is faster than the drill has ever been logged at in eighths, so the 10th
    /// and the 17th are new tempos however the store got here: 80, 84 and 88 BPM in a store with none.
    /// Kept apart from the launch argument so a unit test can call it.
    @MainActor
    static func seedLastMonth(into context: ModelContext, now: Date) {
        let calendar = Calendar.current
        let thisMonth = PracticeLog.monthInterval(containing: now, calendar: calendar)
        guard let lastDay = calendar.date(byAdding: .day, value: -1, to: thisMonth.start) else { return }
        let lastMonth = PracticeLog.monthInterval(containing: lastDay, calendar: calendar)
        let runs = (try? context.fetch(FetchDescriptor<PracticeRun>())) ?? []
        let records: [SessionRecord] = runs.map(\.record)
        guard TempoRecord.entries(in: records, within: lastMonth).isEmpty else { return }

        let exercise = ((try? context.fetch(FetchDescriptor<Exercise>())) ?? []).first
        // A loop, not a filter-and-max chain: CI's Xcode 16.4 is quick to give up on those.
        var best: Int?
        for run in runs where run.unitUID == exercise?.uid && run.notesPerBeat == 2 {
            if let bpm = run.tempoBPM { best = max(best ?? bpm, bpm) }
        }
        let base: Int = best ?? 76
        for (day, step) in [(3, 4), (10, 8), (17, 12)] {
            guard let date = calendar.date(byAdding: .day, value: day - 1, to: lastMonth.start),
                  let start = calendar.date(bySettingHour: 19, minute: 0, second: 0, of: date) else { continue }
            let bpm: Int = base + step
            context.insert(PracticeRun(startedAt: start, durationSeconds: 20 * 60, kind: .exercise,
                                       unitUID: exercise?.uid, tempoBPM: bpm, notesPerBeat: 2,
                                       unitLabel: exercise?.name))
        }
        context.saveOrLog()
    }
}
#endif
