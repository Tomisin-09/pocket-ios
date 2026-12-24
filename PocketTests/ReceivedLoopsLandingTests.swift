import SwiftData
import XCTest
@testable import Pocket

/// Putting a sent song's loops on the player's own song (ADR 0395 D4, D8), on a store: what's written, what isn't, and
/// what **Undo** takes back.
@MainActor
final class ReceivedLoopsLandingTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext!
    /// Kept for the test's length: a model's relationships can only be read while its context is alive.
    private var readers: [ModelContext] = []

    /// *Binta* as the player has it: a loop they've practised, and a marker.
    private func ownSong(startsSection: Bool = false) throws -> Song {
        container = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        context = ModelContext(container)
        let song = Song(title: "Binta (live)", artist: "Jack Trader", bpm: 88, duration: 84,
                        ref: SongRef(id: "mine", source: .localFile, bookmark: nil))
        song.pitchShift = 1
        context.insert(song)
        let loop = Loop(name: "Mine", start: 0.5, end: 0.6, speed: 0.7, repeats: 4)
        loop.mastery = 3
        loop.commandTempo = 80
        context.insert(loop)
        song.loops.append(loop)
        let marker = Marker(seconds: 50, label: "Bridge")
        marker.startsSection = startsSection
        context.insert(marker)
        song.markers.append(marker)
        try context.save()
        return song
    }

    private func saved() throws -> Song {
        let reader = ModelContext(container)
        readers.append(reader)
        return try XCTUnwrap(reader.fetch(FetchDescriptor<Song>()).first)
    }

    private func received(_ edit: (inout SongRecord) -> Void = { _ in }) -> ReceivedSong {
        var record = SongRecord.sent("Binta", by: "Jack Trader", loops: [SentLoop(name: "Chords", from: 23, upTo: 35)],
                                     markers: [SentMarker(label: "Verse", at: 0, isSection: true),
                                               SentMarker(label: "Verse 2", at: 40, isSection: true)])
        record.bpm = 120
        record.pitchShift = -2
        record.markers[1].sameAsUID = record.markers[0].uid
        edit(&record)
        return ReceivedSong(record: record, senderName: "Ade", appVersion: "1.8", exportedAt: .now)
    }

    @discardableResult
    private func add(_ sent: ReceivedSong, to song: Song) throws -> LoopsAdded {
        let own = try XCTUnwrap(ReceivedSongBuilder.ownSongs(for: sent, in: [song]).first, "it isn't offered")
        let added = ReceivedSongBuilder.add(own.plan.landing(), to: own.song, in: context)
        XCTAssertTrue(context.saveOrLog())
        return added
    }

    func testItsOfferedForTheSongIHave() throws {
        let song = try ownSong()
        song.title = "Binta"
        let own = ReceivedSongBuilder.ownSongs(for: received(), in: [song])
        XCTAssertEqual(own.map(\.isSure), [true])
        XCTAssertEqual(own.first?.plan.mine.loops.map(\.name), ["Mine"])
        XCTAssertEqual(try XCTUnwrap(own.first?.plan.mine.loops.first?.start), 42, accuracy: 0.001)
        let bare = received { $0.loops = []; $0.markers = [] }
        XCTAssertTrue(ReceivedSongBuilder.ownSongs(for: bare, in: [song]).isEmpty, "nothing in it to put on a song")
    }

    func testMyOwnLoopsAndMarkersAreUntouched() throws {
        let song = try ownSong()
        song.title = "Binta"
        let loop = song.loops[0].uid, marker = song.markers[0].uid
        try add(received(), to: song)

        let after = try saved()
        XCTAssertEqual(Set(after.loops.map(\.name)), ["Mine", "Chords"])
        let mine = try XCTUnwrap(after.loops.first { $0.uid == loop })
        XCTAssertEqual([mine.start, mine.end, mine.speed, mine.commandTempo ?? 0], [0.5, 0.6, 0.7, 80])
        XCTAssertEqual(mine.mastery, 3)
        XCTAssertEqual(after.markers.first { $0.uid == marker }?.seconds, 50)
        let chords = try XCTUnwrap(after.loops.first { $0.name == "Chords" })
        XCTAssertEqual(chords.start * 84, 23, accuracy: 0.001)
        XCTAssertEqual(chords.end * 84, 35, accuracy: 0.001)
    }

    func testMySongsTempoTitleAndPitchStay() throws {
        let song = try ownSong()
        song.title = "binta"
        try add(received(), to: song)
        let after = try saved()
        XCTAssertEqual(after.title, "binta")
        XCTAssertEqual(after.bpm, 88)
        XCTAssertEqual(after.pitchShift, 1)
        XCTAssertEqual(after.duration, 84)
        XCTAssertEqual(after.sourceID, "mine")
    }

    func testWhatLandsIsSavedUnderNewIds() throws {
        let song = try ownSong()
        song.title = "Binta"
        let sent = received()
        let added = try add(sent, to: song)
        let after = try saved()
        XCTAssertEqual(added.loops.count, 1)
        XCTAssertTrue(added.loops.isSubset(of: Set(after.loops.map(\.uid))))
        XCTAssertTrue(added.markers.isSubset(of: Set(after.markers.map(\.uid))))
        XCTAssertTrue(added.loops.isDisjoint(with: sent.record.loops.map(\.uid)), "a stranger's id never lands")
        XCTAssertTrue(added.markers.isDisjoint(with: sent.record.markers.map(\.uid)))
    }

    /// Whatever the file says (ADR 0188 D5): a sender's builds strip it, and this doesn't trust that they did.
    func testTheSendersMasteryNeverLands() throws {
        let song = try ownSong()
        song.title = "Binta"
        try add(received { $0.loops[0].mastery = 4; $0.loops[0].commandTempo = 200; $0.loops[0].isFavorite = true },
                to: song)
        let chords = try XCTUnwrap(saved().loops.first { $0.name == "Chords" })
        XCTAssertNil(chords.mastery)
        XCTAssertNil(chords.commandTempo)
        XCTAssertFalse(chords.isFavorite)
    }

    func testSameAsFollowsToTheNewMarker() throws {
        let song = try ownSong()
        song.title = "Binta"
        try add(received(), to: song)
        let after = try saved()
        let verse = try XCTUnwrap(after.markers.first { $0.label == "Verse" })
        let again = try XCTUnwrap(after.markers.first { $0.label == "Verse 2" })
        XCTAssertTrue(verse.startsSection)
        XCTAssertEqual(again.sameAsUID, verse.uid)
    }

    /// My own map stays the map it was.
    func testASongWithSectionsKeepsItsOwn() throws {
        let song = try ownSong(startsSection: true)
        song.title = "Binta"
        try add(received(), to: song)
        XCTAssertEqual(try saved().markers.filter(\.startsSection).map(\.label), ["Bridge"])
    }

    func testUndoTakesBackOnlyWhatLanded() throws {
        let song = try ownSong()
        song.title = "Binta"
        let added = try add(received(), to: song)
        XCTAssertEqual(song.loops.count, 2)
        XCTAssertTrue(ReceivedSongBuilder.takeBack(added, in: context))

        let after = try saved()
        XCTAssertEqual(after.loops.map(\.name), ["Mine"])
        XCTAssertEqual(after.markers.map(\.label), ["Bridge"])
        XCTAssertEqual(after.loops.first?.mastery, 3)
        let reader = ModelContext(container)
        XCTAssertEqual(try reader.fetchCount(FetchDescriptor<Loop>()), 1, "and none is left with no song")
        XCTAssertEqual(try reader.fetchCount(FetchDescriptor<Marker>()), 1)
    }
}
