import XCTest
@testable import Pocket

/// The words a link goes with (ADR 0392 D5): what it is, how much, and the address last, on its own line.
@MainActor
final class PracticeLinkMessageTests: XCTestCase {

    private func routine(_ name: String, blocks: Int, minutes: Int?) -> SharedPractice {
        let items = (0..<blocks).map { RoutineItem.rest(order: $0) }
        let routine = Routine(name: name)
        routine.items = items
        var payload = SharedPracticeBuilder.routine(routine, appVersion: "1.7 (16)")
        payload.minutes = minutes
        return payload
    }

    private func song(loops: Int, markers: Int) -> SharedPractice {
        let song = Song(title: "Binta", artist: "Jack Trader", duration: 210, ref: SongRef(id: "b", source: .localFile))
        song.loops = (0..<loops).map { Loop(name: "Loop \($0)", start: 0.1, end: 0.2, speed: 1, repeats: 1) }
        song.markers = (0..<markers).map { Marker(seconds: Double($0), label: "Mark \($0)") }
        return SharedSongBuilder.payload(song, senderName: nil, appVersion: "1.7 (16)")
    }

    private func words(_ payload: SharedPractice) -> String? { PracticeLinkMessage(payload)?.words }

    func testARoutineSaysHowManyBlocksAndAboutHowLong() {
        XCTAssertEqual(words(routine("Open mic, Friday", blocks: 5, minutes: 7)),
                       "Open mic, Friday: a practice routine for Red Moon. 5 blocks, about 7 minutes.")
        XCTAssertEqual(words(routine("Open mic, Friday", blocks: 1, minutes: 1)),
                       "Open mic, Friday: a practice routine for Red Moon. 1 block, about 1 minute.")
        XCTAssertEqual(words(routine("Open mic, Friday", blocks: 2, minutes: nil)),
                       "Open mic, Friday: a practice routine for Red Moon. 2 blocks.")
    }

    func testARoutineWithNoNameStillReadsAsASentence() {
        let message = PracticeLinkMessage(routine("  ", blocks: 1, minutes: 1))
        XCTAssertEqual(message?.words, "A practice routine for Red Moon. 1 block, about 1 minute.")
        XCTAssertEqual(message?.title, "Practice routine")
    }

    func testASongSaysTheRecordingIsYours() {
        XCTAssertEqual(words(song(loops: 2, markers: 1)),
                       "Binta: loops and markers for Red Moon. 2 loops, 1 marker, and you add your own recording.")
        XCTAssertEqual(words(song(loops: 0, markers: 0)), "Binta: a song for Red Moon. You add your own recording.")
    }

    func testAnExerciseSaysWhatItIs() {
        let payload = SharedPracticeBuilder.exercise(ReceivedRoutineFixture.exercise(), appVersion: "1.7 (16)")
        XCTAssertEqual(words(payload), "Spider Walk: an exercise for Red Moon.")
    }

    /// With the longest address, the whole message stays under 2,000 characters.
    func testALongNameIsCut() throws {
        let long = routine(String(repeating: "n", count: 80), blocks: 1, minutes: 1)
        let message = try XCTUnwrap(PracticeLinkMessage(long))
        XCTAssertEqual(message.title.count, 60)
        XCTAssertTrue(message.title.hasSuffix("…"))
        XCTAssertLessThan(message.words.count + 1 + PracticeLink.longest, 2_000)
    }

    /// A full stop or a quote touching a long address makes Apple's link finder drop its end.
    func testTheAddressIsLastAndOnItsOwnLine() throws {
        let message = try XCTUnwrap(PracticeLinkMessage(routine("Warm-up", blocks: 1, minutes: 1)))
        XCTAssertEqual(message.text, "\(message.words)\n\(message.url.absoluteString)")
    }

    /// Too long for a link: the send screen says so, and sends the file.
    func testAPracticeTooBigIsNoMessage() {
        var payload = routine("Warm-up", blocks: 1, minutes: 1)
        payload.routine?.notes = (0..<700).map { "\($0 &* 7_919)" }.joined(separator: " ")
        XCTAssertNil(PracticeLinkMessage(payload))
    }
}
