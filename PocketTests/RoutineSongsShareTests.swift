import XCTest
@testable import Pocket

/// A routine sent with its songs (ADR 0236 D6): which songs go, which blocks keep their ids and which
/// arrive as placeholders, how a received routine's blocks are bound to the songs that came with it and
/// to nothing else, and what each song is called. The songs go as records, with no audio (ADR 0355 D3). Over **uninserted** models (the XCTest host's insert
/// trap), as `ReceivedRoutineHydrationTests` reads them.
@MainActor
final class RoutineSongsShareTests: XCTestCase {

    // MARK: - Fixture

    private struct Sitting {
        let routine: Routine
        let bend: Song
        let chorus: Loop
        let road: Song
        let verse: Loop
    }

    /// A loop block on *Slow Bend*, a block playing *Slow Bend*, a rest, and a loop block on *Low Road*.
    private func sitting() -> Sitting {
        let bend = song("Slow Bend", id: "bend-id")
        let chorus = loop("Chorus", on: bend)
        let road = song("Low Road", id: "road-id")
        let verse = loop("Verse", on: road)
        let routine = Routine(name: "Tuesday lesson")
        routine.items = [RoutineItem.item(chorus, order: 0), RoutineItem.item(bend, order: 1),
                         RoutineItem.rest(order: 2), RoutineItem.item(verse, order: 3)]
        return Sitting(routine: routine, bend: bend, chorus: chorus, road: road, verse: verse)
    }

    private func song(_ title: String, id: String) -> Song {
        Song(title: title, artist: "Jack Trader", duration: 120,
             ref: SongRef(id: id, source: .localFile), audioFileName: "\(id).mp3")
    }

    /// Both sides set, and the second only if the first didn't: nothing here is inserted, and whether an
    /// uninserted model keeps its inverse isn't something these tests should rest on.
    private func loop(_ name: String, on song: Song) -> Loop {
        let loop = Loop(name: name, start: 0.2, end: 0.4, speed: 0.75, repeats: 4)
        loop.mastery = 3
        loop.transcription = PieceTranscription(taps: [PieceTranscription.Tap(seconds: 30, label: .pitchClass(0))])
        loop.song = song
        if !song.loops.contains(where: { $0 === loop }) { song.loops.append(loop) }
        return loop
    }

    private func payload(_ sitting: Sitting, songs: [Song]) -> SharedPractice {
        SharedPracticeBuilder.routine(sitting.routine, appVersion: "1.3 (8)", senderName: "Tomisin", songs: songs)
    }

    private func block(_ payload: SharedPractice, _ index: Int) throws -> RoutineItemRecord {
        try XCTUnwrap(payload.routine?.items.first { $0.order == index })
    }

    // MARK: - What the send screen says goes (ADR 0398 D3)

    func testTheSendScreenSaysEachExercisesTempoGoes() {
        func line(_ exercises: [Exercise], notes: String = "") -> String? {
            let routine = Routine(name: "Tuesday lesson")
            routine.notes = notes
            routine.items = exercises.enumerated().map { RoutineItem.item($1, order: $0) }
            return SendRoutineSheet.going(with: routine)
        }
        let climb = Exercise(name: "Climb")
        let page = Exercise.commandAnchored(name: "Page", command: 90, template: .freeform)
        let round = Exercise.commandAnchored(name: "Round", command: 90, template: .quiz)
        XCTAssertEqual(line([page, climb]), "Each exercise goes with your tempo for it, as a place to start.")
        XCTAssertEqual(line([climb], notes: "Slowly"),
                       "Each exercise goes with your tempo for it, as a place to start. Its description goes too, and "
                       + "so does the routine’s.")
        XCTAssertNil(line([page, round]), "neither is practised at a tempo")
        page.notes = "Eight bars a day"
        XCTAssertEqual(line([page]), "Its description goes with it, and so does each exercise’s.")
        for songs in [true, false] {
            let stays = SendRoutineSheet.staying(songs: songs).joined(separator: " ").lowercased()
            XCTAssertFalse(stays.contains("speed") || stays.contains("tempo"), "it says the tempo stays, and it goes")
        }
    }

    // MARK: - How long (ADR 0392 D3)

    /// What the words say is what the routine's own screen will say there, and not the sender's figure: the tempo goes
    /// (ADR 0398), and the sender's warm-up from 50 doesn't, so the climb is shorter.
    func testHowLongItTakesIsTheReceiversFigure() throws {
        let drill = Exercise(name: "Climb", currentTempo: 50, targetTempo: 160)
        drill.commandTempo = 120
        let routine = Routine(name: "Tuesday lesson")
        routine.items = [RoutineItem.item(drill, order: 0)]
        let sent = SharedPracticeBuilder.routine(routine, appVersion: "1.7 (16)")
        let minutes = try XCTUnwrap(sent.minutes)
        XCTAssertLessThan(minutes, PracticePlanner.estimatedMinutes(forRoutine: routine))
        XCTAssertEqual(minutes, try landed(sent))
    }

    /// A block whose song stays behind plays nothing there, so it adds nothing; with no block left to play there is
    /// no figure at all.
    func testABlockWithoutItsSongTakesNoTime() throws {
        let fixture = sitting()
        let whole = payload(fixture, songs: [fixture.bend, fixture.road])
        XCTAssertEqual(whole.minutes, try landed(whole))
        let part = payload(fixture, songs: [fixture.bend])
        XCTAssertEqual(part.minutes, try landed(part))
        XCTAssertLessThan(try XCTUnwrap(part.minutes), try XCTUnwrap(whole.minutes))
        // *Slow Bend* is two minutes, and *Chorus* 24 seconds played at least four times: a loop that didn't know its
        // song would have no length, and count as one.
        XCTAssertGreaterThan(try XCTUnwrap(part.minutes), 3)
        XCTAssertNil(payload(fixture, songs: []).minutes)
    }

    /// The minutes a receiver's phone comes to, by the way in a file or a link takes: written, and read back.
    private func landed(_ sent: SharedPractice) throws -> Int {
        let read = ReceivedPracticeBuilder.evaluate(data: try ArchiveCoding.encode(sent))
        guard case let .success(.routine(received)) = read else {
            XCTFail("the payload didn't read back")
            return -1
        }
        let songs = received.songs.map { ReceivedSongBuilder.landing($0, title: $0.displayTitle) }
        let landing = ReceivedRoutineBuilder.materialize(received, songs: songs)
        let routine = landing.routine
        routine.items = landing.items
        return PracticePlanner.estimatedMinutes(forRoutine: routine)
    }

    // MARK: - What goes

    /// Each song once, in the order the sitting first reaches it, whether a block plays it or a loop on it.
    func testTheSongsARoutinePlaysAreEachSongOnceInOrder() {
        XCTAssertEqual(SharedPracticeBuilder.songsPlayed(by: sitting().routine).map(\.title),
                       ["Slow Bend", "Low Road"])
    }

    func testABlockWhoseSongGoesKeepsItsIdAndIsNoPlaceholder() throws {
        let fixture = sitting()
        let sent = payload(fixture, songs: [fixture.bend])
        XCTAssertEqual(try block(sent, 0).loopUID, fixture.chorus.uid)
        XCTAssertEqual(try block(sent, 1).songSourceID, "bend-id")
        XCTAssertEqual(sent.songs?.map(\.title), ["Slow Bend"])
        XCTAssertEqual(sent.senderName, "Tomisin")
        XCTAssertEqual(sent.placeholders.map(\.label), ["Verse — Low Road"],
                       "only the block whose song stayed behind is a placeholder")
    }

    func testABlockWhoseSongStaysIsAPlaceholderWithNoIds() throws {
        let fixture = sitting()
        let sent = payload(fixture, songs: [fixture.bend])
        XCTAssertNil(try block(sent, 3).loopUID)
        XCTAssertNil(try block(sent, 3).songSourceID)
    }

    /// The switch off: the file is the one sent before ADR 0236, with the name added (D6).
    func testWithoutItsSongsTheFileIsAsItWas() throws {
        let fixture = sitting()
        let sent = payload(fixture, songs: [])
        XCTAssertNil(sent.songs)
        XCTAssertEqual(sent.placeholders.count, 3)
        XCTAssertNil(try block(sent, 0).loopUID)
        let json = try XCTUnwrap(String(data: try ArchiveCoding.encode(sent), encoding: .utf8))
        XCTAssertFalse(json.contains("\"songs\""), "no songs key, so the shape is the old one")

        let unsigned = SharedPracticeBuilder.routine(fixture.routine, appVersion: "1.3 (8)")
        let plain = try XCTUnwrap(String(data: try ArchiveCoding.encode(unsigned), encoding: .utf8))
        XCTAssertFalse(plain.contains("senderName"), "no name where no screen showed one")
    }

    /// A song in a routine carries no pieces and none of the sender's practice (D4, 0232 D10).
    func testASongInARoutineCarriesNoPiecesOrMastery() throws {
        let fixture = sitting()
        let loop = try XCTUnwrap(payload(fixture, songs: [fixture.bend]).songs?.first?.loops.first)
        XCTAssertNil(loop.transcription)
        XCTAssertNil(loop.mastery)
        XCTAssertEqual(loop.speed, 0.75)
    }

    // MARK: - How it lands

    private func received(_ payload: SharedPractice) throws -> ReceivedRoutine {
        try ReceivedRoutineBuilder.received(payload).get()
    }

    /// The songs built as the host builds them: no audio read, since none came (ADR 0355 D4).
    private func landed(_ received: ReceivedRoutine) -> [LandedSong] {
        received.songs.map { ReceivedSongBuilder.landing($0, title: $0.displayTitle) }
    }

    func testTheBlocksAreBoundToTheSongsThatCameWithIt() throws {
        let fixture = sitting()
        let value = try received(payload(fixture, songs: [fixture.bend, fixture.road]))
        XCTAssertEqual(value.senderName, "Tomisin")
        let songs = landed(value)
        let landing = ReceivedRoutineBuilder.materialize(value, songs: songs)

        // Through the landed songs' own maps, not `loop.song`: an uninserted loop's inverse isn't a thing
        // to rest on, and the host inserts the songs before the routine.
        let bend = try XCTUnwrap(songs.first { $0.song.title == "Slow Bend" })
        let road = try XCTUnwrap(songs.first { $0.song.title == "Low Road" })
        XCTAssertIdentical(landing.items[0].loop, bend.loops[fixture.chorus.uid])
        XCTAssertEqual(landing.items[0].loop?.name, "Chorus")
        XCTAssertIdentical(landing.items[1].song, bend.song)
        XCTAssertIdentical(landing.items[3].loop, road.loops[fixture.verse.uid])
        XCTAssertEqual(landing.items[3].loop?.name, "Verse")
        XCTAssertFalse(landing.items.contains(where: \.isOrphaned))
        XCTAssertEqual(landing.songs.count, 2, "the songs land with the routine")
    }

    /// Nothing a received block points at is the sender's: the loop is a new one, with a new uid.
    func testABoundLoopIsANewLoop() throws {
        let fixture = sitting()
        let value = try received(payload(fixture, songs: [fixture.bend]))
        let landing = ReceivedRoutineBuilder.materialize(value, songs: landed(value))
        let loop = try XCTUnwrap(landing.items[0].loop)
        XCTAssertNotEqual(loop.uid, fixture.chorus.uid)
        XCTAssertNil(loop.mastery)
    }

    /// A block's ids reach only the songs that came with it. With none landed, the ids in the file bind
    /// to nothing, and certainly not to a song in the receiver's library.
    func testIdsWithNoArrivedSongBehindThemBindToNothing() throws {
        let fixture = sitting()
        let value = try received(payload(fixture, songs: [fixture.bend]))
        let landing = ReceivedRoutineBuilder.materialize(value, songs: [])
        XCTAssertTrue(landing.items[0].isOrphaned)
        XCTAssertTrue(landing.items[1].isOrphaned)
    }

    func testABlockNamingALoopTheFileDoesntCarryIsAnOrphan() throws {
        let fixture = sitting()
        var sent = payload(fixture, songs: [fixture.bend])
        let index = try XCTUnwrap(sent.routine?.items.firstIndex { $0.order == 0 })
        sent.routine?.items[index].loopUID = UUID()
        let value = try received(sent)
        XCTAssertTrue(ReceivedRoutineBuilder.materialize(value, songs: landed(value)).items[0].isOrphaned)
    }

    /// The labelled placeholder still lands named beside a bound block (0188 D4).
    func testAPlaceholderBesideBoundBlocksKeepsItsName() throws {
        let fixture = sitting()
        let value = try received(payload(fixture, songs: [fixture.bend]))
        let item = ReceivedRoutineBuilder.materialize(value, songs: landed(value)).items[3]
        XCTAssertTrue(item.isOrphaned)
        XCTAssertEqual(item.orphanLabel, "Verse — Low Road")
    }

    // MARK: - No audio (ADR 0355 D3)

    /// The songs go as records that name no audio file: the sender's file name means nothing elsewhere,
    /// and nothing in the file is that file.
    func testASongInARoutineNamesNoAudioFile() throws {
        let fixture = sitting()
        let songs = try XCTUnwrap(payload(fixture, songs: [fixture.bend, fixture.road]).songs)
        XCTAssertEqual(songs.count, 2)
        XCTAssertTrue(songs.allSatisfy { $0.audioFileName == nil })
        XCTAssertEqual(songs.map(\.duration), [120, 120],
                       "the length goes, for the receiver's copy to be checked against")
    }

    /// A routine with its songs travels as a `.redmoonpractice`, and the JSON door reads it whole.
    func testAPlainFileCarriesARoutineWithItsSongs() throws {
        let fixture = sitting()
        let data = try ArchiveCoding.encode(payload(fixture, songs: [fixture.bend, fixture.road]))
        guard case let .success(.routine(value)) = ReceivedPracticeBuilder.evaluate(data: data) else {
            return XCTFail("a routine with its songs didn't read as a routine")
        }
        XCTAssertEqual(value.songs.map(\.displayTitle), ["Slow Bend", "Low Road"])
        XCTAssertEqual(value.senderName, "Tomisin")
    }

    /// The songs land with no audio, each with an id of its own and the sender's length.
    func testTheSongsLandWithNoAudio() throws {
        let fixture = sitting()
        let songs = landed(try received(payload(fixture, songs: [fixture.bend, fixture.road]))).map(\.song)
        XCTAssertTrue(songs.allSatisfy { $0.audioFileName == nil && $0.bookmark == nil && $0.amplitudes.isEmpty })
        XCTAssertTrue(Set(songs.map(\.sourceID)).isDisjoint(with: ["bend-id", "road-id"]))
        XCTAssertEqual(Set(songs.map(\.sourceID)).count, 2)
        XCTAssertEqual(songs.map(\.duration), [120, 120])
    }

    // MARK: - Names (D5)

    /// Two songs sent under one title still land as two names, the second a copy.
    func testTwoSongsWithOneTitleLandUnderTwoNames() {
        XCTAssertEqual(SongCopyName.titles(for: ["Intro", "Intro"], sender: "Tomisin", existing: []),
                       ["Intro", "Intro - Tomisin copy"])
    }

    func testEachSongIsNamedAgainstTheLibrary() {
        XCTAssertEqual(SongCopyName.titles(for: ["Low Road", "Slow Bend"], sender: nil, existing: ["Low Road"]),
                       ["Low Road - copy", "Slow Bend"])
    }
}
