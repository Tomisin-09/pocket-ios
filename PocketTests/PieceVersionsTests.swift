import SwiftData
import XCTest
@testable import Pocket

/// A loop's piece and its earlier versions (ADR 0233): saving again keeps the one before, using an earlier
/// one keeps the one in use, only an earlier one can be deleted, and all of it survives a backup.
@MainActor
final class PieceVersionsTests: XCTestCase {

    /// A one-tap piece, told apart by where its tap is.
    private func piece(_ seconds: TimeInterval) -> PieceTranscription {
        PieceTranscription(taps: [.init(seconds: seconds, label: .pitchClass(9))])
    }

    // MARK: - The rules (D3, D4)

    func testSavingOverAPieceKeepsItFirstAmongTheEarlierOnes() {
        var versions = PieceVersions(inUse: piece(1), kept: [piece(2)])
        versions.save(piece(3))
        XCTAssertEqual(versions, PieceVersions(inUse: piece(3), kept: [piece(1), piece(2)]))
    }

    func testTheFirstSaveKeepsNothing() {
        var versions = PieceVersions(inUse: nil, kept: [])
        versions.save(piece(1))
        XCTAssertEqual(versions, PieceVersions(inUse: piece(1), kept: []))
    }

    func testAnEmptyPassIsNeverSaved() {
        var versions = PieceVersions(inUse: piece(1), kept: [])
        versions.save(PieceTranscription(taps: []))
        XCTAssertEqual(versions, PieceVersions(inUse: piece(1), kept: []), "and the one in use isn't kept away")
    }

    func testUsingAnEarlierVersionKeepsTheOneInUseAndGoingBackIsTheSameAction() {
        var versions = PieceVersions(inUse: piece(1), kept: [piece(2), piece(3)])
        versions.use(1)
        XCTAssertEqual(versions, PieceVersions(inUse: piece(3), kept: [piece(1), piece(2)]))
        versions.use(0)
        XCTAssertEqual(versions.inUse, piece(1))
        XCTAssertEqual(versions.kept, [piece(3), piece(2)], "nothing is lost by switching")
    }

    func testDeletingRemovesThatEarlierVersionOnly() {
        var versions = PieceVersions(inUse: piece(1), kept: [piece(2), piece(3)])
        versions.delete(0)
        XCTAssertEqual(versions, PieceVersions(inUse: piece(1), kept: [piece(3)]))
    }

    func testAPlaceThatIsntThereChangesNothing() {
        var versions = PieceVersions(inUse: piece(1), kept: [piece(2)])
        versions.use(1)
        versions.delete(-1)
        versions.delete(1)
        XCTAssertEqual(versions, PieceVersions(inUse: piece(1), kept: [piece(2)]))
    }

    // MARK: - On the loop (D2)

    private func makeLoop() -> Loop {
        Loop(name: "Lick", start: 0.1, end: 0.2, speed: 1, repeats: 1)
    }

    func testTheLoopKeepsItsVersionsBesideThePieceInUse() {
        let loop = makeLoop()
        loop.pieceVersions.save(piece(1))
        XCTAssertNil(loop.keptTranscriptionsData, "none kept, none stored")
        loop.pieceVersions.save(piece(2))
        XCTAssertEqual(loop.transcription, piece(2), "the piece in use is where it always was")
        XCTAssertEqual(loop.keptTranscriptions, [piece(1)])
        loop.pieceVersions.delete(0)
        XCTAssertNil(loop.keptTranscriptionsData, "the last one deleted leaves nothing stored")
    }

    func testVersionsThatCantBeReadAreNoneAndLeaveThePieceInUseAlone() {
        let loop = makeLoop()
        loop.transcription = piece(1)
        loop.keptTranscriptionsData = Data("not a piece".utf8)
        XCTAssertEqual(loop.keptTranscriptions, [])
        XCTAssertEqual(loop.transcription, piece(1))
    }

    func testSaveInCountTheNotesKeepsThePieceItTakesOverFrom() throws {
        let loop = makeLoop()
        loop.song = Song(title: "Slow Bend", duration: 100, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        loop.transcription = piece(10.2)
        let model = CountTheNotesModel(loop: loop)
        model.loopStarted()
        for elapsed in [0.5, 1.0] {
            model.tap(clock: LoopClockReading(elapsed: elapsed, regionStart: 10, passLength: 10, rate: 1,
                                              outputLatency: 0))
        }
        let container = try ModelContainer(for: Song.self, Loop.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        model.save(context: ModelContext(container))
        XCTAssertEqual(loop.transcription?.taps.map(\.seconds), [10.5, 11], "the new pass is in use")
        XCTAssertEqual(loop.keptTranscriptions, [piece(10.2)], "and the one before is kept, with no prompt")
    }

    // MARK: - Other ways to play it (ADR 0375)

    func testNamingAnEarlierVersionChangesItWhereItIs() {
        var versions = PieceVersions(inUse: piece(1), kept: [piece(2), piece(3)])
        versions.replace(.kept(1), with: piece(4))
        XCTAssertEqual(versions, PieceVersions(inUse: piece(1), kept: [piece(2), piece(4)]),
                       "it keeps its place, and the one in use doesn't change (D4)")
        versions.replace(.inUse, with: piece(5))
        XCTAssertEqual(versions, PieceVersions(inUse: piece(5), kept: [piece(2), piece(4)]))
    }

    func testACopyIsKeptAsTheNewestEarlierVersion() {
        var versions = PieceVersions(inUse: piece(1), kept: [piece(2)])
        versions.keep(piece(3))
        XCTAssertEqual(versions, PieceVersions(inUse: piece(1), kept: [piece(3), piece(2)]),
                       "and the one in use doesn't change (D5)")
    }

    func testAVersionIsReadWhereItIsAndAPlaceThatIsntThereChangesNothing() {
        var versions = PieceVersions(inUse: piece(1), kept: [piece(2)])
        XCTAssertEqual(versions.piece(.inUse), piece(1))
        XCTAssertEqual(versions.piece(.kept(0)), piece(2))
        XCTAssertNil(versions.piece(.kept(1)))
        versions.replace(.kept(1), with: piece(4))
        versions.replace(.kept(0), with: PieceTranscription(taps: []))
        versions.keep(PieceTranscription(taps: []))
        XCTAssertEqual(versions, PieceVersions(inUse: piece(1), kept: [piece(2)]))
        var none = PieceVersions(inUse: nil, kept: [])
        none.replace(.inUse, with: piece(4))
        XCTAssertNil(none.inUse, "naming in place never makes a piece where there was none")
    }

    /// A loop with a song, two versions saved: `piece(2)` in use, `piece(1)` kept.
    private func loopWithTwoVersions() -> Loop {
        let loop = makeLoop()
        loop.song = Song(title: "Slow Bend", duration: 100, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        loop.pieceVersions.save(piece(1))
        loop.pieceVersions.save(piece(2))
        return loop
    }

    private func finish(_ model: CountTheNotesModel, _ request: NamingRequest,
                        _ taps: [PieceTranscription.Tap]) throws -> Bool {
        let container = try ModelContainer(for: Song.self, Loop.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return model.finishNaming(request, result: NamingResult(taps: taps, openMidi: [], tuningLabel: ""),
                                  context: ModelContext(container))
    }

    func testNameTheNotesOnAnEarlierVersionNamesItWhereItIs() throws {
        let loop = loopWithTwoVersions()
        let model = CountTheNotesModel(loop: loop)
        let request = try XCTUnwrap(model.request(for: .kept(0)))
        XCTAssertEqual(request.taps, piece(1).taps, "it opens on that version")
        XCTAssertNotNil(request.versionLine, "the sheet says it isn't the one in use")
        XCTAssertNil(try XCTUnwrap(model.request(for: .inUse)).versionLine, "nor says anything for the one in use")
        let named = [PieceTranscription.Tap(seconds: 1, label: .pitchClass(2))]
        XCTAssertTrue(try finish(model, request, named))
        XCTAssertEqual(loop.keptTranscriptions.map(\.taps), [named], "named where it is (D4)")
        XCTAssertNotNil(loop.keptTranscriptions.first?.changedAt, "and re-dated, since it changed")
        XCTAssertEqual(loop.transcription, piece(2), "the one in use is as it was")
    }

    func testACopyIsKeptOnDoneOnlyWhenItsNamesChanged() throws {
        let loop = loopWithTwoVersions()
        let model = CountTheNotesModel(loop: loop)
        let request = try XCTUnwrap(model.request(for: .inUse, copy: true))
        XCTAssertTrue(request.isCopy)
        XCTAssertEqual(request.taps, piece(2).taps, "a copy starts with the names it was copied with")
        XCTAssertNotNil(request.versionLine, "the sheet says it's a copy")
        XCTAssertTrue(try finish(model, request, piece(2).taps))
        XCTAssertEqual(loop.keptTranscriptions, [piece(1)], "a copy left as it was isn't kept (D5)")
        let moved = [PieceTranscription.Tap(seconds: 2, label: .pitchClass(4))]
        XCTAssertTrue(try finish(model, request, moved))
        XCTAssertEqual(loop.keptTranscriptions.map(\.taps), [moved, piece(1).taps],
                       "a changed copy is the newest earlier version")
        XCTAssertEqual(loop.transcription, piece(2), "the one in use is as it was")
    }

    // MARK: - The backup (D6)

    private func archive(loops: [LoopRecord]) -> PracticeArchive {
        var archive = PracticeArchive(exportedAt: ArchiveFixture.date, appVersion: "1.3", includesTakeAudio: false)
        archive.songs = [ArchiveFixture.song(sourceID: "song-1", loops: loops)]
        return archive
    }

    func testTheBackupWritesVersionsOnlyForALoopThatHasThem() throws {
        let loop = makeLoop()
        loop.pieceVersions.save(piece(1))
        XCTAssertNil(ArchiveBuilder.loopRecord(loop).keptTranscriptions, "no key for a loop with none")
        loop.pieceVersions.save(piece(2))
        XCTAssertEqual(ArchiveBuilder.loopRecord(loop).keptTranscriptions, [piece(1)])
    }

    func testVersionsSurviveAnEncodeAndDecodeAndAnOlderFileStillReads() throws {
        var kept = ArchiveFixture.loop(uid: UUID())
        kept.transcription = piece(3)
        kept.keptTranscriptions = [piece(2), piece(1)]
        let read = try ArchiveBuilder.decode(ArchiveBuilder.encode(archive(loops: [kept])))
        XCTAssertEqual(read.songs.first?.loops.first?.keptTranscriptions, [piece(2), piece(1)], "newest first")

        let older = try ArchiveBuilder.encode(archive(loops: [ArchiveFixture.loop(uid: UUID())]))
        XCTAssertFalse(try XCTUnwrap(String(bytes: older, encoding: .utf8)).contains("keptTranscriptions"))
        let loop = try XCTUnwrap(ArchiveBuilder.decode(older).songs.first?.loops.first)
        XCTAssertNil(loop.keptTranscriptions)
        XCTAssertEqual(loop.name, "Turnaround", "the missing key took nothing else")
    }

    func testRestoreLandsTheVersions() throws {
        let uid = UUID()
        var kept = ArchiveFixture.loop(uid: uid)
        kept.transcription = piece(3)
        kept.keptTranscriptions = [piece(2)]
        let landing = ArchiveRestoreWriter.materialize(archive(loops: [kept, ArchiveFixture.loop(uid: UUID())]),
                                                       existing: RestoreExistingKeys())
        let loops = try XCTUnwrap(landing.songs.first?.loops)
        XCTAssertEqual(loops.first { $0.uid == uid }?.transcription, piece(3))
        XCTAssertEqual(loops.first { $0.uid == uid }?.keptTranscriptions, [piece(2)])
        XCTAssertEqual(loops.first { $0.uid != uid }?.keptTranscriptions, [], "an older loop has none")
    }
}
