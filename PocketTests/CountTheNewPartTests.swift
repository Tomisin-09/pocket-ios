import SwiftData
import XCTest
@testable import Pocket

/// The count on a new part (ADR 0376 D3 to D5): what plays and where the dots go, a tap in the lead-in that
/// isn't counted, Save adding to the piece, and *No new notes*. And the span an ordinary count now records (D1).
@MainActor
final class CountTheNewPartTests: XCTestCase {

    /// A loop from 10 s to 23 s of a 100 s song, whose piece was counted over 10 s to 20 s.
    private func grownLoop() -> Loop {
        let loop = Loop(name: "Lick", start: 0.1, end: 0.23, speed: 1, repeats: 1)
        loop.song = Song(title: "Slow Bend", duration: 100, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        var piece = PieceTranscription(taps: [.init(seconds: 11, label: .pitchClass(9)), .init(seconds: 19)])
        piece.span = PieceSpan(start: 10, end: 20)
        loop.transcription = piece
        return loop
    }

    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(for: Song.self, Loop.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    /// The new part plays from 18.5 s: a clock reading `elapsed` seconds into it.
    private func reading(_ elapsed: TimeInterval) -> LoopClockReading {
        LoopClockReading(elapsed: elapsed, regionStart: 18.5, passLength: 4.5, rate: 1, outputLatency: 0)
    }

    func testTheRegionIsWhatPlaysWithItsLeadIn() throws {
        let loop = grownLoop()
        let part = try XCTUnwrap(loop.pieceFit?.newParts.first)
        let model = CountTheNotesModel(loop: loop, part: part)
        XCTAssertEqual(model.regionStart, 18.5, accuracy: 1e-9)
        XCTAssertEqual(model.regionLength, 4.5, accuracy: 1e-9)
        XCTAssertEqual(model.fraction(of: 20), 1.5 / 4.5, accuracy: 1e-9)
        XCTAssertEqual(CountTheNotesModel(loop: loop).regionStart, 10, accuracy: 1e-9, "the whole loop otherwise")
    }

    /// A tap in the lead-in isn't counted and the pad says why; a tap in the part is.
    func testATapInTheLeadInIsNotCounted() throws {
        let loop = grownLoop()
        let model = CountTheNotesModel(loop: loop, part: try XCTUnwrap(loop.pieceFit?.newParts.first))
        model.loopStarted()
        model.tap(clock: reading(0.5))
        XCTAssertTrue(model.passes.passes.isEmpty)
        XCTAssertEqual(model.nudgeToken, 1)
        XCTAssertTrue(model.nudgedInLead)
        model.tap(clock: reading(2.5))
        XCTAssertEqual(model.passes.passes.first?.taps.map(\.seconds), [21])
        model.tap(clock: nil)
        XCTAssertFalse(model.nudgedInLead, "nothing playing is said as such")
    }

    /// Save adds the pass to the piece, every name kept, and keeps the piece as it was (D4).
    func testSaveAddsThePassToThePiece() throws {
        let loop = grownLoop()
        let before = try XCTUnwrap(loop.transcription)
        let model = CountTheNotesModel(loop: loop, part: try XCTUnwrap(loop.pieceFit?.newParts.first))
        model.loopStarted()
        for elapsed in [2.0, 3.5] { model.tap(clock: reading(elapsed)) }
        XCTAssertTrue(model.save(context: try makeContext()))
        let piece = try XCTUnwrap(loop.transcription)
        XCTAssertEqual(piece.taps.map(\.seconds), [11, 19, 20.5, 22])
        XCTAssertEqual(piece.labels, [.pitchClass(9), nil, nil, nil])
        XCTAssertEqual(piece.span?.end ?? 0, 23, accuracy: 1e-9)
        XCTAssertEqual(loop.keptTranscriptions, [before])
        XCTAssertEqual(loop.pieceFit?.fits, true, "the card has nothing more to ask")
    }

    /// *No new notes* (D5): the span covers the part, nothing is added or kept.
    func testNoNewNotesCoversThePart() throws {
        let loop = grownLoop()
        let before = try XCTUnwrap(loop.transcription)
        let model = CountTheNotesModel(loop: loop, part: try XCTUnwrap(loop.pieceFit?.newParts.first))
        XCTAssertTrue(model.saveNothingNew(context: try makeContext()))
        XCTAssertEqual(loop.transcription?.taps, before.taps)
        XCTAssertTrue(loop.keptTranscriptions.isEmpty)
        XCTAssertEqual(loop.pieceFit?.fits, true)
    }

    /// An ordinary count records the loop's bounds as the span it was counted over (D1).
    func testAnOrdinaryCountRecordsTheLoopsBounds() throws {
        let loop = Loop(name: "Lick", start: 0.1, end: 0.2, speed: 1, repeats: 1)
        loop.song = Song(title: "Slow Bend", duration: 100, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        let model = CountTheNotesModel(loop: loop)
        model.loopStarted()
        model.tap(clock: LoopClockReading(elapsed: 0.5, regionStart: 10, passLength: 10, rate: 1, outputLatency: 0))
        model.save(context: try makeContext())
        let span = try XCTUnwrap(loop.transcription?.span)
        XCTAssertEqual(span.start, 10, accuracy: 1e-9)
        XCTAssertEqual(span.end, 20, accuracy: 1e-9)
    }
}
