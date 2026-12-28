import XCTest
@testable import Pocket

/// What Draw your own's shut *Techniques* row says (ADR 0340): the techniques on the note they go on, in the
/// order the controls run, or that it has none, naming the note just placed while the + is lit, or asking for
/// a note where there's none to mark.
final class NeckTechniquesTests: XCTestCase {

    private func note(_ string: Int, _ fret: Int, bend: Int = 0, preBent: Bool = false, releases: Bool = false,
                      vibrato: Bool = false) -> FrettedNote {
        var note = FrettedNote(string: string, fret: fret, bend: bend)
        note.preBent = preBent
        note.releases = releases
        note.vibrato = vibrato
        return note
    }

    private func label(_ note: FrettedNote, into join: Join? = nil) -> PieceLabel {
        .fretted([note], into: join)
    }

    private func summary(_ labels: [PieceLabel?], _ cursor: NeckCursor) -> [String] {
        NeckTechniques.summary(labels: labels, cursor: cursor)
    }

    // MARK: - What's on the note

    func testAPlainNoteInHandHasNone() {
        XCTAssertEqual(summary([label(note(2, 5))], NeckCursor(active: 0)), ["None on this note"])
    }

    func testTheNoteJustPlacedIsNamedWhileThePlusIsLit() {
        // The + at 1, the marks still on note 1 (index 0), which "this note" would misread as the +.
        let cursor = NeckCursor(active: 1, placedNote: 0)
        XCTAssertEqual(summary([label(note(2, 5)), nil], cursor), ["None on note 1"])
    }

    func testWithNoNoteToMarkItAsksForOne() {
        XCTAssertEqual(summary([nil], NeckCursor(active: 0)), ["Place a note first"], "the empty +")
        XCTAssertEqual(summary([label(note(2, 5)), nil, nil], NeckCursor(active: 1)), ["Place a note first"],
                       "a rest picked")
    }

    func testAHammerOnIsNamedByWhichWayItMoves() {
        let labels: [PieceLabel?] = [label(note(2, 5)), label(note(2, 7), into: .legato)]
        XCTAssertEqual(summary(labels, NeckCursor(active: 1)), ["Hammer-on"])
        let down: [PieceLabel?] = [label(note(2, 7)), label(note(2, 5), into: .legato)]
        XCTAssertEqual(summary(down, NeckCursor(active: 1)), ["Pull-off"])
    }

    func testASlide() {
        let labels: [PieceLabel?] = [label(note(2, 5)), label(note(2, 9), into: .slide)]
        XCTAssertEqual(summary(labels, NeckCursor(active: 1)), ["Slide"])
    }

    func testEveryTechniqueInTheOrderTheControlsRun() {
        let labels: [PieceLabel?] = [
            label(note(2, 5)),
            label(note(2, 7, bend: 2, preBent: true, releases: true, vibrato: true), into: .legato)
        ]
        XCTAssertEqual(NeckTechniques.parts(labels: labels, cursor: NeckCursor(active: 1)),
                       ["Hammer-on", "Whole bend", "Pre-bend", "Release", "Vibrato"])
    }

    /// A slide off is the whole chord's, so it's said whichever note is ringed (ADR 0420 D4).
    func testAQuarterBendAndASlideOffAreSaid() {
        let curled = FrettedNote(string: 2, fret: 7, quarterBend: true, vibrato: true, slideOff: .downward)
        XCTAssertEqual(summary([label(curled)], NeckCursor(active: 0)), ["¼ bend", "Vibrato", "Slide off"])
        let chord: [PieceLabel?] = [.fretted([FrettedNote(string: 5, fret: 0),
                                              FrettedNote(string: 2, fret: 7, slideOff: .upward)], into: nil)]
        XCTAssertEqual(summary(chord, NeckCursor(active: 0, ringed: 5)), ["Slide off"], "the open string is ringed")
    }

    func testVibratoAlone() {
        XCTAssertEqual(summary([label(note(1, 8, vibrato: true))], NeckCursor(active: 0)), ["Vibrato"])
    }

    func testEachBendSaysItsSize() {
        XCTAssertEqual(FrettedNote.BendSize.allCases.map(NeckTechniques.bendWords),
                       ["", "¼ bend", "½ bend", "Whole bend", "1½ bend"])
    }

    /// A pre-bend or a release left on a note whose bend went back to None isn't on it any more, so the row
    /// doesn't say it is.
    func testABendShapeWithNoBendIsNotSaid() {
        let labels: [PieceLabel?] = [label(note(2, 5, preBent: true, releases: true))]
        XCTAssertEqual(summary(labels, NeckCursor(active: 0)), ["None on this note"])
    }

    // MARK: - Through Draw your own's draft

    /// The row as Draw your own feeds it: two taps on one string, then vibrato on the second, then a Legato
    /// drill read in, whose worked-out hammer-on shows before any is drawn.
    func testTheDraftsNoteJustPlacedAndALegatoDrillsJoin() {
        var draft = DrillDraft(content: DrillContent(notesPerBeat: 2))
        draft.place(string: 2, fret: 5)
        draft.place(string: 2, fret: 7)
        XCTAssertEqual(NeckTechniques.summary(labels: draft.editorLabels, cursor: draft.cursor), ["None on note 2"])

        let marked = NeckEditing.mark({ $0.vibrato = true }, labels: draft.editorLabels, cursor: draft.cursor)
        draft.write(editorLabels: marked)
        XCTAssertEqual(NeckTechniques.summary(labels: draft.editorLabels, cursor: draft.cursor), ["Vibrato"])

        let drill = FretboardDrill(notesPerBeat: 2, notes: [FretNote(string: 2, fret: 5), FretNote(string: 2, fret: 7)])
        var legato = DrillDraft(content: DrillContent(drill: drill, legato: true, beatsPerBar: 4))
        legato.pick(1)
        XCTAssertEqual(NeckTechniques.summary(labels: legato.editorLabels, cursor: legato.cursor), ["Hammer-on"])
    }
}
