import XCTest
@testable import Pocket

/// Who sent a routine, and what that lets you do without the plan (ADR 0393): where the name comes from, where it's
/// kept, and where it never goes.
@MainActor
final class SentRoutineTests: XCTestCase {

    private typealias Fixture = ReceivedRoutineFixture

    /// As `ReceivedRoutineFixture`'s routine lands when *Ade* sends it, or somebody who gave no name.
    private func landed(from sender: String? = "Ade",
                        edit: (inout SharedPractice) -> Void = { _ in }) throws -> Routine {
        var payload = SharedPracticeBuilder.routine(Fixture.routine().routine, appVersion: "1.7 (16)",
                                                    senderName: sender, exportedAt: Fixture.fixedDate)
        edit(&payload)
        return ReceivedRoutineBuilder.landing(try Fixture.received(payload), songTitles: []).routine
    }

    // MARK: - The name

    func testALandedRoutineRemembersItsSender() throws {
        XCTAssertEqual(try landed().receivedFrom, "Ade")
        XCTAssertTrue(try landed().wasReceived)
    }

    /// Sent is sent: a routine that plays no songs has never carried a name.
    func testOneWithNoNameIsStillMarkedAsSent() throws {
        let routine = try landed(from: nil)
        XCTAssertEqual(routine.receivedFrom, "")
        XCTAssertTrue(routine.wasReceived)
        XCTAssertFalse(Routine(name: "Mine").wasReceived)
    }

    /// The name is the checked one from the file's own line. What the routine's record says about where it had been is
    /// somebody else's business at best and a lie at worst.
    func testAFileCantSayWhoItCameFrom() throws {
        XCTAssertEqual(try landed(from: nil) { $0.routine?.receivedFrom = "Red Moon" }.receivedFrom, "")
        XCTAssertEqual(try landed(from: "Red Moon") { $0.routine?.receivedFrom = "Ade" }.receivedFrom, "")
    }

    func testItDoesntTravelWhenYouSendItOn() throws {
        let routine = Fixture.routine().routine
        routine.receivedFrom = "Ade"
        let sent = SharedPracticeBuilder.routine(routine, appVersion: "1.7 (16)", senderName: "Sam")
        XCTAssertNil(sent.routine?.receivedFrom)
        let file = try XCTUnwrap(String(bytes: ArchiveCoding.encode(sent), encoding: .utf8))
        XCTAssertFalse(file.contains("receivedFrom"), "the file says somebody sent it to you")
        XCTAssertFalse(file.contains("Ade"))
    }

    func testADuplicateIsYourOwn() {
        let routine = Fixture.routine().routine
        routine.receivedFrom = "Ade"
        XCTAssertNil(routine.duplicated(named: "Morning warm-up copy").routine.receivedFrom)
    }

    // MARK: - A backup

    private func restored(_ record: RoutineRecord) throws -> Routine {
        let backup = PracticeArchive(exportedAt: ArchiveFixture.date, appVersion: "1.7", includesTakeAudio: false,
                                     routines: [record])
        let landing = ArchiveRestoreWriter.materialize(backup, existing: RestoreExistingKeys())
        return try XCTUnwrap(landing.routines.first?.routine)
    }

    func testABackupKeepsIt() throws {
        let routine = Fixture.routine().routine
        routine.receivedFrom = "Ade"
        XCTAssertEqual(try restored(ArchiveBuilder.routineRecord(routine)).receivedFrom, "Ade")
        routine.receivedFrom = ""
        XCTAssertEqual(try restored(ArchiveBuilder.routineRecord(routine)).receivedFrom, "", "sent, by nobody named")
        routine.receivedFrom = nil
        XCTAssertNil(try restored(ArchiveBuilder.routineRecord(routine)).receivedFrom)
    }

    /// One written before this was kept has no such key, and still opens.
    func testAnOldBackupHasNone() throws {
        var record = ArchiveFixture.routine(uid: UUID())
        record.receivedFrom = "Ade"
        let written = try JSONSerialization.jsonObject(with: ArchiveCoding.encode(record))
        var old = try XCTUnwrap(written as? [String: Any])
        XCTAssertNotNil(old.removeValue(forKey: "receivedFrom"), "the key isn't written")
        let read = try ArchiveCoding.decode(RoutineRecord.self, from: JSONSerialization.data(withJSONObject: old))
        XCTAssertNil(read.receivedFrom)
        XCTAssertEqual(read.name, record.name)
    }

    /// A backup is a file too, and can be edited by hand.
    func testARestoreNeverSaysRedMoon() throws {
        var record = ArchiveFixture.routine(uid: UUID())
        record.receivedFrom = "Red Moon"
        XCTAssertEqual(try restored(record).receivedFrom, "")
    }

    // MARK: - Reading it

    func testOnlyAReceivedRoutineOpensToRead() {
        let sent = Routine(name: "Open mic"), mine = Routine(name: "Mine")
        sent.receivedFrom = ""
        XCTAssertTrue(sent.opensToRead(planIsOff: true))
        XCTAssertFalse(sent.opensToRead(planIsOff: false), "on the plan it's a routine like any other")
        XCTAssertFalse(mine.opensToRead(planIsOff: true))
        XCTAssertFalse(mine.opensToRead(planIsOff: false))
    }

    /// Above Practice's wall: the ones somebody sent, newest first. A session you haven't kept isn't one.
    func testSentToYouIsNewestFirstAndOnlyTheSentOnes() {
        let oldestFirst: [(name: String, sender: String?)] = [("Older", "Ade"), ("Mine", nil), ("Newer", "")]
        let routines = oldestFirst.enumerated().map { day, one in
            let routine = Routine(name: one.name, dateAdded: Date(timeIntervalSince1970: Double(day) * 86_400))
            routine.receivedFrom = one.sender
            return routine
        }
        let session = Routine(name: "Today", dateAdded: Date(timeIntervalSince1970: 4 * 86_400))
        session.receivedFrom = "Ade"
        session.isTemporary = true
        XCTAssertEqual(Routine.sent(routines + [session]).map(\.name), ["Newer", "Older"])
    }

    func testStartIsThereOnlyWhenSomethingWouldPlay() {
        let routine = Routine(name: "Open mic")
        let gone = RoutineItem(kind: .focused, order: 0)
        gone.orphanLabel = "Chorus — Slow Bend"
        routine.items = [gone, RoutineItem.rest(order: 1)]
        XCTAssertFalse(routine.hasPlayableBlock)
        routine.items.append(RoutineItem.item(Exercise(name: "Spider Walk"), order: 2))
        XCTAssertTrue(routine.hasPlayableBlock)
    }

    // MARK: - From whom, and when

    func testTheLineSaysWhoAndWhen() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/London"))
        let locale = Locale(identifier: "en_GB")
        func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
            try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
        }
        let now = try date(2026, 12, 24)
        func page(_ sender: String?, _ added: Date) -> String {
            SentRoutineLine.page(from: sender, added: added, now: now, calendar: calendar, locale: locale)
        }
        func row(_ sender: String?, _ added: Date) -> String {
            SentRoutineLine.row(from: sender, added: added, now: now, calendar: calendar, locale: locale)
        }
        XCTAssertEqual(page("Ade", now), "From Ade · added today")
        XCTAssertEqual(page("Ade", try date(2026, 12, 23)), "From Ade · added yesterday")
        XCTAssertEqual(page("", now), "Sent to you · added today")
        XCTAssertEqual(page(nil, try date(2025, 12, 15)), "Sent to you · added 15 Dec 2025")
        XCTAssertEqual(row("Ade", try date(2026, 12, 15)), "From Ade · added 15 Dec")
        XCTAssertEqual(row("", now), "Added today", "the heading has said it was sent")
    }
}
