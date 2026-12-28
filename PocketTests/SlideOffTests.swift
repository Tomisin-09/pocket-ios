import XCTest
@testable import Pocket

/// **Sliding off the end of a note** (ADR 0420 D4, D5): down or up the neck to no fret in particular. The hand takes
/// the whole shape, an open string has no finger on it, and the note after it has no fret to come from.
final class SlideOffTests: XCTestCase {

    private let guitar = Instrument.guitar.standardTuning.engineOpenMidi   // [64, 59, 55, 50, 45, 40]
    private let off = FrettedNote(string: 2, fret: 7, slideOff: .downward)

    private func note(_ string: Int, _ fret: Int, _ slideOff: SlideOff? = nil) -> FrettedNote {
        FrettedNote(string: string, fret: fret, slideOff: slideOff)
    }

    private func placed(_ notes: FrettedNote..., into: Join? = nil) -> PieceLabel { .fretted(notes, into: into) }

    private func json(_ value: some Encodable) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try XCTUnwrap(String(bytes: encoder.encode(value), encoding: .utf8))
    }

    // MARK: - The hand takes the shape

    func testAChordSlidesOffOnEveryStringWithAFinger() {
        let chord = placed(note(5, 0), note(2, 7), note(1, 8))
        for ringed in [5, 2, 1] {
            let cursor = NeckCursor(active: 0, ringed: ringed, chordsOn: true)
            let down = NeckEditing.slideOff(.downward, labels: [chord], cursor: cursor)
            XCTAssertEqual(down, [placed(note(5, 0), note(2, 7, .downward), note(1, 8, .downward))],
                           "whichever note is ringed")
            XCTAssertEqual(NeckEditing.slideOff(labels: down, cursor: cursor), .downward)
            let upward = NeckEditing.slideOff(.upward, labels: down, cursor: cursor)
            XCTAssertEqual(NeckEditing.slideOff(labels: upward, cursor: cursor), .upward)
            XCTAssertEqual(NeckEditing.slideOff(nil, labels: upward, cursor: cursor), [chord])
        }
    }

    func testAnOpenStringHasNothingToSlide() {
        let cursor = NeckCursor(active: 0)
        XCTAssertEqual(NeckEditing.slideOff(.downward, labels: [placed(note(2, 0))], cursor: cursor),
                       [placed(note(2, 0))])
        XCTAssertEqual(NeckJoin.tidied([placed(note(2, 0, .downward))]), [placed(note(2, 0))],
                       "moved down onto the open string")
    }

    func testANoteAddedToTheChordGoesWithIt() {
        let added = NeckPlacement.tap(string: 1, fret: 8, on: placed(off), ringed: 2, chords: true)
        XCTAssertEqual(added.label, placed(off, note(1, 8, .downward)))
        let moved = NeckPlacement.tap(string: 2, fret: 9, on: placed(off), ringed: 2, chords: false)
        XCTAssertEqual(moved.label, placed(note(2, 9, .downward)), "and a note moved keeps it, as it keeps a bend")
    }

    // MARK: - Tab

    func testItIsTheLastMarkInTheCell() {
        XCTAssertEqual(TabLine.cell(off), "7\\")
        XCTAssertEqual(TabLine.cell(note(2, 7, .upward)), "7/")
        XCTAssertEqual(TabLine.cell(FrettedNote(string: 2, fret: 7, quarterBend: true, vibrato: true,
                                                slideOff: .downward)), "7b¼~\\")
        XCTAssertEqual(FretboardDrillEditor.chipMarks(FrettedNote(string: 2, fret: 7, bend: 2, vibrato: true,
                                                                  slideOff: .upward)), "b9~/")
    }

    func testTheDashesKeepItApartFromASlideToTheNextNote() throws {
        let tab = try XCTUnwrap(TabLine.render([placed(note(2, 9, .downward)), placed(note(2, 7))], openMidi: guitar))
        XCTAssertTrue(tab.contains("G|-9\\--7--|"), tab)
        let slid = try XCTUnwrap(TabLine.render([placed(note(2, 9)), placed(note(2, 7), into: .slide)],
                                                openMidi: guitar))
        XCTAssertTrue(slid.contains("G|-9\\7--|"), slid)
    }

    // MARK: - What comes next has nowhere to come from

    func testTheNextNoteCantBeJoinedToIt() {
        let labels: [PieceLabel?] = [placed(off), placed(note(2, 9), into: .legato)]
        XCTAssertEqual(NeckJoin.blocker(into: 1, of: labels), .previousSlidOff)
        XCTAssertEqual(NeckJoin.tidied(labels), [placed(off), placed(note(2, 9))])
    }

    func testABendThatSlidOffIsntLetDownOnTheNextNote() {
        let bent = FrettedNote(string: 2, fret: 7, bend: 2, slideOff: .downward)
        XCTAssertFalse(NeckJoin.releases(into: 1, of: [placed(bent), placed(note(2, 7))]))
        let released = NeckEditing.release(at: 1, of: [placed(bent), nil])
        XCTAssertEqual(released, [placed(FrettedNote(string: 2, fret: 7, bend: 2)), placed(note(2, 7), into: .release)],
                       "choosing Release says it was held, so it didn't slide off")
    }

    func testItIsntHeldOnByATie() {
        let labels: [PieceLabel?] = [placed(off), placed(note(2, 7))]
        XCTAssertFalse(TabContent.canTie(1, of: labels))
        XCTAssertFalse(DrillContent.canTie(1, of: labels))
        let onto: [PieceLabel?] = [placed(note(2, 7)), placed(off)]
        XCTAssertTrue(TabContent.canTie(1, of: onto), "a note held on can slide off at its end")
        XCTAssertTrue(DrillContent.canTie(1, of: onto))
    }

    /// At the + *Tie* writes the note before again, tied. After one that slid off it would only pick it twice.
    func testTieAtThePlusDoesNothingAfterIt() {
        XCTAssertTrue(DrillDraft(content: DrillContent(labels: [placed(note(2, 7))])).canTie)
        var drill = DrillDraft(content: DrillContent(labels: [placed(off)]))
        XCTAssertFalse(drill.canTie)
        drill.tie(length: 12)
        XCTAssertEqual(drill.content.labels, [placed(off)])

        XCTAssertTrue(TabDraft(content: TabContent(labels: [placed(note(2, 7), note(1, 8))])).canTie)
        var tab = TabDraft(content: TabContent(labels: [placed(note(5, 0), note(2, 7, .upward))]))
        XCTAssertFalse(tab.canTie, "an open string rings on, but the G has gone")
        tab.tie(length: 12)
        XCTAssertEqual(tab.count, 1)
    }

    func testALegatoDrillPicksTheNoteAfterIt() {
        let drill = FretboardDrill(notesPerBeat: 1, notes: [FretNote(string: 2, fret: 7).marked(like: off),
                                                            FretNote(string: 2, fret: 9)])
        XCTAssertNil(drill.withLegatoJoins().notes[1]?.technique)
        let content = DrillContent(drill: drill, legato: true, beatsPerBar: 1)
        XCTAssertEqual(content.notes(legato: true), drill.notes, "and drawing it again writes the same")
    }

    // MARK: - Stored (D5)

    func testItIsStoredInWords() throws {
        XCTAssertEqual(try json(off), #"{"fret":7,"slideOff":"down","string":2}"#)
        XCTAssertEqual(try json(note(2, 7, .upward)), #"{"fret":7,"slideOff":"up","string":2}"#)
        for way in SlideOff.allCases {
            let label = placed(note(2, 7, way), note(1, 8, way))
            XCTAssertEqual(try JSONDecoder().decode(PieceLabel.self, from: JSONEncoder().encode(label)), label)
        }
    }

    func testOddOnesReadAsNone() throws {
        for odd in [#"{"string":2,"fret":7,"slideOff":"sideways"}"#, #"{"string":2,"fret":7}"#] {
            XCTAssertEqual(try JSONDecoder().decode(FrettedNote.self, from: Data(odd.utf8)), note(2, 7))
        }
        let open = #"{"string":2,"fret":0,"slideOff":"down"}"#
        XCTAssertEqual(try JSONDecoder().decode(FrettedNote.self, from: Data(open.utf8)), note(2, 0))
    }

    func testADrillNoteKeepsItUnderTheSameKeyAndAnUnknownWayCantLoseTheDrill() throws {
        let stored = FretNote(string: 2, fret: 7).marked(like: off)
        XCTAssertEqual(try json(stored), try json(off))
        XCTAssertEqual(stored.fretted, off)
        XCTAssertNil(stored.marked(like: note(2, 7)).slideOff)
        XCTAssertNil(FretNote(string: 2, fret: 0).marked(like: off).slideOff, "an open string")
        let saved = #"{"version":1,"notesPerBeat":1,"stringCount":6,"#
            + #""notes":[{"string":2,"fret":7,"slideOff":"sideways"}]}"#
        let drill = try JSONDecoder().decode(FretboardDrill.self, from: Data(saved.utf8))
        XCTAssertEqual(drill.notes.first??.fretted, note(2, 7))
    }

    // MARK: - On the neck

    func testTheGlowRunsOffAndTheLineSaysIt() {
        let labels: [PieceLabel?] = [placed(off), placed(note(1, 8, .upward))]
        XCTAssertEqual(HaloMotion.motions(into: 0, of: labels), [.slideOff(NeckSpot(string: 2, fret: 7), down: true)])
        XCTAssertEqual(HaloMotion.motions(into: 1, of: labels), [.slideOff(NeckSpot(string: 1, fret: 8), down: false)])
        XCTAssertEqual(PieceNeck.words(for: 0, of: labels, openMidi: guitar, spelling: .sharps),
                       "G string, fret 7, slid off down the neck")
        XCTAssertEqual(PieceNeck.words(for: 1, of: labels, openMidi: guitar, spelling: .sharps),
                       "B string, fret 8, slid off up the neck")
    }

    /// How a note was reached is heard first, and a bend before the hand leaves it.
    func testItGlowsOnlyWhenNothingIsHeardBeforeIt() {
        let joined: [PieceLabel?] = [placed(note(2, 5)), placed(off, into: .legato)]
        XCTAssertEqual(HaloMotion.motions(into: 1, of: joined),
                       [.legato(from: NeckSpot(string: 2, fret: 5), to: NeckSpot(string: 2, fret: 7))])
        let bent = FrettedNote(string: 2, fret: 7, bend: 2, slideOff: .downward)
        XCTAssertEqual(HaloMotion.motions(into: 0, of: [placed(bent)]),
                       [.bend(from: NeckSpot(string: 2, fret: 7), to: NeckSpot(string: 2, fret: 9))])
    }
}
