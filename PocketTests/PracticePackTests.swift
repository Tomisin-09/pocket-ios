import XCTest
@testable import Pocket

/// The `.redmoonpack` (ADR 0236 D8), now only read (ADR 0355 D5): a pack a build from 1.4 to 1.6.1 sent
/// opens for its practice, and the audio inside it is never unpacked.
///
/// Nothing in the app writes a pack any more, so `LegacyPack` below writes one the way those builds did:
/// `practice.json` and a `songs/` folder, zipped by `ArchiveWriter.zip`, the writer they used. The zip
/// method is part of the format (ADR 0188 D8), and the day it changes is the day these fail.
///
/// `@MainActor` per test, not on the class: CI's toolchain refuses `setUp`/`tearDown` overrides in a
/// main-actor test class.
final class PracticePackTests: XCTestCase {

    private var root: URL!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory
            .appending(path: "PracticePackTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    private func audio(_ leaf: String, bytes: Int = 50_000) throws -> URL {
        let url = root.appending(path: leaf, directoryHint: .notDirectory)
        // Not one repeated byte: audio barely compresses, and the pack should hold real-sized bytes.
        try Data((0..<bytes).map { UInt8(truncatingIfNeeded: $0 &* 31 &+ 7) }).write(to: url)
        return url
    }

    /// A song payload as a 1.4–1.6.1 build wrote it: the record named its audio file, in `songs/`.
    @MainActor
    private func songPayload(version: Int = SharedPractice.currentSchemaVersion) -> SharedPractice {
        let song = Song(title: "Slow Bend", artist: "Jack Trader", duration: 81,
                        ref: SongRef(id: "sender-id", source: .localFile), audioFileName: "sender-id.mp3")
        song.loops = [Loop(name: "Chorus", start: 0.2, end: 0.4, speed: 0.8, repeats: 4)]
        var payload = SharedSongBuilder.payload(song, senderName: "Tomisin", appVersion: "1.6.1 (15)")
        payload.schemaVersion = version
        payload.songs?[0].audioFileName = "sender-id.mp3"
        return payload
    }

    private func legacyPack(_ payload: SharedPractice, audio: [String: URL]) throws -> URL {
        try LegacyPack.write(payload, audio: audio, named: "Slow Bend", in: root)
    }

    // MARK: - An old pack opens for its practice

    @MainActor
    func testAnOldPackOpensAsASongWithNoAudio() throws {
        let pack = try legacyPack(songPayload(), audio: ["sender-id.mp3": try audio("sender-id.mp3")])
        guard case let .success(.song(received)) = ReceivedPracticeBuilder.evaluate(try PracticePack.read(pack))
        else { return XCTFail("a song pack didn't read as a song") }
        XCTAssertEqual(received.displayTitle, "Slow Bend")
        XCTAssertEqual(received.senderName, "Tomisin")
        XCTAssertEqual(received.record.loops.count, 1)

        let song = ReceivedSongBuilder.song(from: received, title: received.displayTitle)
        XCTAssertNil(song.audioFileName, "the pack's audio must not become the song's")
        XCTAssertNil(song.bookmark)
        XCTAssertEqual(MissingAudioCause(audioFileName: song.audioFileName, hasBookmark: song.bookmark != nil),
                       .noAudioYet)
    }

    /// A routine pack opens with its songs, as records, none of them carrying audio.
    @MainActor
    func testAnOldRoutinePackOpensWithItsSongs() throws {
        let bend = Song(title: "Slow Bend", duration: 81, ref: SongRef(id: "bend-id", source: .localFile))
        let chorus = Loop(name: "Chorus", start: 0.2, end: 0.4, speed: 0.8, repeats: 4)
        chorus.song = bend
        if !bend.loops.contains(where: { $0 === chorus }) { bend.loops.append(chorus) }
        let routine = Routine(name: "Tuesday lesson")
        routine.items = [RoutineItem.item(chorus, order: 0), RoutineItem.item(bend, order: 1)]
        var payload = SharedPracticeBuilder.routine(routine, appVersion: "1.6.1 (15)", senderName: "Tomisin",
                                                    songs: [bend])
        payload.songs?[0].audioFileName = "bend-id.mp3"
        let pack = try LegacyPack.write(payload, audio: ["bend-id.mp3": try audio("bend-id.mp3")],
                                        named: "Tuesday lesson", in: root)

        guard case let .success(.routine(value)) = ReceivedPracticeBuilder.evaluate(try PracticePack.read(pack))
        else { return XCTFail("a routine pack didn't read as a routine") }
        XCTAssertEqual(value.songs.map(\.displayTitle), ["Slow Bend"])
        let landed = value.songs.map { ReceivedSongBuilder.landing($0, title: $0.displayTitle) }
        XCTAssertTrue(landed.allSatisfy { $0.song.audioFileName == nil })
        let items = ReceivedRoutineBuilder.materialize(value, songs: landed).items
        XCTAssertFalse(items.contains(where: \.isOrphaned), "the blocks bind to the songs that came, audio or not")
    }

    // MARK: - What a pack must not do

    /// A newer build's pack is turned away.
    @MainActor
    func testAPackFromTheFutureIsRefused() throws {
        let pack = try legacyPack(songPayload(version: SharedPractice.currentSchemaVersion + 1),
                                  audio: ["sender-id.mp3": try audio("sender-id.mp3")])
        XCTAssertThrowsError(try PracticePack.read(pack)) { error in
            guard case ReceiveFailure.futureVersion = error else { return XCTFail("\(error)") }
        }
    }

    /// The audio was never the point of reading one, so a pack missing it still opens.
    @MainActor
    func testAPackWithoutItsAudioStillOpens() throws {
        let pack = try legacyPack(songPayload(), audio: [:])
        guard case .success(.song) = ReceivedPracticeBuilder.evaluate(try PracticePack.read(pack)) else {
            return XCTFail("a pack missing its audio didn't open")
        }
    }

    @MainActor
    func testSomethingThatIsntAZipIsCorrupt() throws {
        let fake = root.appending(path: "fake.redmoonpack")
        try Data("not a zip".utf8).write(to: fake)
        XCTAssertThrowsError(try PracticePack.read(fake)) { error in
            XCTAssertEqual(error as? ReceiveFailure, .corrupt)
        }
    }

    // MARK: - The file a song travels in now (ADR 0355 D2)

    /// A song sent now is a `.redmoonpractice`, and the JSON door reads it as a song.
    @MainActor
    func testASongInAPlainFileIsASong() throws {
        let song = Song(title: "Slow Bend", duration: 81, ref: SongRef(id: "sender-id", source: .localFile),
                        audioFileName: "sender-id.mp3")
        let data = try ArchiveCoding.encode(SharedSongBuilder.payload(song, senderName: nil, appVersion: "1.7"))
        guard case let .success(.song(received)) = ReceivedPracticeBuilder.evaluate(data: data) else {
            return XCTFail("a song in a .redmoonpractice didn't read as a song")
        }
        XCTAssertNil(received.record.audioFileName)
        XCTAssertNil(received.senderName)
    }

    /// A file that says it holds a song and carries none is incomplete.
    @MainActor
    func testASongFileWithNoSongIsIncomplete() throws {
        var payload = songPayload()
        payload.songs = []
        let data = try ArchiveCoding.encode(payload)
        XCTAssertEqual(ReceivedPracticeBuilder.evaluate(data: data), .failure(.incomplete(.song)))
    }
}

/// A `.redmoonpack` written the way builds 1.4 to 1.6.1 wrote one (ADR 0236 D8), for the reader to be
/// tested against now that the app writes none.
enum LegacyPack {
    static func write(_ payload: SharedPractice, audio: [String: URL], named stem: String,
                      in folder: URL) throws -> URL {
        let built = folder.appending(path: "built-\(UUID().uuidString)", directoryHint: .isDirectory)
        let tree = built.appending(path: stem, directoryHint: .isDirectory)
        let songs = tree.appending(path: "songs", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: songs, withIntermediateDirectories: true)
        try ArchiveCoding.encode(payload).write(to: tree.appending(path: PracticePack.payloadName))
        for (leaf, source) in audio {
            try FileManager.default.copyItem(at: source, to: songs.appending(path: leaf))
        }
        let pack = folder.appending(path: "\(stem).\(PracticePack.fileExtension)", directoryHint: .notDirectory)
        try ArchiveWriter.zip(directory: tree, to: pack, fileManager: .default)
        try FileManager.default.removeItem(at: built)
        return pack
    }
}
