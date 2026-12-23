import SwiftData
import XCTest
@testable import Pocket

/// The song player's half (ADR 0318 D9): what's marked, looped, edited or deleted there, each asked of the store
/// the moment it's done.
extension SavedAsItsMadeTests {

    /// The player on a song of 100 s at 120 BPM with its 1 at the start, saved as it stands.
    private func openPlayer() throws -> WaveformPracticeModel {
        try openStore()
        let song = Song(title: "Slow Bend", duration: 100, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        context.insert(song)
        song.preciseBPM = 120
        song.downbeatSeconds = 0
        try context.save()
        return WaveformPracticeModel(song: song, context: context)
    }

    private func savedSong() throws -> Song { try XCTUnwrap(saved(Song.self).first) }

    func testAMarkerASnagAndALoopAreSavedAsTheyreMade() throws {
        let model = try openPlayer()
        model.dropMarkerAtPlayhead()
        XCTAssertEqual(try saved(Marker.self).map(\.label), ["M1"])
        model.dropSnag()
        XCTAssertEqual(try saved(Snag.self).count, 1)
        model.createLoop(start: 0.2, end: 0.4)
        XCTAssertEqual(try saved(Loop.self).map(\.name), ["Loop 1"])

        let song = try savedSong()
        XCTAssertEqual([song.markers.count, song.snags.count, song.loops.count], [1, 1, 1], "and all are the song's")
    }

    func testALoopsNewRangeIsSavedWithItsHistory() throws {
        let model = try openPlayer()
        model.createLoop(start: 0.2, end: 0.4)
        model.liftActiveLoopToSpan()
        model.abSpan = .set(start: 0.25, end: 0.35)
        model.saveABSpan()
        let loop = try XCTUnwrap(saved(Loop.self).first)
        XCTAssertEqual([loop.start, loop.end], [0.25, 0.35])
        XCTAssertEqual(loop.spanChanges.map(\.previousEnd), [0.4], "and what it was")
    }

    func testABulkEditAndAStarAreSaved() throws {
        let model = try openPlayer()
        model.createLoop(start: 0.2, end: 0.4)
        model.loopSelection.begin()
        model.loopSelection.toggle(try XCTUnwrap(model.loops.first).uid)
        XCTAssertEqual(model.selectedLoops.count, 1)
        model.applyBulkEdit(LoopBulkEdit(loopType: .set(.riff), tagsToAdd: ["solo"]))
        XCTAssertEqual(try saved(Loop.self).map(\.loopType), [.riff])
        XCTAssertEqual(try saved(Loop.self).map(\.tags), [["solo"]])
        model.favoriteSelectedLoops()
        XCTAssertEqual(try saved(Loop.self).map(\.isFavorite), [true])
    }

    func testTheTempoTheOneAndTheGridLinesAreSaved() throws {
        let model = try openPlayer()
        model.commitTempo(bpm: 96.5, downbeat: 1.5, beatsPerBar: 3, noteValue: 4)
        let song = try savedSong()
        XCTAssertEqual(song.preciseBPM, 96.5)
        XCTAssertEqual(song.downbeatSeconds, 1.5)
        XCTAssertEqual(song.beatsPerBar, 3)

        model.addDownbeatCorrection(at: 40)
        XCTAssertEqual(try savedSong().extraDownbeatSeconds, [40])
        model.clearDownbeatCorrections()
        XCTAssertEqual(try savedSong().extraDownbeatSeconds, [])
        model.performUndo()
        XCTAssertEqual(try savedSong().extraDownbeatSeconds, [40], "an Undo is saved too")

        let shown = try savedSong().showsGridlines
        model.toggleGridlines()
        XCTAssertEqual(try savedSong().showsGridlines, !shown)
    }

    func testABeatMapIsSavedAndSoIsGoingBackToOneTempo() throws {
        let model = try openPlayer()
        XCTAssertTrue(model.commitBeatMap(taps: (0..<16).map { Double($0) * 0.6 }, onsets: nil))
        XCTAssertEqual(try savedSong().beatTimes.count, 16)
        XCTAssertEqual(try XCTUnwrap(savedSong().preciseBPM), 100, accuracy: 0.001)
        model.clearBeatMap()
        XCTAssertEqual(try savedSong().beatTimes, [])
        model.performUndo()
        XCTAssertEqual(try savedSong().beatTimes.count, 16, "an Undo is saved too")
    }

    /// The Undo window hides a loop and deletes it when it closes. What hung off it stays, as it always has:
    /// its Journal, and the block that played it.
    func testADeletedLoopIsGoneOnceItsUndoIs() throws {
        let model = try openPlayer()
        model.createLoop(start: 0.2, end: 0.4)
        let loop = try XCTUnwrap(model.loops.first)
        let entry = JournalEntry.forLoop(text: "Lands late", kind: .note, masteryAtEntry: nil, commandTempoAtEntry: nil)
        let routine = Routine(name: "Morning")
        context.insert(entry)
        context.insert(routine)
        entry.loop = loop
        routine.items = [RoutineItem.item(loop, order: 0)]
        try context.save()

        model.deleteLoop(loop)
        XCTAssertEqual(model.loops.count, 0, "hidden at once")
        XCTAssertEqual(try saved(Loop.self).count, 1, "and still there to undo")
        model.commitDeferredDeletes()
        XCTAssertEqual(try saved(Loop.self).count, 0)
        XCTAssertEqual(try saved(JournalEntry.self).map(\.text), ["Lands late"])
        XCTAssertEqual(try saved(RoutineItem.self).map { $0.loop == nil }, [true])
        XCTAssertEqual(model.loops.count, 0, "and not back on the screen")
    }

    func testAnUndoneDeleteKeepsTheLoop() throws {
        let model = try openPlayer()
        model.createLoop(start: 0.2, end: 0.4)
        model.deleteLoop(try XCTUnwrap(model.loops.first))
        model.performUndo()
        model.commitDeferredDeletes()
        XCTAssertEqual(model.loops.map(\.name), ["Loop 1"])
        XCTAssertEqual(try saved(Loop.self).map(\.name), ["Loop 1"])
    }

    func testADeletedMarkerAndSnagAreGone() throws {
        let model = try openPlayer()
        model.dropMarkerAtPlayhead()
        model.dropSnag()
        model.deleteSnag(try XCTUnwrap(model.snagsByTime.first))
        XCTAssertEqual(try saved(Snag.self).count, 0, "a snag has no Undo, so it's gone at once")
        XCTAssertEqual(model.snagsByTime.count, 0)

        model.deleteMarker(try XCTUnwrap(model.markers.first))
        XCTAssertEqual(try saved(Marker.self).count, 1, "still there to undo")
        model.commitDeferredDeletes()
        XCTAssertEqual(try saved(Marker.self).count, 0)
        XCTAssertEqual(model.markers.count, 0)
    }
}
