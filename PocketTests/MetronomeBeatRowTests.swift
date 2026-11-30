import XCTest
@testable import Pocket

/// The beat row where it meets the engine (ADR 0325): each beat sounds as its state says, and the row
/// belongs to its meter. Runs stopped: only the scheduling decision is exercised.
@MainActor
final class MetronomeBeatRowTests: XCTestCase {

    private let threeFour = TimeSignature.presets.first { $0.name == "3/4" } ?? .standard

    func testEachBeatSoundsAsItsStateSays() {
        let engine = StandaloneMetronomeEngine()
        engine.setBeatStates([.accent, .ghost, .off, .beat])
        XCTAssertEqual(engine.scheduledLevel(forTick: 0, ticksPerBeat: 1), .accent)
        XCTAssertEqual(engine.scheduledLevel(forTick: 1, ticksPerBeat: 1), .ghost)
        XCTAssertNil(engine.scheduledLevel(forTick: 2, ticksPerBeat: 1), "an off beat schedules nothing")
        XCTAssertEqual(engine.scheduledLevel(forTick: 3, ticksPerBeat: 1), .beat)
        XCTAssertEqual(engine.scheduledLevel(forTick: 4, ticksPerBeat: 1), .accent, "the row repeats each bar")
    }

    func testANewMeterBringsItsOwnRow() {
        let engine = StandaloneMetronomeEngine()
        engine.setBeatStates([.accent, .off, .off, .off])
        engine.setTimeSignature(threeFour)
        XCTAssertEqual(engine.beatStates, [.accent, .beat, .beat])
    }

    func testARowThatDoesntFitTheMeterIsIgnored() {
        let engine = StandaloneMetronomeEngine()
        engine.setBeatStates([.ghost])
        XCTAssertEqual(engine.beatStates, [.accent, .beat, .beat, .beat])
    }

    func testResetClearsAnEditedRowEvenIn44() {
        let engine = StandaloneMetronomeEngine()
        engine.setBeatStates([.accent, .off, .off, .off])
        engine.reset()
        XCTAssertEqual(engine.beatStates, [.accent, .beat, .beat, .beat])
    }

    /// A ghost is the beat's own voice, softer: the same samples, scaled.
    func testAGhostIsTheBeatSofter() {
        for timbre in ClickTimbre.allCases {
            let beat = timbre.samples(for: .beat, sampleRate: 44_100)
            let ghost = timbre.samples(for: .ghost, sampleRate: 44_100)
            XCTAssertEqual(ghost.count, beat.count, "\(timbre)")
            let peakBeat = beat.map(abs).max() ?? 0
            let peakGhost = ghost.map(abs).max() ?? 0
            XCTAssertEqual(Double(peakGhost / peakBeat), ClickTimbre.ghostGain, accuracy: 1e-4, "\(timbre)")
        }
    }
}
