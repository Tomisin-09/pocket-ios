import XCTest
@testable import Pocket

/// The keys' hands (ADR 0431 D2): which keys each stroke plays, how loud, and what it lets go of. On a toy clock, 1 000
/// frames to a beat. Pure.
final class KeysHandsTests: XCTestCase {

    private typealias Note = ChordSchedule.Note
    private let cMajor = LoopChord(letter: 0)
    private let gSeven = LoopChord(letter: 4, quality: .dom7)

    /// Play strikes in turn, each `at` a frame, and return every note.
    private func played(_ strikes: [Struck]) -> [Note] {
        var hands = KeysHands()
        var notes: [Note] = []
        for each in strikes {
            hands.play(each.strike, each.chord, at: each.frame, framesPerBeat: 1_000, notes: &notes)
        }
        return notes
    }

    private func keys(_ stroke: ChordStroke, _ chord: LoopChord) -> [Int] {
        played([Struck(0, ChordStrike(0, stroke), chord)]).map(\.midi)
    }

    func testWhatEachStrokePlays() {
        let voiced = KeysVoicing.notes(root: 0, quality: .major, after: nil)
        XCTAssertEqual(keys(.strumDown, cMajor), [voiced.bass] + voiced.upper, "both hands")
        XCTAssertEqual(keys(.strumUp, cMajor), [voiced.bass] + voiced.upper, "a key has no up-stroke")
        XCTAssertEqual(keys(.upper, cMajor), voiced.upper)
        XCTAssertEqual(keys(.pluck, cMajor), voiced.upper)
        XCTAssertEqual(keys(.bass, cMajor), [36])
        XCTAssertEqual(keys(.fifth, cMajor), [43])
        XCTAssertEqual((0..<3).map { keys(.note($0), cMajor) }, voiced.upper.map { [$0] }, "low to high")
        let seventh = KeysVoicing.notes(root: 7, quality: .dom7, after: nil).upper
        XCTAssertEqual(keys(.note(2), gSeven), [seventh[seventh.count - 1]], "the third is always the highest")
    }

    /// The left hand's other note is the chord's own fifth, in the same low octave as its root.
    func testTheLowFifthIsTheChordsOwn() {
        let fifth = { (letter: Int, quality: ChordGrip.Quality) in
            self.keys(.fifth, LoopChord(letter: letter, quality: quality))
        }
        XCTAssertEqual(fifth(0, .major), [43])
        XCTAssertEqual(fifth(3, .major), [36], "F's C is the one below it")
        XCTAssertEqual(fifth(0, .diminished), [42])
        XCTAssertEqual(fifth(0, .augmented), [44])
        for quality in ChordGrip.Quality.allCases {
            for root in 0..<12 {
                let low = KeysVoicing.lowFifth(root: root, quality: quality)
                XCTAssertTrue(KeysVoicing.isLow(low) && low >= KeysVoicing.lowestBass, "\(quality) \(root)")
                let voiced = KeysVoicing.notes(root: root, quality: quality, after: nil)
                XCTAssertTrue(KeysVoicing.isLow(voiced.bass))
                XCTAssertFalse(voiced.upper.contains(where: KeysVoicing.isLow), "\(quality) \(root)")
            }
        }
    }

    /// One note, or the right hand, is turned up to be heard beside a whole chord; the player's louder ones a little more.
    func testHowLoudEachIs() throws {
        let gain = { (strike: ChordStrike) in try XCTUnwrap(self.played([Struck(0, strike, self.cMajor)]).first).gain }
        XCTAssertEqual(try gain(ChordStrike(0, .strumDown)), 1)
        XCTAssertEqual(try gain(ChordStrike(0, .upper)), 1)
        XCTAssertEqual(Double(try gain(ChordStrike(0, .bass))), 1.334, accuracy: 0.001)
        XCTAssertEqual(Double(try gain(ChordStrike(0, .note(1)))), 1.479, accuracy: 0.001)
        XCTAssertEqual(Double(try gain(ChordStrike(0, .pluck))), 1.216, accuracy: 0.001)
        XCTAssertEqual(Double(try gain(ChordStrike(0, .strumDown, loud: true))), 1.349, accuracy: 0.001)
    }

    /// A bar is turned down where it strikes a chord on every beat or a note on every eighth, and one as sparse as a comp isn't
    /// (ADR 0431 D7).
    func testABusyBarIsTurnedDown() {
        let turnedDown = { (rhythm: ChordRhythm, beats: Int) in
            let loop = ChordLoop(chords: [self.cMajor], on: .keys, rhythm)
            let gains = loop.strikes(beatsPerBar: beats)?.map(\.gain) ?? []
            XCTAssertEqual(Set(gains).count, 1, "\(rhythm) in \(beats): the balance inside it stays")
            return gains.first == KeysHands.busyGain
        }
        for busy in [ChordRhythm.bossa, .stabs, .upAndDown, .rolling, .own] {
            XCTAssertTrue(turnedDown(busy, 4), busy.label)
        }
        XCTAssertEqual([2, 3, 4, 6, 12].filter { turnedDown(.boomChick, $0) }, [6, 12],
                       "a chord on every eighth but the bass's")
        XCTAssertEqual([3, 4, 6, 12].filter { turnedDown(.upAndDown, $0) }, [3, 4, 6, 12])
        XCTAssertNil(ChordLoop(chords: [cMajor], on: .keys, .twoFeel).strikes(beatsPerBar: 4), "a comp writes no bar")

        let own = { (slots: [Int]) in
            var loop = ChordLoop(chords: [self.cMajor], on: .keys, .own)
            loop.own.set(slots.compactMap(OwnRhythm.Slot.init), beatsPerBar: 4)
            return Set(loop.strikes(beatsPerBar: 4)?.map(\.gain) ?? [])
        }
        XCTAssertEqual(own([1, 0, 0, 0, 0, 0, 0, 0]), [1], "On 1's level")
        XCTAssertEqual(own([1, 0, 0, 1, 0, 0, 1, 0]), [1])
        XCTAssertEqual(own([1, 0, 1, 0, 1, 0, 1, 0]), [KeysHands.busyGain])
    }

    func testAStrikeWithALengthEndsAfterIt() {
        XCTAssertEqual(Set(played([Struck(500, ChordStrike(0, .pluck, for: 0.24), cMajor)]).map(\.end)), [740])
        XCTAssertEqual(Set(played([Struck(500, ChordStrike(0, .pluck), cMajor)]).map(\.end)), [.max])
    }

    /// A note at a time, each rings over the last, and only the same key struck again stops itself.
    func testNotesPickedRingOverEachOther() {
        let notes = played([Struck(0, ChordStrike(0, .bass), cMajor), Struck(500, ChordStrike(0.5, .note(0)), cMajor),
                            Struck(1_000, ChordStrike(1, .note(1)), cMajor),
                            Struck(1_500, ChordStrike(1.5, .note(0)), cMajor),
                            Struck(2_000, ChordStrike(2, .fifth), cMajor)])
        XCTAssertEqual(notes.map(\.end), [2_000, 1_500, .max, .max, .max],
                       "the bass until the low note after it, the first note until it's struck again")
    }

    /// The right hand struck again lets go of its own notes and leaves the bass; both hands let go of everything.
    func testTheRightHandLeavesTheBassRinging() {
        let notes = played([Struck(0, ChordStrike(0, .bass), cMajor), Struck(0, ChordStrike(0, .pluck), cMajor),
                            Struck(1_000, ChordStrike(1, .pluck), cMajor)])
        XCTAssertEqual(notes.map(\.end), [.max, 1_000, 1_000, 1_000, .max, .max, .max])
        let both = played([Struck(0, ChordStrike(0, .bass), cMajor), Struck(1_000, ChordStrike(1, .strumDown), cMajor)])
        XCTAssertEqual(both.first?.end, 1_000)
    }

    /// A new chord lets go of the last one whole, whichever note brings it in, and its hand moves the least it can.
    func testANewChordLetsGoOfTheLast() {
        let notes = played([Struck(0, ChordStrike(0, .strumDown), cMajor),
                            Struck(1_000, ChordStrike(0, .note(0)), gSeven)])
        XCTAssertEqual(Set(notes.dropLast().map(\.end)), [1_000])
        let first = KeysVoicing.notes(root: 0, quality: .major, after: nil).upper
        XCTAssertEqual(notes.last?.midi, KeysVoicing.notes(root: 7, quality: .dom7, after: first).upper[0])
    }

    /// Placed late beside the strike after it, as a fill that waited can leave them, neither stops the other.
    func testTwoStrikesAtTheSameMomentBothSound() {
        let notes = played([Struck(0, ChordStrike(0, .bass), cMajor), Struck(0, ChordStrike(0.5, .note(0)), cMajor)])
        XCTAssertEqual(notes.map(\.end), [.max, .max])
    }
}
