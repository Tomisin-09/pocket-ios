import XCTest
@testable import Pocket

/// The rhythms that take a chord apart (ADR 0431 D2), as Tomisin heard them on the mock-up and said yes: where each strike
/// falls in each meter, what it plays and for how long. Pure.
final class ChordPatternTests: XCTestCase {

    /// A strike a word: where it falls in beats, what it plays, and `~` with how long it sounds if it doesn't ring.
    private func written(_ pattern: ChordPattern, _ beats: Int, bar: Int = 0) -> [String]? {
        pattern.strikes(beatsPerBar: beats, bar: bar)?.map { strike in
            let what = switch strike.stroke {
            case .note(let place): "n\(place)"
            default: "\(strike.stroke)"
            }
            return String(format: "%g ", strike.place) + what + (strike.beats.map { String(format: "~%g", $0) } ?? "")
        }
    }

    func testBoomChickIsTheBassAndThenTheChord() {
        XCTAssertEqual(written(.boomChick, 4), ["0 bass~1", "1 upper~0.7", "2 fifth~1", "3 upper~0.7"])
        XCTAssertEqual(written(.boomChick, 3), ["0 bass", "1 upper~0.8", "2 upper~0.8"], "a waltz")
        XCTAssertEqual(written(.boomChick, 2), ["0 bass~1", "1 upper~0.7"])
        let six = ["0 bass~3", "1 upper~0.8", "2 upper~0.8", "3 fifth~3", "4 upper~0.8", "5 upper~0.8"]
        XCTAssertEqual(written(.boomChick, 6), six, "the bass on each big beat")
        XCTAssertEqual(written(.boomChick, 12)?.count, 12)
        XCTAssertEqual(written(.boomChick, 12)?.filter { $0.hasSuffix("~3") },
                       ["0 bass~3", "3 fifth~3", "6 bass~3", "9 fifth~3"])
    }

    func testBossasChordsFallAroundItsBassOverTwoBars() {
        let bass = ["0 bass~1.9", "2 fifth~1.9"]
        XCTAssertEqual(written(.bossa, 4), bass + ["0 pluck~0.55", "1 pluck~0.55", "2.5 pluck~0.55"])
        XCTAssertEqual(written(.bossa, 4, bar: 1), bass + ["0.5 pluck~0.55", "1.5 pluck~0.55", "3 pluck~0.55"])
        XCTAssertEqual(written(.bossa, 4, bar: 2), written(.bossa, 4), "and round")
    }

    func testStabsAreFiveShortChords() {
        XCTAssertEqual(written(.stabs, 4), ["0 bass~1.4", "2.5 bass~1.2", "0 pluck~0.24", "0.75 pluck~0.24",
                                            "1.5 pluck~0.24", "2.5 pluck~0.24", "3.25 pluck~0.24"])
    }

    func testTheArpeggiosPlayANoteAtATimeAndLetItRing() {
        XCTAssertEqual(written(.upAndDown, 4),
                       ["0 bass", "0.5 n0", "1 n1", "1.5 n2", "2 n1", "2.5 n0", "3 n1", "3.5 n2"])
        XCTAssertEqual(written(.upAndDown, 3), ["0 bass", "0.5 n0", "1 n1", "1.5 n2", "2 n1", "2.5 n0"])
        XCTAssertEqual(written(.upAndDown, 6), ["0 bass", "1 n0", "2 n1", "3 n2", "4 n1", "5 n0"])
        XCTAssertEqual(written(.upAndDown, 12)?.suffix(6), ["6 fifth", "7 n0", "8 n1", "9 n2", "10 n1", "11 n0"])
        XCTAssertEqual(written(.rolling, 4),
                       ["0 bass", "0.5 n0", "1 n1", "1.5 n2", "2 fifth", "2.5 n0", "3 n1", "3.5 n2"])
        XCTAssertEqual(written(.travis, 4), ["0 bass", "0 n2", "1 middle", "1.5 n1",
                                             "2 alternate", "2.5 n2", "3 middle", "3.5 n1"])
    }

    /// Which meters each has a bar in: in any other it plays On 1.
    func testTheMetersEachPlaysIn() {
        let meters = TimeSignature.presets.map(\.beats)
        let playsIn = { (rhythm: ChordRhythm) in meters.filter { rhythm.plays(beatsPerBar: $0) }.sorted() }
        XCTAssertEqual(playsIn(.boomChick), [2, 3, 4, 6, 12])
        XCTAssertEqual(playsIn(.upAndDown), [3, 4, 6, 12])
        XCTAssertEqual(playsIn(.twoFeel), [4, 6, 12])
        for rhythm in [ChordRhythm.onOne, .own] { XCTAssertEqual(playsIn(rhythm), [2, 3, 4, 5, 6, 7, 12]) }
        for rhythm in [ChordRhythm.charleston, .push, .mix, .bossa, .stabs, .rolling, .travis, .folk, .downUp,
                       .reggae] {
            XCTAssertEqual(playsIn(rhythm), [4], "\(rhythm)")
        }
        XCTAssertEqual(ChordRhythm.travis.heard(beatsPerBar: 4), .travis)
        XCTAssertEqual(ChordRhythm.travis.heard(beatsPerBar: 3), .onOne)
    }

    /// Every bar begins on its bass, so a chord is heard to change where a pattern begins; every strike is inside the bar and
    /// over before it ends; and the strikes of a beat come in the order they're played, as the hands read them.
    func testEveryBarBeginsOnItsBassAndStaysInside() throws {
        for pattern in ChordPattern.allCases {
            for beats in 1...16 {
                for bar in 0..<2 {
                    guard let strikes = pattern.strikes(beatsPerBar: beats, bar: bar) else { continue }
                    let name = "\(pattern) in \(beats)"
                    XCTAssertEqual(strikes.first?.stroke, .bass, name)
                    XCTAssertEqual(strikes.first?.place, 0, name)
                    XCTAssertFalse(strikes.contains { $0.isLoud || $0.stroke.isMuted }, name)
                    for strike in strikes {
                        XCTAssertLessThan(strike.beat, beats, name)
                        XCTAssertLessThanOrEqual(strike.place + (strike.beats ?? 0), Double(beats), name)
                    }
                    for beat in 0..<beats {
                        let places = strikes.filter { $0.beat == beat }.map(\.place)
                        XCTAssertEqual(places, places.sorted(), name)
                    }
                }
            }
        }
    }

    func testAStrikeFallsOnAFourthOfABeatAndEndsAfterItsLength() {
        let strike = ChordStrike(2.75, .pluck, for: 0.24)
        XCTAssertEqual([strike.beat, strike.fourth], [2, 3])
        XCTAssertEqual(strike.place, 2.75)
        XCTAssertEqual(strike.end(from: 5_000, framesPerBeat: 1_000), 5_240)
        XCTAssertNil(ChordStrike(0, .bass).end(from: 5_000, framesPerBeat: 1_000), "it rings")
    }
}
