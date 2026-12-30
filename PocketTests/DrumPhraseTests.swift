import XCTest
@testable import Pocket

/// A groove of two bars keeps its place, and what falls between the beats lands on the click where the click plays it
/// (ADR 0390 D2, D4). The first half is on `DrumScheduleTests`' toy clock: 1 000 frames a second, a beat every 120
/// from frame 1 000.
final class DrumPhraseTests: XCTestCase {

    private typealias Hit = DrumGroove.Hit

    private let open = DrumSchedule.Reach(rendered: 0, margin: 0)

    private func groove(_ hits: [Hit], bars: Int = 1, swing: Swing = .straight) -> DrumGroove {
        DrumGroove(id: DrumGroove.Name("test"), title: "Test", detail: "", beatsPerBar: 4, hits: hits,
                   trimDecibels: 0, bars: bars, swing: swing)
    }

    /// Two bars: the kick on 1 of the first, the snare on 3 of the second.
    private var phrase: DrumGroove {
        groove([Hit(0, .onBeat, .kick, .hard), Hit(2, .onBeat, .snare, .hard, bar: 1)], bars: 2)
    }

    private func schedule(_ groove: DrumGroove, isOn: Bool = true) -> DrumSchedule {
        DrumSchedule(sampleRate: 1_000, groove: groove, isOn: isOn, ready: true)
    }

    /// Bars of `meters` beats, one after another, those in `countIn` a count-in's.
    private func beats(_ meters: [Int], countIn: Range<Int> = 0..<0,
                       withdrawal: ClickWithdrawal.Level = .full) -> [MetronomeTimeline.Beat] {
        var found: [MetronomeTimeline.Beat] = []
        for (bar, perBar) in meters.enumerated() {
            for index in 0..<perBar {
                let sample = Int64(1_000 + found.count * 120)
                found.append(MetronomeTimeline.Beat(sample: sample, indexInBar: index, beatsPerBar: perBar,
                                                    andSample: sample + 60, countsIn: countIn.contains(bar),
                                                    framesPerBeat: 120, withdrawal: withdrawal))
            }
        }
        return found
    }

    private func played(_ drums: DrumSchedule, from start: Int64 = 0) -> [String] {
        drums.hits.filter { $0.start >= start }.sorted { $0.start < $1.start }
            .map { "\($0.start) \($0.sound.piece.rawValue)" }
    }

    // MARK: - Two bars (D4)

    func testTwoBarsComeRound() {
        var drums = schedule(phrase)
        drums.pass(beats: beats([4, 4, 4, 4]), reach: open)
        XCTAssertEqual(played(drums), ["1000 kick", "1720 snare", "1960 kick", "2680 snare"])
    }

    /// The drums play the count-in, so without starting over a one-bar count-in would leave them the wrong way round.
    func testTheBarAfterACountInIsTheGroovesFirst() {
        var one = schedule(phrase)
        one.pass(beats: beats([4, 4, 4], countIn: 0..<1), reach: open)
        XCTAssertEqual(played(one), ["1000 kick", "1480 kick", "2200 snare"])
        var two = schedule(phrase)
        two.pass(beats: beats([4, 4, 4, 4], countIn: 0..<2), reach: open)
        XCTAssertEqual(played(two), ["1000 kick", "1720 snare", "1960 kick", "2680 snare"])
    }

    /// A ramp started while the click plays counts in over the music. The chords go on through it, and so does this.
    func testACountInOverThePlayMovesNothing() {
        var drums = schedule(phrase)
        drums.pass(beats: beats([4, 4, 4, 4, 4], countIn: 2..<3), reach: open)
        XCTAssertEqual(played(drums), ["1000 kick", "1720 snare", "1960 kick", "2680 snare", "2920 kick"])
    }

    /// The bars count on whether or not the drums are on, so they come in where the music is.
    func testTurnedOnOrChangedItKeepsItsPlace() {
        let bars = beats([4, 4, 4])
        var late = schedule(phrase, isOn: false)
        late.pass(beats: Array(bars.prefix(2)), reach: open)
        late.setOn(true, reach: open)
        late.pass(beats: Array(bars.dropFirst(2)), reach: open)
        XCTAssertEqual(played(late), ["1720 snare", "1960 kick"])

        var changed = schedule(.plainRock)
        changed.pass(beats: Array(bars.prefix(2)), reach: open)
        changed.change(to: phrase)
        changed.pass(beats: Array(bars.dropFirst(2)), reach: open)
        XCTAssertEqual(played(changed, from: 1_480), ["1720 snare", "1960 kick"])
    }

    func testANewMeterStartsItOver() {
        var drums = schedule(phrase)
        drums.pass(beats: beats([4, 4, 3, 4, 4]), reach: open)
        XCTAssertEqual(played(drums), ["1000 kick", "1720 snare", "2320 kick", "3040 snare"], "and it rests in 3/4")
    }

    func testABarKeptToItsDownbeatKeepsOnlyBeatOne() {
        var drums = schedule(phrase)
        drums.pass(beats: beats([4, 4], withdrawal: .downbeatOnly), reach: open)
        XCTAssertEqual(played(drums), ["1000 kick"], "the second bar has nothing on 1")
    }

    func testTheFootStopsAnOpenHiHat() throws {
        var drums = schedule(groove([Hit(0, .onBeat, .hatOpen, .medium), Hit(1, .onBeat, .hatFoot, .medium)]))
        drums.pass(beats: beats([4]), reach: open)
        let open = try XCTUnwrap(drums.hits.first { $0.sound.piece == .hatOpen })
        XCTAssertEqual(open.end, 1_120)
    }

    // MARK: - Swing (D2)

    /// Where the first beat's hits fall at 60 BPM and 1 000 frames a second, the beat at 100.
    private func lands(_ groove: DrumGroove, ticks: Int, swing: Double = 0.5) -> [Int64] {
        let grid = ClickGrid(ticksPerBeat: ticks, beatLevels: [.accent, .beat, .beat, .beat], swing: swing)
        var timeline = MetronomeTimeline(sampleRate: 1_000, bpm: 60, grid: grid)
        let fill = timeline.fillBars(renderSample: 0, horizonFrames: 4_000, leadFrames: 100)
        var drums = schedule(groove)
        drums.pass(beats: Array(fill.beats.prefix(1)), reach: open)
        return drums.hits.map(\.start).sorted()
    }

    private func sixteenths(_ swing: Swing) -> DrumGroove {
        groove([Hit(0, .fourths(1), .hatClosed, .soft), Hit(0, .and, .hatClosed, .soft),
                Hit(0, .fourths(3), .hatClosed, .soft)], swing: swing)
    }

    func testSixteenthsLandOnTheClicksWhereItPlaysThem() {
        for swing in Swing.allCases {
            XCTAssertEqual(lands(sixteenths(swing), ticks: 4, swing: 0.6), [400, 600, 900], "\(swing)")
            XCTAssertEqual(lands(sixteenths(swing), ticks: 4), [350, 600, 850], "\(swing), under a straight click")
        }
    }

    func testSixteenthsKeepTheGroovesSwingWhereTheClickPlaysNone() {
        for ticks in [1, 3] {
            XCTAssertEqual(lands(sixteenths(.straight), ticks: ticks), [350, 600, 850])
            XCTAssertEqual(lands(sixteenths(.light), ticks: ticks), [375, 600, 875])
            XCTAssertEqual(lands(sixteenths(.medium), ticks: ticks), [400, 600, 900])
        }
    }

    /// One at a time, or the *e* and the *a* could change places and land on the same three times.
    func testEachSixteenthHasItsOwnPlace() {
        for ticks in [1, 4] {
            XCTAssertEqual(lands(groove([Hit(0, .fourths(1), .hatClosed, .soft)]), ticks: ticks), [350])
            XCTAssertEqual(lands(groove([Hit(0, .fourths(3), .hatClosed, .soft)]), ticks: ticks), [850])
        }
    }

    /// A thirty-second falls halfway between the sixteenths either side of it, wherever those have swung to (ADR 0425 D5).
    func testThirtySecondsFallBetweenTheSixteenths() {
        func between(_ swing: Swing, ticks: Int, click: Double = 0.5) -> [Int64] {
            [1, 3, 5, 7].flatMap { eighth in
                lands(groove([Hit(0, .eighths(eighth), .kick, .soft)], swing: swing), ticks: ticks, swing: click)
            }
        }
        for ticks in [1, 2, 3, 4] { XCTAssertEqual(between(.straight, ticks: ticks), [225, 475, 725, 975]) }
        XCTAssertEqual(between(.medium, ticks: 1), [250, 500, 750, 1_000], "the e at 400 and the a at 900")
        XCTAssertEqual(between(.straight, ticks: 4, click: 0.6), [250, 500, 750, 1_000], "or the click's own")
        XCTAssertEqual(between(.straight, ticks: 2, click: 0.62), [255, 565, 815, 1_005], "the and at 720")
    }

    /// Under eighths the *and* is the click's, and the sixteenths go inside each half.
    func testUnderEighthsTheAndIsTheClicks() {
        XCTAssertEqual(lands(sixteenths(.straight), ticks: 2, swing: 0.62), [410, 720, 910])
        XCTAssertEqual(lands(sixteenths(.medium), ticks: 2, swing: 0.62), [472, 720, 948])
    }

    func testAGrooveOfEighthsSwingsItsAndsOnlyWhereTheClickPlaysNone() {
        let eighths = groove([Hit(0, .and, .hatClosed, .soft)], swing: .medium)
        for ticks in [1, 3] { XCTAssertEqual(lands(eighths, ticks: ticks), [700], "\(ticks) to a beat") }
        for ticks in [2, 4] { XCTAssertEqual(lands(eighths, ticks: ticks), [600], "\(ticks) to a beat") }
        XCTAssertEqual(lands(eighths, ticks: 2, swing: 0.62), [720])
    }

    /// At a phone's own rate: never more than a frame from the click's.
    func testSixteenthsAreNeverAHairFromTheClicks() {
        let every = (0..<4).flatMap { beat in
            [DrumGroove.Place.onBeat, .fourths(1), .and, .fourths(3)].map { Hit(beat, $0, .hatClosed, .soft) }
        }
        for swing in Swing.allCases {
            let grid = ClickGrid(ticksPerBeat: 4, beatLevels: [.accent, .beat, .beat, .beat], swing: swing.ratio)
            var timeline = MetronomeTimeline(sampleRate: 44_100, bpm: 97, grid: grid)
            let fill = timeline.fillBars(renderSample: 0, horizonFrames: 100_000, leadFrames: 100)
            var drums = DrumSchedule(sampleRate: 44_100, groove: groove(every), isOn: true, ready: true)
            drums.pass(beats: fill.beats, reach: open)
            let hats = drums.hits.map(\.start).sorted(), clicks = fill.clicks.map(\.sampleTime).sorted()
            XCTAssertGreaterThan(clicks.count, 12)
            for (hat, click) in zip(hats, clicks) { XCTAssertLessThanOrEqual(abs(hat - click), 1, "\(swing)") }
        }
    }

    /// A shuffle written in 12/8 is the same drums at the same moments counted in four (D3).
    func testTwelveEightIsTheSameInFour() throws {
        let shuffle = try XCTUnwrap(DrumGroove.sample.first { $0.beatsPerBar == 12 })
        func played(bpm: Int, beats: Int) -> [String] {
            let grid = ClickGrid(ticksPerBeat: 1, beatLevels: [.accent] + Array(repeating: .beat, count: beats - 1))
            var timeline = MetronomeTimeline(sampleRate: 44_100, bpm: bpm, grid: grid)
            let fill = timeline.fillBars(renderSample: 0, horizonFrames: 170_000, leadFrames: 0)
            var drums = DrumSchedule(sampleRate: 44_100, groove: shuffle, isOn: true, ready: true)
            drums.pass(beats: fill.beats.filter { $0.sample < 160_000 }, reach: open)
            return drums.hits.filter { $0.start < 160_000 }.map { "\($0.start) \($0.sound.fileStem)" }.sorted()
        }
        let inTwelve = played(bpm: 180, beats: 12)
        XCTAssertGreaterThan(inTwelve.count, 12)
        XCTAssertEqual(played(bpm: 60, beats: 4), inTwelve)
    }
}
