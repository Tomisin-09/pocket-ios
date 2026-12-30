import XCTest
@testable import Pocket

/// The chords ride the scheduler's fills, and a phone asleep or waking lets a fill wait (the phone pass of
/// 2026-12-13, ADR 0362 D8): fills that come every 10 ms awake waited 300 to 370 ms asleep, 323 ms just as the
/// phone woke and 329 ms soon after, and a strum came in 90 ms late. Played on the phone's own timeline: 44.1 kHz
/// through the converter, slices of 941 frames awake and 3 764 asleep, the render head moving a slice at a time
/// and the audio thread a whole slice past it, a fill every 10 ms except where the phone made one wait.
final class ChordScheduleWakeTests: XCTestCase {

    private let rate = 44_100.0
    private let chords = [LoopChord(letter: 5), LoopChord(letter: 2), LoopChord(letter: 0), LoopChord(letter: 4)]

    /// Awake 4 s, asleep until 30 s, then awake to 40 s; the waits the phone read, as (when, how long), in seconds.
    private let sleeps = 4.0
    private let wakes = 30.0
    private let waits: [(at: Double, seconds: Double)] = [(9, 0.367), (17.5, 0.3), (24, 0.35), (29.8, 0.323),
                                                          (31, 0.329)]

    private func keys(_ rhythm: ChordRhythm) -> ChordLoop {
        ChordLoop(chords: chords, key: 9, rhythm: rhythm)
    }

    private func guitar(_ rhythm: ChordRhythm) -> ChordLoop {
        var loop = ChordLoop(chords: chords, key: 9, rhythm: .twoFeel)
        loop.sound = .guitar
        loop.guitarRhythm = rhythm
        return loop
    }

    private var loops: [(String, ChordLoop)] {
        [ChordRhythm.twoFeel, .charleston, .push, .mix, .bossa, .stabs].map { ("keys \($0)", keys($0)) }
            + [ChordRhythm.folk, .downUp, .reggae, .own, .upAndDown, .travis].map { ("guitar \($0)", guitar($0)) }
    }

    /// The strikes of a play, and the times, in seconds, at which strikes were placed late.
    private func played(_ loop: ChordLoop, bpm: Int,
                        horizon: (_ latest: Int, _ render: Int64) -> Int64) -> (strikes: Int, late: [Double]) {
        var timeline = MetronomeTimeline(sampleRate: rate, bpm: bpm, grid: .standard)
        var schedule = ChordSchedule(sampleRate: rate, loop: loop, chordsOn: true, ready: true,
                                     random: SeededRandom(seed: 3))
        let asleep = Int64(sleeps * rate)..<Int64(wakes * rate)
        var heads: [Int64] = []                       // where each slice starts
        var head: Int64 = 0
        while head < Int64(41 * rate) {
            heads.append(head)
            head += asleep.contains(head) ? 3_764 : 941
        }
        var pending = waits.map { (at: Int64($0.at * rate), frames: Int64($0.seconds * rate)) }
        var late: [Double] = []
        var clock: Int64 = 0
        var index = 0
        while clock < Int64(40 * rate) {
            while heads[index + 1] <= clock { index += 1 }
            let render = heads[index]
            let slice = Int(heads[index + 1] - render)
            let fill = timeline.fillBars(renderSample: render, horizonFrames: horizon(slice, render),
                                         leadFrames: 2_646)
            let before = schedule.lateStrikes
            schedule.pass(beats: fill.beats, reach: ChordSchedule.Reach(
                rendered: render + Int64(slice),
                margin: Int64(max(slice, DroneFeed.smallestSlice)) + DroneFeed.marginPadding))
            late += Array(repeating: Double(clock) / rate, count: schedule.lateStrikes - before)
            if let wait = pending.first, wait.at <= clock + 441 {
                pending.removeFirst()
                clock += wait.frames
            } else {
                clock += 441
            }
        }
        return (schedule.strikes, late)
    }

    /// The look-ahead the scheduler takes: asleep, three slices and the wait, kept for 3 s after waking.
    private func shipped() -> (Int, Int64) -> Int64 {
        var lookAhead = LookAheadSlice()
        return { latest, render in
            MetronomeScheduler.horizonFrames(sampleRate: self.rate, latestSlice: lookAhead.slice(
                latest: latest, render: render, sampleRate: self.rate))
        }
    }

    /// As it was before the phone pass: three slices, with nothing for a fill that waits, and nothing kept.
    private func threeSlices(_ latest: Int, _: Int64) -> Int64 {
        max(Int64(0.1 * rate), 3 * Int64(latest) + 2 * DroneFeed.marginPadding)
    }

    func testThroughSleepAndWakingNoStrikeIsLateButOneAsItFallsAsleep() {
        for bpm in [60, 90, 120, 160, 220] {
            for (name, loop) in loops {
                let play = played(loop, bpm: bpm, horizon: shipped())
                XCTAssertGreaterThan(play.strikes, 15, "\(bpm) BPM, \(name)")
                let afterFalling = play.late.filter { $0 > sleeps + 0.2 }
                XCTAssertEqual(afterFalling, [], "\(bpm) BPM, \(name): late at \(afterFalling)")
                XCTAssertLessThanOrEqual(Set(play.late).count, 1, "\(bpm) BPM, \(name): late at \(play.late)")
            }
        }
    }

    func testThreeSlicesAloneLeaveStrikesLateWhereTheFillsWaited() {
        var waking = 0
        var asleep = 0
        for bpm in [60, 90, 120, 160, 220] {
            for (_, loop) in loops {
                let late = played(loop, bpm: bpm, horizon: threeSlices).late
                waking += late.filter { $0 >= wakes - 0.3 }.count
                asleep += late.filter { $0 > sleeps + 0.2 && $0 < wakes - 0.3 }.count
            }
        }
        XCTAssertGreaterThan(waking, 5, "the strum the phone pass heard late as it woke")
        XCTAssertGreaterThan(asleep, 5, "and while asleep, where a fill waited")
    }

    // MARK: - The asleep slice kept after waking

    func testTheAsleepSliceIsKeptForThreeSecondsAfterWaking() {
        var lookAhead = LookAheadSlice()
        XCTAssertEqual(lookAhead.slice(latest: 941, render: 0, sampleRate: rate), 941, "awake: the latest")
        XCTAssertEqual(lookAhead.slice(latest: 3_764, render: 44_100, sampleRate: rate), 3_764, "asleep")
        XCTAssertEqual(lookAhead.slice(latest: 941, render: 47_864, sampleRate: rate), 3_764, "just woken")
        XCTAssertEqual(lookAhead.slice(latest: 941, render: 44_100 + 132_299, sampleRate: rate), 3_764,
                       "a frame short of 3 s after the last asleep fill")
        XCTAssertEqual(lookAhead.slice(latest: 941, render: 44_100 + 132_300, sampleRate: rate), 941, "3 s on")
        XCTAssertEqual(lookAhead.slice(latest: 941, render: 44_100 + 132_301, sampleRate: rate), 941, "and after")
    }

    func testTheLookAheadAsleepCoversTheWaitAndAwakeStaysTheClicks() {
        XCTAssertEqual(MetronomeScheduler.horizonFrames(sampleRate: rate, latestSlice: 941), 4_410, "100 ms")
        XCTAssertEqual(MetronomeScheduler.horizonFrames(sampleRate: rate, latestSlice: 1_763), 5_801,
                       "a slice short of 40 ms: three of them, with nothing for a wait")
        XCTAssertEqual(MetronomeScheduler.horizonFrames(sampleRate: rate, latestSlice: 1_764), 27_854,
                       "40 ms: asleep, three slices and half a second")
        XCTAssertEqual(MetronomeScheduler.horizonFrames(sampleRate: rate, latestSlice: 3_764), 33_854, "768 ms")
    }
}
