import XCTest
@testable import Pocket

/// The playing view's title line and its ramp words (ADR 0363 D2, D3, D7), and the bar they count from.
final class MetronomeStageTests: XCTestCase {

    private func heard(bar: Int, beatsPerBar: Int = 4) -> MetronomeTimeline.Heard {
        MetronomeTimeline.Heard(beat: bar * beatsPerBar, beatInBar: 0, drillBar: nil, tickInBeat: 0, bar: bar,
                                beatsPerBar: beatsPerBar)
    }

    // MARK: - The bar the title counts

    func testTheTitleCountsBarsFromThePlaysStart() {
        var stage = MetronomeStage()
        XCTAssertEqual(stage.playBar, 1, "bar 1 before the first beat is heard, not a jump to it")
        stage.hear(heard(bar: 0), chord: nil, countingIn: false)
        XCTAssertEqual(stage.playBar, 1)
        stage.hear(heard(bar: 6, beatsPerBar: 3), chord: nil, countingIn: false)
        XCTAssertEqual(stage.playBar, 7)
        XCTAssertEqual(stage.beatsPerBar, 3)
    }

    /// D7: after *Counting in*, the bars are counted from the bar the count-in counts in to.
    func testTheBarACountInEndsInIsBarOne() {
        var stage = MetronomeStage()
        stage.hear(heard(bar: 0), chord: nil, countingIn: true)
        stage.hear(heard(bar: 1), chord: nil, countingIn: false)
        XCTAssertEqual(stage.playBar, 1)
        stage.hear(heard(bar: 3), chord: nil, countingIn: false)
        XCTAssertEqual(stage.playBar, 3)
    }

    func testTheLoopsBarIsTheChordsDownbeatHeard() {
        var stage = MetronomeStage()
        let blues = ChordLoop(chords: Array(repeating: LoopChord(letter: 5), count: 12), key: 9, rhythm: .twoFeel)
        stage.hear(heard(bar: 9), chord: ChordSchedule.Downbeat(sample: 0, bar: 4, loop: blues), countingIn: false)
        XCTAssertEqual(stage.loopBar?.bar, 4)
        XCTAssertEqual(stage.loopBar?.of, 12)
        stage.hear(heard(bar: 9), chord: ChordSchedule.Downbeat(sample: 0, bar: nil, loop: blues), countingIn: false)
        XCTAssertNil(stage.loopBar, "not in yet")
    }

    /// *Reached 120* stays while the click plays on at it, and goes once the tempo moves or a ramp runs again.
    func testWhatARampReachedIsKeptUntilTheTempoMoves() {
        var stage = MetronomeStage()
        stage.rampReached(120)
        stage.keepReached(bpm: 120, rampActive: false)
        XCTAssertEqual(stage.reachedBPM, 120)
        stage.keepReached(bpm: 121, rampActive: false)
        XCTAssertNil(stage.reachedBPM)
        stage.rampReached(120)
        stage.keepReached(bpm: 120, rampActive: true)
        XCTAssertNil(stage.reachedBPM)
    }

    // MARK: - The words

    func testTheTitleLine() {
        typealias Words = MetronomeStageWords
        XCTAssertEqual(Words.paused, "Paused")
        XCTAssertEqual(Words.title(countingIn: true, loopBar: (4, 12), playBar: 3, meter: "4/4"), "Counting in · 4/4")
        XCTAssertEqual(Words.title(countingIn: false, loopBar: (4, 12), playBar: 3, meter: "4/4"), "Bar 5 of 12 · 4/4")
        XCTAssertEqual(Words.title(countingIn: false, loopBar: nil, playBar: 7, meter: "3/4"), "Bar 7 · 3/4")
    }

    private func change(_ from: Int, _ to: Int?, left: Double, _ unit: MetronomeIntervalUnit = .bars)
        -> PendingTempoChange {
        PendingTempoChange(from: from, to: to, unitsRemaining: left, plateauUnits: 4, unit: unit)
    }

    func testTheRampSaysWhatItDoesNext() {
        typealias Words = MetronomeStageWords
        XCTAssertEqual(Words.rampLine(countdown: 3, change: nil, ceiling: 120, reached: nil), "Counting in · 3")
        XCTAssertEqual(Words.rampLine(countdown: nil, change: change(104, 106, left: 2.25), ceiling: 120, reached: nil),
                       "+2 in 3 bars, to 120")
        XCTAssertEqual(Words.rampLine(countdown: nil, change: change(104, 106, left: 0.2), ceiling: 120, reached: nil),
                       "+2 in 1 bar, to 120", "rounded up: the step is still to come")
        XCTAssertEqual(Words.rampLine(countdown: nil, change: change(104, 106, left: 11.5, .seconds), ceiling: 120,
                                      reached: nil), "+2 in 12 sec, to 120")
        XCTAssertEqual(Words.rampLine(countdown: nil, change: change(104, 106, left: 3), ceiling: nil, reached: nil),
                       "+2 in 3 bars", "no limit")
        XCTAssertEqual(Words.rampLine(countdown: nil, change: change(120, nil, left: 3), ceiling: 120, reached: nil),
                       "Reached 120", "the top plateau")
        XCTAssertEqual(Words.rampLine(countdown: nil, change: nil, ceiling: 120, reached: 120), "Reached 120",
                       "and on, once the ramp has finished")
        XCTAssertNil(Words.rampLine(countdown: nil, change: nil, ceiling: 120, reached: nil))
    }

    func testARampDownSaysItsStepAndItsFloor() {
        typealias Words = MetronomeStageWords
        XCTAssertEqual(Words.rampLine(countdown: nil, change: change(100, 95, left: 4), ceiling: 80, reached: nil),
                       "−5 in 4 bars, to 80")
        XCTAssertEqual(Words.rampLine(countdown: nil, change: change(120, 100, left: 2), ceiling: 120, reached: nil),
                       "−20 in 2 bars", "a backoff below its summit names no goal behind it")
    }
}
