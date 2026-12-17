import XCTest
@testable import Pocket

/// The span a piece saved before ADR 0376 is given (D8): the loop's bounds at the time it last changed, read
/// from the span history, widened to hold every tap, and never a date moved.
final class PieceSpanBackfillTests: XCTestCase {

    private typealias Edit = PieceSpanBackfill.Edit

    private let monday = Date(timeIntervalSince1970: 1_000_000)
    private var tuesday: Date { monday.addingTimeInterval(86_400) }
    private var wednesday: Date { monday.addingTimeInterval(2 * 86_400) }

    func testWithNoEditSinceItIsTheLoopNow() {
        let now = (start: 0.1, end: 0.3)
        XCTAssertTrue(PieceSpanBackfill.span(at: tuesday, edits: [], now: now) == now)
        let before = [Edit(changedAt: monday, previousStart: 0.05, previousEnd: 0.2)]
        XCTAssertTrue(PieceSpanBackfill.span(at: tuesday, edits: before, now: now) == now,
                      "an edit before the piece changed is already in the bounds it was counted over")
    }

    /// The loop was made longer after the piece was counted: the bounds before that edit.
    func testAnEditSinceGivesTheBoundsBeforeTheFirstOfThem() {
        let edits = [Edit(changedAt: wednesday, previousStart: 0.1, previousEnd: 0.25),
                     Edit(changedAt: tuesday, previousStart: 0.1, previousEnd: 0.2)]
        let span = PieceSpanBackfill.span(at: monday, edits: edits, now: (0.1, 0.3))
        XCTAssertEqual(span.start, 0.1)
        XCTAssertEqual(span.end, 0.2, "Tuesday's, the first edit after Monday")
    }

    /// A piece as a build before ADR 0376 wrote it, with no `span` key: it reads, everything else intact, with
    /// no span, which is what the backfill looks for. And a span written now reads back as written.
    func testAPieceWrittenBeforeTheSpanReadsWithNone() throws {
        let old = #"{"version":1,"taps":[{"seconds":12.5},{"seconds":13,"label":null}],"#
            + #""tuningLabel":"Guitar · Standard","openMidi":[64,59,55,50,45,40],"changedAt":700000000}"#
        let piece = try XCTUnwrap(PieceTranscription.decoded(from: Data(old.utf8)))
        XCTAssertEqual(piece.taps.map(\.seconds), [12.5, 13])
        XCTAssertEqual(piece.tuningLabel, "Guitar · Standard")
        XCTAssertEqual(piece.changedAt, Date(timeIntervalSinceReferenceDate: 700_000_000))
        XCTAssertNil(piece.span)

        var spanned = piece
        spanned.span = PieceSpan(start: 10, end: 20)
        XCTAssertEqual(PieceTranscription.decoded(from: spanned.encoded())?.span, PieceSpan(start: 10, end: 20))
    }

    func testTheSpanHoldsEveryTap() {
        let held = PieceSpanBackfill.holding(PieceSpan(start: 10, end: 20), taps: [9.5, 12, 21])
        XCTAssertEqual(held, PieceSpan(start: 9.5, end: 21))
        XCTAssertEqual(PieceSpanBackfill.holding(PieceSpan(start: 10, end: 20), taps: []),
                       PieceSpan(start: 10, end: 20))
    }

    private func loop() -> Loop {
        let loop = Loop(name: "Lick", start: 0.1, end: 0.3, speed: 1, repeats: 1)
        loop.song = Song(title: "Slow Bend", duration: 100, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        return loop
    }

    /// The piece in use and every earlier version, each once, with no date moved: a copy the map wrote stays
    /// the map's (ADR 0310 D5).
    func testEveryPieceWithNoSpanGetsOneOnceAndKeepsItsDate() throws {
        let loop = loop()
        var piece = PieceTranscription(taps: [.init(seconds: 12)])
        piece.changedAt = monday
        piece.copiedAt = monday
        loop.transcription = piece
        var earlier = PieceTranscription(taps: [.init(seconds: 11)])
        earlier.span = PieceSpan(start: 10, end: 15)
        loop.keptTranscriptions = [earlier, PieceTranscription(taps: [.init(seconds: 13)])]

        XCTAssertTrue(PieceSpanBackfill.apply(to: loop, now: tuesday))
        let spanned = try XCTUnwrap(loop.transcription)
        let span = try XCTUnwrap(spanned.span)
        XCTAssertEqual(span.start, 10, accuracy: 1e-9)
        XCTAssertEqual(span.end, 30, accuracy: 1e-9)
        XCTAssertEqual(spanned.changedAt, monday)
        XCTAssertEqual(spanned.copiedAt, monday)
        XCTAssertEqual(loop.keptTranscriptions.first?.span, PieceSpan(start: 10, end: 15), "a span is never replaced")
        XCTAssertNotNil(loop.keptTranscriptions.last?.span)

        XCTAssertFalse(PieceSpanBackfill.apply(to: loop, now: wednesday), "a re-run writes nothing")
    }

    func testALoopWithNoPieceOrNoSongIsLeftAlone() {
        XCTAssertFalse(PieceSpanBackfill.apply(to: loop(), now: monday))
        let songless = Loop(name: "Lick", start: 0.1, end: 0.3, speed: 1, repeats: 1)
        songless.transcription = PieceTranscription(taps: [.init(seconds: 12)])
        XCTAssertFalse(PieceSpanBackfill.apply(to: songless, now: monday))
        XCTAssertNil(songless.transcription?.span)
    }
}
