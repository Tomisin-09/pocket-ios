import XCTest
@testable import Pocket

/// **Two strings hammered or pulled at once** (ADR 0420 D1), each from a fret of its own, and **one string moving in
/// a chord that's still ringing** (D2): tap by tap as the neck takes them, with the tab and the words they write.
final class DoubleStopLegatoTests: XCTestCase {

    private let guitar = Instrument.guitar.standardTuning.engineOpenMidi   // [64, 59, 55, 50, 45, 40]
    private let bString = 1, gString = 2

    private var words: LeadInWords { LeadInWords(openMidi: guitar, asOneNote: "heard as one note") }

    private func note(_ string: Int, _ fret: Int, from start: Int? = nil, by join: Join = .legato) -> FrettedNote {
        FrettedNote(string: string, fret: fret, leadIn: start.map { LeadIn(from: .fret($0), join: join) })
    }

    private func placed(_ notes: FrettedNote..., into: Join? = nil) -> PieceLabel { .fretted(notes, into: into) }

    private func chordCursor(_ active: Int = 0, ringed: Int? = nil) -> NeckCursor {
        NeckCursor(active: active, ringed: ringed, chordsOn: true)
    }

    private func line(_ string: Int, of labels: [PieceLabel?]) throws -> String {
        let tab = try XCTUnwrap(TabLine.render(labels, openMidi: guitar))
        return String(tab.split(separator: "\n")[string])
    }

    /// `choice` picked on `chord`, the first start tapped, then *Another string too?* and the second.
    private func moved(_ chord: PieceLabel, _ choice: IntoChoice, first: (string: Int, fret: Int),
                       second: (string: Int, fret: Int)) throws -> (once: [FrettedNote], twice: PieceLabel) {
        let asked = NeckEditing.choose(choice, labels: [chord], cursor: chordCursor())
        var edit = NeckEditing.place(string: first.string, fret: first.fret, labels: asked.labels, cursor: asked.cursor)
        XCTAssertNil(edit.cursor.awaitingStart, "one string is one tap, and it's done")
        let once = try XCTUnwrap(edit.labels[0]?.frettedNotes)
        edit.cursor.awaitingStart = try XCTUnwrap(LeadInRequest.anotherString(of: once), "no other string offered")
        edit = NeckEditing.place(string: second.string, fret: second.fret, labels: edit.labels, cursor: edit.cursor)
        XCTAssertNil(edit.cursor.awaitingStart)
        return (once, try XCTUnwrap(NeckJoin.tidied(edit.labels)[0]))
    }

    // MARK: - Each string from its own fret (D1)

    /// The lick it was asked for: the G and B barred at 9, hammered to B10 and G11.
    func testABarreHammersToTwoDifferentFrets() throws {
        let (once, twice) = try moved(placed(note(gString, 11), note(bString, 10)), .hammerOn,
                                      first: (bString, 9), second: (gString, 9))
        XCTAssertEqual(words.line(once), "B string hammered on from fret 9; the G string held.")
        XCTAssertEqual(twice, placed(note(gString, 11, from: 9), note(bString, 10, from: 9)))
        XCTAssertEqual(words.line(twice.frettedNotes), "G and B strings hammered on from fret 9.")
        XCTAssertEqual(try line(bString, of: [twice]), "B|-9h10--|")
        XCTAssertEqual(try line(gString, of: [twice]), "G|-9h11--|")
    }

    func testAndPullsOffBackToTheBarre() throws {
        let (_, twice) = try moved(placed(note(gString, 9), note(bString, 9)), .pullOff,
                                   first: (bString, 10), second: (gString, 11))
        XCTAssertEqual(words.line(twice.frettedNotes), "G string pulled off from fret 11, B string from fret 10.")
        XCTAssertEqual(try line(bString, of: [twice]), "B|-10p9--|")
        XCTAssertEqual(try line(gString, of: [twice]), "G|-11p9--|")
        XCTAssertEqual(NeckJoin.holds(.pullOff, into: 0, of: [twice]), true)
    }

    func testItComesBackAsItWasSaved() throws {
        let label = placed(note(gString, 11, from: 9), note(bString, 10, from: 9))
        XCTAssertEqual(try JSONDecoder().decode(PieceLabel.self, from: JSONEncoder().encode(label)), label)
    }

    func testAnotherStringIsOfferedOnlyWhereOneCouldMove() {
        let three = [note(3, 9), note(gString, 11), note(bString, 10, from: 9)]
        XCTAssertEqual(LeadInRequest.anotherString(of: three)?.among, [3, gString], "either of the two still held")
        XCTAssertNil(LeadInRequest.anotherString(of: [note(bString, 10, from: 9)]), "a note on its own")
        XCTAssertNil(LeadInRequest.anotherString(of: [note(gString, 11, from: 9), note(bString, 10, from: 9)]),
                     "every string told already")
        XCTAssertNil(LeadInRequest.anotherString(of: [note(5, 0), note(bString, 10, from: 9)]),
                     "an open string can't be hammered onto")
        XCTAssertNotNil(LeadInRequest.anotherString(of: [note(5, 0), note(bString, 9, from: 10)]),
                        "but it can be pulled off to")
        XCTAssertNil(LeadInRequest.anotherString(of: [note(gString, 11, from: 9, by: .slide),
                                                      note(bString, 10, from: 8, by: .slide)]), "slid as one")
    }

    func testWaitingForTheOtherStringTakesOnlyThatOne() throws {
        let notes = [note(gString, 11), note(bString, 10, from: 9)]
        let request = try XCTUnwrap(LeadInRequest.anotherString(of: notes))
        XCTAssertEqual(words.prompt(request, notes), "Tap the fret the G string was hammered on from, below its note.")
        XCTAssertTrue(NeckJoin.accepts(string: gString, fret: 9, asStartOf: notes, for: request))
        XCTAssertFalse(NeckJoin.accepts(string: bString, fret: 7, asStartOf: notes, for: request), "it's told already")
        XCTAssertFalse(NeckJoin.accepts(string: gString, fret: 12, asStartOf: notes, for: request), "the wrong side")
        var cursor = chordCursor()
        cursor.awaitingStart = request
        let labels: [PieceLabel?] = [.fretted(notes, into: nil)]
        let elsewhere = NeckEditing.place(string: bString, fret: 7, labels: labels, cursor: cursor)
        XCTAssertEqual(elsewhere.labels, labels)
        XCTAssertEqual(elsewhere.cursor.awaitingStart, request, "and it keeps waiting")
    }

    func testChangingOneStartKeepsTheOther() throws {
        let apart = [note(gString, 11, from: 9), note(bString, 10, from: 9)]
        let change = try XCTUnwrap(LeadInRequest.change(apart))
        XCTAssertEqual(NeckJoin.started(string: bString, fret: 8, of: apart, for: change),
                       [note(gString, 11, from: 9), note(bString, 10, from: 8)])
        let together = [note(gString, 11, from: 9), note(bString, 10, from: 8)]
        XCTAssertEqual(NeckJoin.started(string: bString, fret: 9, of: together,
                                        for: try XCTUnwrap(LeadInRequest.change(together))),
                       [note(gString, 11, from: 10), note(bString, 10, from: 9)], "a shape moving as one still does")
        let one = [note(gString, 11), note(bString, 10, from: 9)]
        let other = try XCTUnwrap(LeadInRequest.change(one))
        XCTAssertEqual(NeckJoin.started(string: gString, fret: 9, of: one, for: other),
                       [note(gString, 11, from: 9), note(bString, 10)], "with one moving, it was the other string")
    }

    func testStringsGoingDifferentWaysAreNotOneMove() {
        let bothWays = placed(note(gString, 11, from: 9), note(bString, 9, from: 10))
        XCTAssertEqual(NeckJoin.tidied([bothWays]), [placed(note(gString, 11), note(bString, 9))])
        let slidApart = placed(note(gString, 11, from: 9, by: .slide), note(bString, 10, from: 9, by: .slide))
        XCTAssertEqual(NeckJoin.tidied([slidApart]), [placed(note(gString, 11), note(bString, 10))],
                       "a hand slides a shape the same distance")
    }

    /// Joined from the tap before, then said to be one sound: the strings are told one at a time there too.
    func testHeardAsOneAsksStringByString() throws {
        let labels: [PieceLabel?] = [placed(note(gString, 9), note(bString, 9)),
                                     placed(note(gString, 11), note(bString, 10), into: .legato)]
        XCTAssertEqual(try line(bString, of: labels), "B|-9h10--|", "two taps read the same")
        let request = LeadInRequest.inside(.legato, .upward)
        XCTAssertEqual(NeckJoin.started(string: bString, fret: 9, of: try XCTUnwrap(labels[1]?.frettedNotes),
                                        for: request), [note(gString, 11), note(bString, 10, from: 9)])
        XCTAssertTrue(LeadInRequest.inside(.slide, .upward).together)
    }

    // MARK: - What it says

    func testWhereToTapIsSaidForEachKindOfStart() {
        let lone = [note(bString, 10)], pair = [note(gString, 11), note(bString, 10)]
        let hammer = LeadInRequest(join: .legato, direction: .upward)
        let slide = LeadInRequest(join: .slide, direction: nil)
        XCTAssertEqual(words.prompt(hammer, lone), "Tap the fret it was hammered on from, below it on the B string.")
        XCTAssertEqual(words.prompt(slide, lone),
                       "Tap the fret it slid from on the B string, or it slid in from nowhere:")
        XCTAssertEqual(words.prompt(hammer, pair), "Tap the fret it was hammered on from, below it, on the string of "
                       + "the note that moved. If another string moved too, add it next.")
        XCTAssertEqual(words.prompt(slide, pair),
                       "Tap the fret one of its notes slid from; the others move with it. Or it slid in from nowhere:")
        XCTAssertEqual(words.prompt(LeadInRequest(join: .legato, direction: .downward, among: [3, gString]), pair),
                       "Tap the fret the D or G string was pulled off from, above its note.")
    }

    func testWhereItStartedIsSaidStringByString() {
        XCTAssertNil(words.line([note(bString, 10)]))
        XCTAssertEqual(words.line([note(bString, 10, from: 9)]), "Started at fret 9, heard as one note.")
        XCTAssertEqual(words.line([note(gString, 11, from: 9), note(bString, 10, from: 8)]),
                       "Started 2 frets lower, moving as one.")
        XCTAssertEqual(words.line([note(3, 9), note(gString, 9), note(bString, 10, from: 9)]),
                       "B string hammered on from fret 9; the others held.")
    }

    // MARK: - One string of a ringing chord (D2)

    func testOneStringHammeredOutOfARingingBarreJoinsIt() throws {
        let barre = placed(note(gString, 9), note(bString, 9))
        let edit = NeckEditing.choose(.hammerOn, labels: [barre, placed(note(bString, 10))], cursor: chordCursor(1))
        XCTAssertNil(edit.cursor.awaitingStart, "it joins from the tap before, with nothing to ask")
        XCTAssertEqual(try line(bString, of: edit.labels), "B|-9h10--|")
        XCTAssertEqual(try line(gString, of: edit.labels), "G|-9-----|", "the G rings on")
    }

    /// A five-string chord, one string of it pulled off while the rest ring: ADR 0252 said this worked, and it didn't.
    func testOneStringPulledOffOutOfAChord() throws {
        let chord = placed(note(4, 5), note(3, 7), note(gString, 5), note(bString, 8), note(0, 5))
        let labels: [PieceLabel?] = [chord, placed(note(bString, 6), into: .legato)]
        XCTAssertEqual(NeckJoin.tidied(labels), labels)
        XCTAssertEqual(try line(bString, of: labels), "B|-8p6--|")
        XCTAssertEqual(try line(0, of: labels), "e|-5----|")
    }

    func testANoteTheChordDidntHaveHasNoFretToComeFrom() {
        XCTAssertEqual(NeckJoin.blocker(into: 1, of: [placed(note(bString, 9)),
                                                      placed(note(gString, 9), note(bString, 10))]), .otherStrings)
    }

    /// The G placed again where it was isn't a hammer-on, so it's named, and one link takes it out.
    func testANoteStillRingingIsTakenOutAndTheRestJoins() {
        let labels: [PieceLabel?] = [placed(note(gString, 9), note(bString, 9)),
                                     placed(note(bString, 10), note(gString, 9))]
        for ringed in [gString, bString] {
            let cursor = chordCursor(1, ringed: ringed)
            XCTAssertEqual(NeckEditing.stillRinging(labels: labels, cursor: cursor), [note(gString, 9)])
            let taken = NeckEditing.takeOutStillRinging(labels: labels, cursor: cursor)
            XCTAssertEqual(taken.labels[1], placed(note(bString, 10)))
            XCTAssertEqual(taken.cursor.ringed, bString, "the marks go on what's left")
            XCTAssertEqual(NeckEditing.choose(.hammerOn, labels: taken.labels, cursor: taken.cursor).labels[1],
                           placed(note(bString, 10), into: .legato))
        }
    }

    /// The *h* between B9 and B10 is drawn in the gap where the ringing G9 has its number.
    func testTheMarkIsClearOfARingingStringsNumber() {
        let ringing = NeckGeometry.center(string: gString, fret: 9, headroom: 16)
        let from = NeckGeometry.center(string: bString, fret: 9, headroom: 16)
        let middle = CGPoint(x: from.x + NeckGeometry.pitch / 2, y: from.y + 21)
        let moved = NeckMarksLayer.clear(middle, of: [from, ringing])
        XCTAssertGreaterThanOrEqual(moved.x - ringing.x, 25, "it covers the number")
        XCTAssertLessThan(moved.x, from.x + NeckGeometry.pitch, "it has left the hammer-on it's on")
        XCTAssertEqual(moved.y, middle.y)
        XCTAssertEqual(NeckMarksLayer.clear(middle, of: [from]), middle, "nothing there to move for")
    }

    func testNothingIsStillRingingUnlessTheRestMoved() {
        let barre = placed(note(gString, 9), note(bString, 9))
        for second in [barre, placed(note(gString, 11), note(bString, 10)), placed(note(3, 9), note(bString, 10))] {
            let edit = NeckEditing.takeOutStillRinging(labels: [barre, second], cursor: chordCursor(1))
            XCTAssertEqual(edit.labels, [barre, second])
        }
        XCTAssertTrue(NeckEditing.stillRinging(labels: [barre], cursor: chordCursor()).isEmpty, "the first tap")
    }
}
