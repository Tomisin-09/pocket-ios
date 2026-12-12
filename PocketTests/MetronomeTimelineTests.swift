import XCTest
@testable import Pocket

/// The standalone metronome's sample grid (ADR 0325): what is queued, when, and how a change lands
/// without taking back a click already queued. Pure: events are read off the timeline, no audio.
final class MetronomeTimelineTests: XCTestCase {

    private let rate = 48_000.0            // 120 BPM ⇒ 24 000 frames a beat
    private let horizon: Int64 = 4_800     // 100 ms
    private let lead: Int64 = 2_880        // 60 ms ⇒ beat 0 at sample 2 880 when filled from 0

    private let threeFour = ClickGrid(ticksPerBeat: 1, beatLevels: [.accent, .beat, .beat])

    private func timeline(_ grid: ClickGrid = .standard, bpm: Int = 120) -> MetronomeTimeline {
        MetronomeTimeline(sampleRate: rate, bpm: bpm, grid: grid)
    }

    /// Fill every 10 ms of render time from `from` to `to`, as the scheduler's thread does.
    private func run(_ timeline: inout MetronomeTimeline, from: Int64 = 0,
                     to: Int64) -> [MetronomeTimeline.Event] {
        var events: [MetronomeTimeline.Event] = []
        var render = from
        while render <= to {
            events += timeline.fill(renderSample: render, horizonFrames: horizon, leadFrames: lead)
            render += 480
        }
        return events
    }

    private func beat(_ index: Int64, from origin: Int64 = 2_880, every frames: Int64 = 24_000) -> Int64 {
        origin + index * frames
    }

    // MARK: - Queuing

    func testTheFirstBeatLandsALeadAheadOfTheRenderHead() {
        var timeline = timeline()
        let events = timeline.fill(renderSample: 1_000, horizonFrames: horizon, leadFrames: lead)
        XCTAssertEqual(events, [.init(sampleTime: 3_880, level: .accent)])
    }

    func testEachTickIsQueuedOnceOnTheGrid() {
        var timeline = timeline()
        let events = run(&timeline, to: 96_000)
        XCTAssertEqual(events.map(\.sampleTime), (0...4).map { beat(Int64($0)) })
        XCTAssertEqual(events.map(\.level), [.accent, .beat, .beat, .beat, .accent])
    }

    func testNothingBeyondTheLookAheadIsQueued() {
        var timeline = timeline()
        let events = run(&timeline, to: 30_000)
        XCTAssertEqual(events.last?.sampleTime, beat(1), "beat 2 sounds at 50 880, past 30 000 + 100 ms")
    }

    // MARK: - A change never takes back a queued click

    /// A tempo change splices: the queued click stays put and the bar carries on at the new spacing,
    /// so the downbeat is still a downbeat. Until ADR 0325 a manual change flushed and restarted on a
    /// fresh beat 0.
    func testATempoChangeSplicesAtTheLastQueuedClick() {
        var timeline = timeline()
        let before = run(&timeline, to: 30_000)
        XCTAssertEqual(before.map(\.sampleTime), [beat(0), beat(1)])

        timeline.setTempo(240)               // 12 000 frames a beat
        let after = run(&timeline, from: 30_480, to: 70_000)
        XCTAssertEqual(after.map(\.sampleTime), [38_880, 50_880, 62_880])
        XCTAssertEqual(after.map(\.level), [.beat, .beat, .accent], "the bar's place is kept")
    }

    /// A new meter waits for the next downbeat: the bar under way finishes in the old meter, and the
    /// grid's spacing never jumps.
    func testANewMeterWaitsForTheNextDownbeat() {
        var timeline = timeline()
        _ = run(&timeline, to: 30_000)

        timeline.setGrid(threeFour, playing: true)
        XCTAssertEqual(timeline.grid.beatsPerBar, 4, "still four until the bar ends")
        XCTAssertEqual(timeline.pendingGrid, threeFour)

        let events = run(&timeline, from: 30_480, to: 200_000)
        XCTAssertEqual(events.map(\.sampleTime), (2...8).map { beat(Int64($0)) }, "no gap, no jump")
        XCTAssertEqual(events.map(\.level), [.beat, .beat, .accent, .beat, .beat, .accent, .beat],
                       "beats 3 and 4 of the 4/4 bar, then 3/4 from its downbeat")
        XCTAssertNil(timeline.pendingGrid)
    }

    /// The same shape applies at once: a beat tap reaches the next click not yet queued.
    func testABeatTapAppliesAtOnce() {
        var timeline = timeline()
        _ = run(&timeline, to: 30_000)

        let tapped = ClickGrid(ticksPerBeat: 1, beatLevels: [.accent, .beat, nil, .beat])
        timeline.setGrid(tapped, playing: true)
        XCTAssertNil(timeline.pendingGrid)

        let events = run(&timeline, from: 30_480, to: 80_000)
        XCTAssertEqual(events, [.init(sampleTime: beat(3), level: .beat)], "beat 3 is off")
    }

    func testASubdivisionChangeWaitsForTheNextDownbeat() {
        var timeline = timeline()
        _ = run(&timeline, to: 30_000)

        timeline.setGrid(ClickGrid(ticksPerBeat: 2, beatLevels: [.accent, .beat, .beat, .beat]), playing: true)
        let events = run(&timeline, from: 30_480, to: 130_000)
        XCTAssertEqual(events.map(\.sampleTime), [beat(2), beat(3), beat(4), beat(4) + 12_000, beat(5)])
        XCTAssertEqual(events.map(\.level), [.beat, .beat, .accent, .subdivision, .beat])
    }

    func testStoppedOrPausedAChangeAppliesNow() {
        var timeline = timeline()
        timeline.setGrid(threeFour, playing: false)
        XCTAssertEqual(timeline.grid, threeFour)
        XCTAssertNil(timeline.pendingGrid)
    }

    func testARestartTakesAWaitingShapeAndAFreshGrid() {
        var timeline = timeline()
        _ = run(&timeline, to: 30_000)
        timeline.setGrid(threeFour, playing: true)

        timeline.restart()
        XCTAssertEqual(timeline.grid, threeFour)
        XCTAssertNil(timeline.pendingGrid)
        XCTAssertNil(timeline.origin)
        XCTAssertEqual(timeline.scheduledThrough, -1)
    }

    func testSendingTheSameGridEveryTickIsHarmless() {
        var timeline = timeline()
        _ = run(&timeline, to: 30_000)
        timeline.setGrid(threeFour, playing: true)
        timeline.setGrid(threeFour, playing: true)
        XCTAssertEqual(timeline.pendingGrid, threeFour)
        timeline.setGrid(.standard, playing: true)
        XCTAssertNil(timeline.pendingGrid, "changing back before the downbeat cancels the change")
    }

    // MARK: - What the listener hears

    func testTheHeardBeatCountsOnAcrossAMeterChange() {
        var timeline = timeline()
        _ = run(&timeline, to: 30_000)
        timeline.setGrid(threeFour, playing: true)
        _ = run(&timeline, from: 30_480, to: 100_000)     // the scheduler has crossed the boundary

        let lastOld = timeline.heard(renderSample: beat(3) + 10, latencyFrames: 0)
        XCTAssertEqual(lastOld?.beat, 3)
        XCTAssertEqual(lastOld?.beatInBar, 3, "the old bar's last beat, read from the closed segment")

        let firstNew = timeline.heard(renderSample: beat(4) + 10, latencyFrames: 0)
        XCTAssertEqual(firstNew?.beat, 4, "the count never restarts")
        XCTAssertEqual(firstNew?.beatInBar, 0, "…but the bar does")
    }

    func testNothingIsHeardBeforeTheFirstBeat() {
        var timeline = timeline()
        _ = timeline.fill(renderSample: 0, horizonFrames: horizon, leadFrames: lead)
        XCTAssertNil(timeline.heard(renderSample: 1_000, latencyFrames: 0))
        XCTAssertEqual(timeline.heard(renderSample: 2_880 + 500, latencyFrames: 500)?.beat, 0,
                       "latency holds the dot back until the click is heard")
    }

    // MARK: - How a tick sounds

    /// A meter change starts a new segment without a withdrawal origin, so the cycle restarts full
    /// (ADR 0132 §8) rather than carrying into the new meter.
    func testAMeterChangeRestartsTheWithdrawalCycleFull() {
        var timeline = timeline()
        timeline.withdrawal = .deep
        _ = run(&timeline, to: 150_000)                    // bars 0–1 of 4/4, full
        timeline.setGrid(threeFour, playing: true)

        let events = run(&timeline, from: 150_480, to: 260_000)
        // Bar 2 of the old cycle would be downbeat-only; the new 3/4 cycle is at its bar 0, full.
        XCTAssertTrue(events.contains(.init(sampleTime: beat(9), level: .beat)),
                      "the beat after the new downbeat still sounds")
    }

    func testACountInPlaysTheMeterNotTheStrumPattern() {
        let strum = ClickGrid(ticksPerBeat: 2, beatLevels: [.accent, .beat, .beat, .beat],
                              strumLevels: [nil, .beat])
        var timeline = timeline(strum)
        timeline.countingIn = true
        XCTAssertEqual(timeline.level(forTick: 0, ticksPerBeat: 2), .accent)
        XCTAssertEqual(timeline.level(forTick: 1, ticksPerBeat: 2), .subdivision)

        timeline.countingIn = false
        XCTAssertNil(timeline.level(forTick: 0, ticksPerBeat: 2), "the pattern's own rest")
        XCTAssertEqual(timeline.level(forTick: 1, ticksPerBeat: 2), .beat)
    }

    // MARK: - Swing and grouping (ADR 0326)

    private let eighths = ClickGrid(ticksPerBeat: 2, beatLevels: [.accent, .beat, .beat, .beat])

    /// Hard swing at 120 BPM: a beat is 24 000 frames and the "&" lands two thirds of the way through
    /// it, 16 000 after the beat, instead of halfway. The beats themselves don't move.
    func testSwingMovesTheSecondEighthOfEachBeat() {
        var grid = eighths
        grid.swing = 2.0 / 3.0
        var timeline = timeline(grid)
        let events = run(&timeline, to: 40_000)
        XCTAssertEqual(events.map(\.sampleTime), [beat(0), beat(0) + 16_000, beat(1), beat(1) + 16_000])
        XCTAssertEqual(events.map(\.level), [.accent, .subdivision, .beat, .subdivision])
    }

    /// Swung sixteenths: the second of each pair moves, by (0.6 − 0.5) × 2 of a 6 000-frame tick.
    func testSwingMovesEverySecondSixteenth() {
        var grid = ClickGrid(ticksPerBeat: 4, beatLevels: [.accent, .beat, .beat, .beat])
        grid.swing = 0.6
        var timeline = timeline(grid)
        let events = run(&timeline, to: 24_000)
        XCTAssertEqual(events.map(\.sampleTime),
                       [beat(0), beat(0) + 7_200, beat(0) + 12_000, beat(0) + 19_200, beat(1)])
    }

    func testTripletsAndStrumPatternsDontSwing() {
        let triplets = ClickGrid(ticksPerBeat: 3, beatLevels: [.accent], swing: 2.0 / 3.0)
        XCTAssertFalse(triplets.swings)
        XCTAssertEqual(triplets.swingDelay(forTick: 1), 0)
        let strum = ClickGrid(ticksPerBeat: 2, beatLevels: [.accent], strumLevels: [.beat, .beat],
                              swing: 2.0 / 3.0)
        XCTAssertEqual(strum.swingDelay(forTick: 1), 0, "a strum's slots are its own rhythm")
    }

    /// The dot between the beats lights when its swung tick sounds, not halfway through the beat.
    func testASwungTickLightsWhenItSounds() {
        var grid = eighths
        grid.swing = 2.0 / 3.0
        var timeline = timeline(grid)
        _ = run(&timeline, to: 40_000)
        XCTAssertEqual(timeline.heard(renderSample: beat(0) + 14_000, latencyFrames: 0)?.tickInBeat, 0,
                       "straight, this would already be the \"&\"")
        XCTAssertEqual(timeline.heard(renderSample: beat(0) + 16_010, latencyFrames: 0)?.tickInBeat, 1)
        XCTAssertEqual(timeline.heard(renderSample: beat(0) + 16_010, latencyFrames: 0)?.beat, 0)
    }

    /// A new grouping is a new shape: it waits for the downbeat like a meter (agreed 2026-11-30), so
    /// the bar under way keeps its accents.
    func testAGroupingChangeWaitsForTheNextDownbeat() {
        let fourThree = ClickGrid(ticksPerBeat: 1, beatLevels: [.accent, .beat, .beat, .beat, .accent, .beat, .beat],
                                  grouping: [4, 3])
        let twoTwoThree = ClickGrid(ticksPerBeat: 1,
                                    beatLevels: [.accent, .beat, .accent, .beat, .accent, .beat, .beat],
                                    grouping: [2, 2, 3])
        var timeline = timeline(fourThree)
        _ = run(&timeline, to: 30_000)                      // beats 0 and 1 queued
        timeline.setGrid(twoTwoThree, playing: true)
        XCTAssertEqual(timeline.pendingGrid, twoTwoThree)

        let events = run(&timeline, from: 30_480, to: 200_000)
        XCTAssertEqual(events.map(\.level), [.beat, .beat, .accent, .beat, .beat, .accent, .beat],
                       "beat 3 of the old bar stays a beat; 2+2+3 starts at the next downbeat")
    }

    /// Withdrawal only takes clicks away (ADR 0326 D5): a bar thinned to its downbeat plays the row's
    /// own downbeat, so 2 & 4 stays silent there and a ghosted downbeat stays soft.
    func testAWithdrawnBarKeepsTheRowsDownbeat() {
        var twoAndFour = timeline(ClickGrid(ticksPerBeat: 1, beatLevels: [nil, .accent, nil, .accent]))
        twoAndFour.withdrawal = .deep
        XCTAssertNil(twoAndFour.level(forTick: 0, ticksPerBeat: 1), "bar 0 is full: the row's own off beat")
        XCTAssertNil(twoAndFour.level(forTick: 8, ticksPerBeat: 1), "bar 2 keeps only a downbeat that is off")

        var ghosted = timeline(ClickGrid(ticksPerBeat: 1, beatLevels: [.ghost, .beat, .beat, .beat]))
        ghosted.withdrawal = .deep
        _ = ghosted.level(forTick: 0, ticksPerBeat: 1)
        XCTAssertEqual(ghosted.level(forTick: 8, ticksPerBeat: 1), .ghost)
        XCTAssertNil(ghosted.level(forTick: 9, ticksPerBeat: 1))

        var plain = timeline()
        plain.withdrawal = .deep
        _ = plain.level(forTick: 0, ticksPerBeat: 1)
        XCTAssertEqual(plain.level(forTick: 8, ticksPerBeat: 1), .accent, "the meter's own: unchanged")
    }

    // MARK: - Downbeats, for the band (ADR 0353 D6)

    /// Fill like `run`, collecting the downbeats instead of the clicks.
    private func downbeats(_ timeline: inout MetronomeTimeline, from: Int64 = 0, to: Int64) -> [Int64] {
        var found: [Int64] = []
        var render = from
        while render <= to {
            found += timeline.fillBars(renderSample: render, horizonFrames: horizon, leadFrames: lead).downbeats
            render += 480
        }
        return found
    }

    func testEveryDownbeatIsReportedOnceWithItsClick() {
        var timeline = timeline()
        XCTAssertEqual(downbeats(&timeline, to: 200_000), [beat(0), beat(4), beat(8)])
    }

    /// The band keeps to the bar, not the click: a downbeat the player turned off, or one click
    /// withdrawal drops, is still where the bar begins.
    func testADownbeatThatDoesNotClickIsStillReported() {
        var timeline = timeline(ClickGrid(ticksPerBeat: 1, beatLevels: [nil, .beat, .beat, .beat]))
        let fill = timeline.fillBars(renderSample: 0, horizonFrames: horizon, leadFrames: lead)
        XCTAssertEqual(fill.clicks, [], "the downbeat is off in the beat row")
        XCTAssertEqual(fill.downbeats, [beat(0)])
    }

    /// A count-in's beats are marked, counted from the play's first, so the band can wait them out
    /// (ADR 0360 D1).
    func testACountInsBeatsAreMarked() {
        var timeline = timeline(ClickGrid(ticksPerBeat: 2, beatLevels: [.accent, .beat, .beat, .beat]))
        timeline.countInBeats = 0..<4
        var marked: [Bool] = []
        var render: Int64 = 0
        while render <= 200_000 {
            marked += timeline.fillBars(renderSample: render, horizonFrames: horizon, leadFrames: lead).beats
                .map(\.countsIn)
            render += 480
        }
        XCTAssertEqual(marked.prefix(8), [true, true, true, true, false, false, false, false],
                       "the first bar counts in, the second doesn't")
    }

    func testSubdivisionsAreNotDownbeats() {
        var timeline = timeline(ClickGrid(ticksPerBeat: 4, beatLevels: [.accent, .beat, .beat, .beat]))
        XCTAssertEqual(downbeats(&timeline, to: 200_000), [beat(0), beat(4), beat(8)])
    }

    func testAfterANewMeterTheDownbeatsFollowIt() {
        var timeline = timeline()
        XCTAssertEqual(downbeats(&timeline, to: 30_000), [beat(0)])
        timeline.setGrid(threeFour, playing: true)
        XCTAssertEqual(downbeats(&timeline, from: 30_480, to: 200_000), [beat(4), beat(7)],
                       "the 4/4 bar finishes, then a bar of three")
    }
}
