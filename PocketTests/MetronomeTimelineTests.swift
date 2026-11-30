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
}
