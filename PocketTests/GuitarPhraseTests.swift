import XCTest
@testable import Pocket

/// What the quizzes' guitar plays (ADR 0378 D6): which strings, which notes, and when. A note is one
/// string; an interval two, one after the other or strummed together; a chord is struck as the band strikes
/// it; a progression strums each chord on its own downbeat and lets go of the strings it leaves out.
final class GuitarPhraseTests: XCTestCase {

    private let strum = GuitarStrumming.downGap
    /// C3 on the A string and G3 on the D string.
    private let low = NeckSpot(string: 4, fret: 3)
    private let high = NeckSpot(string: 3, fret: 5)

    func testTheNeckRunsFromE2ToE5AndAStringTheGuitarLacksIsNoNote() {
        XCTAssertEqual(GuitarPhrase.midi(NeckSpot(string: 5, fret: 0)), 40, "E2, the low E open")
        XCTAssertEqual(GuitarPhrase.midi(NeckSpot(string: 0, fret: 12)), 76, "E5, the high e at the 12th")
        XCTAssertEqual(GuitarPhrase.midi(high), 55, "G3")
        XCTAssertNil(GuitarPhrase.midi(NeckSpot(string: 6, fret: 0)))
        XCTAssertNil(GuitarPhrase.midi(NeckSpot(string: -1, fret: 0)))
    }

    func testANoteIsOneStringPickedAloneAtTheStart() {
        let phrase = GuitarPhrase.note(high)
        XCTAssertEqual(phrase.picks, [GuitarPhrase.Pick(spot: high, time: 0, share: 1)])
        XCTAssertEqual(phrase.lifts, [])
        XCTAssertEqual(phrase.lastPick, 0)
    }

    func testAnIntervalPlaysItsSecondNoteTheGapAfterItsFirstWhichLetsGo() {
        let phrase = GuitarPhrase.interval(low, high)
        XCTAssertEqual(phrase.picks, [GuitarPhrase.Pick(spot: low, time: 0, share: 1),
                                      GuitarPhrase.Pick(spot: high, time: GuitarPhrase.intervalGap, share: 1)])
        XCTAssertEqual(phrase.lifts, [GuitarPhrase.Lift(strings: [4], time: GuitarPhrase.intervalGap)],
                       "the first lets go as the second is picked, so it never sounds like the two together")
        XCTAssertEqual(GuitarPhrase.intervalGap, 0.8, "as the mockup played it")
        XCTAssertEqual(GuitarPhrase.interval(high, low).picks.map(\.spot), [high, low], "going down, the higher first")
        XCTAssertEqual(GuitarPhrase.interval(NeckSpot(string: 3, fret: 2), high).lifts, [],
                       "on one string the second stops the first itself")
        XCTAssertEqual(GuitarPhrase.interval(low, high, together: true).lifts, [], "together, both ring")
    }

    func testTwoNotesTogetherAreADownStrumTheLowerStringFirstSharingOneNotesPower() {
        let share = Float((0.5).squareRoot())
        XCTAssertEqual(GuitarPhrase.interval(high, low, together: true).picks,
                       [GuitarPhrase.Pick(spot: low, time: 0, share: share),
                        GuitarPhrase.Pick(spot: high, time: strum, share: share)])
    }

    func testAShapeIsStrummedDownLowToHighElevenMillisecondsAString() {
        // Open C, high e first: x32010.
        let phrase = GuitarPhrase.shape([0, 1, 0, 2, 3, nil])
        XCTAssertEqual(phrase.picks.map(\.spot.string), [4, 3, 2, 1, 0], "the A string first, the low E left out")
        XCTAssertEqual(phrase.picks.map(\.spot.fret), [3, 2, 0, 1, 0])
        for (order, pick) in phrase.picks.enumerated() {
            XCTAssertEqual(pick.time, Double(order) * 0.011, accuracy: 1e-12)
            XCTAssertEqual(pick.share, Float((0.2).squareRoot()), accuracy: 1e-7, "five strings share a note's power")
        }
        XCTAssertEqual(GuitarPhrase.shape([0, 1, 0, 2, 3, nil, 5]).picks.count, 5, "a seventh string is left out")
    }

    /// The quiz guitar strikes a chord as the band's guitar strikes it on a down-strum: the same strings,
    /// notes and delays (ADR 0362 D3, D4).
    func testAChordIsStruckAsTheBandStrikesIt() {
        let chords: [(Int, ChordGrip.Quality)] = [(7, .major), (9, .minor), (2, .dom7), (5, .major), (11, .min7),
                                                  (0, .maj7), (4, .minor)]
        for (root, quality) in chords {
            let band = GuitarStrumming.crossed(GuitarStrumming.strings(root: root, quality: quality), by: .strumDown)
            let picks = GuitarPhrase.chord(root: root, quality: quality).picks
            XCTAssertFalse(picks.isEmpty, "\(root) \(quality)")
            XCTAssertEqual(picks.map(\.spot.string), band.map(\.string), "\(root) \(quality): its strings")
            XCTAssertEqual(picks.compactMap { GuitarPhrase.midi($0.spot) }, band.map(\.midi), "\(root) \(quality)")
            XCTAssertEqual(picks.map(\.time), band.map(\.delay), "\(root) \(quality): when the pick reaches each")
        }
    }

    func testAProgressionStrumsEachChordOnItsOwnDownbeatAndLetsGoOfTheStringsItLeavesOut() {
        // G, D, Em, C: D's shape leaves out the A and the low E, C's the low E; G and Em sound all six.
        let chords = [LoopChord(letter: 4), LoopChord(letter: 1), LoopChord(letter: 2, quality: .minor),
                      LoopChord(letter: 0)]
        let phrase = GuitarPhrase.progression(chords)
        XCTAssertEqual(GuitarPhrase.chordSeconds, 1.15, "as the mockup played it")
        XCTAssertEqual(phrase.lifts.map(\.strings), [[4, 5], [5]])
        XCTAssertEqual(phrase.lifts[0].time, 1.15, accuracy: 1e-12)
        XCTAssertEqual(phrase.lifts[1].time, 3.45, accuracy: 1e-12)
        var offset = 0
        for (index, chord) in chords.enumerated() {
            let strum = GuitarPhrase.chord(root: chord.pitchClass, quality: chord.quality).picks
            let played = Array(phrase.picks[offset..<offset + strum.count])
            XCTAssertEqual(played.map(\.spot), strum.map(\.spot), "chord \(index + 1)")
            for (pick, alone) in zip(played, strum) {
                XCTAssertEqual(pick.time, Double(index) * 1.15 + alone.time, accuracy: 1e-12, "chord \(index + 1)")
            }
            offset += strum.count
        }
        XCTAssertEqual(offset, phrase.picks.count, "nothing else is picked")
    }

    /// A chord exercise's Hear (ADR 0414 D3): its own shapes, not the band's of the same chords.
    func testShapesAreStrummedAsTheyreDrawnOneAfterAnother() {
        let barreG: [Int?] = [3, 3, 4, 5, 5, 3], highC: [Int?] = [3, 5, 5, 5, nil, nil]
        let phrase = GuitarPhrase.shapes([barreG, highC])
        XCTAssertEqual(phrase.picks.prefix(6).map(\.spot), GuitarPhrase.shape(barreG).picks.map(\.spot))
        XCTAssertEqual(phrase.picks.dropFirst(6).map(\.spot), GuitarPhrase.shape(highC).picks.map(\.spot))
        XCTAssertEqual(phrase.picks[6].time, GuitarPhrase.chordSeconds, accuracy: 1e-12)
        XCTAssertEqual(phrase.lifts, [GuitarPhrase.Lift(strings: [4, 5], time: GuitarPhrase.chordSeconds)],
                       "the strings the second leaves out ring on under it")
        XCTAssertEqual(GuitarPhrase.shapes([]), GuitarPhrase())
    }

    func testThenPlaysTheNextPhraseFromItsOffset() {
        let joined = GuitarPhrase.note(low).then(.note(high), after: 0.7)
            .then(.interval(low, high, together: true), after: 1.5)
        XCTAssertEqual(joined.picks.map(\.spot), [low, high, low, high])
        XCTAssertEqual(joined.picks.map(\.time), [0, 0.7, 1.5, 1.5 + strum])
        XCTAssertEqual(joined.lastPick, 1.5 + strum, accuracy: 1e-12)
    }
}
