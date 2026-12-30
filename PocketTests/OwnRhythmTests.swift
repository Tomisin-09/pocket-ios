import XCTest
@testable import Pocket

/// **Yours** (ADR 0431 D3): the player's own eighths, a tap at a time, each meter with its own bar; what it starts from; and
/// how it's kept with the chords. Pure.
final class OwnRhythmTests: XCTestCase {

    private func numbers(_ own: OwnRhythm, _ beats: Int = 4) -> [Int] { own.slots(beatsPerBar: beats).map(\.rawValue) }

    private func loop(_ sound: ChordSound = .guitar, _ rhythm: ChordRhythm = .own) -> ChordLoop {
        ChordLoop(chords: [LoopChord(letter: 0)], on: sound, rhythm)
    }

    func testWhatItStartsAs() {
        XCTAssertEqual(numbers(OwnRhythm()), [2, 0, 1, 1, 1, 0, 1, 1], "down, down-up, down, down-up")
        XCTAssertEqual(numbers(OwnRhythm(), 3), [2, 0, 1, 1, 1, 0])
        XCTAssertEqual(numbers(OwnRhythm(), 6), [2, 1, 1, 2, 1, 1], "the metronome's beats are 6/8's eighths")
        XCTAssertEqual(numbers(OwnRhythm(), 12), [2, 1, 1, 2, 1, 1, 2, 1, 1, 2, 1, 1])
        XCTAssertEqual(numbers(OwnRhythm(), 7), [2, 1, 1, 1, 2, 1, 1], "louder on 7/8's own strong ones")
        XCTAssertEqual(numbers(OwnRhythm(), 5).count, 10)
        XCTAssertFalse(OwnRhythm().isSet(beatsPerBar: 4))
    }

    func testATapGoesRoundOutPlayedLouder() {
        var own = OwnRhythm()
        own.tap(1, beatsPerBar: 4)
        XCTAssertEqual(numbers(own), [2, 1, 1, 1, 1, 0, 1, 1], "played")
        own.tap(1, beatsPerBar: 4)
        XCTAssertEqual(numbers(own)[1], 2, "louder")
        own.tap(1, beatsPerBar: 4)
        XCTAssertEqual(numbers(own)[1], 0, "and out again")
        own.tap(8, beatsPerBar: 4)
        XCTAssertEqual(numbers(own).count, 8, "no ninth eighth")
        XCTAssertEqual(numbers(own, 3), [2, 0, 1, 1, 1, 0], "3/4's own bar is untouched")
        XCTAssertTrue(own.isSet(beatsPerBar: 4))
        XCTAssertFalse(own.isSet(beatsPerBar: 3))
    }

    /// Down on the beat and up between, so the guitar's hand never turns back; in 6/8 it alternates through the eighths.
    func testItsStrikes() {
        let four = OwnRhythm().strikes(beatsPerBar: 4)
        XCTAssertEqual(four.map(\.place), [0, 1, 1.5, 2, 3, 3.5])
        XCTAssertEqual(four.map(\.stroke), [.strumDown, .strumDown, .strumUp, .strumDown, .strumDown, .strumUp])
        XCTAssertEqual(four.map(\.isLoud), [true, false, false, false, false, false])
        XCTAssertTrue(four.allSatisfy { $0.beats == nil }, "each rings until the next")
        let six = OwnRhythm().strikes(beatsPerBar: 6)
        XCTAssertEqual(six.map(\.place), [0, 1, 2, 3, 4, 5])
        XCTAssertEqual(six.map(\.stroke), [.strumDown, .strumUp, .strumDown, .strumUp, .strumDown, .strumUp])
    }

    func testTheBarsToBeginFrom() {
        XCTAssertEqual(OwnRhythm.Start.allCases.map(\.label), ["Every beat", "3-3-2", "Off the beat"])
        XCTAssertEqual(OwnRhythm.Start.allCases.map { $0.slots.map(\.rawValue) },
                       [[1, 0, 1, 0, 1, 0, 1, 0], [1, 0, 0, 1, 0, 0, 1, 0], [0, 1, 0, 1, 0, 1, 0, 1]])
        var own = OwnRhythm()
        own.set(OwnRhythm.Start.threeThreeTwo.slots, beatsPerBar: 4)
        XCTAssertEqual(own.strikes(beatsPerBar: 4).map(\.place), [0, 1.5, 3])
        own.set(OwnRhythm.Start.everyBeat.slots, beatsPerBar: 3)
        XCTAssertFalse(own.isSet(beatsPerBar: 3), "eight eighths aren't a bar of 3/4")
    }

    /// Picked over a strum, it begins as that strum, to change from there; over anything else, or once it's been set, as it is.
    func testPickedOverAStrumItBeginsAsThatStrum() {
        var chords = loop(.guitar, .folk)
        chords.pick(.own, beatsPerBar: 4)
        XCTAssertEqual(chords.guitarRhythm, .own)
        XCTAssertEqual(numbers(chords.own), [1, 0, 1, 1, 0, 1, 1, 1], "Folk")
        chords.pick(.downUp, beatsPerBar: 4)
        chords.pick(.own, beatsPerBar: 4)
        XCTAssertEqual(numbers(chords.own), [1, 0, 1, 1, 0, 1, 1, 1], "still what it was")

        var other = loop(.guitar, .travis)
        other.pick(.own, beatsPerBar: 4)
        XCTAssertFalse(other.own.isSet(beatsPerBar: 4))
        var waltz = loop(.guitar, .folk)
        waltz.pick(.own, beatsPerBar: 3)
        XCTAssertFalse(waltz.own.isSet(beatsPerBar: 3), "Folk plays On 1 in 3/4, so there's no strum to begin from")
    }

    /// The keys and the guitar play the same one, and off-beats alone are turned up on the guitar, as Reggae's are.
    func testBothSoundsPlayIt() throws {
        var chords = loop(.keys)
        chords.guitarRhythm = .own
        chords.own.set(OwnRhythm.Start.offTheBeat.slots, beatsPerBar: 4)
        XCTAssertEqual(Set(chords.strikes(beatsPerBar: 4)?.map(\.gain) ?? []), [KeysHands.busyGain])
        chords.sound = .guitar
        XCTAssertEqual(chords.strikes(beatsPerBar: 4)?.map(\.place), [0.5, 1.5, 2.5, 3.5])
        XCTAssertEqual(chords.strikes(beatsPerBar: 4)?.map(\.gain),
                       Array(repeating: GuitarStrumming.upsAloneGain, count: 4))
        chords.own.tap(0, beatsPerBar: 4)
        XCTAssertEqual(try XCTUnwrap(chords.strikes(beatsPerBar: 4)).map(\.gain), [1, 1, 1, 1, 1], "a down among them")
    }

    // MARK: - Kept with the chords

    func testItsKeptWithTheChordsAndReadBack() throws {
        var chords = loop()
        let untouched = try XCTUnwrap(String(data: JSONEncoder().encode(chords), encoding: .utf8))
        XCTAssertFalse(untouched.contains(#""own":{"#), "nothing to keep until it's changed")
        chords.own.tap(1, beatsPerBar: 4)
        chords.own.tap(0, beatsPerBar: 6)
        let data = try JSONEncoder().encode(chords)
        XCTAssertEqual(try JSONDecoder().decode(ChordLoop.self, from: data), chords)
        let written = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertEqual((written?["own"] as? [String: [Int]])?["4"], [2, 1, 1, 1, 1, 0, 1, 1],
                       "by its beats, as numbers")
    }

    /// A preset can come from anyone (ADR 0356 D7): what can't be a bar is left out, and the rest of the chords still read.
    func testABarThatIsntOneIsLeftOut() throws {
        let read = { (own: String) in
            try JSONDecoder().decode(ChordLoop.self, from: Data(
                #"{"bars":[null],"key":0,"rhythm":"own","sound":"keys","own":\#(own)}"#.utf8))
        }
        let odd = try read(#"{"4":[2,0,9,-1,1,0,1,1],"3":[1,1],"0":[],"99":[1],"6":[1,1,1,1,1,1]}"#)
        XCTAssertEqual(numbers(odd.own), [2, 0, 0, 0, 1, 0, 1, 1], "a number that isn't a slot is left out")
        XCTAssertEqual(Set(odd.own.bars.keys), [4, 6])
        for unreadable in ["7", #""loud""#, "[1,2]", "null", #"{"four":[1]}"#] {
            let chords = try read(unreadable)
            XCTAssertEqual(chords.own, OwnRhythm(), unreadable)
            XCTAssertEqual(chords.rhythm, .own, unreadable)
        }
    }

    func testWhatVoiceOverSaysOfAnEighth() {
        XCTAssertEqual(OwnRhythm.Slot.allCases.map(\.spoken), ["left out", "played", "louder"])
    }
}
