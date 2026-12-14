import XCTest
@testable import Pocket

/// **Holds go by the drill** (ADR 0367 D5 to D8): a hold already set is read as the nearest whole number of
/// the drill's phrases, the − and + move a phrase at a time between one phrase and the ceiling, a session fits
/// the command hold in whole phrases, and the captions count times through. What the phrase is for each kind
/// of drill is `DrillPhraseTests`'.
final class HoldsByThePhraseTests: XCTestCase {

    // MARK: - Reading a hold in whole phrases (D6)

    /// The ADR's cases: 16 on a 5-bar drill is 15, 4 is 5, an exact multiple stays, a half rounds up, there
    /// is always one phrase, and never more than fit in 1,000 bars.
    func testAHoldIsReadAsTheNearestWholeNumberOfPhrases() {
        let ceiling = RunShape.exerciseHoldCeiling
        XCTAssertEqual(RunShape.wholePhrases(16, phrase: 5, ceiling: ceiling), 15)
        XCTAssertEqual(RunShape.wholePhrases(4, phrase: 5, ceiling: ceiling), 5)
        XCTAssertEqual(RunShape.wholePhrases(15, phrase: 5, ceiling: ceiling), 15, "an exact multiple moved")
        XCTAssertEqual(RunShape.wholePhrases(10, phrase: 4, ceiling: ceiling), 12, "a half didn't round up")
        XCTAssertEqual(RunShape.wholePhrases(9, phrase: 4, ceiling: ceiling), 8)
        XCTAssertEqual(RunShape.wholePhrases(1, phrase: 5, ceiling: ceiling), 5, "less than one phrase")
        XCTAssertEqual(RunShape.wholePhrases(1_000, phrase: 7, ceiling: 994), 994, "past the ceiling")
    }

    /// Every hold in a shape is read, and the step becomes the phrase. Read twice in one phrase, nothing moves.
    func testAShapeIsReadInWholePhrases() {
        let stored = RunShape(warmupHold: 4, dwell: 16, reachHold: 4, backoffHold: 7)
        let read = stored.inPhrases(of: 5)
        XCTAssertEqual(read.holdStep, 5)
        XCTAssertEqual([read.warmupHold, read.dwell, read.reachHold, read.backoffHold], [5, 15, 5, 5])
        XCTAssertEqual(read.holdCeiling, RunShape.exerciseHoldCeiling, "the stored ceiling changed")
        XCTAssertEqual(read.inPhrases(of: 5), read)
    }

    /// A drill with no phrase, a 1-bar phrase, or a phrase longer than the ceiling steps by the bar as before
    /// (ADR 0344): its holds are left as they are.
    func testWithoutAPhraseTheHoldsStepByTheBar() {
        let stored = RunShape(warmupHold: 4, dwell: 16, reachHold: 3, backoffHold: 7)
        for phrase in [nil, 1, 1_001] {
            let read = stored.inPhrases(of: phrase)
            XCTAssertEqual(read, stored, "\(String(describing: phrase))")
            XCTAssertEqual(read.holdStep, 1)
        }
    }

    /// When the phrase changes, the holds are read again in the new one, and with no phrase the step goes
    /// back to the bar while the bars stay as they are.
    func testAChangedPhraseReadsTheHoldsAgain() {
        let fives = RunShape(dwell: 16).inPhrases(of: 5)
        XCTAssertEqual(fives.dwell, 15)
        XCTAssertEqual(fives.inPhrases(of: 4).dwell, 16)
        XCTAssertEqual(fives.inPhrases(of: 4).holdStep, 4)
        let unphrased = fives.inPhrases(of: nil)
        XCTAssertEqual(unphrased.holdStep, 1)
        XCTAssertEqual(unphrased.dwell, 15)
    }

    // MARK: - Stepping by the phrase (D5)

    /// The − and + move a phrase at a time, from one phrase to the most whole phrases in 1,000 bars.
    func testAHoldStepsAPhraseAtATimeBetweenOnePhraseAndTheCeiling() {
        var shape = RunShape(warmupHold: 4).inPhrases(of: 5)
        XCTAssertEqual(shape.warmupHold, 5)
        shape.stepHold(.warmup, by: 1)
        XCTAssertEqual(shape.warmupHold, 10, "a step isn't the phrase")
        shape.stepHold(.warmup, by: -1)
        shape.stepHold(.warmup, by: -1)
        XCTAssertEqual(shape.warmupHold, 5, "it went below one phrase")

        shape.setHold(.command, 1_000)
        shape.stepHold(.command, by: 1)
        XCTAssertEqual(shape.dwell, 1_000)

        var sevens = RunShape(dwell: 1_000).inPhrases(of: 7)
        XCTAssertEqual(sevens.steppedCeiling, 994)
        XCTAssertEqual(sevens.dwell, 994, "the read went past the ceiling")
        sevens.stepHold(.command, by: 1)
        XCTAssertEqual(sevens.dwell, 994, "a step went past the most whole phrases in 1,000 bars")
        sevens.stepHold(.command, by: -1)
        XCTAssertEqual(sevens.dwell, 987)
    }

    /// With no phrase a step is one bar, and a loop's is one pass, as before: a loop's hold over its ceiling
    /// still walks down one at a time (ADR 0221 D8).
    func testWithoutAPhraseAStepIsOneInterval() {
        var shape = RunShape(dwell: 16)
        shape.stepHold(.command, by: 1)
        XCTAssertEqual(shape.dwell, 17)
        var loop = RunShape(dwell: 96, holdCeiling: RunShape.loopHoldCeiling)
        loop.stepHold(.command, by: 1)
        XCTAssertEqual(loop.dwell, 96)
        loop.stepHold(.command, by: -1)
        XCTAssertEqual(loop.dwell, 95)
    }

    // MARK: - The exercise (D6, D9)

    /// The ADR's 5-bar drill at the defaults: 3 rungs of 5 bars, a 15-bar command, 5-bar reach and back off,
    /// 40 bars in all, every tempo change landing where the drill starts again. At 76 → 90, reaching 95 and
    /// back to 85, it runs ≈ 1 min 50 s, where it ran ≈ 1 min 40 s read in bars.
    func testTheADRsFiveBarDrillAtTheDefaults() {
        let exercise = fiveBarDrill()
        XCTAssertEqual(exercise.phrase, 5)
        let stored = exercise.runShape
        XCTAssertEqual([stored.warmupHold, stored.dwell, stored.reachHold, stored.backoffHold], [4, 16, 4, 4])
        let played = exercise.playedShape
        XCTAssertEqual([played.warmupHold, played.dwell, played.reachHold, played.backoffHold], [5, 15, 5, 5])

        let ramp = exercise.ramp
        XCTAssertEqual(ramp.plateaus.map(\.intervals), [5, 5, 5, 15, 5, 5])
        XCTAssertEqual(ramp.plateaus.map(\.bpm).last, 85)
        let starts = ramp.plateaus.indices.map { ramp.plateaus.prefix($0).reduce(0) { $0 + $1.intervals } }
        XCTAssertEqual(starts.map { $0 + 1 }, [1, 6, 11, 16, 31, 36], "the bars each tempo starts at")
        XCTAssertEqual(RunLength.exercise(ramp, beatsPerBar: 4), "≈ 1 min 50 s · 40 bars")

        let inBars = CommandRamp(tempos: RampTempos(working: 76, command: 90, reach: 95, backoff: 85),
                                 shape: stored, backoffOverride: 85, intervalCount: 1, unit: .bars)
        XCTAssertEqual(RunLength.exercise(inBars, beatsPerBar: 4), "≈ 1 min 40 s · 36 bars")
    }

    /// The upgrade path: a drill saved before ADR 0344 keeps its holds in intervals of four. They're read in
    /// bars, then in phrases, and the first save writes them as they played, with the interval as one.
    func testAHoldSavedBeforeIsReadAndFoldedOnTheNextSave() {
        let exercise = fiveBarDrill()
        XCTAssertEqual(exercise.rampIntervalCount, 4)
        XCTAssertEqual(exercise.dwellIntervals, 4)
        exercise.applyRunShape(exercise.playedShape)
        XCTAssertEqual(exercise.rampIntervalCount, 1)
        XCTAssertEqual([exercise.rampWarmupHold, exercise.dwellIntervals, exercise.rampReachHold,
                        exercise.rampBackoffHold], [5, 15, 5, 5])
        XCTAssertEqual(exercise.playedShape.dwell, 15, "a folded hold read differently")
    }

    /// A ramp counted in seconds has no bars to read, so its holds are left alone.
    func testASecondsRampIsNotReadInPhrases() {
        let exercise = fiveBarDrill()
        exercise.rampIntervalUnit = .seconds
        XCTAssertEqual(exercise.playedShape, exercise.runShape)
    }

    // MARK: - A session's fit (D7)

    /// A session fits the command hold in whole phrases, within ½× to 2.5× of the authored hold: on the
    /// 15-bar command of a 5-bar drill that is 10 to 35 bars, never a hold partway through the drill.
    func testASessionFitsTheCommandHoldInWholePhrases() {
        let exercise = fiveBarDrill()
        let authored = exercise.ramp
        for minutes in 1...10 {
            let fit = SessionEstimate.fitted(authored, toMinutes: minutes, beatsPerBar: 4, phrase: 5)
            XCTAssertEqual(fit.dwellIntervals % 5, 0, "\(minutes) min fitted \(fit.dwellIntervals) bars")
            XCTAssertTrue((10...35).contains(fit.dwellIntervals), "\(minutes) min fitted \(fit.dwellIntervals)")
        }
        XCTAssertEqual(SessionEstimate.fitted(authored, toMinutes: 1, beatsPerBar: 4, phrase: 5).dwellIntervals, 10)
        XCTAssertEqual(SessionEstimate.fitted(authored, toMinutes: 10, beatsPerBar: 4, phrase: 5).dwellIntervals, 35)
        // Two minutes: about 18 bars of command fill them by the bar, and the nearest whole number of
        // phrases to that is 4, 20 bars.
        let two = SessionEstimate.fitted(authored, toMinutes: 2, beatsPerBar: 4, phrase: 5)
        let byTheBar = SessionEstimate.fitted(authored, toMinutes: 2, beatsPerBar: 4, phrase: nil)
        XCTAssertEqual(two.dwellIntervals, RunShape.wholePhrases(byTheBar.dwellIntervals, phrase: 5, ceiling: 35))
    }

    /// The clamp in whole steps: the first step at or over half the authored hold, one at least, and the last
    /// at or under two and a half times it. At a step of one it is the old clamp.
    func testTheClampInWholePhrases() {
        XCTAssertEqual(SessionEstimate.clampedDwell(0, authored: 15, step: 5), 10)
        XCTAssertEqual(SessionEstimate.clampedDwell(100, authored: 15, step: 5), 35)
        XCTAssertEqual(SessionEstimate.clampedDwell(4, authored: 15, step: 5), 20)
        XCTAssertEqual(SessionEstimate.clampedDwell(0, authored: 5, step: 5), 5, "less than one phrase")
        XCTAssertEqual(SessionEstimate.clampedDwell(100, authored: 5, step: 5), 10)
        for authored in 1...40 {
            for wanted in [-3, 0, 1, 7, 50, 200] {
                XCTAssertEqual(SessionEstimate.clampedDwell(wanted, authored: authored, step: 1),
                               SessionEstimate.clampedDwell(wanted, authored: authored),
                               "authored \(authored), wanted \(wanted)")
            }
        }
    }

    /// The planner prices a block fitted in whole phrases, as the run plays it. A 16-bar progression at 60 BPM
    /// is a minute a phrase, so for some allotments the two fits differ by whole minutes, and the planner has
    /// to price the one in phrases at every allotment.
    @MainActor
    func testThePlannerPricesTheFitInWholePhrases() {
        let exercise = Exercise(name: "Long chords", template: .chords)
        exercise.setChordProgression(ChordProgression(changes: Array(repeating: ChordChange(.gMajor, beats: 16),
                                                                     count: 4)))
        exercise.currentTempo = 50
        exercise.commandTempo = 60
        XCTAssertEqual(exercise.phrase, 16)
        var told = false
        for minutes in 1...30 {
            let byPhrase = SessionEstimate.effectiveMinutes(forRamp: exercise.ramp, plannedMinutes: minutes,
                                                            beatsPerBar: 4, phrase: 16)
            let byBar = SessionEstimate.effectiveMinutes(forRamp: exercise.ramp, plannedMinutes: minutes,
                                                         beatsPerBar: 4, phrase: nil)
            told = told || byPhrase != byBar
            XCTAssertEqual(PracticePlanner.estimatedMinutes(for: exercise, plannedMinutes: minutes), byPhrase,
                           "\(minutes) min")
        }
        XCTAssertTrue(told, "no allotment told a fit in phrases from one in bars")
    }

    // MARK: - Words (D8)

    /// A hold stepping by a phrase counts times through as its caption, and VoiceOver reads its value with
    /// the count. A session's fitted command still says its bars.
    func testAHoldSteppingByAPhraseCountsTimesThrough() {
        let shape = RunShape(warmupHold: 4, dwell: 16, reachHold: 10, backoffHold: 4).inPhrases(of: 5)
        let words = summary(shape)
        XCTAssertEqual(words.holdCaption(.warmup), "once through")
        XCTAssertEqual(words.holdCaption(.command), "3 times through")
        XCTAssertEqual(words.holdCaption(.reach), "twice through")
        XCTAssertEqual(words.holdCaption(.backoff), "once through")
        XCTAssertEqual(words.holdCaption(.command, playedDwell: 20), "20 bars in this session")
        XCTAssertEqual(words.holdCaption(.command, playedDwell: 15), "3 times through")
        XCTAssertEqual(words.spokenHold(.command), "15 bars, 3 times through")
        XCTAssertEqual(words.spokenHold(.warmup), "5 bars, once through")
    }

    /// A hold stepping by the bar keeps what each hold is for, and VoiceOver reads the number and unit alone.
    func testAHoldSteppingByTheBarSaysWhatItIsFor() {
        let words = summary(RunShape(dwell: 16).inPhrases(of: nil))
        XCTAssertEqual(words.holdCaption(.warmup), "how long each rung holds")
        XCTAssertEqual(words.holdCaption(.command), "where the reps count")
        XCTAssertEqual(words.holdCaption(.reach), "a brief touch, so keep it short")
        XCTAssertEqual(words.holdCaption(.backoff), "finish on control, not the edge")
        XCTAssertNil(words.spokenHold(.command))
        XCTAssertEqual(summary(RunShape(dwell: 16).inPhrases(of: 1)).holdCaption(.command), "where the reps count")
    }

    func testTimesThroughInWords() {
        XCTAssertEqual(RampSummary.timesThrough(1), "once through")
        XCTAssertEqual(RampSummary.timesThrough(2), "twice through")
        XCTAssertEqual(RampSummary.timesThrough(3), "3 times through")
        XCTAssertEqual(RampSummary.timesThrough(200), "200 times through")
    }

    // MARK: - Helpers

    /// The ADR's drill: a drawn drill five bars long, at 76 → 90 with a reach of 95 and a back off to 85,
    /// three warm-up rungs, and the holds a new drill stores (4-bar rungs, a 16-bar command, ADR 0344 D3).
    private func fiveBarDrill() -> Exercise {
        let exercise = Exercise(name: "Minor formations", template: .picking)
        exercise.setFretboardContent(.custom(PhraseDrillSeed.drill))
        exercise.currentTempo = 76
        exercise.commandTempo = 90
        exercise.targetTempoOverride = 95
        exercise.backoffTempoOverride = 85
        exercise.rampWarmupSteps = 2
        return exercise
    }

    private func summary(_ shape: RunShape) -> RampSummary {
        RampSummary(tempos: RampTempos(working: 76, command: 90, reach: 95, backoff: 85), shape: shape,
                    reachIsAuto: true, backoffIsAuto: true, tempoUnit: .bpm, holdUnit: .bars,
                    unitsPerInterval: 1)
    }
}
