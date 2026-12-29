import XCTest
@testable import Pocket

/// **A quarter-step bend** (ADR 0420 D3, D5): the blues curl. It's named by its own fret, since it reaches no other
/// note, it's written `7b¼`, and it's kept where an older build that has never heard of it still reads the fret.
final class QuarterBendTests: XCTestCase {

    private let guitar = Instrument.guitar.standardTuning.engineOpenMidi   // [64, 59, 55, 50, 45, 40]
    /// G string, fret 7: a D.
    private let curled = FrettedNote(string: 2, fret: 7, quarterBend: true)

    private func json(_ value: some Encodable) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try XCTUnwrap(String(bytes: encoder.encode(value), encoding: .utf8))
    }

    func testItIsTheNoteOnItsOwnFret() {
        let label = PieceLabel.fretted([curled], into: nil)
        XCTAssertEqual(label.name(openMidi: guitar, spelling: .sharps), "D")
        XCTAssertEqual(label.midiNote(openMidi: guitar), 62)
        XCTAssertEqual(curled.bentFret, 7)
        XCTAssertEqual(curled.bendShape, .quarter)
        XCTAssertEqual(curled.bendWords, "bent a quarter step")
    }

    func testTheTabWritesItAsOneMarkAfterTheFret() {
        XCTAssertEqual(TabLine.cell(curled), "7b¼")
        XCTAssertEqual(TabLine.cell(FrettedNote(string: 2, fret: 7, quarterBend: true, vibrato: true,
                                                leadIn: LeadIn(from: .fret(5), join: .legato))), "5h7b¼~")
    }

    /// Tab lines up by counting characters, so ¼ has to take one character's room in the font it's drawn in.
    func testTheMarkIsAsWideAsADigit() {
        for weight in [UIFont.Weight.regular, .semibold] {
            let font = UIFont.monospacedSystemFont(ofSize: 14, weight: weight)
            let widths = ["7", "¼", "\\"].map { ($0 as NSString).size(withAttributes: [.font: font]).width }
            XCTAssertEqual(widths[1], widths[0], accuracy: 0.01)
            XCTAssertEqual(widths[2], widths[0], accuracy: 0.01)
        }
    }

    func testChoosingItLeavesNothingOfTheBendBefore() {
        var note = FrettedNote(string: 2, fret: 7, bend: 2, releases: true, preBent: true)
        note.changeBend(to: .quarter)
        XCTAssertEqual(note, curled, "it's only ever curled up")
        XCTAssertEqual(note.bendSize, .quarter)
        note.changeBend(to: .whole)
        XCTAssertEqual(note, FrettedNote(string: 2, fret: 7, bend: 2))
        note.changeBend(to: .quarter)
        note.changeBend(to: .unbent)
        XCTAssertEqual(note, FrettedNote(string: 2, fret: 7))
    }

    func testEverySizeIsReadBackAsTheOneChosen() {
        for size in FrettedNote.BendSize.allCases {
            var note = FrettedNote(string: 2, fret: 7)
            note.changeBend(to: size)
            XCTAssertEqual(note.bendSize, size)
        }
    }

    // MARK: - Stored (D5)

    func testItIsStoredUnderAKeyOfItsOwn() throws {
        XCTAssertEqual(try json(curled), #"{"fret":7,"quarterBend":true,"string":2}"#,
                       "no `bend`, which an older build would read as a semitone or refuse")
        XCTAssertEqual(try JSONDecoder().decode(FrettedNote.self, from: JSONEncoder().encode(curled)), curled)
        let both = #"{"string":2,"fret":7,"bend":2,"quarterBend":true}"#
        XCTAssertEqual(try JSONDecoder().decode(FrettedNote.self, from: Data(both.utf8)),
                       FrettedNote(string: 2, fret: 7, bend: 2), "the key every build reads wins")
    }

    func testADrillNoteKeepsItUnderTheSameKey() throws {
        let stored = FretNote(string: 2, fret: 7).marked(like: curled)
        XCTAssertEqual(try json(stored), try json(curled))
        XCTAssertEqual(try JSONDecoder().decode(FretNote.self, from: JSONEncoder().encode(stored)).fretted, curled)
        XCTAssertNil(stored.bentFret, "nowhere to draw a ghost")
        XCTAssertNil(stored.marked(like: FrettedNote(string: 2, fret: 7)).quarterBend)
        XCTAssertEqual(FretboardDrillEditor.chipMarks(curled), "b¼")
    }

    // MARK: - On the neck

    func testTheGlowCurlsAndTheLineSaysIt() {
        let labels: [PieceLabel?] = [.fretted([curled], into: nil)]
        XCTAssertEqual(HaloMotion.motions(into: 0, of: labels), [.curl(NeckSpot(string: 2, fret: 7))])
        XCTAssertEqual(PieceNeck.words(for: 0, of: labels, openMidi: guitar, spelling: .sharps),
                       "G string, fret 7, bent a quarter step")
    }

    func testThereIsNothingToLetDownOnTheNextNote() {
        let labels: [PieceLabel?] = [.fretted([curled], into: nil), .fretted(string: 2, fret: 7)]
        XCTAssertFalse(IntoChoice.offered(into: 1, of: labels).contains(.release))
        let ontoACurl: [PieceLabel?] = [.fretted([FrettedNote(string: 2, fret: 7, bend: 2)], into: nil),
                                        .fretted([curled], into: .release)]
        XCTAssertEqual(NeckJoin.tidied(ontoACurl)[1], .fretted([curled], into: nil), "a bend lands on an unbent note")
    }
}
