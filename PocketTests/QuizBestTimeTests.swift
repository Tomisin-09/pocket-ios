import SwiftData
import XCTest
@testable import Pocket

/// The quickest times in the store and in a backup (ADR 0435 D4): one a round, only ever quicker, and a restore never makes one
/// slower.
@MainActor
final class QuizBestTimeTests: XCTestCase {

    private let date = Date(timeIntervalSince1970: 1_700_000_000)

    /// A store with every model the app's has, from the app's own list, so this can't fall behind it.
    private func makeStore() throws -> ModelContext {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    private func round(_ quizzes: Set<Quiz> = [.nameTheNote], length: Int = 15) throws -> QuizTimedRound {
        try XCTUnwrap(QuizTimedRound(quizzes: quizzes, settings: QuizSettings(), length: length, instrument: .guitar))
    }

    private func rows(_ context: ModelContext) throws -> [QuizBestTime] {
        try context.fetch(FetchDescriptor<QuizBestTime>())
    }

    private func record(_ round: QuizTimedRound, _ seconds: Int, uid: UUID = UUID()) throws -> QuizBestTimeRecord {
        QuizBestTimeRecord(uid: uid, quizzes: round.key, seconds: seconds, setAt: date,
                           round: JSONValue.decoding(try JSONEncoder().encode(round)))
    }

    private func archive(_ times: [QuizBestTimeRecord]?) -> PracticeArchive {
        PracticeArchive(exportedAt: date, appVersion: "1.7", includesTakeAudio: false, quizBestTimes: times)
    }

    // MARK: - Kept

    func testOnlyAQuickerTimeIsKeptAndItSaysWhatItHadToBeat() throws {
        let context = try makeStore(), round = try round()
        XCTAssertNil(QuizTimeKeeper.quickest(round, in: context))
        XCTAssertNil(QuizTimeKeeper.keep(90, for: round, at: date, in: context), "the first had nothing to beat")
        XCTAssertEqual(QuizTimeKeeper.quickest(round, in: context), 90)

        XCTAssertEqual(QuizTimeKeeper.keep(95, for: round, at: date, in: context), 90)
        XCTAssertEqual(QuizTimeKeeper.keep(90, for: round, at: date.addingTimeInterval(60), in: context), 90)
        XCTAssertEqual(try rows(context).map(\.setAt), [date], "the same again isn't quicker")

        XCTAssertEqual(QuizTimeKeeper.keep(80, for: round, at: date.addingTimeInterval(120), in: context), 90)
        XCTAssertEqual(try rows(context).map(\.seconds), [80], "one a round, and no history")
        try context.save()
    }

    func testEachRoundHasItsOwn() throws {
        let context = try makeStore()
        let short = try round(length: 10), long = try round(length: 20), mix = try round([.nameTheNote, .triads])
        for (round, seconds) in [(short, 30), (long, 70), (mix, 65)] {
            XCTAssertNil(QuizTimeKeeper.keep(seconds, for: round, at: date, in: context))
        }
        XCTAssertEqual([short, long, mix].map { QuizTimeKeeper.quickest($0, in: context) }, [30, 70, 65])
        XCTAssertNil(QuizTimeKeeper.quickest(try round([.triads]), in: context), "a mix's time isn't each puzzle's")
        XCTAssertEqual(try rows(context).count, 3)
    }

    /// A later build's five seconds are for a round this one doesn't ask. They're never the time to beat, and never taken away.
    func testARowThisBuildCantReadIsLeftAsItIs() throws {
        for later in LaterRound.allCases {
            let context = try makeStore(), round = try round()
            context.insert(QuizBestTime(quizzesRaw: round.key, roundJSON: try later.json(of: round), seconds: 5,
                                        setAt: date))
            XCTAssertNil(QuizTimeKeeper.quickest(round, in: context), "\(later)")
            XCTAssertNil(QuizTimeKeeper.keep(60, for: round, at: date, in: context), "\(later)")
            XCTAssertNotNil(QuizTimeKeeper.keep(4, for: round, at: date, in: context), "\(later)")
            XCTAssertEqual(try rows(context).map(\.seconds).sorted(), [4, 5], "\(later)")
        }
    }

    // MARK: - Backed up

    func testAnExportCarriesTheTimesAsStoredOldestFirst() throws {
        let context = try makeStore(), short = try round(length: 10), long = try round(length: 20)
        QuizTimeKeeper.keep(70, for: long, at: date.addingTimeInterval(60), in: context)
        QuizTimeKeeper.keep(30, for: short, at: date, in: context)
        let written = ArchiveBuilder.snapshot(from: try ArchiveSource.everything(in: context), appVersion: "1.7",
                                              includesTakeAudio: false, exportedAt: date)
        let times = try XCTUnwrap(written.quizBestTimes)
        XCTAssertEqual(times.map(\.seconds), [30, 70])
        XCTAssertEqual(times.map(\.quizzes), ["nameTheNote", "nameTheNote"])
        XCTAssertEqual(Set(times.map(\.uid)), Set(try rows(context).map(\.uid)))
        let carried = try JSONDecoder().decode(QuizTimedRound.self, from: JSONEncoder().encode(times.first?.round))
        XCTAssertEqual(carried, short)
        XCTAssertEqual(ArchiveRestoreWriter.existingKeys(in: context).quizBestTimeUIDs, Set(times.map(\.uid)))

        let read = try ArchiveBuilder.decode(ArchiveBuilder.encode(written))
        XCTAssertEqual(read.quizBestTimes, times)
    }

    /// **Why the field is `Optional`**: an archive from before 0435 has no such key, and one missing non-optional key fails the
    /// whole file.
    func testAnArchiveWrittenBeforeTimedRoundsStillDecodes() throws {
        let data = try ArchiveBuilder.encode(archive([try record(try round(), 60)]))
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertNotNil(object.removeValue(forKey: "quizBestTimes"), "the key this test removes is the one written")
        let read = try ArchiveBuilder.decode(JSONSerialization.data(withJSONObject: object))
        XCTAssertNil(read.quizBestTimes)
        let plan = RestorePlan.make(for: read, existing: RestoreExistingKeys(), takeAudio: [])
        XCTAssertFalse(plan.lines.contains { $0.kind == .quizBestTimes }, "and no line for none")
    }

    // MARK: - Restored

    /// Whichever has the quicker time, the library or the backup, it's the one that counts afterwards, and the next quicker
    /// one leaves a single row.
    func testARestoreKeepsTheQuickerOfTheTwo() throws {
        for (here, there) in [(50, 70), (70, 50)] {
            let context = try makeStore(), round = try round()
            QuizTimeKeeper.keep(here, for: round, at: date, in: context)
            let landing = ArchiveRestoreWriter.materialize(archive([try record(round, there)]),
                                                           existing: ArchiveRestoreWriter.existingKeys(in: context))
            XCTAssertEqual(landing.rowCount, 1, "the preview counts it, on its own line")
            landing.insert(into: context)
            try context.save()
            XCTAssertEqual(QuizTimeKeeper.quickest(round, in: context), 50, "\(here) here, \(there) in the backup")

            XCTAssertEqual(QuizTimeKeeper.keep(40, for: round, at: date, in: context), 50)
            XCTAssertEqual(try rows(context).map(\.seconds), [40])
        }
    }

    func testOneTheLibraryHasIsLeftAloneAndCountedAsPresent() throws {
        let round = try round(), mine = try record(round, 60)
        var existing = RestoreExistingKeys()
        existing.quizBestTimeUIDs = [mine.uid]
        XCTAssertTrue(ArchiveRestoreWriter.materialize(archive([mine]), existing: existing).quizBestTimes.isEmpty)

        let plan = RestorePlan.make(for: archive([mine, try record(round, 55)]), existing: existing, takeAudio: [])
        let line = try XCTUnwrap(plan.lines.first { $0.kind == .quizBestTimes })
        XCTAssertEqual([line.landing, line.alreadyPresent], [1, 1])
        XCTAssertEqual(line.kind.label, "Quickest puzzle rounds")
    }

    func testARepeatLandsOnceAndATimeWithNoRoundIsSkipped() throws {
        let uid = UUID(), round = try round()
        let none = QuizBestTimeRecord(uid: UUID(), quizzes: "nameTheNote", seconds: 9, setAt: date, round: nil)
        let landing = ArchiveRestoreWriter.materialize(
            archive([try record(round, 60, uid: uid), try record(round, 60, uid: uid), none]),
            existing: RestoreExistingKeys())
        XCTAssertEqual(landing.quizBestTimes.map(\.uid), [uid], "preserved, like every restored row's uid")
        XCTAssertEqual(landing.quizBestTimes.first?.round, round)
        XCTAssertEqual(landing.quizBestTimes.first?.setAt, date)
    }
}
