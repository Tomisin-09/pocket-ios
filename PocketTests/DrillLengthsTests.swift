import XCTest
@testable import Pocket

/// A length per note and ties in Draw your own (ADR 0341): how a drill stores and plays them, how the draft
/// writes them, and what the row draws for them.
final class DrillLengthsTests: XCTestCase {

    private func note(_ string: Int, _ fret: Int) -> PieceLabel {
        .fretted([FrettedNote(string: string, fret: fret)], into: nil)
    }

    private let quarter = NoteLength.quarter.twelfths
    private let eighth = NoteLength.eighth.twelfths
    private let triplet = NoteLength.triplet.twelfths
    private let sixteenth = NoteLength.sixteenth.twelfths

    /// ♩ ♪ ♪ on the G string: two beats.
    private var quarterTwoEighths: FretboardDrill {
        FretboardDrill(notesPerBeat: 2, notes: [FretNote(string: 2, fret: 5), FretNote(string: 2, fret: 7),
                                                FretNote(string: 2, fret: 9)],
                       lengths: [quarter, eighth, eighth])
    }

    private func json(_ value: some Encodable) throws -> [String: Any] {
        let data = try JSONEncoder().encode(value)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    // MARK: - Stored (D5)

    func testAnEvenRunIsWrittenWithoutLengths() throws {
        let even = FretboardDrill(notesPerBeat: 2, notes: [FretNote(string: 2, fret: 5), nil],
                                  lengths: [eighth, eighth])
        XCTAssertNil(even.lengths, "a run that's even after all is stored as before")
        XCTAssertNil(try json(even)["lengths"], "an even run's payload gained a key")
        XCTAssertEqual(try json(quarterTwoEighths)["lengths"] as? [Int], [12, 6, 6])
    }

    func testAPayloadFromBeforeLengthsReadsAsTheEvenGrid() throws {
        let old = #"{"version":1,"notesPerBeat":2,"notes":[{"string":2,"fret":5},null],"stringCount":6}"#
        let drill = try JSONDecoder().decode(FretboardDrill.self, from: Data(old.utf8))
        XCTAssertNil(drill.lengths)
        XCTAssertEqual(drill.slotLengths, [eighth, eighth])
        XCTAssertEqual(drill.lengthInBeats, 1)
    }

    func testLengthsThatDontFitTheNotesPlayEvenly() throws {
        let damaged = #"{"version":1,"notesPerBeat":2,"notes":[{"string":2,"fret":5},null],"stringCount":6,"#
            + #""lengths":[12]}"#
        let drill = try JSONDecoder().decode(FretboardDrill.self, from: Data(damaged.utf8))
        XCTAssertNil(drill.unevenLengths, "a list one short of the notes was played by")
        XCTAssertEqual(drill.activeNoteIndex(atBeat: 0.5), 1)
    }

    func testATieIsWrittenOnlyWhenTrue() throws {
        var held = FretNote(string: 2, fret: 5)
        XCTAssertNil(try json(held)["tied"])
        held.tied = true
        XCTAssertEqual(try json(held)["tied"] as? Bool, true)
    }

    // MARK: - Played by its lengths

    func testARunIsAsLongAsItsLengths() {
        XCTAssertEqual(quarterTwoEighths.lengthInBeats, 2)
    }

    func testTheWalkFollowsTheLengths() {
        let drill = quarterTwoEighths
        XCTAssertEqual(drill.activeNoteIndex(atBeat: 0), 0)
        XCTAssertEqual(drill.activeNoteIndex(atBeat: 0.99), 0, "the quarter is still sounding")
        XCTAssertEqual(drill.activeNoteIndex(atBeat: 1), 1)
        XCTAssertEqual(drill.activeNoteIndex(atBeat: 1.5), 2)
        XCTAssertEqual(drill.activeNoteIndex(atBeat: 2), 0, "the run wraps after two beats")
        XCTAssertNil(drill.activeNoteIndex(atBeat: -0.5), "nothing lit in the count-in")
        XCTAssertEqual(drill.beatOffset(ofNote: 2), 1.5)
        XCTAssertEqual(drill.beatOffset(ofNote: 4), 3, "the second pass's second note")
    }

    func testAnEvenRunWalksAsItAlwaysHas() {
        let even = FretboardDrill(notesPerBeat: 2, notes: [FretNote(string: 2, fret: 5), nil, nil])
        XCTAssertEqual(even.activeNoteIndex(atBeat: 1.2), 2)
        XCTAssertEqual(even.lengthInBeats, 1.5)
    }

    // MARK: - Whole bars (D7)

    func testFinishingRestsCompleteTheBeatThenWholeBeats() {
        XCTAssertEqual(FretboardDrill.finishingRests(total: 42, bar: 48), [6])
        XCTAssertEqual(FretboardDrill.finishingRests(total: 7, bar: 48), [5, 12, 12, 12],
                       "a sixteenth and a triplet leave five twelfths of the beat")
        XCTAssertEqual(FretboardDrill.finishingRests(total: 48, bar: 48), [])
        XCTAssertEqual(FretboardDrill.finishingRests(total: 0, bar: 48), [12, 12, 12, 12], "one bar at least")
    }

    func testARunWithLengthsIsStoredInWholeBarsAndReadsBackAsWritten() {
        let content = DrillContent(labels: [note(2, 5), note(2, 7), note(2, 9)],
                                   lengths: [quarter, eighth, eighth], ties: nil)
        let drill = FretboardDrill.emptyBar(beatsPerBar: 4).drawn(content, legato: false, beatsPerBar: 4)
        XCTAssertEqual(drill.lengthInBeats, 4, "two beats of notes finished to a 4/4 bar")
        XCTAssertEqual(drill.notesPerBeat, 2, "counted in the fastest note, the eighth")
        let read = DrillContent(drill: drill, legato: false, beatsPerBar: 4)
        XCTAssertEqual(read, content, "opening the drill changed what was written")
        XCTAssertEqual(drill.drawn(read, legato: false, beatsPerBar: 4), drill, "writing it back changed it")
    }

    func testANewMeterKeepsTheNotesAndTheirLengths() {
        let content = DrillContent(labels: [note(2, 5), note(2, 7), note(2, 9)],
                                   lengths: [quarter, eighth, eighth], ties: nil)
        let drill = FretboardDrill.emptyBar(beatsPerBar: 4).drawn(content, legato: false, beatsPerBar: 4)
        let threeFour = drill.rebarred(from: 4, to: 3)
        XCTAssertEqual(threeFour.lengthInBeats, 3)
        XCTAssertEqual(DrillContent(drill: threeFour, legato: false, beatsPerBar: 3), content)
    }

    // MARK: - The draft (D1)

    func testANotePlacedAtThePlusTakesTheLengthInHand() {
        var draft = DrillDraft(content: DrillContent(notesPerBeat: 2))
        draft.adding(length: quarter) { $0.place(string: 2, fret: 5) }
        draft.adding(length: eighth) { $0.place(string: 2, fret: 7) }
        draft.adding(length: eighth) { $0.rest() }
        XCTAssertEqual(draft.content.lengths, [quarter, eighth, eighth])
    }

    func testAPickedNoteChangedWhereItIsKeepsItsLength() {
        var draft = DrillDraft(content: DrillContent(labels: [note(2, 5), note(2, 7)],
                                                     lengths: [quarter, eighth], ties: nil))
        draft.pick(0)
        draft.adding(length: sixteenth) { $0.place(string: 3, fret: 5) }
        XCTAssertEqual(draft.content.labels.first, note(3, 5))
        XCTAssertEqual(draft.content.lengths, [quarter, eighth], "re-placing a note gave it the length in hand")
    }

    func testLengthChangesThePickedSlotAlone() {
        var draft = DrillDraft(content: DrillContent(labels: [note(2, 5), note(2, 7)], notesPerBeat: 2))
        draft.pick(1)
        draft.setLength(sixteenth, at: 1)
        XCTAssertEqual(draft.content.lengths, [eighth, sixteenth])
        XCTAssertEqual(draft.shownLength(inHand: quarter), sixteenth, "the control shows the picked note's")
        draft.pickEnd()
        XCTAssertEqual(draft.shownLength(inHand: quarter), quarter, "the + shows the one in hand")
    }

    func testAllNotesKeepsTheNotesAtOneLength() {
        var draft = DrillDraft(content: DrillContent(labels: [note(2, 5), nil, note(2, 7)],
                                                     lengths: [quarter, eighth, sixteenth], ties: nil))
        draft.setAllLengths(triplet)
        XCTAssertEqual(draft.content.labels, [note(2, 5), nil, note(2, 7)])
        XCTAssertEqual(draft.content.lengths, [triplet, triplet, triplet])
        XCTAssertEqual(draft.content.notesPerBeat, 3)
    }

    func testTheTempoIsCountedInTheFastestNoteNotARest() {
        let content = DrillContent(labels: [note(2, 5), note(2, 7), nil],
                                   lengths: [quarter, eighth, sixteenth], ties: nil)
        XCTAssertEqual(content.notesPerBeat, 2, "a sixteenth rest moved the rate")
        let withSixteenth = DrillContent(labels: [note(2, 5), note(2, 7)], lengths: [quarter, sixteenth], ties: nil)
        XCTAssertEqual(withSixteenth.notesPerBeat, 4)
    }

    func testUndoLandsOnTheNoteWhoseLengthChanged() {
        let before = DrillStep(content: DrillContent(labels: [note(2, 5), note(2, 7)], notesPerBeat: 2), active: 2)
        var changed = before
        changed.content.lengths[0] = quarter
        XCTAssertEqual(before.landing(from: changed), 0)
    }

    // MARK: - Ties (D4)

    func testTieAtThePlusHoldsTheNoteBeforeOn() {
        var draft = DrillDraft(content: DrillContent(labels: [note(4, 3)], notesPerBeat: 2))
        XCTAssertTrue(draft.canTie)
        draft.tie(length: quarter)
        XCTAssertEqual(draft.content.labels, [note(4, 3), note(4, 3)])
        XCTAssertEqual(draft.content.ties, [false, true])
        XCTAssertEqual(draft.content.lengths, [eighth, quarter], "held on for the length in hand")
        XCTAssertEqual(draft.slot, 2, "the + moves on past it")
    }

    func testTieOnAPickedNoteNeedsTheSameStringAndFret() {
        var draft = DrillDraft(content: DrillContent(labels: [note(4, 3), note(4, 3), note(4, 5)]))
        draft.pick(2)
        XCTAssertFalse(draft.canTie, "a tie offered to another fret")
        draft.pick(1)
        draft.tie(length: quarter)
        XCTAssertEqual(draft.content.ties, [false, true, false])
        XCTAssertTrue(draft.isTied)
        XCTAssertEqual(draft.selected, 1, "the strip moved off the note tied")
        draft.tie(length: quarter)
        XCTAssertEqual(draft.content.ties, [false, false, false], "a second tap didn't untie it")
    }

    func testThereIsNothingToTieOnTheFirstNoteOrAfterARest() {
        var draft = DrillDraft(content: DrillContent(labels: [note(4, 3), nil]))
        XCTAssertFalse(draft.canTie, "the + after a rest offered a tie")
        draft.pick(0)
        XCTAssertFalse(draft.canTie, "the first note offered a tie")
    }

    func testATieGoesWhenTheNoteBeforeMoves() {
        var draft = DrillDraft(content: DrillContent(labels: [note(4, 3), note(4, 3)], lengths: nil,
                                                     ties: [false, true]))
        draft.pick(0)
        draft.place(string: 4, fret: 5)
        XCTAssertEqual(draft.content.ties, [false, false], "a note tied to another fret")
    }

    func testTakingOutTheNoteBeforeATieDropsIt() {
        var draft = DrillDraft(content: DrillContent(labels: [note(4, 3), note(4, 3), note(4, 3)], lengths: nil,
                                                     ties: [false, false, true]))
        draft.takeOut(1)
        XCTAssertEqual(draft.content.ties, [false, false])
    }

    func testATieIsStoredOnTheNoteAndReadBack() {
        let content = DrillContent(labels: [note(4, 3), note(4, 3)], lengths: [quarter, eighth],
                                   ties: [false, true])
        let drill = FretboardDrill.emptyBar(beatsPerBar: 4).drawn(content, legato: true, beatsPerBar: 4)
        XCTAssertEqual(drill.notes[1]?.tied, true)
        XCTAssertNil(drill.notes[0]?.tied)
        XCTAssertNil(drill.notes[1]?.technique, "Legato joined a held note")
        XCTAssertEqual(DrillContent(drill: drill, legato: true, beatsPerBar: 4), content)
    }

    // MARK: - The row (D2, D3)

    /// The last bar of the *2b 3+2+1* tab: ♩ ♪♪ ♪♪ ♩, after a bar of eighths.
    private var pivotBars: DrillRowRhythm {
        DrillRowRhythm(lengths: Array(repeating: eighth, count: 8) + [quarter, eighth, eighth, eighth, eighth, quarter],
                       isNote: Array(repeating: true, count: 14), beatsPerBar: 4)
    }

    func testBarLinesFallWhereTheLengthsAddUp() {
        let rhythm = pivotBars
        let lines = (0...14).filter(rhythm.barLine(before:))
        XCTAssertEqual(lines, [8, 14], "after eight eighths, and at the end")
        XCTAssertEqual(rhythm.shortOfBar, 0)
    }

    func testEighthsInOneBeatShareABeamAndAQuarterHasNone() {
        let rhythm = pivotBars
        XCTAssertTrue(rhythm.beamed(0), "two eighths in beat 1")
        XCTAssertFalse(rhythm.beamed(1), "a beam ran across the beat")
        XCTAssertFalse(rhythm.beamed(8), "the quarter was beamed")
        XCTAssertFalse(rhythm.flagged(8))
        XCTAssertTrue(rhythm.stemmed(8))
    }

    func testARestBreaksABeamAndALoneEighthTakesAFlag() {
        let rhythm = DrillRowRhythm(lengths: [eighth, eighth], isNote: [true, false], beatsPerBar: 4)
        XCTAssertFalse(rhythm.beamed(0))
        XCTAssertTrue(rhythm.flagged(0))
        XCTAssertFalse(rhythm.stemmed(1), "a rest has a stem")
    }

    func testSixteenthsTakeASecondBeamAndATripletItsThree() {
        let sixteenths = DrillRowRhythm(lengths: [sixteenth, sixteenth, eighth], isNote: [true, true, true],
                                        beatsPerBar: 4)
        XCTAssertTrue(sixteenths.doubleBeamed(0))
        XCTAssertTrue(sixteenths.beamed(1))
        XCTAssertFalse(sixteenths.doubleBeamed(1), "the eighth took a second beam")
        let triplets = DrillRowRhythm(lengths: [triplet, triplet, triplet], isNote: [true, true, true], beatsPerBar: 4)
        XCTAssertEqual((0..<3).filter(triplets.tripletMark), [1], "the 3 isn't under the middle triplet")
    }

    func testTheHeaderSaysHowShortTheLastBarIs() {
        let rhythm = DrillRowRhythm(lengths: [quarter, quarter, quarter, eighth], isNote: [true, true, true, true],
                                    beatsPerBar: 4)
        XCTAssertEqual(rhythm.shortOfBar, 6)
        XCTAssertEqual(DrillRowRhythm.beats(6), "½ beat")
        XCTAssertEqual(DrillRowRhythm.beats(12), "1 beat")
        XCTAssertEqual(DrillRowRhythm.beats(21), "1¾ beats")
        XCTAssertEqual(DrillRowRhythm.beats(5), "5/12 beat")
        XCTAssertEqual(DrillRowRhythm.number(4), "⅓")
    }
}
