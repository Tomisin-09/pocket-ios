import SwiftData
import XCTest
@testable import Pocket

/// **Missed quiz questions on the wire** (ADR 0378 D5): what an export carries, what an archive written
/// before the quizzes does, and what a restore lands, on the rules every row keeps (ADR 0188 D1, D6).
final class MissedQuizQuestionArchiveTests: XCTestCase {

    private let date = Date(timeIntervalSince1970: 1_700_000_000)

    private func question(_ fret: Int) -> QuizQuestion {
        .nameTheNote(NameTheNoteQuestion(spot: NeckSpot(string: 4, fret: fret), options: .everything))
    }

    private func record(uid: UUID = UUID(), fret: Int = 3, missedAt: Date? = nil) throws -> MissedQuizQuestionRecord {
        MissedQuizQuestionRecord(uid: uid, quiz: "nameTheNote", missedAt: missedAt ?? date,
                                 question: JSONValue.decoding(try JSONEncoder().encode(question(fret))))
    }

    private func archive(_ missed: [MissedQuizQuestionRecord]?) -> PracticeArchive {
        PracticeArchive(exportedAt: date, appVersion: "1.7", includesTakeAudio: false,
                        missedQuizQuestions: missed)
    }

    // MARK: - Export

    @MainActor
    func testAnExportCarriesTheQuestionAsStoredOldestFirst() throws {
        let later = try XCTUnwrap(MissedQuizQuestion.row(for: MissedQuestion(question: question(5),
                                                                            missed: date.addingTimeInterval(60))))
        let earlier = try XCTUnwrap(MissedQuizQuestion.row(for: MissedQuestion(question: question(3), missed: date)))
        var source = ArchiveSource()
        source.missedQuizQuestions = [later, earlier]
        let written = ArchiveBuilder.snapshot(from: source, appVersion: "1.7", includesTakeAudio: false,
                                              exportedAt: date)
        let exported = try XCTUnwrap(written.missedQuizQuestions)
        XCTAssertEqual(exported.map(\.uid), [earlier.uid, later.uid], "oldest first, so an export is stable")
        XCTAssertEqual(exported.first?.quiz, "nameTheNote")
        XCTAssertEqual(exported.first?.missedAt, date)
        let carried = try JSONDecoder().decode(QuizQuestion.self,
                                               from: JSONEncoder().encode(XCTUnwrap(exported.first?.question)))
        XCTAssertEqual(carried, question(3))
    }

    func testMissedQuestionsSurviveAnEncodeAndDecode() throws {
        let written = archive([try record()])
        let read = try ArchiveBuilder.decode(ArchiveBuilder.encode(written))
        XCTAssertEqual(read.missedQuizQuestions, written.missedQuizQuestions)
    }

    /// **Why the field is `Optional`**: an archive from before the quizzes has no such key, and one missing
    /// non-optional key fails the whole file.
    func testAnArchiveWrittenBeforeTheQuizzesStillDecodes() throws {
        let data = try ArchiveBuilder.encode(archive([try record()]))
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertNotNil(object["missedQuizQuestions"], "the key this test removes is the one written")
        object.removeValue(forKey: "missedQuizQuestions")
        let read = try ArchiveBuilder.decode(JSONSerialization.data(withJSONObject: object))
        XCTAssertNil(read.missedQuizQuestions)
    }

    // MARK: - Restore

    @MainActor
    func testARestoreLandsTheQuestionWithItsUIDAndWhenItWasMissed() throws {
        let original = try record(fret: 7)
        let landing = ArchiveRestoreWriter.materialize(archive([original]), existing: RestoreExistingKeys())
        let landed = try XCTUnwrap(landing.missedQuizQuestions.first)
        XCTAssertEqual(landed.uid, original.uid, "preserved, like every restored row's uid")
        XCTAssertEqual(landed.quizRaw, "nameTheNote")
        XCTAssertEqual(landed.missed, MissedQuestion(question: question(7), missed: date),
                       "it comes back in the next rounds as it would have on the old phone")
        XCTAssertEqual(landing.rowCount, 1, "the preview counts it, on its own line")
    }

    @MainActor
    func testOneTheStoreAlreadyHasIsLeftAloneAndCountedAsPresent() throws {
        let original = try record()
        var existing = RestoreExistingKeys()
        existing.missedQuizQuestionUIDs = [original.uid]

        let landing = ArchiveRestoreWriter.materialize(archive([original]), existing: existing)
        XCTAssertTrue(landing.missedQuizQuestions.isEmpty, "nothing is overwritten (ADR 0188 D6)")

        let plan = RestorePlan.make(for: archive([original, try record()]), existing: existing, takeAudio: [])
        let line = plan.lines.first { $0.kind == .missedQuizQuestions }
        XCTAssertEqual(line?.landing, 1)
        XCTAssertEqual(line?.alreadyPresent, 1)
        XCTAssertEqual(RestorePlan.Kind.missedQuizQuestions.label, "Missed puzzle questions")
    }

    @MainActor
    func testARepeatLandsOnceAndARowWithNoQuestionIsSkipped() throws {
        let uid = UUID()
        let empty = MissedQuizQuestionRecord(uid: UUID(), quiz: "nameTheNote", missedAt: date, question: nil)
        let landing = ArchiveRestoreWriter.materialize(archive([try record(uid: uid), try record(uid: uid), empty]),
                                                       existing: RestoreExistingKeys())
        XCTAssertEqual(landing.missedQuizQuestions.map(\.uid), [uid])
    }

    /// A question a later build wrote, which this one can't read, still lands: in the store it waits for a
    /// build that can, as it would have on the phone it came from.
    @MainActor
    func testAQuestionThisBuildCantReadStillLands() throws {
        let unknown = MissedQuizQuestionRecord(uid: UUID(), quiz: "nameTheChord", missedAt: date,
                                               question: .object(["nameTheChord": .object([:])]))
        let landing = ArchiveRestoreWriter.materialize(archive([unknown]), existing: RestoreExistingKeys())
        let landed = try XCTUnwrap(landing.missedQuizQuestions.first)
        XCTAssertEqual(landed.quizRaw, "nameTheChord")
        XCTAssertNil(landed.missed, "this build can't read it, and keeps it rather than dropping it")
    }

    func testAnArchiveWithoutMissedQuestionsHasNoSummaryLineForThem() {
        let plan = RestorePlan.make(for: archive(nil), existing: RestoreExistingKeys(), takeAudio: [])
        XCTAssertFalse(plan.lines.contains { $0.kind == .missedQuizQuestions })
    }

    // MARK: - The store

    /// A store with every model the app's has, from the app's own list, so this can't fall behind it.
    @MainActor
    private func makeStore() throws -> ModelContext {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    @MainActor
    func testAnExportFromTheStoreCarriesWhatTheRoundsKept() throws {
        let context = try makeStore()
        XCTAssertTrue(MissedQuizKeeper.keep([.init(question: question(3), wasRight: false)], at: date, in: context))
        let kept = try XCTUnwrap(try context.fetch(FetchDescriptor<MissedQuizQuestion>()).first)

        let written = ArchiveBuilder.snapshot(from: try ArchiveSource.everything(in: context), appVersion: "1.7",
                                              includesTakeAudio: false, exportedAt: date)
        XCTAssertEqual(written.missedQuizQuestions?.map(\.uid), [kept.uid])
        XCTAssertEqual(ArchiveRestoreWriter.existingKeys(in: context).missedQuizQuestionUIDs, [kept.uid],
                       "a restore knows which the store already has")
    }

    @MainActor
    func testARestoredQuestionIsWrittenToTheStoreAndComesBackInARound() throws {
        let context = try makeStore()
        let landing = ArchiveRestoreWriter.materialize(archive([try record(fret: 9)]), existing: RestoreExistingKeys())
        landing.insert(into: context)
        try context.save()
        XCTAssertEqual(MissedQuizKeeper.kept(in: context), [MissedQuestion(question: question(9), missed: date)])
    }
}
