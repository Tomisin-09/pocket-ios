import XCTest
@testable import Pocket

/// Two chords in a bar on the band's clock (ADR 0372 D1, D2, D4): every change is struck whatever the comp,
/// once, a comp's later strikes play the second chord, an empty half rests, and a bar too short for its
/// split plays its first chord throughout. On `ChordScheduleTests`' toy clock: 1 000 frames a second, a beat
/// every 100 frames from frame 1 000, its *and* 50 frames after.
final class ChordScheduleSplitTests: XCTestCase {

    private let open = ChordSchedule.Reach(rendered: 0, margin: 0)
    private let aMajor = LoopChord(letter: 5)
    private let eMajor = LoopChord(letter: 2)
    private let cMajor = LoopChord(letter: 0)

    /// A | `second` from `beat`, then C.
    private func loop(second: LoopChord?, beat: Int = 2, _ rhythm: ChordRhythm) -> ChordLoop {
        ChordLoop(bars: [LoopBar(aMajor, split: LoopSplit(beat: beat, chord: second)), LoopBar(cMajor)], key: 9,
                  rhythm: rhythm)
    }

    private func played(_ loop: ChordLoop, bars: Int = 2, perBar: Int = 4) -> ChordSchedule {
        var schedule = ChordSchedule(sampleRate: 1_000, loop: loop, chordsOn: true, ready: true,
                                     random: SeededRandom(seed: 1))
        let beats = (0..<bars).flatMap { bar in
            (0..<perBar).map { index in
                let sample = Int64(1_000 + (bar * perBar + index) * 100)
                return MetronomeTimeline.Beat(sample: sample, indexInBar: index, beatsPerBar: perBar,
                                              andSample: sample + 50, countsIn: false)
            }
        }
        schedule.pass(beats: beats, reach: open)
        return schedule
    }

    /// Each strike's frame and the root of its chord (its lowest note's pitch class).
    private func strikes(_ schedule: ChordSchedule) -> [Int64: Int] {
        Dictionary(grouping: schedule.notes, by: \.start).mapValues { ($0.map(\.midi).min() ?? 0) % 12 }
    }

    func testOnOneStrikesTheSecondChordOnItsBeat() {
        XCTAssertEqual(strikes(played(loop(second: eMajor, .onOne))), [1_000: 9, 1_200: 4, 1_400: 0])
    }

    func testTwoFeelStrikesTheSecondChordOnceWhereItStrikesAnyway() {
        let schedule = played(loop(second: eMajor, .twoFeel))
        XCTAssertEqual(strikes(schedule), [1_000: 9, 1_200: 4, 1_400: 0, 1_600: 0])
        let onOne = schedule.notes.filter { $0.start == 1_000 }.count
        XCTAssertEqual(schedule.notes.filter { $0.start == 1_200 }.count, onOne, "struck once, not twice")
    }

    func testCharlestonsLaterStrikePlaysTheSecondChord() {
        // Charleston strikes on 1 and the *and* of 2: a split on beat 2 changes the *and*'s chord too.
        XCTAssertEqual(strikes(played(loop(second: eMajor, beat: 1, .charleston))),
                       [1_000: 9, 1_100: 4, 1_150: 4, 1_400: 0, 1_550: 0])
    }

    func testAnEmptySecondHalfRests() {
        let schedule = played(loop(second: nil, .onOne))
        XCTAssertEqual(strikes(schedule), [1_000: 9, 1_400: 0])
        XCTAssertTrue(schedule.notes.filter { $0.start == 1_000 }.allSatisfy { $0.end == 1_200 },
                      "A is damped where the empty half begins")
    }

    func testTheSameChordTwiceIsNoChange() {
        XCTAssertEqual(strikes(played(loop(second: aMajor, .onOne))), [1_000: 9, 1_400: 0])
    }

    func testThreeFourSplitsAfterTwoBeatsAndABarTooShortNeverReachesItsSplit() {
        XCTAssertEqual(strikes(played(loop(second: eMajor, .twoFeel), perBar: 3)), [1_000: 9, 1_200: 4, 1_300: 0])
        XCTAssertEqual(strikes(played(loop(second: eMajor, beat: 3, .onOne), perBar: 3)), [1_000: 9, 1_300: 0],
                       "beat 4 isn't in a bar of 3")
    }
}
