import XCTest
@testable import Pocket

/// A beat drawn for its card: a groove (ADR 0430 D2) or a chord rhythm (ADR 0431 D5), which lanes it has, what they're called
/// and where its notes fall.
final class BeatPictureTests: XCTestCase {

    /// "Snare: 1h 3h", each dot by the beat of the two bars it falls on, from 0, and how hard it's struck.
    private func drawn(_ groove: DrumGroove, beatsPerBar: Int = 4) -> [String] {
        drawn(BeatPicture(groove, beatsPerBar: beatsPerBar))
    }

    private func drawn(_ picture: BeatPicture) -> [String] {
        let beats = Double(BeatPicture.bars * picture.beatsPerBar)
        return picture.lanes.map { lane in
            let dots = lane.dots.map { dot in
                String(format: "%g", (dot.place * beats * 100).rounded() / 100) + dot.strength.rawValue
            }
            return "\(lane.name): " + dots.joined(separator: " ")
        }
    }

    func testABarIsDrawnTwiceInThreeLanes() {
        XCTAssertEqual(drawn(.plainRock), [
            "Hi-hat: 0m 0.5s 1m 1.5s 2m 2.5s 3m 3.5s 4m 4.5s 5m 5.5s 6m 6.5s 7m 7.5s",
            "Snare: 1h 3h 5h 7h",
            "Kick: 0h 2m 2.5m 4h 6m 6.5m"
        ])
    }

    /// The skip beat falls two thirds of the way through. Its foot on the hi-hat shares the ride's lane, and the rim is
    /// what its middle lane plays.
    func testAGroovesOwnSwingIsDrawn() {
        XCTAssertEqual(drawn(.jazz), [
            "Ride: 0m 1h 1m 1.67s 2m 3h 3m 3.67s 4m 5h 5m 5.67s 6m 7h 7m 7.67s",
            "Rim: 3m 7m",
            "Kick: 0s 1s 2s 3s 4s 5s 6s 7s"
        ])
    }

    func testTwoBarsThatDifferAreDrawnAsTheyAre() {
        let kick = BeatPicture(.named(.rock), beatsPerBar: 4).lanes.last
        XCTAssertEqual(kick?.name, "Kick")
        XCTAssertEqual(kick?.dots.map { $0.place * 8 }, [0, 2, 4, 6, 6.5], "the second bar has one more")
    }

    /// 12/8 in four: a beat is three of its eighths. Asked for in a meter it rests in, it's drawn in its own.
    func testAGrooveIsDrawnInTheMeterItPlaysIn() {
        let blues = DrumGroove.sample[2]
        XCTAssertEqual(drawn(blues).last, "Kick: 0h 2h 4h 6h")
        XCTAssertEqual(drawn(blues, beatsPerBar: 12).last, "Kick: 0h 6h 12h 18h")
        XCTAssertEqual(BeatPicture(blues, beatsPerBar: 3), BeatPicture(blues, beatsPerBar: 12))
    }

    func testALaneNothingPlaysInIsLeftOut() {
        let kickOnly = DrumGroove(id: DrumGroove.Name("kick"), title: "Kick", detail: "", beatsPerBar: 4,
                                  hits: [DrumGroove.Hit(0, .onBeat, .kick, .hard)], trimDecibels: 0)
        XCTAssertEqual(drawn(kickOnly), ["Kick: 0h 4h"])
        XCTAssertEqual(drawn(.named(DrumGroove.Name("samba"))), [], "a groove from a newer app")
    }

    func testEveryGrooveHasAPictureThatFits() {
        for groove in DrumGroove.all {
            let lanes = BeatPicture(groove, beatsPerBar: groove.beatsPerBar).lanes
            XCTAssertTrue((2...3).contains(lanes.count), groove.title)
            XCTAssertEqual(Set(lanes.map(\.name)).count, lanes.count, groove.title)
            for dot in lanes.flatMap(\.dots) { XCTAssertTrue((0..<1).contains(dot.place), groove.title) }
        }
    }

    // MARK: - A chord rhythm

    private func drawn(_ rhythm: ChordRhythm, _ sound: ChordSound = .guitar, _ beats: Int = 4) -> [String] {
        drawn(BeatPicture(rhythm, on: sound, beatsPerBar: beats))
    }

    /// One lane where the whole chord is struck, `h` a chord that rings. Push brings the next bar's in on the last *and*.
    func testAFigureIsOneLane() {
        XCTAssertEqual(drawn(.onOne), ["Chord: 0h 4h"])
        XCTAssertEqual(drawn(.charleston), ["Chord: 0h 1.5h 4h 5.5h"])
        XCTAssertEqual(drawn(.push), ["Chord: 0h 2h 3.5h 6h 7.5h"])
        XCTAssertEqual(drawn(.twoFeel, .keys, 6), ["Chord: 0h 3h 6h 9h"])
        XCTAssertEqual(drawn(.charleston, .keys, 3), ["Chord: 0h 3h"], "On 1, which is what it plays there")
    }

    /// Mix is the four it picks from, one to a lane.
    func testMixIsTheFourItPicksFrom() {
        XCTAssertEqual(drawn(.mix), ["On 1: 0h 4h", "Two-feel: 0h 2h 4h 6h", "Charleston: 0h 1.5h 4h 5.5h",
                                     "Push: 0h 2h 3.5h 6h 7.5h"])
    }

    /// The chord over its bass, a short chord a small dot, and Bossa's two bars as they differ.
    func testAPatternIsItsChordOverItsBass() {
        XCTAssertEqual(drawn(.boomChick), ["Chord: 1h 3h 5h 7h", "Bass: 0h 2h 4h 6h"])
        XCTAssertEqual(drawn(.bossa), ["Chord: 0m 1m 2.5m 4.5m 5.5m 7m", "Bass: 0h 2h 4h 6h"])
        XCTAssertEqual(drawn(.stabs, .keys), ["Chord: 0m 0.75m 1.5m 2.5m 3.25m 4m 4.75m 5.5m 6.5m 7.25m",
                                              "Bass: 0h 2.5h 4h 6.5h"])
    }

    /// A lane for each string picked, or each finger on the keys.
    func testAnArpeggioIsALaneForEachNote() {
        XCTAssertEqual(drawn(.upAndDown, .guitar, 3), ["1st: 1.5h 4.5h", "2nd: 1h 2h 4h 5h", "3rd: 0.5h 2.5h 3.5h 5.5h",
                                                       "Bass: 0h 3h"])
        XCTAssertEqual(BeatPicture(.rolling, on: .keys, beatsPerBar: 4).lanes.map(\.name),
                       ["High", "Middle", "Low", "Bass"])
        XCTAssertEqual(drawn(.travis), ["1st: 0h 2.5h 4h 6.5h", "2nd: 1.5h 3.5h 5.5h 7.5h", "4th: 1h 3h 5h 7h",
                                        "Bass: 0h 2h 4h 6h"])
    }
}
