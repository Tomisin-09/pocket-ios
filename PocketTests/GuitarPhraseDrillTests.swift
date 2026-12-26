import XCTest
@testable import Pocket

/// An exercise editor's **Hear** (ADR 0381): a drill as the recorded guitar plays it with the board's walk.
/// Each slot is picked on its beat and held for as long as it's written. A note lets go as the next is picked
/// on another string, at a rest and at the end of the pass; a tie holds it on; a bend sounds where it lands;
/// a Triads run played Together strums its shapes; the bass neck plays nothing. At 60 BPM a beat is a second,
/// so the times read as beats. A chord's Hear strums its shape and is gone within three seconds.
final class GuitarPhraseDrillTests: XCTestCase {

    private let strum = GuitarStrumming.downGap

    private func note(_ string: Int, _ fret: Int) -> FretNote { FretNote(string: string, fret: fret) }

    private func held(_ string: Int, _ fret: Int, at time: Double, share: Float = 1) -> GuitarPhrase.Pick {
        GuitarPhrase.Pick(spot: NeckSpot(string: string, fret: fret), time: time, share: share, held: true)
    }

    private func lift(_ strings: [Int], at time: Double) -> GuitarPhrase.Lift {
        GuitarPhrase.Lift(strings: strings, time: time)
    }

    func testEachSlotIsPickedOnItsBeatAndHeldUntilTheNextLetsItGo() {
        let drill = FretboardDrill(notesPerBeat: 2, notes: [note(5, 3), note(5, 5), note(4, 3), note(4, 5)])
        let phrase = GuitarPhrase.drill(drill, bpm: 60)
        XCTAssertEqual(phrase.picks, [held(5, 3, at: 0), held(5, 5, at: 0.5), held(4, 3, at: 1), held(4, 5, at: 1.5)])
        XCTAssertEqual(phrase.lifts, [lift([5], at: 1), lift([4], at: 2)],
                       "the low E lets go as the A is picked, the A at the end; on one string the next strikes again")
        XCTAssertEqual(GuitarPhrase.drill(drill, bpm: 120).picks.map(\.time), [0, 0.25, 0.5, 0.75], "at the pace given")
    }

    func testARestLetsGoAndATieHoldsTheNoteBeforeOn() {
        var tie = note(3, 2)
        tie.tied = true
        let phrase = GuitarPhrase.drill(FretboardDrill(notesPerBeat: 1, notes: [note(3, 2), tie, nil, note(2, 4)]),
                                        bpm: 60)
        XCTAssertEqual(phrase.picks, [held(3, 2, at: 0), held(2, 4, at: 3)], "the tie isn't picked")
        XCTAssertEqual(phrase.lifts, [lift([3], at: 2), lift([2], at: 4)], "held through the tie, let go at the rest")

        var stray = note(3, 4)
        stray.tied = true
        XCTAssertEqual(GuitarPhrase.drill(FretboardDrill(notesPerBeat: 1, notes: [note(3, 2), stray]), bpm: 60).picks,
                       [held(3, 2, at: 0), held(3, 4, at: 1)], "a tie to another fret is picked")
        XCTAssertEqual(GuitarPhrase.drill(FretboardDrill(notesPerBeat: 1, notes: [nil, tie]), bpm: 60).picks,
                       [held(3, 2, at: 1)], "and so is one after a rest")
    }

    func testABendSoundsWhereItLandsAndAReleaseOnItsFret() {
        var bent = note(1, 7)
        bent.bend = 2
        var released = note(1, 7)
        released.release = 2
        var preBent = note(1, 7)
        preBent.bend = 1
        preBent.preBend = true
        var shaking = note(1, 7)
        shaking.vibrato = true
        let drill = FretboardDrill(notesPerBeat: 1, notes: [bent, released, preBent, shaking])
        XCTAssertEqual(GuitarPhrase.drill(drill, bpm: 60).picks.map(\.spot.fret), [9, 7, 8, 7])
    }

    func testATogetherSlotIsStrummedAndLetsGoOfTheStringsItLeavesOut() {
        let drill = FretboardDrill(notesPerBeat: 1, notes: [note(4, 3), note(3, 5)],
                                   companions: [[note(3, 2), note(2, 0)], [note(2, 5), note(1, 5)]])
        let phrase = GuitarPhrase.drill(drill, bpm: 60)
        let third = Float((1.0 / 3).squareRoot())
        XCTAssertEqual(phrase.picks, [held(4, 3, at: 0, share: third), held(3, 2, at: strum, share: third),
                                      held(2, 0, at: 2 * strum, share: third),
                                      held(3, 5, at: 1, share: third), held(2, 5, at: 1 + strum, share: third),
                                      held(1, 5, at: 1 + 2 * strum, share: third)],
                       "down, low to high, sharing one note's power")
        XCTAssertEqual(phrase.lifts, [lift([4], at: 1), lift([1, 2, 3], at: 2)],
                       "the next shape lets go of the string it leaves out and strikes the rest again")
    }

    func testANoteWrittenLongRingsForAsLongAsItIsWritten() {
        let drill = FretboardDrill(notesPerBeat: 2, notes: [note(2, 5), note(2, 7), note(1, 5)], lengths: [6, 18, 12])
        let phrase = GuitarPhrase.drill(drill, bpm: 60)
        XCTAssertEqual(phrase.picks.map(\.time), [0, 0.5, 2])
        XCTAssertEqual(phrase.lifts, [lift([2], at: 2), lift([1], at: 3)])
    }

    func testOnlyTheGuitarsNeckIsHeard() {
        let bass = FretboardDrill(notesPerBeat: 1, notes: [note(3, 3)], stringCount: 4)
        XCTAssertEqual(GuitarPhrase.drill(bass, bpm: 60), GuitarPhrase(), "no bass recordings yet")
        XCTAssertFalse(FretboardHearButton.offers(bass))
        XCTAssertTrue(FretboardHearButton.offers(FretboardDrill(notesPerBeat: 1, notes: [note(3, 3)])))
        let scale = ScaleRun.aMinorPentatonic
        XCTAssertFalse(FretboardHearButton.offers(scale.expanded(instrument: .bass, beatsPerBar: 4)))
        XCTAssertTrue(FretboardHearButton.offers(scale.expanded(instrument: .guitar, beatsPerBar: 4)))
    }

    func testHearPlaysOnePassAtThePaceTheBoardWalksAndLetsGoAsTheWalkEnds() {
        let scale = ScaleRun.aMinorPentatonic.expanded(instrument: .guitar, beatsPerBar: 4)
        XCTAssertEqual(FretboardHearButton.seconds(scale), scale.lengthInBeats + 1 / Double(scale.notesPerBeat),
                       accuracy: 1e-9, "a beat a second, up, back and home (ADR 0414 D2)")
        let broken = TriadRun.starter.expanded(beatsPerBar: 4)
        XCTAssertEqual(FretboardDrillPreview.bpm(for: broken), 30)
        XCTAssertEqual(FretboardHearButton.seconds(broken), broken.lengthInBeats * 2, accuracy: 1e-9,
                       "a broken triad walks at half the pace")
        let phrase = GuitarPhrase.drill(broken, bpm: FretboardDrillPreview.bpm(for: broken))
        XCTAssertEqual(phrase.lifts.last?.time ?? 0, FretboardHearButton.seconds(broken), accuracy: 1e-9)
        XCTAssertEqual(phrase.picks.count, broken.notes.compactMap { $0 }.count, "every note picked once")
        XCTAssertTrue(phrase.picks.allSatisfy(\.held))
    }

    /// D3: as long as the low E rings and lets go, after the strum has crossed every string, and so gone within
    /// the three seconds ADR 0303's table gives a chord's Hear.
    func testAChordsHearLastsUntilItsLowestStringHasRungOutAndIsGoneWithinThreeSeconds() {
        let open = GuitarPhrase.shape([0, 0, 1, 2, 2, 0])
        let seconds = ChordHearButton.rings(open)
        XCTAssertEqual(open.lastPick, 5 * strum, accuracy: 1e-9, "six strings strummed")
        XCTAssertEqual(seconds, 5 * strum + QuizGuitarScore.lowestRing + QuizGuitarScore.letGoSeconds, accuracy: 1e-9)
        XCTAssertLessThan(seconds, 3)
    }
}
