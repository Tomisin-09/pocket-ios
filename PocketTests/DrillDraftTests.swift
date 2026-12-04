import XCTest
@testable import Pocket

/// Draw your own on the shared neck (ADR 0336 D1–D5): the row's + and *Rest*, a new subdivision keeping the
/// notes, and a drill read in and written back, its padding, its joins and Legato's automatic ones.
final class DrillDraftTests: XCTestCase {

    private func note(_ string: Int, _ fret: Int, into join: Join? = nil) -> PieceLabel {
        .fretted([FrettedNote(string: string, fret: fret)], into: join)
    }

    private func fret(_ string: Int, _ fret: Int, _ technique: FretTechnique? = nil) -> FretNote {
        FretNote(string: string, fret: fret, technique: technique)
    }

    // MARK: - The row (D1, D2)

    func testATapOnTheNeckWritesANoteAtThePlusAndMovesOn() {
        var draft = DrillDraft(content: DrillContent(notesPerBeat: 2))
        draft.place(string: 5, fret: 3)
        draft.place(string: 5, fret: 5)
        XCTAssertEqual(draft.content.labels, [note(5, 3), note(5, 5)])
        XCTAssertEqual(draft.slot, 2, "the + moves on past each note")
        XCTAssertNil(draft.selected)
    }

    func testThePlusHasNoCap() {
        var draft = DrillDraft(content: DrillContent(notesPerBeat: 1))
        for index in 0..<40 { draft.place(string: index % 6, fret: 3 + index % 5) }
        XCTAssertEqual(draft.count, 40, "8 bars of quarters held 32; the row holds the 40 of Formation 4")
    }

    func testRestAtThePlusWritesARestAndMovesOn() {
        var draft = DrillDraft(content: DrillContent(labels: [note(5, 3)], notesPerBeat: 2))
        draft.rest()
        draft.place(string: 5, fret: 5)
        XCTAssertEqual(draft.content.labels, [note(5, 3), nil, note(5, 5)])
    }

    func testRestOverAPickedNoteReplacesItAndMovesToTheNext() {
        var draft = DrillDraft(content: DrillContent(labels: [note(5, 3), note(5, 5), note(4, 3)]))
        draft.pick(1)
        draft.rest()
        XCTAssertEqual(draft.content.labels, [note(5, 3), nil, note(4, 3)])
        XCTAssertEqual(draft.selected, 2)
    }

    func testATapOnAPickedRestPutsANoteThere() {
        var draft = DrillDraft(content: DrillContent(labels: [note(5, 3), nil, note(4, 3)]))
        draft.pick(1)
        draft.place(string: 5, fret: 5)
        XCTAssertEqual(draft.content.labels, [note(5, 3), note(5, 5), note(4, 3)])
    }

    func testInsertBeforeAndTakeOut() {
        var draft = DrillDraft(content: DrillContent(labels: [note(5, 3), note(4, 3)]))
        draft.insertBefore(1)
        draft.place(string: 5, fret: 5)
        XCTAssertEqual(draft.content.labels, [note(5, 3), note(5, 5), note(4, 3)])
        draft.takeOut(0)
        XCTAssertEqual(draft.content.labels, [note(5, 5), note(4, 3)])
    }

    func testTakingANoteOutDropsTheJoinIntoTheNext() {
        var draft = DrillDraft(content: DrillContent(labels: [note(5, 3), note(5, 5), note(5, 7, into: .legato)]))
        draft.takeOut(1)
        XCTAssertEqual(draft.content.labels, [note(5, 3), note(5, 7)],
                       "note 3 now follows note 1, so its hammer-on from note 2 goes")
    }

    func testASlotHoldsOneNoteWithNoMutesOrLeadIn() {
        var lead = FrettedNote(string: 5, fret: 5)
        lead.leadIn = LeadIn(from: .fret(3), join: .legato)
        let content = DrillContent(labels: [
            .fretted([FrettedNote(string: 5, fret: 3), FrettedNote(string: 4, fret: 5)], into: nil),
            .fretted([lead], into: nil),
            .muted(strings: [2]),
            .pitchClass(4)
        ])
        XCTAssertEqual(content.labels, [note(5, 3), note(5, 5), nil, nil])
    }

    // MARK: - The subdivision keeps the notes (D4)

    func testANewSubdivisionKeepsEveryNoteInOrder() {
        var draft = DrillDraft(content: DrillContent(labels: [note(5, 3), nil, note(5, 5), note(4, 3)],
                                                     notesPerBeat: 2))
        draft.pick(2)
        draft.setNotesPerBeat(1)
        XCTAssertEqual(draft.content.labels, [note(5, 3), nil, note(5, 5), note(4, 3)],
                       "coarser drops nothing")
        XCTAssertEqual(draft.content.notesPerBeat, 1)
        XCTAssertEqual(draft.selected, 2, "where the writer is stays put")
        draft.setNotesPerBeat(4)
        XCTAssertEqual(draft.content.labels.count, 4, "finer adds no rests")
    }

    func testUndoBringsTheSubdivisionBack() {
        var draft = DrillDraft(content: DrillContent(labels: [note(5, 3)], notesPerBeat: 2))
        let before = draft.step
        draft.setNotesPerBeat(3)
        var history = EditHistory<DrillStep>()
        history.record(before, now: draft.step)
        if let back = history.undo(from: draft.step) { draft.restore(back) }
        XCTAssertEqual(draft.content.notesPerBeat, 2)
    }

    // MARK: - Reading a drill in (D3, D5)

    func testOpeningTrimsTheLastBarsPadding() {
        let drill = FretboardDrill(notesPerBeat: 2, notes: [fret(5, 3), fret(5, 5), fret(4, 3), nil,
                                                            nil, nil, nil, nil])
        let content = DrillContent(drill: drill, legato: false, beatsPerBar: 4)
        XCTAssertEqual(content.labels, [note(5, 3), note(5, 5), note(4, 3)], "the + sits after the last note")
    }

    func testASilentBarAtTheEndStays() {
        var notes: [FretNote?] = [fret(5, 3), fret(5, 5)]
        notes += Array(repeating: nil, count: 14)
        let content = DrillContent(drill: FretboardDrill(notesPerBeat: 2, notes: notes), legato: false,
                                   beatsPerBar: 4)
        XCTAssertEqual(content.count, 9, "bar 1 whole, and one slot of bar 2, so bar 2 is written back")
        let back = FretboardDrill(notesPerBeat: 2, notes: notes).drawn(content, legato: false, beatsPerBar: 4)
        XCTAssertEqual(back.notes, notes, "opening never changes what plays")
    }

    func testADrillWithNoNotesOpensEmptyAndSavesOneEmptyBar() {
        let blank = FretboardDrill.emptyBar(beatsPerBar: 4, notesPerBeat: 2, bars: 2)
        let content = DrillContent(drill: blank, legato: false, beatsPerBar: 4)
        XCTAssertEqual(content.labels, [])
        XCTAssertEqual(blank.drawn(content, legato: false, beatsPerBar: 4).notes.count, 8)
    }

    func testStoredJoinsReadAsIntoIt() {
        let drill = FretboardDrill(notesPerBeat: 1, notes: [fret(5, 3), fret(5, 5, .hammerOn), fret(5, 3, .pullOff),
                                                            fret(5, 5, .slide)])
        let content = DrillContent(drill: drill, legato: false, beatsPerBar: 4)
        XCTAssertEqual(content.labels, [note(5, 3), note(5, 5, into: .legato), note(5, 3, into: .legato),
                                        note(5, 5, into: .slide)])
    }

    func testLegatosAutomaticJoinsShowAsTheStartingPoint() {
        let drill = FretboardDrill(notesPerBeat: 1, notes: [fret(5, 3), fret(5, 5), fret(4, 3), fret(4, 5, .pick)])
        let content = DrillContent(drill: drill, legato: true, beatsPerBar: 4)
        XCTAssertEqual(content.labels, [note(5, 3), note(5, 5, into: .legato), note(4, 3), note(4, 5)],
                       "a note picked on purpose stays picked")
    }

    // MARK: - Writing it back (D3, D5)

    func testWritingBackPadsToWholeBarsAndKeepsTheDrillsOwnFields() {
        let base = FretboardDrill(notesPerBeat: 2, notes: [], stringCount: 6, rootPitchClass: 7,
                                  openMidi: [64, 59, 55, 50, 45, 40])
        let content = DrillContent(labels: Array(repeating: note(5, 3), count: 12), notesPerBeat: 2)
        let drawn = base.drawn(content, legato: false, beatsPerBar: 4)
        XCTAssertEqual(drawn.notes.count, 16, "12 eighths are a bar and a half; the second bar is finished")
        XCTAssertEqual(drawn.notes.suffix(4), [nil, nil, nil, nil])
        XCTAssertEqual(drawn.rootPitchClass, 7)
    }

    func testADrawnJoinIsWorkedOutFromTheFrets() {
        let content = DrillContent(labels: [note(5, 5), note(5, 3, into: .legato), note(5, 7, into: .slide)])
        XCTAssertEqual(content.notes(legato: false), [fret(5, 5), fret(5, 3, .pullOff), fret(5, 7, .slide)])
    }

    func testInLegatoAnAutomaticJoinIsLeftToTheRuleAndAPickedOneIsStored() {
        let content = DrillContent(labels: [note(5, 3), note(5, 5, into: .legato), note(5, 7),
                                            note(5, 8, into: .slide)])
        XCTAssertEqual(content.notes(legato: true),
                       [fret(5, 3), fret(5, 5), fret(5, 7, .pick), fret(5, 8, .slide)])
        XCTAssertEqual(content.notes(legato: false),
                       [fret(5, 3), fret(5, 5, .hammerOn), fret(5, 7), fret(5, 8, .slide)])
    }

    // MARK: - Bend and vibrato (D6)

    private func bentSeven(releases: Bool = false, vibrato: Bool = false) -> FrettedNote {
        var note = FrettedNote(string: 2, fret: 7)
        note.bend = 2
        note.releases = releases
        note.vibrato = vibrato
        return note
    }

    func testABendAndVibratoComeInAndGoBackOutWithTheJoin() {
        let marks = bentSeven(releases: true, vibrato: true)
        let drill = FretboardDrill(notesPerBeat: 1, notes: [fret(2, 5), FretNote(string: 2, fret: 7, technique: .slide)
            .marked(like: marks), nil, nil])
        let content = DrillContent(drill: drill, legato: false, beatsPerBar: 4)
        XCTAssertEqual(content.labels, [note(2, 5), .fretted([marks], into: .slide)])
        XCTAssertEqual(drill.drawn(content, legato: false, beatsPerBar: 4), drill, "opening still changes nothing")
    }

    func testAMarkedNoteWritesItsKeysAndAPlainOneNone() {
        let content = DrillContent(labels: [.fretted([bentSeven()], into: nil), note(2, 9)])
        XCTAssertEqual(content.notes(legato: false),
                       [FretNote(string: 2, fret: 7).marked(like: bentSeven()), fret(2, 9)])
        XCTAssertEqual(content.notes(legato: false)[0]?.bend, 2)
        XCTAssertNil(content.notes(legato: false)[1]?.bend)
    }

    func testAReleaseJoinHasNowhereToGoInADrill() {
        XCTAssertTrue(NeckEditorParts.drawing.bends, "Bend and Vibrato are offered")
        XCTAssertFalse(NeckEditorParts.drawing.releaseJoins, "a release join has no field in a FretNote")
        let content = DrillContent(labels: [.fretted([bentSeven()], into: nil), note(2, 7, into: .release)])
        XCTAssertEqual(content.notes(legato: false)[1], fret(2, 7), "written as a plain note, never a new technique")
    }

    func testARestBeforeANoteIsCalledARest() {
        XCTAssertEqual(NeckEditorVoice.drawing.emptyBefore, "is a rest")
        XCTAssertEqual(NeckEditorVoice.naming.emptyBefore, "isn’t named yet", "Name the notes says what it always said")
        XCTAssertEqual(NeckEditorVoice.writing.emptyBefore, NeckEditorVoice.naming.emptyBefore)
    }

    func testAChipWritesTheMarksAsTabDoes() {
        XCTAssertEqual(FretboardDrillEditor.chipMarks(bentSeven()), "b9")
        XCTAssertEqual(FretboardDrillEditor.chipMarks(bentSeven(releases: true, vibrato: true)), "b9r~")
        var preBent = bentSeven()
        preBent.preBent = true
        XCTAssertEqual(FretboardDrillEditor.chipMarks(preBent), "pb9")
        XCTAssertEqual(FretboardDrillEditor.chipMarks(FrettedNote(string: 2, fret: 7)), "")
    }

    func testALegatoDrillRoundTripsUnchanged() {
        let drill = FretboardDrill(notesPerBeat: 1, notes: [fret(5, 3), fret(5, 5), fret(5, 7, .pick), fret(4, 3)])
        let content = DrillContent(drill: drill, legato: true, beatsPerBar: 4)
        XCTAssertEqual(drill.drawn(content, legato: true, beatsPerBar: 4), drill)
        XCTAssertEqual(drill.drawn(content, legato: true, beatsPerBar: 4).withLegatoJoins().notes,
                       [fret(5, 3), fret(5, 5, .hammerOn), fret(5, 7, .pick), fret(4, 3)])
    }
}
