import XCTest
@testable import Pocket

/// The drone on the metronome's clock (ADR 0352, ADR 0353 D6): when it comes in, how a change crosses
/// over, how it leaves, and that it keeps sounding however the phone renders. Run the way the phone runs
/// it: the audio thread renders a slice from what it was last handed, and every 10 ms the metronome's
/// scheduler fills its real `MetronomeTimeline` and hands the downbeats to the real `DroneFeed` and
/// `DroneRenderer`.
final class DroneScheduleTests: XCTestCase {

    typealias Action = (inout DroneSchedule, DroneSchedule.Reach) -> Void
    typealias TimelineAction = (inout MetronomeTimeline) -> Void

    private let rate = 44_100.0
    private let horizon: Int64 = 4_410      // 100 ms
    private let lead: Int64 = 2_646         // 60 ms ⇒ beat 0 at sample 2 646 when filled from 0
    private let step: Int64 = 441           // a fill every 10 ms
    private let beat: Int64 = 22_050        // at 120 BPM
    private var bar: Int64 { 4 * beat }
    /// The feed's margin while the slices are no more than 512 frames.
    private let margin: Int64 = 768

    private let entry: Int64 = 17_640       // 0.4 s
    private let crossfade: Int64 = 13_230   // 0.3 s
    private let exit: Int64 = 5_292         // 0.12 s

    private let fourFour: [ClickLevel?] = [.accent, .beat, .beat, .beat]

    private func constant(_ value: Float, frames: Int = 1_000) -> DroneLoop {
        DroneLoop(samples: Array(repeating: value, count: frames), sampleRate: rate, rootCycles: 2,
                  targetFrequency: 88.2)
    }

    /// A loop whose every frame says where in the loop it is: frame `i` is `i / 1000`.
    private var ramp: DroneLoop {
        DroneLoop(samples: (0..<1_000).map { Float($0) / 1_000 }, sampleRate: rate, rootCycles: 2,
                  targetFrequency: 88.2)
    }

    private func drone(_ loop: DroneLoop?, isOn: Bool = true) -> DroneSchedule {
        DroneSchedule(sampleRate: rate, loop: loop, droneOn: isOn)
    }

    private struct Run {
        var clicks: [MetronomeTimeline.Event] = []
        var audio: [Float]
        var feed: DroneFeed
    }

    /// A fill every 10 ms up to `end`, doing `timelineActions[time]` and `actions[time]` just before
    /// the fill at that time. Before each fill the audio thread renders whatever slices bring it past
    /// that time, `slice(time)` frames each, so the click's render head is where its last slice began,
    /// as on the phone. A fill whose time falls in `stalled` doesn't happen, nor do its actions.
    private func run(_ schedule: DroneSchedule, beats: [ClickLevel?]? = nil, bpm: Int = 120, to end: Int64,
                     slice: (Int64) -> Int64 = { _ in 441 }, stalled: Range<Int64> = 0..<0,
                     actions: [Int64: Action] = [:], timelineActions: [Int64: TimelineAction] = [:]) -> Run {
        var timeline = MetronomeTimeline(sampleRate: rate, bpm: bpm,
                                         grid: ClickGrid(ticksPerBeat: 1, beatLevels: beats ?? fourFour))
        let renderer = DroneRenderer()
        var feed = DroneFeed()
        feed.begin(schedule, renderer: renderer)
        var audio = [Float](repeating: 0, count: Int(end) + 10_000)
        var clicks: [MetronomeTimeline.Event] = []
        var rendered: Int64 = 0
        var head: Int64 = 0
        var time: Int64 = 0
        while time <= end {
            while rendered <= time {
                let count = slice(time)
                audio.withUnsafeMutableBufferPointer { buffer in
                    guard let base = buffer.baseAddress else { return }
                    _ = renderer.render(nodeSample: rendered, count: Int(count), into: base + Int(rendered))
                }
                head = rendered
                rendered += count
            }
            if !stalled.contains(time) {
                timelineActions[time]?(&timeline)
                if let action = actions[time] { feed.update(renderer: renderer, render: head, action) }
                let fill = timeline.fillBars(renderSample: head, horizonFrames: horizon, leadFrames: lead)
                clicks += fill.clicks
                feed.fill(renderer: renderer, render: head, offset: 0, downbeats: fill.downbeatBeats)
            }
            time += step
        }
        return Run(clicks: clicks, audio: audio, feed: feed)
    }

    // MARK: - Coming in

    func testItComesInOnTheFirstDownbeat() {
        let heard = run(drone(constant(0.5)), to: bar)
        XCTAssertEqual(heard.audio.firstIndex { $0 != 0 }, Int(lead) + 1, "the swell starts from silence")
    }

    func testItSwellsInOverFourTenthsOfASecond() {
        let heard = run(drone(constant(0.5)), to: bar)
        XCTAssertEqual(Double(heard.audio[Int(lead + entry / 2)]), 0.25, accuracy: 1e-6, "halfway: half the level")
        XCTAssertEqual(Double(heard.audio[Int(lead + entry)]), 0.5, accuracy: 1e-6)
        XCTAssertEqual(Double(heard.audio[Int(lead + entry - 1)]), 0.5, accuracy: 1e-4, "and smooth into it")
    }

    func testTheLoopStartsOnTheDownbeatAndRepeats() {
        let heard = run(drone(ramp), to: bar)
        for sample in [lead + entry, lead + entry + 123, lead + 40_000 + 999, lead + 60_000] {
            XCTAssertEqual(heard.audio[Int(sample)], Float((sample - lead) % 1_000) / 1_000, "sample \(sample)")
        }
    }

    func testADownbeatTheAudioThreadMayAlreadyHaveReachedWaitsForTheNext() {
        var schedule = drone(constant(0.5))
        // Beat 0 lands at 2 646, inside a reach that is safe only from 3 000.
        schedule.pass(downbeats: downbeats(lead), reach: DroneSchedule.Reach(rendered: 2_000, margin: 1_000))
        XCTAssertTrue(schedule.layers.isEmpty)
        schedule.pass(downbeats: downbeats(lead + bar), reach: DroneSchedule.Reach(rendered: 2_441, margin: margin))
        XCTAssertEqual(schedule.layers.map(\.fades.inStart), [lead + bar], "bar 1 instead")
    }

    /// The band keeps to the bar, not the click (ADR 0353 D6).
    func testADownbeatTurnedOffInTheBeatRowStillBringsItIn() {
        let heard = run(drone(constant(0.5)), beats: [nil, .beat, .beat, .beat], to: bar)
        XCTAssertFalse(heard.clicks.contains { $0.sampleTime == lead }, "the downbeat doesn't click")
        XCTAssertEqual(heard.audio.firstIndex { $0 != 0 }, Int(lead) + 1)
    }

    func testALoopStillBuildingComesInAtTheFirstDownbeatAfterItIsReady() {
        let heard = run(drone(nil), to: 2 * bar,
                        actions: [44_100: { drone, _ in drone.change(to: self.constant(0.5)) }])
        XCTAssertTrue(heard.audio[..<Int(lead + bar)].allSatisfy { $0 == 0 })
        XCTAssertEqual(Double(heard.audio[Int(lead + bar + entry)]), 0.5, accuracy: 1e-6, "bar 1, with a swell")
    }

    func testOffAtTheStartItWaitsToBeTurnedOn() {
        let heard = run(drone(constant(0.5), isOn: false), to: 2 * bar,
                        actions: [44_100: { drone, reach in drone.setDroneOn(true, reach: reach) }])
        XCTAssertTrue(heard.audio[..<Int(lead + bar)].allSatisfy { $0 == 0 })
        XCTAssertEqual(Double(heard.audio[Int(lead + bar + entry)]), 0.5, accuracy: 1e-6)
    }

    // MARK: - Unbroken

    func testOnceInItSoundsWithoutABreak() {
        let heard = run(drone(constant(0.5)), to: 3 * bar)
        XCTAssertTrue(heard.audio[Int(lead + entry)...Int(3 * bar)].allSatisfy { $0 == 0.5 })
    }

    /// The device pass of 2026-12-09 (ADR 0352): with the screen off on the speaker, the drone, then
    /// queued like the click, broke up. Rendered as asked for, it plays on even if no fill comes for a
    /// while.
    func testItPlaysOnThroughEightTenthsOfASecondWithoutAFill() {
        let heard = run(drone(constant(0.5)), to: 2 * bar, stalled: 44_100..<79_380)
        XCTAssertTrue(heard.audio[Int(lead + entry)...Int(2 * bar)].allSatisfy { $0 == 0.5 })
    }

    /// A locked phone renders 4 096 frames at a time (Apple's QA1606).
    func testItPlaysOnThroughALockedPhonesSlices() {
        let heard = run(drone(constant(0.5)), to: 3 * bar, slice: { $0 < 44_100 ? 441 : 4_096 })
        XCTAssertTrue(heard.audio[Int(lead + entry)...Int(3 * bar)].allSatisfy { $0 == 0.5 })
    }

    // MARK: - A change

    /// ADR 0352's second device pass: after the phone had slept, a change of sound took minutes to come
    /// in. Asleep, the phone renders 4 096 frames at a time; the margin a change keeps was the largest
    /// slice of the play, so it stayed wider than the click's look-ahead after the phone woke, and no
    /// downbeat could take the change. It's the latest slice now.
    func testAChangeAfterThePhoneHasSleptComesInAtTheNextDownbeat() {
        let asleep: Range<Int64> = 44_100..<220_500
        let downbeat = lead + 3 * bar                     // 267 246, its click queued from about 262 836
        let heard = run(drone(constant(0.5)), to: 4 * bar, slice: { asleep.contains($0) ? 4_096 : 441 },
                        actions: [255_780: { drone, _ in drone.change(to: self.constant(0.3)) }])
        XCTAssertEqual(heard.audio[Int(downbeat) - 1], 0.5)
        XCTAssertEqual(Double(heard.audio[Int(downbeat + crossfade)]), 0.3, accuracy: 1e-6)
    }

    func testAChangeCrossesOverAtTheNextDownbeatKeepingTheLoudness() {
        let heard = run(drone(constant(0.5)), to: 2 * bar,
                        actions: [44_100: { drone, _ in drone.change(to: self.constant(0.3)) }])
        let downbeat = Int(lead + bar)
        XCTAssertEqual(heard.audio[downbeat - 1], 0.5, "the old drone holds to the downbeat")
        XCTAssertEqual(Double(heard.audio[downbeat]), 0.5, accuracy: 1e-6)
        XCTAssertEqual(Double(heard.audio[downbeat + Int(crossfade / 2)]), 0.8 * sin(Double.pi / 4), accuracy: 1e-5,
                       "halfway, each at the equal-power gain")
        XCTAssertEqual(Double(heard.audio[downbeat + Int(crossfade)]), 0.3, accuracy: 1e-6)
    }

    func testOnlyTheLastChangeAskedBeforeTheDownbeatComesIn() {
        let heard = run(drone(constant(0.5)), to: 2 * bar, actions: [
            44_100: { drone, _ in drone.change(to: self.constant(0.3)) },
            66_150: { drone, _ in drone.change(to: self.constant(0.2)) }
        ])
        XCTAssertEqual(Double(heard.audio[Int(lead + bar + crossfade)]), 0.2, accuracy: 1e-6)
        XCTAssertEqual(heard.feed.schedule?.layers.count, 1, "the first change never sounded")
    }

    func testAChangeAskedOnceTheDownbeatIsQueuedWaitsForTheNextBar() {
        let downbeat = lead + bar                         // passed by the fill at 86 436
        let early = run(drone(constant(0.5)), to: 3 * bar,
                        actions: [86_436: { drone, _ in drone.change(to: self.constant(0.3)) }])
        XCTAssertEqual(Double(early.audio[Int(downbeat + crossfade)]), 0.3, accuracy: 1e-6)

        let late = run(drone(constant(0.5)), to: 3 * bar,
                       actions: [86_877: { drone, _ in drone.change(to: self.constant(0.3)) }])
        XCTAssertEqual(late.audio[Int(downbeat + crossfade)], 0.5, "already passed: the old drone plays on")
        XCTAssertEqual(Double(late.audio[Int(downbeat + bar + crossfade)]), 0.3, accuracy: 1e-6)
    }

    func testAChangeLandsOnTheAccentAfterATempoChange() throws {
        let heard = run(drone(constant(0.5)), to: 5 * bar,
                        actions: [441: { drone, _ in drone.change(to: self.constant(0.3)) }],
                        timelineActions: [441: { $0.setTempo(60) }])
        let accents = heard.clicks.filter { $0.level == .accent }.map(\.sampleTime)
        let barOne = try XCTUnwrap(accents.dropFirst().first)
        XCTAssertEqual(barOne, lead + 4 * 44_100, "four beats at 60 BPM after beat 0")
        XCTAssertEqual(heard.audio[Int(barOne) - 1], 0.5)
        XCTAssertEqual(Double(heard.audio[Int(barOne + crossfade)]), 0.3, accuracy: 1e-6)
    }

    func testInThreeFourAChangeLandsOnTheBarOfThree() {
        let downbeat = Int(lead + 3 * beat)
        let heard = run(drone(constant(0.5)), beats: [.accent, .beat, .beat], to: 2 * bar,
                        actions: [44_100: { drone, _ in drone.change(to: self.constant(0.3)) }])
        XCTAssertEqual(heard.audio[downbeat - 1], 0.5)
        XCTAssertEqual(Double(heard.audio[downbeat + Int(crossfade)]), 0.3, accuracy: 1e-6)
    }

    /// A meter changed mid-play waits for the next downbeat (ADR 0325), and the drone keeps to the new
    /// meter's bars from there.
    func testAfterAMeterChangeAChangeLandsOnTheNewMetersDownbeat() {
        let threeFour = ClickGrid(ticksPerBeat: 1, beatLevels: [.accent, .beat, .beat])
        let downbeat = Int(lead + bar + 3 * beat)        // a 4/4 bar, then a bar of three
        let heard = run(drone(constant(0.5)), to: 3 * bar,
                        actions: [99_666: { drone, _ in drone.change(to: self.constant(0.3)) }],
                        timelineActions: [441: { $0.setGrid(threeFour, playing: true) }])
        XCTAssertEqual(heard.audio[downbeat - 1], 0.5)
        XCTAssertEqual(Double(heard.audio[downbeat + Int(crossfade)]), 0.3, accuracy: 1e-6)
    }

    // MARK: - Going out

    func testOffFadesOutPastWhatHasBeenRenderedAndOnComesBackAtTheNextDownbeat() {
        let heard = run(drone(constant(0.5)), to: 3 * bar, actions: [
            44_100: { drone, reach in drone.setDroneOn(false, reach: reach) },
            132_300: { drone, reach in drone.setDroneOn(true, reach: reach) }
        ])
        let fadeFrom = 44_100 + step + margin             // rendered through 44 541, and a margin past it
        XCTAssertEqual(heard.audio[Int(fadeFrom) - 1], 0.5)
        XCTAssertEqual(Double(heard.audio[Int(fadeFrom + exit / 2)]), 0.25, accuracy: 1e-6)
        XCTAssertTrue(heard.audio[Int(fadeFrom + exit)..<Int(lead + 2 * bar)].allSatisfy { $0 == 0 })
        XCTAssertEqual(Double(heard.audio[Int(lead + 2 * bar + entry)]), 0.5, accuracy: 1e-6,
                       "back on bar 2 with a swell")
    }

    func testStoppingFadesTheDrone() {
        let heard = run(drone(constant(0.5)), to: 50_274,
                        actions: [44_100: { drone, reach in drone.finish(reach: reach) }])
        let fadeFrom = 44_100 + step + margin
        XCTAssertEqual(Double(heard.audio[Int(fadeFrom + exit / 2)]), 0.25, accuracy: 1e-6)
        XCTAssertEqual(heard.audio[Int(fadeFrom + exit)], 0)
        XCTAssertEqual(heard.feed.schedule?.finished, true)
    }

    func testAStopIsNotFinishedUntilItsFadeHasBeenRendered() {
        // The fade ends at 50 601; the fill at 49 833 sees the audio rendered only to 50 274.
        let heard = run(drone(constant(0.5)), to: 49_833,
                        actions: [44_100: { drone, reach in drone.finish(reach: reach) }])
        XCTAssertEqual(heard.feed.schedule?.finished, false)
        XCTAssertEqual(heard.feed.schedule?.layers.count, 1, "kept while its fade may still be playing")
    }

    // MARK: - What the audio thread reads

    func testEveryLoopIsKeptUntilTheAudioThreadHasMovedPastIt() {
        let renderer = DroneRenderer()
        var feed = DroneFeed()
        feed.begin(drone(constant(0.5)), renderer: renderer)
        var output = [Float](repeating: 0, count: 441)
        func renderSlice(at sample: Int64) {
            output.withUnsafeMutableBufferPointer { buffer in
                guard let base = buffer.baseAddress else { return }
                _ = renderer.render(nodeSample: sample, count: 441, into: base)
            }
        }
        renderSlice(at: 0)
        feed.fill(renderer: renderer, render: 0, offset: 0, downbeats: downbeats(lead))
        XCTAssertEqual(feed.keptStates, 1, "beat 0's layer, handed over")
        feed.update(renderer: renderer, render: 0) { drone, _ in drone.change(to: self.constant(0.3)) }
        feed.update(renderer: renderer, render: 0) { drone, reach in drone.setDroneOn(false, reach: reach) }
        XCTAssertEqual(feed.keptStates, 2, "the audio thread hasn't taken the fade-out yet")
        renderSlice(at: 441)
        feed.fill(renderer: renderer, render: 441, offset: 0, downbeats: downbeats())
        XCTAssertEqual(feed.keptStates, 1, "it renders from the fade-out now: the state before can go")
    }

    /// A stopped scheduler leaves the audio thread rendering what it was last handed, so a fade handed
    /// over at the stop plays out; the next play begins in silence.
    func testAFadeHandedOverAtAStopPlaysOutAndTheNextPlayBeginsSilent() {
        let renderer = DroneRenderer()
        var feed = DroneFeed()
        var output = [Float](repeating: 0, count: 2_000)
        func render(from sample: Int64) {
            output.withUnsafeMutableBufferPointer { buffer in
                guard let base = buffer.baseAddress else { return }
                _ = renderer.render(nodeSample: sample, count: 2_000, into: base)
            }
        }
        feed.begin(drone(constant(0.5)), renderer: renderer)
        feed.fill(renderer: renderer, render: 0, offset: 0, downbeats: downbeats(1_000))
        render(from: 0)                                   // in from 1 000, rendered through 2 000
        feed.update(renderer: renderer, render: 2_000) { drone, reach in drone.finish(reach: reach) }
        feed.end()
        render(from: 2_000)                               // the fade runs from 2 768
        XCTAssertGreaterThan(output[1_500], 0, "the fade is still playing after the stop")
        feed.begin(drone(constant(0.5)), renderer: renderer)
        render(from: 4_000)                               // the old fade would run to 8 060
        XCTAssertTrue(output.allSatisfy { $0 == 0 }, "a new play starts with no drone and no clock")
    }
}

// MARK: - A count-in (ADR 0360 D1), and the downbeats a fill hands over

extension DroneScheduleTests {
    /// Downbeats at `samples`, as a fill hands them over; `countsIn` marks them as a count-in's.
    private func downbeats(_ samples: Int64..., countsIn: Bool = false) -> [MetronomeTimeline.Beat] {
        samples.map { MetronomeTimeline.Beat(sample: $0, indexInBar: 0, beatsPerBar: 4, andSample: $0 + beat / 2,
                                             countsIn: countsIn) }
    }

    /// A ramp's count-in is the click's: the drone comes in on the bar it counts in to, not under it.
    func testItWaitsOutACountInAndComesInOnTheBarItCountsInTo() {
        let heard = run(drone(constant(0.5)), to: 2 * bar, timelineActions: [0: { $0.countInBeats = 0..<4 }])
        XCTAssertEqual(heard.audio.firstIndex { $0 != 0 }, Int(lead + bar) + 1, "silent through the count-in")
    }

    /// A drone already sounding when a ramp starts mid-play plays on, and a change to it still crosses
    /// over at the next downbeat, count-in or not.
    func testADroneAlreadySoundingCrossesOverOnACountInsDownbeat() {
        var schedule = drone(constant(0.5))
        let reach = DroneSchedule.Reach(rendered: 0, margin: margin)
        schedule.pass(downbeats: downbeats(lead), reach: reach)
        schedule.change(to: constant(0.3))
        schedule.pass(downbeats: downbeats(lead + bar, countsIn: true), reach: reach)
        XCTAssertEqual(schedule.layers.map(\.fades.inStart), [lead, lead + bar], "crossed over on the count-in")
        XCTAssertEqual(schedule.layers.first?.fades.outStart, lead + bar)
    }
}
