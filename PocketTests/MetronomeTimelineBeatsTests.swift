import XCTest
@testable import Pocket

/// The beats the timeline reports for the chords and the drums (ADR 0358 D2, D7; 0361 D2, D4): every beat,
/// sounding or not, where it falls in the bar, where its *and* falls, swung as the click's eighths are, how
/// long it is, and what click withdrawal leaves of its bar. At 60 BPM and 1 000 frames a second, a beat is
/// 1 000 frames, from frame 100.
final class MetronomeTimelineBeatsTests: XCTestCase {

    private func beats(_ grid: ClickGrid, horizon: Int64 = 5_000) -> [MetronomeTimeline.Beat] {
        var timeline = MetronomeTimeline(sampleRate: 1_000, bpm: 60, grid: grid)
        return timeline.fillBars(renderSample: 0, horizonFrames: horizon, leadFrames: 100).beats
    }

    func testEveryBeatIsReportedWithItsPlaceInTheBar() {
        let reported = beats(.standard)
        XCTAssertEqual(reported.map(\.sample), [100, 1_100, 2_100, 3_100, 4_100])
        XCTAssertEqual(reported.map(\.indexInBar), [0, 1, 2, 3, 0])
        XCTAssertEqual(reported.map(\.beatsPerBar), [4, 4, 4, 4, 4])
        XCTAssertEqual(reported.map(\.andSample), [600, 1_600, 2_600, 3_600, 4_600], "halfway, straight")
    }

    func testABeatTurnedOffIsStillReported() {
        let reported = beats(ClickGrid(ticksPerBeat: 1, beatLevels: [.accent, nil, nil]), horizon: 3_000)
        XCTAssertEqual(reported.map(\.indexInBar), [0, 1, 2])
    }

    func testTheAndIsSwungAsTheClicksEighthsAre() {
        let swung = ClickGrid(ticksPerBeat: 2, beatLevels: [.accent, .beat, .beat, .beat], swing: 0.62)
        let reported = beats(swung, horizon: 2_000)
        XCTAssertEqual(reported.map(\.sample), [100, 1_100])
        XCTAssertEqual(reported.map(\.andSample), [720, 1_720], "62 % of the way through the beat")
    }

    func testOnSixteenthsTheAndStaysStraight() {
        let swung = ClickGrid(ticksPerBeat: 4, beatLevels: [.accent, .beat, .beat, .beat], swing: 0.62)
        XCTAssertEqual(beats(swung, horizon: 1_500).map(\.andSample), [600, 1_600])
    }

    func testOnTripletsTheAndIsHalfway() {
        let triplets = ClickGrid(ticksPerBeat: 3, beatLevels: [.accent, .beat, .beat, .beat])
        XCTAssertEqual(beats(triplets, horizon: 1_500).map(\.andSample), [600, 1_600])
    }

    /// A triplet is placed by the beat's length (ADR 0361 D2), whatever the subdivision; at 120 BPM it
    /// halves.
    func testEachBeatCarriesItsLength() {
        let eighths = ClickGrid(ticksPerBeat: 2, beatLevels: [.accent, .beat, .beat, .beat], swing: 0.62)
        XCTAssertEqual(beats(.standard).map(\.framesPerBeat), Array(repeating: 1_000, count: 5))
        XCTAssertEqual(beats(eighths, horizon: 2_000).map(\.framesPerBeat), [1_000, 1_000])
        var timeline = MetronomeTimeline(sampleRate: 1_000, bpm: 120, grid: .standard)
        let fast = timeline.fillBars(renderSample: 0, horizonFrames: 1_000, leadFrames: 100).beats
        XCTAssertEqual(fast.map(\.framesPerBeat), [500, 500])
    }

    /// Deep withdrawal over its eight bars (ADR 0132): two full, two kept to the downbeat, four silent.
    /// Every beat of a bar says so, for the drums to thin with the click (ADR 0361 D4).
    func testEachBeatCarriesWhatWithdrawalLeavesOfItsBar() {
        var timeline = MetronomeTimeline(sampleRate: 1_000, bpm: 60, grid: .standard)
        timeline.withdrawal = .deep
        let reported = timeline.fillBars(renderSample: 0, horizonFrames: 32_000, leadFrames: 100).beats
        XCTAssertEqual(reported.count, 32)
        let perBar = stride(from: 0, to: 32, by: 4).map { Set(reported[$0..<($0 + 4)].map(\.withdrawal)) }
        XCTAssertEqual(perBar, [[.full], [.full], [.downbeatOnly], [.downbeatOnly],
                                [.silent], [.silent], [.silent], [.silent]])
        XCTAssertTrue(beats(.standard).allSatisfy { $0.withdrawal == .full }, "full with no withdrawal")
    }

    // MARK: - Where a preview ends (ADR 0430 D4)

    /// Nothing from its last beat on, however far ahead or how often it's asked, and in time whatever the tempo does.
    func testItEndsWhereItsToldTo() {
        var timeline = MetronomeTimeline(sampleRate: 1_000, bpm: 60, grid: .standard)
        timeline.endBeat = 3
        let first = timeline.fillBars(renderSample: 0, horizonFrames: 1_500, leadFrames: 100)
        XCTAssertEqual(first.beats.map(\.indexInBar), [0, 1])
        timeline.setTempo(120)
        let rest = (1...4).map {
            timeline.fillBars(renderSample: Int64($0) * 1_500, horizonFrames: 1_500, leadFrames: 100)
        }
        XCTAssertEqual(rest.flatMap(\.beats).map(\.indexInBar), [2])
        XCTAssertEqual((first.clicks + rest.flatMap(\.clicks)).count, 3)
    }

    /// Between beats, too: the last beat's eighth is played and the next beat isn't.
    func testItsLastBeatIsWhole() {
        var timeline = MetronomeTimeline(sampleRate: 1_000, bpm: 60,
                                         grid: ClickGrid(ticksPerBeat: 2, beatLevels: [.accent, .beat, .beat, .beat]))
        timeline.endBeat = 2
        let clicks = timeline.fillBars(renderSample: 0, horizonFrames: 9_000, leadFrames: 100).clicks
        XCTAssertEqual(clicks.map(\.sampleTime), [100, 600, 1_100, 1_600])
    }

    /// The next play has its own end, or none.
    func testAnEndSurvivesARestartAndCanBeTakenAway() {
        var timeline = MetronomeTimeline(sampleRate: 1_000, bpm: 60, grid: .standard)
        timeline.endBeat = 1
        XCTAssertEqual(timeline.fillBars(renderSample: 0, horizonFrames: 5_000, leadFrames: 100).beats.count, 1)
        timeline.restart()
        XCTAssertEqual(timeline.fillBars(renderSample: 0, horizonFrames: 5_000, leadFrames: 100).beats.count, 1)
        timeline.endBeat = nil
        timeline.restart()
        XCTAssertEqual(timeline.fillBars(renderSample: 0, horizonFrames: 5_000, leadFrames: 100).beats.count, 5)
    }
}
