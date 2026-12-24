import XCTest
@testable import Pocket

/// What **Add this routine?** lists (ADR 0393 D2), read off the landing itself: every block in order, each loop under
/// the name its song will have here, and how long it takes.
@MainActor
final class ReceivedRoutineContentsTests: XCTestCase {

    private typealias Fixture = ReceivedRoutineFixture

    private func contents(_ received: ReceivedRoutine, titles: [String] = []) -> ReceivedRoutineContents {
        ReceivedRoutineContents(ReceivedRoutineBuilder.landing(received, songTitles: titles))
    }

    /// A loop over the first quarter of a four-minute song, five times through at full speed, sent with its song.
    private func sentWithItsSong() throws -> ReceivedRoutine {
        let song = Song(title: "Low Road", artist: "Jack Trader", duration: 240,
                        ref: SongRef(id: "road-id", source: .localFile), audioFileName: "road.mp3")
        let loop = Loop(name: "Verse", start: 0, end: 0.25, speed: 1, repeats: 5)
        loop.includeWarmup = false
        loop.includeReach = false
        loop.includeBackoff = false
        loop.rampDwellIntervals = 5
        loop.song = song
        if !song.loops.contains(where: { $0 === loop }) { song.loops.append(loop) }
        let routine = Routine(name: "Open mic", dateAdded: Fixture.fixedDate)
        routine.items = [RoutineItem.item(loop, order: 0)]
        return try Fixture.received(SharedPracticeBuilder.routine(routine, appVersion: "1.7 (16)", senderName: "Ade",
                                                                  songs: [song]))
    }

    func testItListsEveryBlockInOrder() throws {
        let read = contents(try Fixture.received(Fixture.shared(Fixture.routine().routine)))
        XCTAssertEqual(read.lines.map(\.title), ["Spider Walk", "Chorus — Slow Bend", "Rest"])
        XCTAssertEqual(read.lines.map(\.detail),
                       ["Target 160 BPM · triplets", "Skipped — not on this device", "Breather"])
        XCTAssertEqual(read.lines.map(\.kind), [.unit, .skipped, .rest])
        XCTAssertTrue(read.hasNotSent)
        XCTAssertTrue(read.sizeLine.hasPrefix("3 blocks, about "), read.sizeLine)
    }

    /// The name on the loop's line is the one its song lands with, when the library already has a song of that name.
    func testALoopNamesTheSongAsItWillBeCalled() throws {
        let read = contents(try sentWithItsSong(), titles: ["Low Road - Ade copy"])
        XCTAssertEqual(read.lines.map(\.detail), ["Low Road - Ade copy"])
        XCTAssertFalse(read.hasNotSent)
    }

    /// Before it's in the store, where SwiftData keeps both sides.
    /// The sender had deleted what a block played, so it arrives with no name: *Unit removed*, which nothing on the
    /// sheet should explain as a song that wasn't sent.
    func testABlockWhoseUnitWasDeletedIsNotExplainedAsASong() throws {
        let item = RoutineItem(kind: .focused)
        XCTAssertEqual(RoutineBlockLine(item, wording: .preview).kind, .skipped)
        XCTAssertFalse(RoutineBlockLine(item, wording: .preview).wasNotSent)
        item.orphanLabel = "Chorus — Slow Bend"
        XCTAssertTrue(RoutineBlockLine(item, wording: .preview).wasNotSent)
    }

    func testALandedLoopKnowsItsSong() throws {
        let landing = ReceivedRoutineBuilder.landing(try sentWithItsSong(), songTitles: [])
        let loop = try XCTUnwrap(landing.items.first?.loop)
        XCTAssertTrue(loop.song === landing.songs.first, "the loop doesn't know its song until it's added")
        XCTAssertEqual(landing.songs.first?.loops.count, 1, "the loop is on its song twice")
    }

    func testALoopThatCameWithItCountsInTheLength() throws {
        let read = contents(try sentWithItsSong())
        XCTAssertEqual(read.minutes, 5)
        XCTAssertEqual(read.sizeLine, "1 block, about 5 minutes")
    }

    /// The same drill reads the same tempo in a routine and sent on its own, and it's the one that lands.
    func testABuiltInDrillReadsTheTempoItLandsAt() throws {
        let drill = try XCTUnwrap(PracticePresets.makeExercises(PracticePresets.chordSpecs)
            .first { $0.presetSlug == "pop-changes" })
        let routine = Routine(name: "Changes", dateAdded: Fixture.fixedDate)
        routine.items = [RoutineItem.item(drill, order: 0)]
        let received = try Fixture.received(Fixture.shared(routine))
        let landing = ReceivedRoutineBuilder.landing(received, songTitles: [])
        let landed = try XCTUnwrap(landing.exercises.first)
        XCTAssertEqual(contents(received).lines.first?.detail, "Target \(landed.reachTempo) BPM")
        let alone = ReceivedExercise(exercise: SharedPracticeBuilder.shareable(drill), appVersion: "1.7 (16)",
                                     exportedAt: Fixture.fixedDate)
        XCTAssertEqual(alone.tempoPlan, "\(landed.command) → \(landed.reachTempo) BPM")
    }

    func testTheAddedWords() {
        func added(_ songs: Int, planIsOff: Bool) -> String {
            ReceivedRoutineContents.added(name: "Open mic, Friday", songs: songs, planIsOff: planIsOff)
        }
        XCTAssertEqual(added(0, planIsOff: false), "“Open mic, Friday” is in your routines.")
        XCTAssertEqual(added(0, planIsOff: true), "“Open mic, Friday” is in Practice, under Sent to you.")
        XCTAssertEqual(added(1, planIsOff: false),
                       "“Open mic, Friday” is in your routines, and its song is in your songs. Open the song and "
                       + "choose your copy of the recording to play it.")
        XCTAssertEqual(added(2, planIsOff: true),
                       "“Open mic, Friday” is in Practice, under Sent to you, and its 2 songs are in your songs. Open "
                       + "each and choose your copy of its recording to play it.")
    }
}
