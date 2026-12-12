import XCTest
@testable import Pocket

/// The beats the timeline reports for the chords (ADR 0358 D2, D7): every beat, sounding or not, where it
/// falls in the bar, and where its *and* falls, swung as the click's eighths are. At 60 BPM and 1 000
/// frames a second, a beat is 1 000 frames, from frame 100.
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
}
