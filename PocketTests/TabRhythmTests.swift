import CoreGraphics
import XCTest
@testable import Pocket

/// Rhythm in Write a tab (ADR 0341 D9): a time signature counted in twelfths, bar lines from the lengths, a
/// pickup, ties that hold a chord as a note, what a tab stores and reads back, the staff spaced by length,
/// and what the export carries.
final class TabRhythmTests: XCTestCase {

    private let guitar = Instrument.guitar.standardTuning.engineOpenMidi
    private let quarter = NoteLength.quarter.twelfths
    private let eighth = NoteLength.eighth.twelfths
    private let sixteenth = NoteLength.sixteenth.twelfths
    private let fourFour = TabMeter(beats: 4, noteValue: 4)
    private let sixEight = TabMeter(beats: 6, noteValue: 8)

    private func note(_ string: Int, _ fret: Int) -> PieceLabel { .fretted(string: string, fret: fret) }

    private func chord(_ frets: [Int]) -> PieceLabel {
        .fretted(frets.enumerated().map { FrettedNote(string: $0.offset + 2, fret: $0.element) }, into: nil)
    }

    private func json(_ value: some Encodable) throws -> [String: Any] {
        let data = try JSONEncoder().encode(value)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    // MARK: - The meter

    func testABarIsCountedInTwelfthsOfAQuarter() {
        XCTAssertEqual(fourFour.bar, 48)
        XCTAssertEqual(TabMeter(beats: 3, noteValue: 4).bar, 36)
        XCTAssertEqual(sixEight.bar, 36)
        XCTAssertEqual(TabMeter(beats: 7, noteValue: 8).bar, 42)
        XCTAssertEqual(TabMeter.presets.map(\.name), ["4/4", "3/4", "2/4", "6/8", "12/8", "5/4", "7/8"])
    }

    func testTheHeaderSaysWhereANoteFalls() {
        XCTAssertEqual(fourFour.whereIs(0), "bar 1, beat 1")
        XCTAssertEqual(fourFour.whereIs(42), "bar 1, the and of 4")
        XCTAssertEqual(fourFour.whereIs(48), "bar 2, beat 1")
        XCTAssertEqual(fourFour.whereIs(3), "bar 1, after beat 1")
        XCTAssertEqual(sixEight.whereIs(6), "bar 1, beat 2", "a count in 6/8 is an eighth")
        let pickup = TabMeter(beats: 4, noteValue: 4, start: 36)
        XCTAssertEqual(pickup.whereIs(0), "pickup, beat 4")
        XCTAssertEqual(pickup.whereIs(12), "bar 1, beat 1")
    }

    func testAPickupIsntCountedAsABar() {
        let pickup = TabMeter(beats: 4, noteValue: 4, start: 36)
        // A quarter of pickup, a full bar, and an eighth into the next.
        let total = quarter + 4 * quarter + eighth
        XCTAssertEqual(pickup.bars(spanning: total), 2)
        XCTAssertEqual(pickup.shortOfBar(total), 42)
        XCTAssertEqual(pickup.span(42), "3½ beats")
        XCTAssertEqual(sixEight.span(12), "2 eighths", "x/8 says its shortfall in eighths")
        XCTAssertEqual(pickup.startLabel, "Beat 4")
        XCTAssertEqual(pickup.startCaption, "A pickup: 1 beat before bar 1.")
        XCTAssertEqual(pickup.summary, "4/4 · with a pickup")
    }

    func testTheStartStaysInTheBarOnAnEighth() {
        XCTAssertEqual(TabMeter(beats: 4, noteValue: 4, start: 50).start, 42)
        XCTAssertEqual(TabMeter(beats: 4, noteValue: 4, start: 7).start, 6)
        XCTAssertEqual(TabMeter(beats: 6, noteValue: 8, start: 40).start, 30)
        XCTAssertEqual(TabMeter(beats: 4, noteValue: 4, start: -6).start, 0)
    }

    // MARK: - The row's rhythm in a meter

    func testSixEightBeamsInThrees() {
        let rhythm = DrillRowRhythm(lengths: Array(repeating: eighth, count: 6),
                                    isNote: Array(repeating: true, count: 6), meter: sixEight)
        XCTAssertEqual((0..<5).map(rhythm.beamed), [true, true, false, true, true])
        let fourFourEighths = DrillRowRhythm(lengths: Array(repeating: eighth, count: 6),
                                             isNote: Array(repeating: true, count: 6), meter: fourFour)
        XCTAssertEqual((0..<5).map(fourFourEighths.beamed), [true, false, true, false, true], "4/4 beams by the beat")
    }

    func testAPickupMovesTheBarLines() {
        let rhythm = DrillRowRhythm(lengths: [quarter, quarter, quarter, quarter, quarter, eighth],
                                    isNote: Array(repeating: true, count: 6),
                                    meter: TabMeter(beats: 4, noteValue: 4, start: 36))
        XCTAssertEqual((1...6).filter(rhythm.barLine), [1, 5])
        XCTAssertEqual(rhythm.shortOfBar, 42)
    }

    // MARK: - The content

    func testNotesWrittenBeforeRhythmStartAsEighthsUntied() {
        let content = TabContent(labels: [note(2, 5), note(2, 7), nil])
        XCTAssertEqual(content.lengths, [eighth, eighth, eighth])
        XCTAssertEqual(content.ties, [false, false, false])
        XCTAssertNil(content.meter)
    }

    func testATieHoldsTheSamePlacesOnly() {
        let labels: [PieceLabel?] = [chord([5, 5, 7]), chord([5, 5, 7]), chord([5, 6, 7]), nil, note(2, 5)]
        XCTAssertTrue(TabContent.canTie(1, of: labels), "a chord held as a note is")
        XCTAssertFalse(TabContent.canTie(2, of: labels), "a tie offered to a chord with another fret")
        XCTAssertFalse(TabContent.canTie(3, of: labels), "a rest tied")
        XCTAssertFalse(TabContent.canTie(4, of: labels), "a tie offered across a rest")
        let content = TabContent(labels: labels, ties: [false, true, true, true, true])
        XCTAssertEqual(content.ties, [false, true, false, false, false])
    }

    func testInsertingAndTakingOutKeepTheLengthsAndTiesInStep() {
        let content = TabContent(labels: [note(2, 5), note(2, 5), note(1, 8)], lengths: [quarter, eighth, sixteenth],
                                 ties: [false, true, false])
        let inserted = content.inserting(note(3, 7), at: 1)
        XCTAssertEqual(inserted.lengths, [quarter, quarter, eighth, sixteenth], "a new note takes the one before's")
        XCTAssertEqual(inserted.ties, [false, false, false, false], "the held note lost the note it was held from")
        let removed = content.removing(at: 0)
        XCTAssertEqual(removed.lengths, [eighth, sixteenth])
        XCTAssertEqual(removed.ties, [false, false])
    }

    func testWithAMeterTheBarLinesComeFromTheLengthsAndTheHandPlacedOnesWait() {
        let labels: [PieceLabel?] = Array(repeating: note(2, 5), count: 6)
        let none = TabContent(labels: labels, bars: [2], lengths: [quarter, quarter, quarter, quarter, eighth, eighth])
        XCTAssertEqual(none.shownBars, [2])
        let timed = none.settingMeter(fourFour)
        XCTAssertEqual(timed.shownBars, [4])
        XCTAssertEqual(timed.bars, [2], "the bar lines placed by hand went")
        XCTAssertEqual(timed.settingMeter(nil).shownBars, [2], "None didn't bring them back")
        XCTAssertEqual(timed.position(of: 5), 54)
    }

    // MARK: - The draft

    func testTieAtThePlusHoldsTheChordBeforeOn() {
        var draft = TabDraft(content: TabContent(labels: [chord([5, 5, 7])], meter: fourFour))
        XCTAssertTrue(draft.canTie)
        draft.tie(length: quarter)
        XCTAssertEqual(draft.count, 2)
        XCTAssertEqual(draft.content.labels[1], chord([5, 5, 7]))
        XCTAssertEqual(draft.content.ties, [false, true])
        XCTAssertEqual(draft.content.lengths, [eighth, quarter], "the held note took the length in hand")
    }

    func testANoteOrRestAtThePlusTakesTheLengthInHand() {
        var draft = TabDraft(content: TabContent(meter: fourFour))
        draft.adding(length: sixteenth) { $0.place(string: 2, fret: 5) }
        draft.adding(length: quarter) { $0.rest() }
        XCTAssertEqual(draft.content.labels, [note(2, 5), nil])
        XCTAssertEqual(draft.content.lengths, [sixteenth, quarter])
        draft.pick(0)
        draft.setLength(eighth, at: 0)
        XCTAssertEqual(draft.content.lengths, [eighth, quarter])
        draft.setAllLengths(sixteenth)
        XCTAssertEqual(draft.content.lengths, [sixteenth, sixteenth])
    }

    func testUndoLandsOnTheNoteWhoseLengthChanged() {
        let before = TabStep(content: TabContent(labels: [note(2, 5), note(2, 7)]), active: 2)
        var changed = before.content
        changed.lengths[1] = quarter
        let after = TabStep(content: changed.normalised, active: 2)
        XCTAssertEqual(before.landing(from: after), 1)
    }

    // MARK: - Stored

    func testATabWithoutRhythmEncodesAsBefore() throws {
        let plain = WrittenTabPayload(content: TabContent(labels: [note(2, 5), note(2, 7)], bars: [1]),
                                      openMidi: guitar)
        let keys = Set(try json(plain).keys)
        XCTAssertTrue(keys.isDisjoint(with: ["lengths", "ties", "meter"]), "a plain tab gained \(keys)")
    }

    func testRhythmIsKeptAndReadBack() throws {
        let content = TabContent(labels: [note(2, 5), note(2, 5), nil, note(1, 8)],
                                 sections: [TabSection(start: 0, name: "Riff")],
                                 lengths: [quarter, eighth, eighth, sixteenth], ties: [false, true, false, false],
                                 meter: TabMeter(beats: 6, noteValue: 8, start: 24))
        let payload = WrittenTabPayload(content: content, openMidi: guitar)
        XCTAssertEqual(try json(payload)["ties"] as? [Int], [1])
        let read = try XCTUnwrap(WrittenTabPayload.decoded(from: payload.encoded))
        XCTAssertEqual(read.content, content)
        XCTAssertEqual(read.notes.meter?.name, "6/8")
        XCTAssertEqual(read.notes.drawnBars, [1], "the pickup's eighths reach beat 1 at note 2")
    }

    func testATabFromBeforeRhythmReadsAsNone() throws {
        let old = #"{"version":1,"labels":[null],"bars":[1]}"#
        let read = try XCTUnwrap(WrittenTabPayload.decoded(from: Data(old.utf8)))
        XCTAssertNil(read.content.meter)
        XCTAssertEqual(read.content.lengths, [eighth])
    }

    func testLengthsThatDontFitTheNotesAreReadAsNone() throws {
        let damaged = #"{"version":1,"labels":[null,null],"lengths":[12],"ties":[7],"meter":{"beats":0,"noteValue":4}}"#
        let read = try XCTUnwrap(WrittenTabPayload.decoded(from: Data(damaged.utf8)))
        XCTAssertEqual(read.content.lengths, [eighth, eighth])
        XCTAssertEqual(read.content.ties, [false, false])
        XCTAssertEqual(read.content.meter?.bar, 12, "a meter of no beats became a bar of one")
    }

    // MARK: - The staff, spaced by length

    private func notes(_ labels: [PieceLabel?], lengths: [Int], ties: [Bool] = [], meter: TabMeter? = nil,
                       sections: [TabSection] = []) -> PieceNotes {
        PieceNotes(labels: labels, openMidi: guitar, tuningLabel: "Guitar · Standard", sections: sections,
                   lengths: lengths, ties: ties.isEmpty ? Array(repeating: false, count: labels.count) : ties,
                   meter: meter ?? fourFour)
    }

    private let metrics = PieceStaff.StaffMetrics(characterWidth: 7)

    /// Where each fret is drawn, in order, across a row.
    private func cells(_ row: PieceStaff.StaffRow) -> [(text: String, x: CGFloat)] {
        row.marks.compactMap {
            if case let .text(words, point, .cell) = $0 { return (words, point.x) } else { return nil }
        }
    }

    func testAQuarterTakesTwiceAnEighthsRoom() throws {
        let run = notes([note(2, 5), note(2, 7), note(2, 9)], lengths: [quarter, eighth, eighth])
        let staff = PieceStaff.staff(of: run, spelling: .flats, metrics: metrics, width: 330)
        let row = try XCTUnwrap(staff.first?.rows.first)
        let centres = cells(row).map(\.x)
        XCTAssertEqual(centres.count, 3)
        XCTAssertEqual(centres[1] - centres[0], 2 * (centres[2] - centres[1]), accuracy: 0.01)
    }

    func testWholeBarsWrapOntoRows() {
        let labels: [PieceLabel?] = (0..<32).map { note(2, 5 + $0 % 3) }
        let staff = PieceStaff.staff(of: notes(labels, lengths: Array(repeating: eighth, count: 32)),
                                     spelling: .flats, metrics: metrics, width: 330)
        let rows = staff.flatMap(\.rows)
        XCTAssertGreaterThan(rows.count, 1)
        for row in rows { XCTAssertEqual((row.notes.lowerBound - 1) % 8, 0, "a row started partway through a bar") }
        XCTAssertTrue(rows.allSatisfy { $0.size.width <= 330.5 }, "a row ran past the width")
    }

    func testATiedNoteIsBracketedUnderAnArcAndARestSaysItsLength() throws {
        let staff = PieceStaff.staff(of: notes([note(2, 7), note(2, 7), nil], lengths: [quarter, eighth, eighth],
                                               ties: [false, true, false]),
                                     spelling: .flats, metrics: metrics, width: 330)
        let row = try XCTUnwrap(staff.first?.rows.first)
        XCTAssertEqual(cells(row).map(\.text), ["7", "(7)"])
        XCTAssertEqual(row.marks.filter { if case .tie = $0 { true } else { false } }.count, 1)
        let captions = row.marks.compactMap {
            if case let .text(words, _, .caption(triplet: false)) = $0 { return words } else { return nil }
        }
        XCTAssertEqual(captions, ["½"])
    }

    /// A tied *(7)* is centred where its note falls, its brackets either side, as a lone *7* is: centred on
    /// its left edge instead, its fret sat a character late and the bar's quarters read uneven.
    func testATiedNoteSitsWhereItFallsAndOpensABarClearOfItsLine() throws {
        let staff = PieceStaff.staff(of: notes([note(2, 7), note(2, 7), note(2, 5), note(2, 7), note(2, 7)],
                                               lengths: [quarter, quarter, quarter, quarter, quarter],
                                               ties: [false, true, false, false, true]),
                                     spelling: .flats, metrics: metrics, width: 600)
        let row = try XCTUnwrap(staff.first?.rows.first)
        let centres = cells(row).map(\.x)
        XCTAssertEqual(centres.count, 5)
        XCTAssertEqual(centres[1] - centres[0], centres[2] - centres[1], accuracy: 0.01)
        XCTAssertEqual(centres[2] - centres[1], centres[3] - centres[2], accuracy: 0.01)
        // The fifth note opens bar 2 tied: its *(* clears the bar line.
        let bars = row.marks.compactMap { if case let .line(from, _, .bar) = $0 { return from.x } else { return nil } }
        let line = try XCTUnwrap(bars.filter { $0 < centres[4] }.max())
        XCTAssertGreaterThan(centres[4] - 1.5 * metrics.characterWidth, line)
    }

    func testNoTimeSignatureNoStaff() {
        let none = PieceNotes(labels: [note(2, 5)], openMidi: guitar, lengths: [eighth], ties: [false])
        XCTAssertTrue(PieceStaff.staff(of: none, spelling: .flats, metrics: metrics, width: 330).isEmpty)
        XCTAssertNil(none.rhythm)
    }

    func testTheLineOverTheTabSaysItsMeterAndRests() {
        let line = PieceStaff.meta(of: notes([note(2, 5), nil, note(2, 7)], lengths: [quarter, eighth, eighth]))
        XCTAssertEqual(line, "2 notes, 1 rest · 4/4 · Guitar · Standard")
    }

    // MARK: - The export

    func testATabWithRhythmCarriesItsStaffForThePDFAndItsBarsInTheText() throws {
        let labels: [PieceLabel?] = Array(repeating: note(2, 5), count: 6)
        let notes = notes(labels, lengths: [quarter, quarter, quarter, quarter, eighth, eighth])
        let document = TabDocument.written(title: "Riff", notes: notes, spelling: .flats)
        XCTAssertEqual(document.staff?.footer, "Written in Red Moon, in 4/4.")
        XCTAssertTrue(document.footer.contains("plain text can't show how long"))
        let gString = try XCTUnwrap(document.blocks.first?.lines.first { $0.text.hasPrefix("G") }?.text)
        XCTAssertEqual(gString.filter { $0 == "|" }.count, 3, "the text's bar lines aren't the lengths': \(gString)")
        let plain = TabDocument.written(title: "Riff", notes: PieceNotes(labels: labels, openMidi: guitar),
                                        spelling: .flats)
        XCTAssertNil(plain.staff)
    }
}
