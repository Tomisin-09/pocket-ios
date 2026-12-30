import XCTest
@testable import Pocket

/// When the drums play (ADR 0361): each groove's hits on the beats the timeline passes, through a
/// count-in, coming in and changing groove at a downbeat, thinning with click withdrawal, resting in
/// another meter, the hi-hat stopping itself, takes in turn, and nothing played late. On a toy clock:
/// 1 000 frames a second, a beat every 120 frames from frame 1 000, its *and* 60 frames after.
final class DrumScheduleTests: XCTestCase {

    private let rate = 1_000.0
    private let open = DrumSchedule.Reach(rendered: 0, margin: 0)

    private func schedule(_ groove: DrumGroove = .plainRock, isOn: Bool = true, ready: Bool = true) -> DrumSchedule {
        DrumSchedule(sampleRate: rate, groove: groove, isOn: isOn, ready: ready)
    }

    /// The beats of bars `range`, four to a bar unless said otherwise. `withdrawn` says what click
    /// withdrawal leaves of each bar; `countIn`'s bars are a count-in's.
    private func beats(bars range: Range<Int>, perBar: Int = 4, countIn: Range<Int> = 0..<0,
                       withdrawn: (Int) -> ClickWithdrawal.Level = { _ in .full }) -> [MetronomeTimeline.Beat] {
        range.flatMap { bar in
            (0..<perBar).map { index in
                let sample = Int64(1_000 + (bar * perBar + index) * 120)
                return MetronomeTimeline.Beat(sample: sample, indexInBar: index, beatsPerBar: perBar,
                                              andSample: sample + 60, countsIn: countIn.contains(bar),
                                              framesPerBeat: 120, withdrawal: withdrawn(bar))
            }
        }
    }

    /// Each hit as "frame sound", in time order.
    private func played(_ drums: DrumSchedule) -> [String] {
        drums.hits.map { "\($0.start) \($0.sound.piece.rawValue)_\($0.sound.strength.rawValue)" }.sorted()
    }

    private func bar(_ hits: [String]) -> [String] { hits.sorted() }

    // MARK: - The grooves (D1, D2)

    func testRockPlaysItsBar() {
        var drums = schedule(.plainRock)
        drums.pass(beats: beats(bars: 0..<1), reach: open)
        XCTAssertEqual(played(drums), bar([
            "1000 hat_closed_m", "1000 kick_h", "1060 hat_closed_s",
            "1120 hat_closed_m", "1120 snare_h", "1180 hat_closed_s",
            "1240 hat_closed_m", "1240 kick_m", "1300 hat_closed_s", "1300 kick_m",
            "1360 hat_closed_m", "1360 snare_h", "1420 hat_closed_s"
        ]))
    }

    func testJazzPlaysItsBarWithItsSkipOnTheTriplet() {
        var drums = schedule(.jazz)
        drums.pass(beats: beats(bars: 0..<1), reach: open)
        XCTAssertEqual(played(drums), bar([
            "1000 ride_m", "1000 kick_jazz_s",
            "1120 ride_h", "1120 hat_foot_m", "1120 kick_jazz_s", "1200 ride_s",
            "1240 ride_m", "1240 kick_jazz_s",
            "1360 ride_h", "1360 hat_foot_m", "1360 xstick_m", "1360 kick_jazz_s", "1440 ride_s"
        ]))
    }

    /// On a real timeline in swung eighths: rock's *ands* land where the click's do, jazz's skip where a
    /// triplet does, whatever the swing.
    func testRocksAndsSwingWithTheClickAndJazzsSkipDoesnt() {
        let swung = ClickGrid(ticksPerBeat: 2, beatLevels: [.accent, .beat, .beat, .beat], swing: 0.62)
        for (groove, place) in [(DrumGroove.plainRock, "hat_closed_s"), (DrumGroove.jazz, "ride_s")] {
            var timeline = MetronomeTimeline(sampleRate: rate, bpm: 60, grid: swung)
            let fill = timeline.fillBars(renderSample: 0, horizonFrames: 4_000, leadFrames: 100)
            var drums = schedule(groove)
            drums.pass(beats: fill.beats, reach: open)
            let starts = drums.hits.filter { "\($0.sound.piece.rawValue)_\($0.sound.strength.rawValue)" == place }
                .map(\.start)
            XCTAssertEqual(starts, groove == .plainRock ? [720, 1_720, 2_720, 3_720] : [1_767, 3_767], groove.title)
        }
    }

    // MARK: - When they play (D3)

    /// The count-in is the click and the drums: they play it.
    func testTheDrumsPlayTheCountIn() {
        var drums = schedule(.plainRock)
        drums.pass(beats: beats(bars: 0..<2, countIn: 0..<1), reach: open)
        XCTAssertEqual(drums.hits.map(\.start).min(), 1_000, "from the count-in's first downbeat")
        XCTAssertEqual(drums.hits.count, 26, "both bars")
    }

    func testTurnedOnWhilePlayingTheDrumsComeInAtTheNextDownbeat() {
        var drums = schedule(.plainRock, isOn: false)
        let first = beats(bars: 0..<2)
        drums.pass(beats: Array(first.prefix(2)), reach: open)
        drums.setOn(true, reach: open)
        drums.pass(beats: Array(first.dropFirst(2)), reach: open)
        XCTAssertEqual(drums.hits.map(\.start).min(), 1_480, "bar 2's downbeat")
        XCTAssertEqual(drums.hits.count, 13)
    }

    func testANewGrooveWaitsForTheNextDownbeat() {
        var drums = schedule(.plainRock)
        let two = beats(bars: 0..<2)
        drums.pass(beats: Array(two.prefix(2)), reach: open)
        drums.change(to: .jazz)
        drums.pass(beats: Array(two.dropFirst(2)), reach: open)
        let pieces = { (range: Range<Int64>) in Set(drums.hits.filter { range.contains($0.start) }.map(\.sound.piece)) }
        XCTAssertEqual(pieces(1_000..<1_480), [.hatClosed, .kick, .snare], "bar 1 plays rock out")
        XCTAssertEqual(pieces(1_480..<1_960), [.ride, .hatFoot, .crossStick, .kickJazz], "jazz from bar 2")
        XCTAssertEqual(drums.groove, .jazz)
    }

    func testAGroovePickedBeforeTheDrumsComeInPlaysFromTheirFirstBar() {
        var drums = schedule(.plainRock, ready: false)
        drums.change(to: .jazz)
        drums.becomeReady()
        drums.pass(beats: beats(bars: 0..<1), reach: open)
        XCTAssertEqual(Set(drums.hits.map(\.sound.piece)), [.ride, .hatFoot, .crossStick, .kickJazz])
    }

    func testTheDrumsWaitForTheirHitsThenComeInAtADownbeat() {
        var drums = schedule(.plainRock, ready: false)
        let two = beats(bars: 0..<2)
        drums.pass(beats: Array(two.prefix(2)), reach: open)
        XCTAssertTrue(drums.hits.isEmpty)
        drums.becomeReady()
        drums.pass(beats: Array(two.dropFirst(2)), reach: open)
        XCTAssertEqual(drums.hits.map(\.start).min(), 1_480)
    }

    /// The audio thread has rendered to 1 500: bar 2's downbeat, due at 1 480, is left out, not played late.
    func testAHitTheAudioThreadHasPassedIsLeftOutNotPlayedLate() {
        var drums = schedule(.plainRock)
        let two = beats(bars: 0..<2)
        drums.pass(beats: Array(two.prefix(4)), reach: open)
        drums.pass(beats: Array(two.dropFirst(4)), reach: DrumSchedule.Reach(rendered: 1_500, margin: 0))
        XCTAssertEqual(drums.missedHits, 2, "bar 2's hi-hat and kick")
        XCTAssertFalse(drums.hits.contains { $0.start == 1_480 || $0.start == 1_500 }, "neither placed late")
        XCTAssertEqual(drums.placedHits, 13 + 11)
    }

    func testStoppingTakesOutWhatIsntHeardAndStopsWhatRings() {
        var drums = schedule(.jazz)
        drums.pass(beats: beats(bars: 0..<2), reach: open)
        drums.finish(reach: DrumSchedule.Reach(rendered: 1_300, margin: 0))
        XCTAssertFalse(drums.hits.isEmpty)
        XCTAssertTrue(drums.hits.allSatisfy { $0.start < 1_300 }, "nothing not yet heard")
        XCTAssertTrue(drums.hits.allSatisfy { $0.end <= 1_300 }, "everything ringing stops")
        drums.pass(beats: beats(bars: 2..<3), reach: DrumSchedule.Reach(rendered: 1_330, margin: 0))
        XCTAssertTrue(drums.finished, "gone 30 ms after, and nothing more placed")
    }

    func testTurnedOffTheyStopAndTurnedBackOnTheyWaitForTheDownbeat() {
        var drums = schedule(.plainRock)
        let three = beats(bars: 0..<3)
        drums.pass(beats: Array(three.prefix(2)), reach: open)
        drums.setOn(false, reach: DrumSchedule.Reach(rendered: 1_130, margin: 0))
        XCTAssertTrue(drums.hits.allSatisfy { $0.start < 1_130 && $0.end <= 1_130 })
        drums.pass(beats: Array(three[2..<6]), reach: open)
        XCTAssertTrue(drums.hits.allSatisfy { $0.start < 1_130 }, "nothing while off")
        drums.setOn(true, reach: open)
        drums.pass(beats: Array(three.dropFirst(6)), reach: open)
        XCTAssertEqual(drums.hits.filter { $0.start >= 1_130 }.map(\.start).min(), 1_960, "bar 3's downbeat")
    }

    // MARK: - Withdrawal (D4) and the meter (D2)

    func testWithdrawalThinsTheDrumsAsItThinsTheClick() {
        var drums = schedule(.plainRock)
        let levels: [ClickWithdrawal.Level] = [.full, .downbeatOnly, .silent, .full]
        drums.pass(beats: beats(bars: 0..<4) { levels[$0] }, reach: open)
        let inBar = { (bar: Int64) in drums.hits.filter { (1_000 + bar * 480..<1_480 + bar * 480).contains($0.start) } }
        XCTAssertEqual(inBar(0).count, 13)
        XCTAssertEqual(Set(inBar(1).map(\.start)), [1_480], "only beat 1's hits")
        XCTAssertEqual(Set(inBar(1).map(\.sound)), [DrumSound(.hatClosed, .medium), DrumSound(.kick, .hard)])
        XCTAssertTrue(inBar(2).isEmpty, "a silent bar")
        XCTAssertEqual(inBar(3).count, 13, "back in full")
    }

    func testTheDrumsRestInAMeterTheGrooveIsntWrittenInAndComeBackInIt() {
        var drums = schedule(.plainRock)
        let waltz = (0..<2).flatMap { bar in
            (0..<3).map { index in
                let sample = Int64(1_000 + (bar * 3 + index) * 120)
                return MetronomeTimeline.Beat(sample: sample, indexInBar: index, beatsPerBar: 3,
                                              andSample: sample + 60, framesPerBeat: 120)
            }
        }
        drums.pass(beats: waltz, reach: open)
        XCTAssertTrue(drums.hits.isEmpty, "no groove in 3/4")
        let backInFour = (0..<4).map { index in
            let sample = Int64(1_720 + index * 120)
            return MetronomeTimeline.Beat(sample: sample, indexInBar: index, beatsPerBar: 4,
                                          andSample: sample + 60, framesPerBeat: 120)
        }
        drums.pass(beats: backInFour, reach: open)
        XCTAssertEqual(drums.hits.map(\.start).min(), 1_720)
        XCTAssertEqual(drums.hits.count, 13)
    }

    // MARK: - The sound (D7)

    func testOneHiHatAStrokeStopsTheOneBefore() {
        var drums = schedule(.plainRock)
        drums.pass(beats: beats(bars: 0..<1), reach: open)
        let hats = drums.hits.filter(\.sound.piece.isHat).sorted { $0.start < $1.start }
        XCTAssertEqual(hats.dropLast().map(\.end), hats.dropFirst().map(\.start), "each stopped by the next")
        XCTAssertEqual(hats.last?.end, .max)
        XCTAssertTrue(drums.hits.filter { !$0.sound.piece.isHat }.allSatisfy { $0.end == .max }, "the rest ring")

        var jazz = schedule(.jazz)
        jazz.pass(beats: beats(bars: 0..<1), reach: open)
        let feet = jazz.hits.filter(\.sound.piece.isHat).sorted { $0.start < $1.start }
        XCTAssertEqual(feet.map(\.end), [1_360, .max], "the foot on 2 stopped by the foot on 4")
    }

    func testEachSoundPlaysItsTakesInTurn() {
        var drums = schedule(.plainRock)
        drums.pass(beats: beats(bars: 0..<2), reach: open)
        let takes = { (sound: DrumSound) in
            drums.hits.filter { $0.sound == sound }.sorted { $0.start < $1.start }.map(\.take)
        }
        XCTAssertEqual(takes(DrumSound(.hatClosed, .medium)), Array(0..<8))
        XCTAssertEqual(takes(DrumSound(.kick, .medium)), Array(0..<4))
    }

    func testEveryHitIsStruckAtItsGroovesTrim() {
        var drums = schedule(.plainRock)
        let two = beats(bars: 0..<2)
        drums.pass(beats: Array(two.prefix(4)), reach: open)
        drums.change(to: .jazz)
        drums.pass(beats: Array(two.dropFirst(4)), reach: open)
        XCTAssertEqual(Set(drums.hits.filter { $0.start < 1_480 }.map(\.gain)), [DrumGroove.plainRock.gain])
        XCTAssertEqual(Set(drums.hits.filter { $0.start >= 1_480 }.map(\.gain)), [DrumGroove.jazz.gain])
    }

    /// A stopped hit goes once its 30 ms have played; one that rings, once eight seconds have.
    func testHitsAreLetGoOnceTheyHaveDiedAway() {
        var drums = schedule(.plainRock)
        drums.pass(beats: beats(bars: 0..<1), reach: open)
        drums.pass(beats: [], reach: DrumSchedule.Reach(rendered: 1_090, margin: 0))
        XCTAssertFalse(drums.hits.contains { $0.start == 1_000 && $0.sound.piece == .hatClosed },
                       "stopped at 1 060, gone by 1 090")
        XCTAssertTrue(drums.hits.contains { $0.start == 1_060 }, "stopped at 1 120, still dying")
        XCTAssertTrue(drums.hits.contains { $0.start == 1_000 && $0.sound.piece == .kick })
        drums.pass(beats: [], reach: DrumSchedule.Reach(rendered: 9_000, margin: 0))
        XCTAssertFalse(drums.hits.contains { $0.start == 1_000 }, "the kick's eight seconds are up")
        XCTAssertTrue(drums.hits.contains { $0.start == 1_240 })
    }
}
