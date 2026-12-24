import XCTest
@testable import Pocket

/// A practice file from a stranger (ADR 0356): every value it carries is held to the range Red Moon's own
/// editor allows, every list and every piece of text to a length no real file reaches, and a file far
/// past any real one is refused before it is read. A file the app wrote passes through unchanged.
///
/// Over **uninserted** models (the XCTest host's insert trap), as the other receive tests are.
@MainActor
final class ReceivedPracticeLimitsTests: XCTestCase {

    private typealias Limits = ReceivedPracticeLimits

    // MARK: - A real file is untouched

    func testARoutineTheAppWroteIsUnchanged() {
        let payload = ReceivedRoutineFixture.shared(ReceivedRoutineFixture.routine().routine)
        XCTAssertEqual(Limits.applied(to: payload), payload)
    }

    func testASongTheAppWroteIsUnchanged() {
        let payload = SharedSongBuilder.payload(sentSong(), senderName: "Tomisin", appVersion: "1.6.1 (15)")
        XCTAssertEqual(Limits.applied(to: payload), payload)
    }

    func testADrillTheAppWroteIsUnchanged() {
        let payload = SharedPracticeBuilder.exercise(ReceivedRoutineFixture.exercise(), appVersion: "1.3 (7)")
        XCTAssertEqual(Limits.applied(to: payload), payload)
    }

    /// Nothing longer than a day, and nothing at all from a file that says nothing (ADR 0392 D3).
    func testHowLongItTakesIsHeldToADay() {
        var payload = ReceivedRoutineFixture.shared(ReceivedRoutineFixture.routine().routine)
        for (sent, held) in [(Int.max, 1_440), (-3, 1), (7, 7)] {
            payload.minutes = sent
            XCTAssertEqual(Limits.applied(to: payload).minutes, held)
        }
        payload.minutes = nil
        XCTAssertNil(Limits.applied(to: payload).minutes)
    }

    // MARK: - A drill's numbers

    func testADrillsNumbersAreHeldToTheirEditorsRanges() {
        var record = SharedPracticeBuilder.shareable(ReceivedRoutineFixture.exercise())
        record.currentTempo = 5_000_000
        record.targetTempo = -4
        record.targetTempoOverride = Int.max
        record.clickBPM = 0
        record.beatsPerBar = 0
        record.noteValue = 3
        record.accentBeats = [-1, 0, 0, 99]
        record.notesPerBeat = 1_000
        record.rampStepBPM = -9
        record.rampReachSteps = 1_000_000

        let held = Limits.exercise(record)

        XCTAssertEqual(held.currentTempo, 300)
        XCTAssertEqual(held.targetTempo, 30)
        XCTAssertEqual(held.targetTempoOverride, 300)
        XCTAssertEqual(held.clickBPM, 30)
        XCTAssertEqual(held.beatsPerBar, 1)
        XCTAssertEqual(held.noteValue, 4)
        XCTAssertEqual(held.accentBeats, [0])
        XCTAssertEqual(held.notesPerBeat, 8)
        XCTAssertEqual(held.rampStepBPM, 1)
        XCTAssertEqual(held.rampReachSteps, CommandRamp.maxRungs - 1)
    }

    /// The case that made this door: a hold is multiplied by the bars in an interval with no ceiling
    /// (`Exercise.runShape`), so `Int.max` in a file is an overflow, which Swift traps on.
    func testAHostileDrillsRunShapeCanBeWorkedOut() {
        var record = SharedPracticeBuilder.shareable(ReceivedRoutineFixture.exercise())
        record.rampIntervalCount = Int.max
        record.dwellIntervals = Int.max
        record.rampWarmupHold = Int.max
        record.rampReachHold = Int.max
        record.rampBackoffHold = Int.max

        let drill = ReceivedRoutineBuilder.exercise(from: Limits.exercise(record))
        let shape = drill.runShape

        XCTAssertLessThanOrEqual(shape.dwell, RunShape.exerciseHoldCeiling * Limits.rampIntervalBars.upperBound)
    }

    // MARK: - A song's times and loops

    func testASongsTimesStayInsideIt() {
        var record = SharedSongBuilder.record(sentSong())
        record.duration = 1e300
        record.markers = [MarkerRecord(uid: UUID(), seconds: -5, label: "Before"),
                          MarkerRecord(uid: UUID(), seconds: 1e200, label: "After")]
        record.downbeatSeconds = .infinity
        record.preciseBPM = 9_000

        let held = Limits.song(record)

        XCTAssertEqual(held.duration, Limits.longestSong)
        XCTAssertEqual(held.markers.map(\.seconds), [0, Limits.longestSong])
        XCTAssertNil(held.downbeatSeconds)
        XCTAssertEqual(held.preciseBPM, 300)
    }

    func testALoopIsInsideItsSongAndTheRightWayRound() {
        var record = SharedSongBuilder.record(sentSong()).loops[0]
        record.start = 5
        record.end = -3
        XCTAssertEqual(Limits.loop(record).start, 0)
        XCTAssertEqual(Limits.loop(record).end, 1)

        record.start = 0.5
        record.end = 0.5
        let widened = Limits.loop(record)
        XCTAssertLessThan(widened.start, widened.end, "a loop that ends where it starts is widened")

        record.start = 0.2
        record.end = 0.3
        XCTAssertEqual(Limits.loop(record).start, 0.2, "a real loop is left as it is")
        XCTAssertEqual(Limits.loop(record).end, 0.3)
    }

    func testALoopsSpeedsAndRunAreHeld() {
        var record = SharedSongBuilder.record(sentSong()).loops[0]
        record.speed = 100
        record.automatorTargetSpeed = .nan
        record.automatorStepCount = 1_000_000
        record.rampDwellIntervals = Int.max
        record.rampRepsPerStep = Int.max

        let held = Limits.loop(record)

        XCTAssertEqual(held.speed, TempoMath.maxSpeed)
        XCTAssertEqual(held.automatorTargetSpeed, TempoMath.maxSpeed, "not a number takes the loop's speed")
        XCTAssertEqual(held.automatorStepCount, 20)
        XCTAssertEqual(held.rampDwellIntervals, RunShape.loopHoldCeiling)
        XCTAssertEqual(held.rampRepsPerStep, RunShape.loopHoldCeiling)
    }

    func testABeatMapPastTheGridIsDroppedNotCut() {
        let song = 0.0...600.0
        XCTAssertNil(Limits.beatTimes(Array(repeating: 1, count: BeatGrid.maxBeats + 1), within: song))
        XCTAssertNil(Limits.beatTimes([1, 2, 900], within: song), "a beat outside the song")
        XCTAssertEqual(Limits.beatTimes([2, 1, 3], within: song), [1, 2, 3])
    }

    func testListsStopAtTheirLimits() {
        var record = SharedSongBuilder.record(sentSong())
        record.loops = Array(repeating: record.loops[0], count: Limits.mostLoops + 10)
        record.markers = Array(repeating: MarkerRecord(uid: UUID(), seconds: 1, label: "M"), count: 10_000)
        let held = Limits.song(record)
        XCTAssertEqual(held.loops.count, Limits.mostLoops)
        XCTAssertEqual(held.markers.count, Limits.mostMarkers)
    }

    // MARK: - Text

    func testTextLosesControlAndReorderingCharacters() {
        XCTAssertEqual(Limits.line("Warm\u{202E}up\u{0007}"), "Warmup")
        XCTAssertEqual(Limits.line("Two\nlines"), "Two lines")
        XCTAssertEqual(Limits.text("Two\nlines\u{2066}"), "Two\nlines")
        XCTAssertEqual(Limits.line("👩‍🎤 riff"), "👩‍🎤 riff", "the joiner inside an emoji stays")
        XCTAssertEqual(Limits.line(String(repeating: "a", count: 5_000)).count, Limits.longestName)
    }

    func testANameThatClaimsToBeRedMoonIsDropped() {
        for name in ["Red Moon", "  RED-MOON official ", "Rêd Möon", "redmoon", "The Red Moon Team"] {
            XCTAssertNil(Limits.senderName(name), name)
        }
        XCTAssertEqual(Limits.senderName("  Tomisin "), "Tomisin")
        XCTAssertNil(Limits.senderName("   "))
        XCTAssertNil(Limits.senderName(nil))
        XCTAssertEqual(Limits.senderName(String(repeating: "b", count: 500))?.count, Limits.longestSenderName)
    }

    func testAVersionThatIsntOneIsDropped() {
        for version in ["1.6.1 (15)", "1.2 (7)", "1.4"] {
            XCTAssertEqual(Limits.appVersion(version), version)
        }
        for version in ["Official build", "1.6.1 (15) — trust me", "", "—"] {
            XCTAssertEqual(Limits.appVersion(version), "", version)
        }
    }

    func testTheProvenanceSaysTheNameIsTheSendersWord() {
        let date = ReceivedRoutineFixture.fixedDate
        let named = ReceivedProvenance.line(senderName: "Tomisin", appVersion: "1.3 (7)", exportedAt: date)
        XCTAssertTrue(named.hasPrefix("Sent from Red Moon 1.3 (7) on "), named)
        XCTAssertTrue(named.hasSuffix(". The sender gave their name as Tomisin."), named)
        let unnamed = ReceivedProvenance.line(senderName: nil, appVersion: "", exportedAt: date)
        XCTAssertTrue(unnamed.hasPrefix("Sent from Red Moon on "), unnamed)
        XCTAssertFalse(unnamed.contains("gave their name"), unnamed)
    }

    /// Under a routine's own list the name is enough, and with none the build and the date are all there is (ADR 0393 D2).
    func testTheShortLineIsTheNameWhereThereIsOne() {
        let date = ReceivedRoutineFixture.fixedDate
        XCTAssertEqual(ReceivedProvenance.shortLine(senderName: "Ade", appVersion: "1.7 (16)", exportedAt: date),
                       "The sender gave their name as Ade.")
        XCTAssertEqual(ReceivedProvenance.shortLine(senderName: nil, appVersion: "1.7 (16)", exportedAt: date),
                       ReceivedProvenance.line(senderName: nil, appVersion: "1.7 (16)", exportedAt: date))
    }

    // MARK: - A drill's own content

    func testContentNestedPastAnyTemplateIsDropped() {
        var nested = JSONValue.integer(1)
        for _ in 0...Limits.deepestContent { nested = .array([nested]) }
        XCTAssertNil(Limits.content(nested))
        let real = JSONValue.object(["frets": .array([.integer(3), .integer(5)]), "name": .string("Box 1")])
        XCTAssertEqual(Limits.content(real), real)
    }

    /// The decoder meets a file's nesting before anything here does: a file nested ten thousand deep
    /// must be refused, not take the stack with it.
    func testAFileNestedTenThousandDeepIsRefused() throws {
        let deep = String(repeating: "[", count: 10_000) + String(repeating: "]", count: 10_000)
        XCTAssertThrowsError(try JSONDecoder().decode(JSONValue.self, from: Data(deep.utf8)))
        XCTAssertEqual(try ReceivedRoutineFixture.failure(of: Data(deep.utf8)), .corrupt)
    }

    // MARK: - The file

    func testAFileLargerThanAnyIsRefusedAtTheDoor() throws {
        let data = Data(count: Limits.largestFile + 1)
        XCTAssertEqual(try ReceivedRoutineFixture.failure(of: data), .tooLarge)

        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).redmoonpractice")
        defer { try? FileManager.default.removeItem(at: url) }
        try data.write(to: url)
        XCTAssertThrowsError(try Limits.contents(of: url)) { error in
            XCTAssertEqual(error as? ReceiveFailure, .tooLarge)
        }
        try Data("{}".utf8).write(to: url)
        XCTAssertEqual(try Limits.contents(of: url), Data("{}".utf8))
    }

    /// The limits are applied at the door, not only where a test calls them.
    func testAHostileDrillArrivesHeld() throws {
        var payload = SharedPracticeBuilder.exercise(ReceivedRoutineFixture.exercise(), appVersion: "Red Moon HQ")
        payload.senderName = "Red Moon"
        payload.exercises[0].currentTempo = 5_000_000
        payload.exercises[0].name = "Spider\u{202E}Walk"

        switch try ReceivedPracticeBuilder.evaluate(data: ReceivedRoutineFixture.encoded(payload)).get() {
        case let .exercise(received):
            XCTAssertEqual(received.exercise.currentTempo, 300)
            XCTAssertEqual(received.exercise.name, "SpiderWalk")
            XCTAssertEqual(received.appVersion, "")
        default:
            XCTFail("expected a drill")
        }
    }

    // MARK: - Fixtures

    private func sentSong() -> Song {
        let song = Song(title: "Slow Bend", artist: "Jack Trader", bpm: 92, duration: 81,
                        ref: SongRef(id: "sender-id", source: .localFile), audioFileName: "sender-id.mp3")
        song.preciseBPM = 92.4
        song.beatTimes = [0.5, 1.15, 1.8]
        song.markers = [Marker(seconds: 0, label: "Verse"), Marker(seconds: 30, label: "Chorus")]
        let loop = Loop(name: "Chorus", start: 0.37, end: 0.5, speed: 0.7, repeats: 4)
        loop.automatorEnabled = true
        loop.automatorTargetSpeed = 0.9
        song.loops = [loop]
        return song
    }
}
