import XCTest
@testable import Pocket

/// A drawn run is stored in whole bars (ADR 0336 D3), and a new meter keeps its notes (D4): the padding that
/// finishes the last bar comes off under the old meter and goes on under the new one.
final class FretboardDrillPaddingTests: XCTestCase {

    private let note = FretNote(string: 5, fret: 3)

    func testEmptyBarWithBarsProducesThatManyBarsOfRests() {
        let drill = FretboardDrill.emptyBar(beatsPerBar: 4, notesPerBeat: 2, bars: 3)
        XCTAssertEqual(drill.notes.count, 24)
        XCTAssertTrue(drill.notes.allSatisfy { $0 == nil })
    }

    func testPaddingFinishesTheLastBar() {
        let drill = FretboardDrill(notesPerBeat: 2, notes: Array(repeating: note, count: 10))
        XCTAssertEqual(drill.paddedToWholeBars(beatsPerBar: 4).notes.count, 16)
        XCTAssertEqual(drill.paddedToWholeBars(beatsPerBar: 4).notes.prefix(10).compactMap { $0 }.count, 10)
    }

    func testAWholeRunIsLeftAloneAndAnEmptyOneIsOneBar() {
        XCTAssertEqual(FretboardDrill.spiderWalk.paddedToWholeBars(beatsPerBar: 4), FretboardDrill.spiderWalk)
        XCTAssertEqual(FretboardDrill(notesPerBeat: 2, notes: []).paddedToWholeBars(beatsPerBar: 3).notes.count, 6)
    }

    func testPaddingKeepsTheTransientRenderFields() {
        var drill = FretboardDrill(notesPerBeat: 1, notes: [note], rootPitchClass: 2)
        drill.noteGroups = [0]
        XCTAssertEqual(drill.paddedToWholeBars(beatsPerBar: 4).noteGroups, [0])
    }

    func testANewMeterKeepsEveryNote() {
        // The spider walk, 8 eighths: one bar of 4/4. Under 3/4 the old re-size kept 6 and dropped 2.
        let threeFour = FretboardDrill.spiderWalk.rebarred(from: 4, to: 3)
        XCTAssertEqual(threeFour.notes.count, 12)
        XCTAssertEqual(threeFour.notes.prefix(8).map { $0 }, FretboardDrill.spiderWalk.notes)
        XCTAssertEqual(threeFour.rebarred(from: 3, to: 4), FretboardDrill.spiderWalk, "and back")
    }
}
