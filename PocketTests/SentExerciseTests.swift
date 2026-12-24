import XCTest
@testable import Pocket

/// An exercise sent on its own, and what that lets you do without the plan (ADR 0399): what marks it, where the mark is
/// kept, and where it never goes. `SentRoutineTests` is the routine's half.
@MainActor
final class SentExerciseTests: XCTestCase {

    private func drill() -> Exercise {
        let drill = Exercise(name: "Triads", currentTempo: 62, commandTempo: 80, notesPerBeat: 2)
        drill.notes = "Slow hands first."
        return drill
    }

    /// As *Triads* lands when somebody sends it on its own.
    private func landed(edit: (inout SharedPractice) -> Void = { _ in }) throws -> Exercise {
        var payload = SharedPracticeBuilder.exercise(drill(), appVersion: "1.7 (16)")
        edit(&payload)
        return ReceivedPracticeBuilder.materialize(try received(payload)).exercise
    }

    private func received(_ payload: SharedPractice) throws -> ReceivedExercise {
        guard case let .success(.exercise(received)) = ReceivedPracticeBuilder.evaluate(payload) else {
            throw XCTSkip("the payload wasn't an exercise")
        }
        return received
    }

    // MARK: - The mark

    func testOneSentOnItsOwnIsMarked() throws {
        let drill = try landed()
        XCTAssertEqual(drill.receivedFrom, "", "it was sent, and gives no name (ADR 0236 D7)")
        XCTAssertTrue(drill.wasReceived)
        XCTAssertFalse(self.drill().wasReceived)
    }

    /// What the file says about where it had been is somebody else's business at best and a lie at worst.
    func testAFileCantSayWhoItCameFrom() throws {
        let drill = try landed {
            $0.exercises[0].receivedFrom = "Red Moon"
            $0.senderName = "Red Moon"
        }
        XCTAssertEqual(drill.receivedFrom, "")
    }

    /// It's read from the routine it came in, and that's what Practice lists.
    func testOneThatCameInARoutineIsnt() throws {
        let routine = Routine(name: "Open mic")
        routine.items = [RoutineItem.item(drill(), order: 0)]
        let payload = SharedPracticeBuilder.routine(routine, appVersion: "1.7 (16)", senderName: "Ade")
        guard case let .success(received) = ReceivedRoutineBuilder.received(payload) else {
            return XCTFail("the routine didn't read")
        }
        let landing = ReceivedRoutineBuilder.landing(received, songTitles: [])
        XCTAssertTrue(landing.routine.wasReceived)
        XCTAssertEqual(landing.items.compactMap(\.exercise).map(\.receivedFrom), [nil])
    }

    func testItDoesntTravelWhenYouSendItOn() throws {
        let drill = drill()
        drill.receivedFrom = "Ade"
        let sent = SharedPracticeBuilder.exercise(drill, appVersion: "1.7 (16)")
        XCTAssertNil(try XCTUnwrap(sent.exercises.first).receivedFrom)
        let file = try XCTUnwrap(String(bytes: ArchiveCoding.encode(sent), encoding: .utf8))
        XCTAssertFalse(file.contains("receivedFrom"), "the file says somebody sent it to you")
        XCTAssertFalse(file.contains("Ade"))
    }

    func testADuplicateIsYourOwn() {
        let drill = drill()
        drill.receivedFrom = ""
        XCTAssertNil(drill.duplicated(named: "Triads copy").receivedFrom)
    }

    // MARK: - A backup

    private func restored(_ record: ExerciseRecord) throws -> Exercise {
        let backup = PracticeArchive(exportedAt: ArchiveFixture.date, appVersion: "1.7", includesTakeAudio: false,
                                     exercises: [record])
        return try XCTUnwrap(ArchiveRestoreWriter.materialize(backup, existing: RestoreExistingKeys()).exercises.first)
    }

    func testABackupKeepsIt() throws {
        let drill = drill()
        for sender in ["", "Ade", nil] {
            drill.receivedFrom = sender
            XCTAssertEqual(try restored(ArchiveBuilder.exerciseRecord(drill)).receivedFrom, sender)
        }
    }

    /// One written before this was kept has no such key, and still opens.
    func testAnOldBackupHasNone() throws {
        var record = ArchiveFixture.exercise(uid: UUID())
        record.receivedFrom = ""
        let written = try JSONSerialization.jsonObject(with: ArchiveCoding.encode(record))
        var old = try XCTUnwrap(written as? [String: Any])
        XCTAssertNotNil(old.removeValue(forKey: "receivedFrom"), "the key isn't written")
        let read = try ArchiveCoding.decode(ExerciseRecord.self, from: JSONSerialization.data(withJSONObject: old))
        XCTAssertNil(read.receivedFrom)
        XCTAssertEqual(read.name, record.name)
    }

    /// A backup is a file too, and can be edited by hand.
    func testARestoreNeverSaysRedMoon() throws {
        var record = ArchiveFixture.exercise(uid: UUID())
        record.receivedFrom = "Red Moon"
        XCTAssertEqual(try restored(record).receivedFrom, "")
    }

    // MARK: - Reading it

    func testOnlyASentExerciseOpensToRead() {
        let sent = drill(), mine = drill()
        sent.receivedFrom = ""
        XCTAssertTrue(sent.opensToRead(planIsOff: true))
        XCTAssertFalse(sent.opensToRead(planIsOff: false), "on the plan it's an exercise like any other")
        XCTAssertFalse(mine.opensToRead(planIsOff: true))
        XCTAssertFalse(mine.opensToRead(planIsOff: false))
    }

    /// The same numbers its preview gave before it was added, with the tempo that came with it (ADR 0398).
    func testItsPageGivesTheTempoItsPreviewDid() throws {
        let payload = SharedPracticeBuilder.exercise(drill(), appVersion: "1.7 (16)")
        let landed = ReceivedPracticeBuilder.materialize(try received(payload)).exercise
        XCTAssertEqual(landed.command, 80)
        XCTAssertEqual(landed.tempoLine, "\(try received(payload).tempoPlan) · 8ths")
        XCTAssertEqual(landed.tempoLine, "80 → \(landed.reachTempo) BPM · 8ths")
        landed.includeReach = false
        XCTAssertEqual(landed.tempoLine, "80 BPM · 8ths")
        XCTAssertEqual(landed.commandProgressLabel, "Command 80 BPM · 8ths", "the library's row reads as it always has")
    }

    /// One with no tempo says what it is, and never a number nobody chose.
    func testOneWithNoTempoGivesNone() {
        XCTAssertEqual(Exercise(name: "Read a page", template: .freeform).tempoLine, "")
        let puzzles = Exercise(name: "Notes", template: .quiz)
        XCTAssertEqual(puzzles.tempoLine, puzzles.commandProgressLabel)
        XCTAssertFalse(puzzles.tempoLine.contains("BPM"))
    }

    // MARK: - Where it is

    func testSentToYouHoldsBothNewestFirst() {
        func day(_ day: Double) -> Date { Date(timeIntervalSince1970: day * 86_400) }
        let routine = Routine(name: "Open mic", dateAdded: day(2)), mine = Routine(name: "Mine", dateAdded: day(5))
        routine.receivedFrom = "Ade"
        let session = Routine(name: "Today", dateAdded: day(6))
        session.receivedFrom = "Ade"
        session.isTemporary = true
        let older = Exercise(name: "Older", dateAdded: day(1)), newer = Exercise(name: "", dateAdded: day(3))
        older.receivedFrom = ""
        newer.receivedFrom = ""
        let sent = SentToYou.all(routines: [mine, routine, session],
                                 exercises: [older, Exercise(name: "Own", dateAdded: day(4)), newer])
        XCTAssertEqual(sent.map(\.name), ["Untitled exercise", "Open mic", "Older"])
        XCTAssertEqual(sent.map { $0.line(now: day(3)) }.first, "Exercise · added today")
        XCTAssertEqual(sent[1].line(now: day(2)), "From Ade · added today")
    }

    func testTheAddedMessageSaysWhereItIs() throws {
        let received = try received(SharedPracticeBuilder.exercise(drill(), appVersion: "1.7 (16)"))
        XCTAssertEqual(received.added(planIsOff: true), "“Triads” is in Practice, under Sent to you.")
        XCTAssertEqual(received.added(planIsOff: false), "“Triads” is in your exercises.")
    }

    /// A tap's request is taken once, whichever it was for.
    func testHomeIsAskedForItOnce() {
        let router = NotificationRouter.shared, uid = UUID()
        router.open(.exercise(uid))
        XCTAssertEqual(router.consume(), .exercise(uid))
        XCTAssertNil(router.consume())
        router.open(routineUID: uid)
        XCTAssertEqual(router.consume(), .routine(uid))
    }
}
