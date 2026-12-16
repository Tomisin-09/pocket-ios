import XCTest
@testable import Pocket

/// When the keys strike (ADR 0358 D2, D7): each rhythm's strikes on the beats the timeline passes, Push
/// and its first bar, the loop keeping its place through an edit, *Start from* and a loop that shrinks,
/// the notes waiting to load, turning off, late strikes and other meters. On a toy clock: 1 000 frames a
/// second, a beat every 100 frames from frame 1 000, its *and* 50 frames after.
final class ChordScheduleTests: XCTestCase {

    private let rate = 1_000.0
    private let open = ChordSchedule.Reach(rendered: 0, margin: 0)

    private let aMajor = LoopChord(letter: 5)
    private let eMajor = LoopChord(letter: 2)
    private let cMajor = LoopChord(letter: 0)
    private let gMajor = LoopChord(letter: 4)

    private func loop(_ bars: [LoopChord?], _ rhythm: ChordRhythm = .twoFeel) -> ChordLoop {
        ChordLoop(chords: bars, key: 9, rhythm: rhythm)
    }

    private func schedule(_ loop: ChordLoop, ready: Bool = true, seed: UInt64 = 1) -> ChordSchedule {
        ChordSchedule(sampleRate: rate, loop: loop, chordsOn: true, ready: ready, random: SeededRandom(seed: seed))
    }

    /// The beats of bars `from..<to`, four to a bar unless said otherwise; those of `countIn`'s bars are
    /// a count-in's.
    private func beats(bars range: Range<Int>, perBar: Int = 4, countIn: Range<Int> = 0..<0)
        -> [MetronomeTimeline.Beat] {
        range.flatMap { bar in
            (0..<perBar).map { index in
                let sample = Int64(1_000 + (bar * perBar + index) * 100)
                return MetronomeTimeline.Beat(sample: sample, indexInBar: index, beatsPerBar: perBar,
                                              andSample: sample + 50, countsIn: countIn.contains(bar))
            }
        }
    }

    /// Each strike's frame and the root of its chord (its lowest note's pitch class).
    private func strikes(_ schedule: ChordSchedule) -> [Int64: Int] {
        Dictionary(grouping: schedule.notes, by: \.start).mapValues { notes in
            (notes.map(\.midi).min() ?? 0) % 12
        }
    }

    // MARK: - A count-in (ADR 0360 D1)

    /// A ramp's count-in is the click's: bar 1 of the chords is the bar it counts in to.
    func testTheChordsWaitOutACountInAndStartOnTheBarItCountsInTo() {
        var chords = schedule(loop([aMajor, eMajor]))
        chords.pass(beats: beats(bars: 0..<3, countIn: 0..<1), reach: open)
        XCTAssertEqual(strikes(chords), [1_400: 9, 1_600: 9, 1_800: 4, 2_000: 4], "A from the bar after it")
    }

    /// Chords already playing when a ramp starts mid-play play on through its count-in.
    func testChordsAlreadyPlayingPlayOnThroughACountIn() {
        var chords = schedule(loop([aMajor, eMajor]))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        chords.pass(beats: Array(beats(bars: 0..<2, countIn: 1..<2).dropFirst(4)), reach: open)
        XCTAssertEqual(strikes(chords), [1_000: 9, 1_200: 9, 1_400: 4, 1_600: 4])
    }

    // MARK: - The rhythms

    func testTwoFeelStrikesOnOneAndThree() {
        var chords = schedule(loop([aMajor, eMajor]))
        chords.pass(beats: beats(bars: 0..<3), reach: open)
        XCTAssertEqual(strikes(chords), [1_000: 9, 1_200: 9, 1_400: 4, 1_600: 4, 1_800: 9, 2_000: 9])
    }

    func testOnOneCharlestonAndPushStrikeWhereTheTableSays() {
        var onOne = schedule(loop([aMajor, eMajor], .onOne))
        onOne.pass(beats: beats(bars: 0..<2), reach: open)
        XCTAssertEqual(strikes(onOne), [1_000: 9, 1_400: 4])

        var charleston = schedule(loop([aMajor, eMajor], .charleston))
        charleston.pass(beats: beats(bars: 0..<2), reach: open)
        XCTAssertEqual(strikes(charleston), [1_000: 9, 1_150: 9, 1_400: 4, 1_550: 4])
    }

    /// Push: each chord comes in on the *and* of 4 before its bar, and again on 3. The first bar has
    /// nothing before it, so its chord comes on 1.
    func testPushAnticipatesEveryBarButTheFirst() {
        var push = schedule(loop([aMajor, eMajor], .push))
        push.pass(beats: beats(bars: 0..<2), reach: open)
        XCTAssertEqual(strikes(push), [1_000: 9, 1_200: 9, 1_350: 4, 1_600: 4, 1_750: 9])
    }

    func testOtherMetersStrikeOnOneWhateverTheRhythm() {
        var push = schedule(loop([aMajor, eMajor], .push))
        push.pass(beats: beats(bars: 0..<2, perBar: 3), reach: open)
        XCTAssertEqual(strikes(push), [1_000: 9, 1_300: 4])
    }

    /// Mix, seeded: every bar's chord comes in exactly once, on its own 1 or pushed onto the bar before's
    /// *and* of 4, and every strike lands on a place one of the four figures uses.
    func testMixBringsEveryBarInOnceOnAPlaceAFigureUses() {
        for seed in UInt64(1)...UInt64(8) {
            var mix = schedule(loop([aMajor, eMajor, cMajor, gMajor], .mix), seed: seed)
            mix.pass(beats: beats(bars: 0..<32), reach: open)
            let starts = Set(mix.notes.map(\.start))
            for start in starts {
                XCTAssertTrue([0, 150, 200, 350].contains((start - 1_000) % 400), "seed \(seed): \(start)")
            }
            for bar in 0..<32 {
                let onOne = starts.contains(Int64(1_000 + bar * 400))
                let pushed = bar > 0 && starts.contains(Int64(1_000 + bar * 400 - 50))
                XCTAssertTrue(onOne != pushed, "seed \(seed), bar \(bar): on 1 \(onOne), pushed \(pushed)")
            }
        }
    }

    // MARK: - An empty bar rests

    func testAnEmptyBarRestsAndDampsWhatWasSounding() {
        var chords = schedule(loop([aMajor, nil, eMajor]))
        chords.pass(beats: beats(bars: 0..<3), reach: open)
        XCTAssertEqual(strikes(chords), [1_000: 9, 1_200: 9, 1_800: 4, 2_000: 4])
        XCTAssertTrue(chords.notes.filter { $0.start == 1_200 }.allSatisfy { $0.end == 1_400 },
                      "A is damped where the empty bar begins")
    }

    /// Push: nothing is pushed into an empty bar's downbeat, but the chord after it comes in on the empty
    /// bar's *and* of 4. The last bar pushes the first bar's A, going round.
    func testPushSkipsAnEmptyBarAndPushesTheNextChordIntoIt() {
        var push = schedule(loop([aMajor, nil, eMajor], .push))
        push.pass(beats: beats(bars: 0..<3), reach: open)
        XCTAssertEqual(strikes(push), [1_000: 9, 1_200: 9, 1_750: 4, 2_000: 4, 2_150: 9])
    }

    func testAllEmptyStrikesNothing() {
        var chords = schedule(loop([nil, nil]))
        chords.pass(beats: beats(bars: 0..<4), reach: open)
        XCTAssertTrue(chords.notes.isEmpty)
        XCTAssertEqual(chords.strikes, 0)
    }

    // MARK: - A strike holds until the next

    func testAStrikeIsDampedWhereTheNextBegins() throws {
        var chords = schedule(loop([aMajor, eMajor]))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        let first = chords.notes.filter { $0.start == 1_000 }
        XCTAssertEqual(first.count, 4, "the root and three above it")
        XCTAssertTrue(first.allSatisfy { $0.end == 1_200 })
        XCTAssertTrue(chords.notes.filter { $0.start == 1_200 }.allSatisfy { $0.end == .max })
        XCTAssertEqual(chords.dampFrames, 100)
    }

    func testNotesAreLetGoOnceDampedOrRunOut() {
        var chords = schedule(loop([aMajor]))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        chords.pass(beats: [], reach: ChordSchedule.Reach(rendered: 1_299, margin: 0))
        XCTAssertEqual(Set(chords.notes.map(\.start)), [1_000, 1_200], "still damping")
        chords.pass(beats: [], reach: ChordSchedule.Reach(rendered: 1_300, margin: 0))
        XCTAssertEqual(Set(chords.notes.map(\.start)), [1_200])
        let runOut = 1_200 + Int64(ChordSchedule.ringSeconds * 1_000)
        chords.pass(beats: [], reach: ChordSchedule.Reach(rendered: runOut - 1, margin: 0))
        XCTAssertEqual(Set(chords.notes.map(\.start)), [1_200], "still ringing")
        chords.pass(beats: [], reach: ChordSchedule.Reach(rendered: runOut, margin: 0))
        XCTAssertTrue(chords.notes.isEmpty, "a recording that has run out")
    }

    // MARK: - Changes keep the loop's place

    func testAnEditIsHeardFromTheNextDownbeatInItsPlace() {
        var chords = schedule(loop([aMajor, eMajor, aMajor, eMajor]))
        chords.pass(beats: beats(bars: 0..<1).prefix(2).map { $0 }, reach: open)
        chords.change(to: loop([cMajor, gMajor, cMajor, gMajor]), restart: false)
        chords.pass(beats: Array(beats(bars: 0..<1).dropFirst(2)) + beats(bars: 1..<3), reach: open)
        XCTAssertEqual(strikes(chords), [1_000: 9, 1_200: 9, 1_400: 7, 1_600: 7, 1_800: 0, 2_000: 0],
                       "bar 1 finishes on A; bar 2 is G, the new chords from where the loop had got to")
    }

    func testStartFromBeginsAtItsFirstBar() {
        var chords = schedule(loop([aMajor, eMajor, aMajor, eMajor]))
        chords.pass(beats: beats(bars: 0..<2), reach: open)
        chords.change(to: loop([cMajor, gMajor]), restart: true)
        chords.pass(beats: beats(bars: 2..<4), reach: open)
        XCTAssertEqual(strikes(chords)[1_800], 0, "C, the new first bar")
        XCTAssertEqual(strikes(chords)[2_200], 7)
    }

    func testALoopShrunkUnderThePlayingBarGoesBackToBarOne() {
        var chords = schedule(loop([aMajor, eMajor, aMajor, gMajor]))
        chords.pass(beats: beats(bars: 0..<3), reach: open)          // playing bar 3
        chords.change(to: loop([cMajor, eMajor]), restart: false)
        chords.pass(beats: beats(bars: 3..<4), reach: open)
        XCTAssertEqual(strikes(chords)[2_200], 0)
    }

    // MARK: - Coming in and going out

    func testChordsWaitForTheirNotesThenComeInAtTheNextDownbeat() {
        var chords = schedule(loop([aMajor, eMajor]), ready: false)
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        XCTAssertTrue(chords.notes.isEmpty)
        chords.becomeReady()
        chords.pass(beats: beats(bars: 1..<2), reach: open)
        XCTAssertEqual(strikes(chords), [1_400: 9, 1_600: 9], "from bar 1")
    }

    func testTurningOffDampsWhatSoundsAndDropsWhatHasNot() {
        var chords = schedule(loop([aMajor, eMajor]))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        chords.setChordsOn(false, reach: ChordSchedule.Reach(rendered: 1_100, margin: 50))
        XCTAssertEqual(Set(chords.notes.map(\.start)), [1_000])
        XCTAssertTrue(chords.notes.allSatisfy { $0.end == 1_150 })
        chords.pass(beats: beats(bars: 1..<2), reach: ChordSchedule.Reach(rendered: 1_200, margin: 0))
        XCTAssertFalse(chords.notes.contains { $0.start > 1_000 }, "nothing more while off")

        chords.setChordsOn(true, reach: open)
        chords.pass(beats: beats(bars: 2..<3), reach: ChordSchedule.Reach(rendered: 1_700, margin: 0))
        XCTAssertEqual(strikes(chords)[1_800], 9, "back on at the next downbeat, from bar 1")
    }

    func testStoppingDampsAndFinishes() {
        var chords = schedule(loop([aMajor]))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        chords.finish(reach: ChordSchedule.Reach(rendered: 1_300, margin: 0))
        XCTAssertFalse(chords.finished)
        chords.pass(beats: beats(bars: 1..<2), reach: ChordSchedule.Reach(rendered: 1_400, margin: 0))
        XCTAssertTrue(chords.finished)
    }

    func testAStrikeTheAudioThreadHasPassedIsPlacedLateAndCounted() {
        var chords = schedule(loop([aMajor]))
        chords.pass(beats: beats(bars: 0..<1).prefix(1).map { $0 }, reach: open)
        let passed = ChordSchedule.Reach(rendered: 1_200, margin: 30)
        chords.pass(beats: Array(beats(bars: 0..<1).dropFirst()), reach: passed)
        XCTAssertEqual(Set(chords.notes.map(\.start)), [1_000, 1_230])
        XCTAssertEqual(chords.lateStrikes, 1)
    }

    // MARK: - A locked phone

    /// A locked phone renders 4 096 frames at a time (`docs/audio-gotchas.md`). Played on the real timeline
    /// at 48 kHz, awake for 4 s and then locked, with the render head moving a slice at a time, the audio
    /// thread a whole slice past it and a fill every 10 ms: at the click's own 100 ms look-ahead, strikes
    /// on the beat are placed late once locked, the lag heard on the phone (one on an *and* is known half a
    /// beat sooner, with its beat, and escapes). At the look-ahead the scheduler takes for the slice, none
    /// is, except perhaps one in the moment the phone falls asleep.
    func testOnALockedPhoneStrikesAreOnTime() {
        for bpm in [60, 90, 120, 160, 220] {
            for rhythm in [ChordRhythm.twoFeel, .charleston, .push, .mix] {
                let fixed = played(bpm: bpm, rhythm: rhythm) { _ in 4_800 }
                XCTAssertGreaterThan(fixed.late, 5, "\(bpm) BPM, \(rhythm): the lag reproduces")
                let scaled = played(bpm: bpm, rhythm: rhythm) {
                    MetronomeScheduler.horizonFrames(sampleRate: 48_000, latestSlice: $0)
                }
                XCTAssertGreaterThan(scaled.strikes, 10, "\(bpm) BPM, \(rhythm)")
                XCTAssertLessThanOrEqual(scaled.late, 1, "\(bpm) BPM, \(rhythm): \(scaled.late) of \(scaled.strikes)")
            }
        }
    }

    func testAwakeTheLookAheadStaysTheClicks() {
        XCTAssertEqual(MetronomeScheduler.horizonFrames(sampleRate: 48_000, latestSlice: 512), 4_800)
        XCTAssertEqual(MetronomeScheduler.horizonFrames(sampleRate: 48_000, latestSlice: 4_096), 36_800,
                       "asleep: three slices, and half a second for a fill that waits")
        for rhythm in [ChordRhythm.twoFeel, .push, .mix] {
            XCTAssertEqual(played(bpm: 200, rhythm: rhythm, asleepAfter: 60) { _ in 4_800 }.late, 0, "\(rhythm)")
        }
    }

    /// A minute of four bars on the timeline, slice by slice, the phone locked after `asleepAfter` seconds;
    /// the strikes, and how many were late.
    private func played(bpm: Int, rhythm: ChordRhythm, asleepAfter: Double = 4,
                        horizon: (Int) -> Int64) -> (strikes: Int, late: Int) {
        let rate = 48_000.0
        var timeline = MetronomeTimeline(sampleRate: rate, bpm: bpm, grid: .standard)
        var chords = ChordSchedule(sampleRate: rate, loop: loop([aMajor, eMajor, cMajor, gMajor], rhythm),
                                   chordsOn: true, ready: true, random: SeededRandom(seed: 3))
        let sleeps = Int64(asleepAfter * rate)
        var clock: Int64 = 0
        while clock < Int64(60 * rate) {
            let slice: Int64 = clock < sleeps ? 512 : 4_096
            let render = clock < sleeps ? clock / slice * slice : sleeps + (clock - sleeps) / slice * slice
            let fill = timeline.fillBars(renderSample: render, horizonFrames: horizon(Int(slice)), leadFrames: 2_880)
            chords.pass(beats: fill.beats, reach: ChordSchedule.Reach(rendered: render + slice,
                                                                       margin: slice + DroneFeed.marginPadding))
            clock += 480
        }
        return (chords.strikes, chords.lateStrikes)
    }
}
