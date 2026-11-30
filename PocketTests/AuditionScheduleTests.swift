import XCTest
@testable import Pocket

/// The audition's beat grid (ADR 0327): the metronome's timeline with a recording laid on it. Pure,
/// read off `fill` the way the driver's thread reads it.
final class AuditionScheduleTests: XCTestCase {

    private let rate = 44_100.0
    private let horizon: Int64 = 4_410      // 100 ms
    private let lead: Int64 = 2_646         // 60 ms ⇒ beat 0 at sample 2 646 when filled from 0

    private let snare = SampleKit(members: [.init(id: "snare_m_1.wav", layer: .medium, take: 1)])

    /// Fill every 10 ms from 0 to `seconds`, as the driver does.
    private func run(_ schedule: inout AuditionSchedule, seconds: Double) -> [AuditionSchedule.Hit] {
        var hits: [AuditionSchedule.Hit] = []
        var render: Int64 = 0
        while render <= Int64(seconds * rate) {
            hits += schedule.fill(renderSample: render, horizonFrames: horizon, leadFrames: lead)
            render += 441
        }
        return hits
    }

    private func clicks(_ hits: [AuditionSchedule.Hit]) -> [Int64] {
        hits.compactMap { if case .click(let sample, _) = $0 { sample } else { nil } }
    }

    private func clickLevels(_ hits: [AuditionSchedule.Hit]) -> [ClickLevel] {
        hits.compactMap { if case .click(_, let level) = $0 { level } else { nil } }
    }

    private func sounds(_ hits: [AuditionSchedule.Hit]) -> [Int64] {
        hits.compactMap { if case .sound(let sample, _) = $0 { sample } else { nil } }
    }

    /// The whole point: a recording on a beat is queued at exactly its click's sample.
    func testARecordingOnEveryBeatIsQueuedAtItsClicksSample() {
        var schedule = AuditionSchedule(sampleRate: rate, bpm: 120, rhythm: .everyBeat, kit: snare, clickOn: true)
        let hits = run(&schedule, seconds: 2.1)
        let expected: [Int64] = (0..<5).map { 2_646 + $0 * 22_050 }
        XCTAssertEqual(clicks(hits), expected)
        XCTAssertEqual(sounds(hits), expected)
        XCTAssertEqual(clickLevels(hits), [.accent, .beat, .beat, .beat, .accent])
    }

    func testTheClickSoundsOnBeatsOnlyEvenWhenTheRecordingPlaysEighths() {
        var schedule = AuditionSchedule(sampleRate: rate, bpm: 120, rhythm: .eighths, kit: snare, clickOn: true)
        let hits = run(&schedule, seconds: 0.9)
        XCTAssertEqual(clicks(hits), [2_646, 24_696])
        XCTAssertEqual(sounds(hits), [2_646, 13_671, 24_696, 35_721])
    }

    func testBackbeatPlaysTwoAndFourOverTheFullClick() {
        var schedule = AuditionSchedule(sampleRate: rate, bpm: 120, rhythm: .backbeat, kit: snare, clickOn: true)
        let hits = run(&schedule, seconds: 1.9)
        XCTAssertEqual(clicks(hits).count, 4)
        // Typed apart: Xcode 16's compiler can't infer Int64 for arithmetic inside the literal.
        let twoAndFour: [Int64] = [2_646 + 22_050, 2_646 + 3 * 22_050]
        XCTAssertEqual(sounds(hits), twoAndFour)
    }

    func testWithTheClickOffOnlyTheRecordingIsQueued() {
        var schedule = AuditionSchedule(sampleRate: rate, bpm: 120, rhythm: .everyBeat, kit: snare, clickOn: false)
        let hits = run(&schedule, seconds: 0.9)
        XCTAssertEqual(clicks(hits), [])
        XCTAssertEqual(sounds(hits).count, 2)
    }

    func testTheClickCanBeTurnedOnMidPlay() {
        var schedule = AuditionSchedule(sampleRate: rate, bpm: 120, rhythm: .everyBeat, kit: snare, clickOn: false)
        var hits = run(&schedule, seconds: 0.5)
        schedule.clickOn = true
        var render = Int64(0.51 * rate)
        while render <= Int64(1.1 * rate) {
            hits += schedule.fill(renderSample: render, horizonFrames: horizon, leadFrames: lead)
            render += 441
        }
        let beatThree: [Int64] = [2_646 + 2 * 22_050]
        XCTAssertEqual(clicks(hits), beatThree)
    }

    /// Played once: the file on the first tick, no click, and nothing after however long it runs.
    func testOncePlaysTheFileOnceWithNoClick() {
        var schedule = AuditionSchedule(sampleRate: rate, bpm: 120, rhythm: .downbeat, kit: snare, clickOn: true,
                                        once: true)
        let hits = run(&schedule, seconds: 4)
        XCTAssertEqual(hits, [.sound(sampleTime: 2_646, file: "snare_m_1.wav")])
    }

    /// The metronome's own splice: the beat being heard keeps its sample, the next lands at the new tempo.
    func testATempoChangeKeepsTheBeatAndSpacesTheNextAtTheNewTempo() {
        var schedule = AuditionSchedule(sampleRate: rate, bpm: 120, rhythm: .everyBeat, kit: snare, clickOn: true)
        var hits = run(&schedule, seconds: 0.5)
        schedule.setTempo(60)
        var render = Int64(0.51 * rate)
        while render <= Int64(2.0 * rate) {
            hits += schedule.fill(renderSample: render, horizonFrames: horizon, leadFrames: lead)
            render += 441
        }
        let placed = sounds(hits)
        XCTAssertEqual(Array(placed.prefix(2)), [2_646, 24_696])
        XCTAssertEqual(placed[2] - placed[1], 44_100)
        XCTAssertEqual(clicks(hits), placed)
    }
}
