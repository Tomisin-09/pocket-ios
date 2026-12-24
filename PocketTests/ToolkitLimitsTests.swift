import XCTest
@testable import Pocket

/// A chord, a progression and a tab, held to what their editors make **where they're read** (ADR 0394 D3). A tab with a
/// huge fret or time signature used to stop the app, in My tabs or as it was decoded.
final class ToolkitLimitsTests: XCTestCase {

    private func tab(_ json: String) throws -> WrittenTabPayload {
        try XCTUnwrap(WrittenTabPayload.decoded(from: Data(json.utf8)))
    }

    private func note(_ string: Int, _ fret: Int) -> String {
        #"{"kind":"fret","string":\#(string),"fret":\#(fret)}"#
    }

    // MARK: - A tab

    func testAHugeTimeSignatureIsHeldToABar() throws {
        let read = try tab(#"{"labels":[null],"meter":{"beats":\#(Int.max),"noteValue":4}}"#)
        XCTAssertEqual(read.meter?.beats, 16)
        XCTAssertEqual(read.notes.meter?.bar, 16 * 12)
    }

    func testANoteOffTheNeckIsPutOnIt() throws {
        let read = try tab(#"{"labels":[\#(note(99, .max)),\#(note(-4, -7))]}"#)
        XCTAssertEqual(read.labels, [.fretted(string: 5, fret: 24), .fretted(string: 0, fret: 0)])
    }

    /// A bass has four strings, so its lowest is 3 and never 5.
    func testANoteIsPutOnItsOwnTabsStrings() throws {
        let read = try tab(#"{"labels":[\#(note(5, 3))],"openMidi":[43,38,33,28]}"#)
        XCTAssertEqual(read.labels, [.fretted(string: 3, fret: 3)])
    }

    func testAStringHoldsOneNote() throws {
        let two = #"{"kind":"shape","notes":[{"string":1,"fret":5},{"string":1,"fret":7}],"muted":[2]}"#
        let read = try tab(#"{"labels":[\#(two)]}"#)
        XCTAssertEqual(read.labels, [.fretted([FrettedNote(string: 1, fret: 5)], muted: [2], into: nil)])
    }

    func testStringsAreKeptWholeOrNotAtAll() throws {
        XCTAssertNil(try tab(#"{"labels":[null],"openMidi":[64,59,55,50,45,40,35]}"#).openMidi, "seven strings")
        XCTAssertNil(try tab(#"{"labels":[null],"openMidi":[64,59,55,50,45,400]}"#).openMidi, "a pitch past the top")
        XCTAssertNil(try tab(#"{"labels":[null],"openMidi":[]}"#).openMidi, "no strings")
        XCTAssertEqual(try tab(#"{"labels":[null],"openMidi":[64,59,55,50,45,38]}"#).openMidi, [64, 59, 55, 50, 45, 38])
    }

    func testALengthNoNoteHasLosesThemAll() throws {
        XCTAssertNil(try tab(#"{"labels":[null,null],"lengths":[6,\#(Int.max)]}"#).lengths)
        XCTAssertEqual(try tab(#"{"labels":[null,null],"lengths":[6,12]}"#).lengths, [6, 12])
    }

    /// A start on the fret the note was moved to can't be hammered from, so it goes.
    func testAGraceNoteThatCantBePlayedAnyMoreGoes() throws {
        var bent = FrettedNote(string: 0, fret: 40)
        bent.leadIn = LeadIn(from: .fret(22), join: .legato)
        var same = FrettedNote(string: 1, fret: 40)
        same.leadIn = LeadIn(from: .fret(24), join: .legato)
        let held = PieceLabel.fretted([bent, same], into: nil).held(on: 0...5)
        guard case let .fretted(notes, _, _) = held else { return XCTFail("it isn't on the neck") }
        XCTAssertEqual(notes.map(\.fret), [24, 24])
        XCTAssertNil(notes[1].leadIn, "24 can't be reached from 24")
    }

    /// Laid out as the reading screen lays it out: decoding it was never what stopped the app.
    func testAHeadingBeforeTheFirstNoteIsntDrawn() throws {
        let read = try tab(#"{"labels":[\#(note(0, 3)),\#(note(0, 5))],"openMidi":[64,59,55,50,45,40],"#
            + #""meter":{"beats":4,"noteValue":4},"bars":[-2,1,9],"#
            + #""sections":[{"start":-1,"name":"Verse"},{"start":0,"name":"Riff"},{"start":7,"name":"Outro"}]}"#)
        XCTAssertEqual(read.notes.sections, [TabSection(start: 0, name: "Riff")])
        XCTAssertEqual(read.notes.bars, [1])
        let metrics = PieceStaff.StaffMetrics(characterWidth: 7)
        XCTAssertFalse(PieceStaff.staff(of: read.notes, spelling: .flats, metrics: metrics, width: 330).isEmpty)
    }

    /// Everything the writer can make goes through unchanged, marks and all.
    func testATabTheWriterMadeIsUntouched() throws {
        var bent = FrettedNote(string: 2, fret: 22, bend: 3)
        bent.releases = true
        bent.vibrato = true
        let labels: [PieceLabel?] = [
            .fretted([bent], into: nil), nil, .fretted(string: 5, fret: 0), .muted,
            .fretted([FrettedNote(string: 0, fret: 12), FrettedNote(string: 1, fret: 13)], muted: [2], into: .slide),
            .fretted([], muted: [3, 4], into: nil), .chord(root: 9, suffix: "m7"), .pitchClass(4)
        ]
        let content = TabContent(labels: labels, bars: [2], sections: [TabSection(start: 0, name: "Verse")],
                                 lengths: [3, 4, 6, 12, 6, 6, 3, 3], meter: TabMeter(beats: 12, noteValue: 8))
        let made = WrittenTabPayload(content: content, openMidi: FretboardDrill.guitarOpenMidi, tuningLabel: "Guitar")
        XCTAssertEqual(WrittenTabPayload.decoded(from: made.encoded), made)
    }

    // MARK: - A progression and a chord

    func testAProgressionsBarsAndKeyAreHeld() throws {
        let json = #"{"steps":[{"semitones":0,"quality":"major","bars":\#(Int.max)}],"tonic":-1}"#
        let read = try XCTUnwrap(SavedProgressionPayload.decoded(from: Data(json.utf8)))
        XCTAssertEqual(read.steps.first?.bars, ProgressionDraft.maxBars)
        XCTAssertEqual(read.tonic, 11)
    }

    func testAProgressionTheBuilderMadeIsUntouched() throws {
        let steps = ChordGrip.Quality.allCases.enumerated().map { ProgressionStep($0, $1, bars: $0 % 8 + 1) }
        let made = SavedProgressionPayload(steps: steps, tonic: 3)
        XCTAssertEqual(SavedProgressionPayload.decoded(from: made.encoded), made)
    }

    func testASavedChordsFretsAreHeld() throws {
        let wild = ChordVoicing("Wild", frets: [Int.max, 3, nil, 0, 2, -5], fingers: [9, 1, nil, nil, 2, nil])
        let saved = SavedChord(name: "Wild", voicingData: try JSONEncoder().encode(wild))
        XCTAssertEqual(saved.voicing.frets, [24, 3, nil, 0, 2, 0])
        XCTAssertEqual(saved.voicing.fingers, [nil, 1, nil, nil, 2, nil])
    }
}
