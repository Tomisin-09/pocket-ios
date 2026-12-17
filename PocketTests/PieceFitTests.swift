import XCTest
@testable import Pocket

/// How a piece fits its loop once the loop is resized (ADR 0376): when the loop has grown and by what, what
/// *Count the new part* plays and counts, the merge, *No new notes*, and the trim.
final class PieceFitTests: XCTestCase {

    private typealias Tap = PieceTranscription.Tap

    private func fit(_ taps: [TimeInterval], span: ClosedRange<TimeInterval>?, loop: ClosedRange<TimeInterval>,
                     tempo: Double? = nil) -> PieceFit {
        PieceFit(taps: taps, span: span.map(PieceSpan.init), loop: loop, tempo: tempo)
    }

    private func join(_ tap: Tap) -> Join? {
        guard case .fretted(_, _, let into) = tap.label else { return nil }
        return into
    }

    // MARK: - Reading the loop (D2)

    /// A piece counted over the loop as it is, or with no span at all (one from before D1), fits.
    func testAPieceCountedOverTheLoopAsItIsFits() {
        XCTAssertTrue(fit([10.5, 11], span: 10...20, loop: 10...20).fits)
        XCTAssertTrue(fit([10.5, 11], span: nil, loop: 10...20).fits, "no span reads as the loop now")
    }

    /// Less than a quarter of a second is a nudge of the bounds, not a new part.
    func testANudgeOfTheBoundsIsNotANewPart() {
        XCTAssertTrue(fit([10.5], span: 10...20, loop: 9.8...20.2).newParts.isEmpty)
        XCTAssertEqual(fit([10.5], span: 10...20, loop: 10...20.25).newParts.count, 1, "a quarter second is")
    }

    func testALoopGrownAtTheEndHasANewPartFromWhereItWasCountedToTheEnd() throws {
        let part = try XCTUnwrap(fit([10.5, 19], span: 10...20, loop: 10...23.2).newParts.first)
        XCTAssertEqual(part.side, .end)
        XCTAssertEqual(part.added, 20...23.2)
        XCTAssertEqual(part.length, 3.2, accuracy: 1e-9)
        XCTAssertEqual(part.played, 18.5...23.2, "1.5 s of lead-in with no tempo, before the part")
    }

    func testALoopGrownAtTheStartLeadsOutIntoWhatWasCounted() throws {
        let part = try XCTUnwrap(fit([10.5], span: 10...20, loop: 8...20, tempo: 120).newParts.first)
        XCTAssertEqual(part.side, .start)
        XCTAssertEqual(part.added, 8...10)
        XCTAssertEqual(part.played, 8...11, "two beats at 120 is a second, after the part")
    }

    /// Both edges grown: the start's part comes first, in song order.
    func testBothEdgesGrownGivesTwoPartsStartFirst() {
        let parts = fit([12], span: 10...20, loop: 8...22).newParts
        XCTAssertEqual(parts.map(\.side), [.start, .end])
    }

    /// The lead-in never reaches past the loop's other edge.
    func testTheLeadInStaysInsideTheLoop() throws {
        let part = try XCTUnwrap(fit([10.2], span: 10...10.5, loop: 10...14).newParts.first)
        XCTAssertEqual(part.played, 10...14, "the loop's start, not 1.5 s before the old end")
    }

    func testTheLeadInIsTwoBeatsHeldWithinItsRange() {
        XCTAssertEqual(PieceFit.lead(tempo: nil), 1.5)
        XCTAssertEqual(PieceFit.lead(tempo: 0), 1.5)
        XCTAssertEqual(PieceFit.lead(tempo: 80), 1.5, accuracy: 1e-9)
        XCTAssertEqual(PieceFit.lead(tempo: 30), 3, "four seconds is held at three")
        XCTAssertEqual(PieceFit.lead(tempo: 240), 0.75, "half a second is held at three quarters")
    }

    /// At the end, a tap a hair before the new part goes to it, as a tap that close to the seam goes to the
    /// next pass; at the start, a tap a hair before what was counted goes to that.
    func testATapJustBeforeTheInnerEdgeGoesToWhatComesNext() throws {
        let end = try XCTUnwrap(fit([], span: 10...20, loop: 10...23).newParts.first)
        XCTAssertTrue(end.counts(20.5))
        XCTAssertTrue(end.counts(19.95), "50 ms early is still the new part's")
        XCTAssertFalse(end.counts(19.9), "the lead-in")
        let start = try XCTUnwrap(fit([], span: 10...20, loop: 8...20).newParts.first)
        XCTAssertTrue(start.counts(9))
        XCTAssertTrue(start.counts(9.9))
        XCTAssertFalse(start.counts(9.95), "50 ms before the first counted note is that note")
        XCTAssertFalse(start.counts(10.5), "the lead-out")
    }

    func testTheLeadInIsShadedOnTheRightSideOfTheRow() throws {
        let end = try XCTUnwrap(fit([], span: 10...20, loop: 10...21.5).newParts.first)
        XCTAssertEqual(end.lead.lowerBound, 0)
        XCTAssertEqual(end.lead.upperBound, 0.5, accuracy: 1e-9, "1.5 s of a 3 s stretch")
        let start = try XCTUnwrap(fit([], span: 10...20, loop: 8.5...20).newParts.first)
        XCTAssertEqual(start.lead.lowerBound, 0.5, accuracy: 1e-9)
        XCTAssertEqual(start.lead.upperBound, 1)
    }

    func testNotesOutsideTheLoopAreFoundOnEachSide() {
        let shortened = fit([9, 10.5, 15, 18, 19], span: 8...20, loop: 10...17)
        XCTAssertEqual(shortened.before, [0])
        XCTAssertEqual(shortened.after, [3, 4])
        XCTAssertEqual(shortened.outside, [0, 3, 4])
        XCTAssertFalse(shortened.noneInside)
        XCTAssertTrue(shortened.newParts.isEmpty, "shorter isn't longer")
    }

    /// A tap on the loop's edge, or a hair past it, is inside: the engine and the song can disagree on the
    /// length by that much.
    func testANoteOnTheEdgeIsInside() {
        XCTAssertTrue(fit([10, 17.04], span: 10...17, loop: 10...17).outside.isEmpty)
        XCTAssertEqual(fit([10, 17.06], span: 10...17, loop: 10...17).after, [1])
    }

    func testNoneInsideWhenTheLoopHasMovedOffThePiece() {
        XCTAssertTrue(fit([10.5, 11], span: 10...12, loop: 14...18).noneInside)
        XCTAssertFalse(fit([], span: 10...12, loop: 14...18).noneInside, "an empty piece has nothing outside")
    }

    // MARK: - Count the new part (D4, D5)

    func testAddingKeepsTheNamesAndPutsTheNewNotesInOrderUnnamed() throws {
        var piece = PieceTranscription(taps: [Tap(seconds: 11, label: .pitchClass(9)),
                                              Tap(seconds: 19, label: .pitchClass(0))])
        piece.span = PieceSpan(start: 10, end: 20)
        let part = try XCTUnwrap(fit([11, 19], span: 10...20, loop: 10...23).newParts.first)
        let now = Date(timeIntervalSince1970: 1_000)
        let pass = [Tap(seconds: 19.5), Tap(seconds: 20.4), Tap(seconds: 22)]
        let merged = PieceFit.adding(pass, to: piece, part: part, now: now)
        XCTAssertEqual(merged.taps.map(\.seconds), [11, 19, 20.4, 22], "the tap in the lead-in isn't added")
        XCTAssertEqual(merged.labels, [.pitchClass(9), .pitchClass(0), nil, nil])
        XCTAssertEqual(merged.span, PieceSpan(start: 10, end: 23), "widened to the loop's end")
        XCTAssertEqual(merged.changedAt, now)
    }

    func testAddingAtTheStartWidensTheStart() throws {
        var piece = PieceTranscription(taps: [Tap(seconds: 11, label: .pitchClass(9))])
        piece.span = PieceSpan(start: 10, end: 20)
        let part = try XCTUnwrap(fit([11], span: 10...20, loop: 8...20).newParts.first)
        let merged = PieceFit.adding([Tap(seconds: 8.5), Tap(seconds: 9.2)], to: piece, part: part, now: .now)
        XCTAssertEqual(merged.taps.map(\.seconds), [8.5, 9.2, 11])
        XCTAssertEqual(merged.span, PieceSpan(start: 8, end: 20))
        XCTAssertEqual(merged.taps.last?.label, .pitchClass(9))
    }

    /// *No new notes*: the span covers the part, and nothing else changes, its date included.
    func testCoveringWidensTheSpanAndNothingElse() throws {
        var piece = PieceTranscription(taps: [Tap(seconds: 11, label: .pitchClass(9))])
        piece.span = PieceSpan(start: 10, end: 20)
        piece.changedAt = Date(timeIntervalSince1970: 5)
        let part = try XCTUnwrap(fit([11], span: 10...20, loop: 10...22).newParts.first)
        let covered = PieceFit.covering(piece, part: part)
        XCTAssertEqual(covered.span, PieceSpan(start: 10, end: 22))
        XCTAssertEqual(covered.taps, piece.taps)
        XCTAssertEqual(covered.changedAt, piece.changedAt, "not re-dated")
        XCTAssertTrue(fit(covered.taps.map(\.seconds), span: 10...22, loop: 10...22).fits)
    }

    // MARK: - Take them out (D6)

    func testTrimmingTakesOutTheNotesPastTheEdgeAndNarrowsTheSpan() throws {
        var piece = PieceTranscription(taps: [10.5, 12, 15, 16].map { Tap(seconds: $0) })
        piece.span = PieceSpan(start: 10, end: 17)
        let now = Date(timeIntervalSince1970: 9)
        let trimmed = try XCTUnwrap(PieceFit.trimmed(piece, to: 10...13, now: now))
        XCTAssertEqual(trimmed.taps.map(\.seconds), [10.5, 12])
        XCTAssertEqual(trimmed.span, PieceSpan(start: 10, end: 13))
        XCTAssertEqual(trimmed.changedAt, now)
    }

    /// A loop that slid later: the notes before its start come out, and the part it gained at the end is
    /// still there to count, because the span narrows only where it reached past the loop.
    func testTrimmingASlidLoopKeepsItsNewPart() throws {
        var piece = PieceTranscription(taps: [10.5, 12, 15].map { Tap(seconds: $0) })
        piece.span = PieceSpan(start: 10, end: 16)
        let trimmed = try XCTUnwrap(PieceFit.trimmed(piece, to: 11...19, now: .now))
        XCTAssertEqual(trimmed.span, PieceSpan(start: 11, end: 16))
        let after = fit(trimmed.taps.map(\.seconds), span: 11...16, loop: 11...19)
        XCTAssertEqual(after.newParts.map(\.side), [.end])
        XCTAssertTrue(after.outside.isEmpty)
    }

    func testTrimmingBreaksAJoinFromANoteTakenOut() throws {
        let piece = PieceTranscription(taps: [
            Tap(seconds: 9, label: .fretted([FrettedNote(string: 2, fret: 5)], into: nil)),
            Tap(seconds: 11, label: .fretted([FrettedNote(string: 2, fret: 7)], into: .legato))
        ])
        let trimmed = try XCTUnwrap(PieceFit.trimmed(piece, to: 10...13, now: .now))
        XCTAssertEqual(trimmed.taps.count, 1)
        XCTAssertNil(join(trimmed.taps[0]), "a hammer-on from a note that's gone")
    }

    func testNothingToTrimWhenAllIsInsideOrNothingWouldBeLeft() {
        let piece = PieceTranscription(taps: [10.5, 12].map { Tap(seconds: $0) })
        XCTAssertNil(PieceFit.trimmed(piece, to: 10...13, now: .now), "nothing outside")
        XCTAssertNil(PieceFit.trimmed(piece, to: 14...18, now: .now), "nothing left")
    }

    // MARK: - On the loop

    private func loop(start: Double = 0.1, end: Double = 0.2) -> Loop {
        let loop = Loop(name: "Lick", start: start, end: end, speed: 1, repeats: 1)
        loop.song = Song(title: "Slow Bend", duration: 100, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        return loop
    }

    /// Adding and trimming keep what they replace as an earlier version (D4, D6); *No new notes* doesn't,
    /// since the notes didn't change (D5).
    func testTheLoopKeepsWhatAddingAndTrimmingReplace() throws {
        let loop = loop(start: 0.1, end: 0.23)
        var piece = PieceTranscription(taps: [Tap(seconds: 11, label: .pitchClass(9))])
        piece.span = PieceSpan(start: 10, end: 20)
        loop.transcription = piece
        let part = try XCTUnwrap(loop.pieceFit?.newParts.first)
        XCTAssertEqual(part.added.lowerBound, 20)
        XCTAssertEqual(part.added.upperBound, 23, accuracy: 1e-9)

        loop.coverWithPiece(part)
        XCTAssertTrue(loop.keptTranscriptions.isEmpty, "no notes changed, so nothing kept")
        XCTAssertEqual(loop.pieceFit?.fits, true)

        loop.transcription = piece
        loop.addToPiece([Tap(seconds: 21)], part: part)
        XCTAssertEqual(loop.transcription?.taps.map(\.seconds), [11, 21])
        XCTAssertEqual(loop.keptTranscriptions.first?.taps.map(\.seconds), [11], "the piece as it was")

        loop.start = 0.15
        XCTAssertEqual(loop.pieceFit?.before, [0])
        XCTAssertEqual(loop.trimPieceToLoop(), 1)
        XCTAssertEqual(loop.transcription?.taps.map(\.seconds), [21])
        XCTAssertEqual(loop.keptTranscriptions.count, 2, "the whole piece is kept too")
    }

    func testAddingNothingInThePartLeavesThePieceAlone() throws {
        let loop = loop(start: 0.1, end: 0.23)
        var piece = PieceTranscription(taps: [Tap(seconds: 11)])
        piece.span = PieceSpan(start: 10, end: 20)
        loop.transcription = piece
        let part = try XCTUnwrap(loop.pieceFit?.newParts.first)
        loop.addToPiece([Tap(seconds: 19)], part: part)
        XCTAssertEqual(loop.transcription, piece)
        XCTAssertTrue(loop.keptTranscriptions.isEmpty)
    }
}
