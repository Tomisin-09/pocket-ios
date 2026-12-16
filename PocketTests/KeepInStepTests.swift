import XCTest
@testable import Pocket

/// **Keep in step with the chords** (ADR 0369 D4): while the band plays a loop of the drill's own, holds step
/// by the bars after which the drill and the chords start again together, 20 on a 5-bar drill over 4 bars of
/// chords, and their captions name both. Off, or with the chords off or following the drill, holds go by the
/// drill as before (ADR 0367 D5). The switch is kept with the band's chords, and only when it's off.
final class KeepInStepTests: XCTestCase {

    // MARK: - What the holds step by

    func testTheDrillAndTheChordsStepTogether() {
        XCTAssertEqual(HeldPhrase(drill: 5, chords: 4).bars, 20, "a 5-bar drill over 4 bars of chords")
        XCTAssertEqual(HeldPhrase(drill: 4, chords: 2).bars, 4, "chords that fit the drill")
        XCTAssertEqual(HeldPhrase(drill: 6, chords: 4).bars, 12)
        XCTAssertEqual(HeldPhrase(drill: nil, chords: 4).bars, 4, "a drill with no phrase goes by the chords")
        XCTAssertEqual(HeldPhrase(drill: 5, chords: nil).bars, 5, "not in step: the drill's, as before")
        XCTAssertNil(HeldPhrase(drill: nil, chords: nil).bars)
        XCTAssertEqual(HeldPhrase(drill: 17, chords: 64).bars, 17, "1,088 bars apart: no hold could play it")
    }

    func testTheHoldCaptionNamesBoth() {
        let inStep = HeldPhrase(drill: 5, chords: 4)
        XCTAssertEqual(inStep.caption(hold: 20), "drill ×4, chords ×5")
        XCTAssertEqual(inStep.caption(hold: 40), "drill ×8, chords ×10")
        XCTAssertEqual(inStep.spokenCaption(hold: 20), "the drill 4 times, the chords 5 times")
        XCTAssertEqual(HeldPhrase(drill: 4, chords: 2).spokenCaption(hold: 4), "the drill once, the chords twice")
        XCTAssertEqual(HeldPhrase(drill: nil, chords: 4).caption(hold: 8), "chords ×2")
        XCTAssertNil(HeldPhrase(drill: 5, chords: nil).caption(hold: 15), "not in step names no chords")
        XCTAssertNil(HeldPhrase(drill: 17, chords: 64).caption(hold: 17), "stepping by the drill names no chords")
        XCTAssertNil(HeldPhrase(drill: nil, chords: 1).caption(hold: 4), "a bar of chords steps by the bar")
    }

    func testTheSwitchsLineSaysWhatTheHoldsGoBy() {
        XCTAssertEqual(HeldPhrase.keepInStepLine(drill: 5, chords: 4, isOn: true),
                       "Holds last until the drill and the chords start again together, every 20 bars: the drill "
                        + "4 times, the chords 5 times.")
        XCTAssertEqual(HeldPhrase.keepInStepLine(drill: 5, chords: 4, isOn: false),
                       "Holds go by the drill, every 5 bars, and the chords loop on their own.")
        XCTAssertEqual(HeldPhrase.keepInStepLine(drill: nil, chords: 4, isOn: true),
                       "This drill doesn't come round in whole bars, so holds go by the chords, every 4 bars.")
        XCTAssertEqual(HeldPhrase.keepInStepLine(drill: nil, chords: 4, isOn: false),
                       "Holds go by the bar, and the chords loop on their own.")
        XCTAssertEqual(HeldPhrase.keepInStepLine(drill: 17, chords: 64, isOn: true),
                       "The drill and the chords only start again together after 1088 bars, longer than any hold, "
                        + "so holds go by the drill.")
        XCTAssertEqual(HeldPhrase.keepInStepLine(drill: nil, chords: 1, isOn: true), "Holds go by the bar.")
    }

    // MARK: - Whose chords count

    /// Only a loop of the drill's own that plays, with the switch on.
    func testOnlyALoopOfTheDrillsOwnKeepsInStep() {
        var chords = ChordsSettings(droneKey: 9)
        chords.loop.setBarCount(4)
        XCTAssertNil(chords.barsInStep(followingTheDrill: false), "chords that are off")
        chords.isOn = true
        XCTAssertEqual(chords.barsInStep(followingTheDrill: false), 4)
        XCTAssertNil(chords.barsInStep(followingTheDrill: true), "a drill's own chords come round with it")
        chords.keepsInStep = false
        XCTAssertNil(chords.barsInStep(followingTheDrill: false), "the switch off")
    }

    /// Kept beside the chords, and only when it's off: on is what every band reads back without it.
    func testTheSwitchIsKeptOnlyWhenOff() throws {
        var band = BandSetup()
        band.chords.isOn = true
        let onData = try JSONEncoder().encode(band)
        XCTAssertFalse(String(bytes: onData, encoding: .utf8)?.contains("keepsInStep") ?? true, "on was written")
        band.chords.keepsInStep = false
        let read = try JSONDecoder().decode(BandSetup.self, from: JSONEncoder().encode(band))
        XCTAssertFalse(read.chords.keepsInStep, "off didn't read back")
        let unreadable = try JSONDecoder().decode(BandSetup.self,
                                                  from: Data(#"{"chords":{"on":true,"keepsInStep":"no"}}"#.utf8))
        XCTAssertTrue(unreadable.chords.keepsInStep, "a switch this build can't read isn't on")
    }

    // MARK: - The exercise

    /// The stored band's chords set what a routine's block, the planner and the preview step by.
    func testAnExercisesHoldsKeepInStepWithItsChords() {
        let exercise = fiveBarDrill()
        XCTAssertEqual(exercise.phrase, 5, "with no chords, the drill's")

        exercise.setBand(chordsOn(bars: 4))
        XCTAssertEqual(exercise.heldPhrase, HeldPhrase(drill: 5, chords: 4))
        XCTAssertEqual(exercise.phrase, 20)
        XCTAssertEqual(exercise.playedShape.dwell, 20, "a 16-bar command isn't read in steps of 20")
        XCTAssertEqual(exercise.playedShape.holdStep, 20)

        var off = chordsOn(bars: 4)
        off.chords.keepsInStep = false
        exercise.setBand(off)
        XCTAssertEqual(exercise.phrase, 5, "the switch off: the drill's")
    }

    /// A chord drill's chords, followed, come round with it: its holds go by the drill.
    func testFollowedChordsLeaveTheDrillsPhrase() {
        let exercise = Exercise(name: "Changes", template: .chords)
        exercise.setChordProgression(.gMajorPop)
        var band = BandSetup()
        band.chords.isOn = true
        band.chords.loop.setBarCount(3)
        exercise.setBand(band)
        XCTAssertEqual(exercise.phrase, 4, "followed chords moved the step")

        band.chords.followsDrill = false
        exercise.setBand(band)
        XCTAssertEqual(exercise.phrase, 12, "a 3-bar loop of its own over 4 bars")
    }

    /// The run screen reads the engine's chords: turning them on, the bars, and the switch.
    @MainActor
    func testTheEnginesChordsSayWhatTheyKeepInStepWith() throws {
        let engine = StandaloneMetronomeEngine(band: .exercise)
        engine.setBand(of: fiveBarDrill())
        let chords = try XCTUnwrap(engine.chords)
        XCTAssertNil(chords.barsInStep, "chords that are off")
        chords.change { $0.isOn = true }
        XCTAssertEqual(chords.barsInStep, 4)
        chords.change { $0.loop.setBarCount(3) }
        XCTAssertEqual(chords.barsInStep, 3)
        chords.change { $0.keepsInStep = false }
        XCTAssertNil(chords.barsInStep)
        XCTAssertFalse(engine.exerciseBand.chords.keepsInStep, "Save wouldn't keep the switch")
    }

    // MARK: - Words

    func testTheHoldRowsNameTheDrillAndTheChords() {
        let shape = RunShape(warmupHold: 4, dwell: 16, reachHold: 4, backoffHold: 4).inPhrases(of: 20)
        let words = RampSummary(tempos: RampTempos(working: 76, command: 90, reach: 95, backoff: 85),
                                shape: shape, reachIsAuto: true, backoffIsAuto: true, tempoUnit: .bpm,
                                holdUnit: .bars, unitsPerInterval: 1, inStep: HeldPhrase(drill: 5, chords: 4))
        XCTAssertEqual(words.holdCaption(.command), "drill ×4, chords ×5")
        XCTAssertEqual(words.spokenHold(.command), "20 bars, the drill 4 times, the chords 5 times")
        XCTAssertEqual(words.holdCaption(.command, playedDwell: 40), "40 bars in this session",
                       "a session's fit still wins")
    }

    // MARK: - Helpers

    /// The 5-bar drawn drill 0367's tests use, at the holds a new drill stores (a 16-bar command).
    private func fiveBarDrill() -> Exercise {
        let exercise = Exercise(name: "Minor formations", template: .picking)
        exercise.setFretboardContent(.custom(PhraseDrillSeed.drill))
        return exercise
    }

    private func chordsOn(bars: Int) -> BandSetup {
        var band = BandSetup()
        band.chords.isOn = true
        band.chords.loop.setBarCount(bars)
        return band
    }
}
