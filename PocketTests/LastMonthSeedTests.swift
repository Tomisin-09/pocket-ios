import SwiftData
import XCTest
@testable import Pocket

/// `-seedLastMonth` (ADR 0351 D1, D2): once it has run, last month reached a new tempo, so a finished
/// month's recap opens on Tempos whatever the store held.
///
/// The first version only made sure last month had runs, and `MonthRecapUITests` went red on 2026-12-19.
/// `-seedHistory` had filled last month with days that reached no new tempo, and the recap opened on
/// Month, as D2 says it should. The first test here is the store CI had: runs in last month, no new tempo.
@MainActor
final class LastMonthSeedTests: XCTestCase {

    private let calendar = Calendar.current
    /// Held so the store outlives the context made from it.
    private var container: ModelContainer?

    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(for: PracticeRun.self, Exercise.self,
                                           configurations: .init(isStoredInMemoryOnly: true))
        self.container = container
        return ModelContext(container)
    }

    private func date(_ day: Int, month: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 14)) ?? .distantPast
    }

    /// The seed runs on 19 December, so last month is November.
    private var now: Date { date(19, month: 12) }
    private var november: DateInterval {
        PracticeLog.monthInterval(containing: date(15, month: 11), calendar: calendar)
    }

    private func insertRun(_ exercise: Exercise, _ when: Date, bpm: Int, in context: ModelContext) {
        context.insert(PracticeRun(startedAt: when, durationSeconds: 600, kind: .exercise, unitUID: exercise.uid,
                                   tempoBPM: bpm, notesPerBeat: 2, unitLabel: exercise.name))
    }

    private func runs(_ context: ModelContext) throws -> [PracticeRun] {
        try context.fetch(FetchDescriptor<PracticeRun>())
    }

    /// The picture November's recap opens on, from the store as it stands.
    private func opening(_ context: ModelContext) throws -> RecapPicture.Kind? {
        let records: [SessionRecord] = try runs(context).map(\.record)
        let names = PracticeBreakdown.Names(exercises: [:], songs: [:])
        let summary = MonthRecap.summary(records, month: november, names: names, moments: .init())
        return summary.map(RecapPicture.Kind.opening(for:))
    }

    func testALastMonthWithRunsButNoNewTempoGetsOne() throws {
        let context = try makeContext()
        let drill = Exercise(name: "Spider Walk")
        context.insert(drill)
        // Faster in October than anything in November, and slower across November: no new tempo there.
        insertRun(drill, date(20, month: 10), bpm: 120, in: context)
        insertRun(drill, date(8, month: 11), bpm: 100, in: context)
        insertRun(drill, date(20, month: 11), bpm: 92, in: context)
        try context.save()
        XCTAssertEqual(try opening(context), .month, "the store this starts from opens on Month")

        PracticeHistorySeed.seedLastMonth(into: context, now: now)

        XCTAssertEqual(try opening(context), .tempos, "November still reached no new tempo")
        XCTAssertEqual(try runs(context).count, 6, "three runs added")
    }

    func testALastMonthThatReachedANewTempoIsLeftAlone() throws {
        let context = try makeContext()
        let drill = Exercise(name: "Spider Walk")
        context.insert(drill)
        insertRun(drill, date(8, month: 11), bpm: 80, in: context)
        insertRun(drill, date(20, month: 11), bpm: 84, in: context)
        try context.save()
        XCTAssertEqual(try opening(context), .tempos)

        PracticeHistorySeed.seedLastMonth(into: context, now: now)

        XCTAssertEqual(try runs(context).count, 2, "a month that already opens on Tempos gets nothing")
    }

    func testAnEmptyLastMonthGetsEightyEightyFourAndEightyEight() throws {
        let context = try makeContext()
        context.insert(Exercise(name: "Spider Walk"))
        try context.save()
        XCTAssertNil(try opening(context), "no practice in November, so no recap")

        PracticeHistorySeed.seedLastMonth(into: context, now: now)

        let added = try runs(context)
        let tempos: [Int] = added.compactMap { $0.tempoBPM }.sorted()
        XCTAssertEqual(tempos, [80, 84, 88])
        XCTAssertEqual(try opening(context), .tempos)
    }
}
