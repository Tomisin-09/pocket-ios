import XCTest
@testable import Pocket

/// **A drill's chords as the band's bars** (ADR 0369 D2): a bar a chord, two to a bar on 2-beat changes, a
/// progression that isn't whole bars played until it is, and the drills that can't be followed: a change
/// every beat, a change between beats, more than 64 bars. Then the drills themselves: a chord drill, a
/// triads run and an arpeggio follow, a scale has no chords. And the band keeping the drill's bar (D9).
final class DrillHarmonyTests: XCTestCase {

    private typealias Held = DrillHarmony.Held

    private func names(_ harmony: DrillHarmony) -> [String?] { harmony.followed?.bars.map(\.name) ?? [] }

    private func major(_ roots: [Int], beats: Int) -> [Held] {
        roots.map { Held(root: $0, quality: .major, beats: beats) }
    }

    // MARK: - Beats into bars

    func testABarAChordReadsBarForBarInItsKey() {
        let held = [Held(root: 7, quality: .major, beats: 4), Held(root: 2, quality: .major, beats: 4),
                    Held(root: 4, quality: .minor, beats: 4), Held(root: 0, quality: .major, beats: 4)]
        let harmony = DrillHarmony.loop(held, beatsPerBar: 4, key: 7)
        XCTAssertEqual(names(harmony), ["G", "D", "Em", "C"])
        XCTAssertEqual(harmony.followed?.key, 7)
        XCTAssertNil(harmony.followed?.bars.first?.split)
    }

    func testTwoBeatChangesAreTwoChordsToABar() {
        let harmony = DrillHarmony.loop(major([7, 0, 2, 7], beats: 2), beatsPerBar: 4, key: 7)
        XCTAssertEqual(names(harmony), ["G | C", "D | G"])
        XCTAssertEqual(harmony.followed?.bars.map { $0.split?.beat }, [2, 2])
    }

    func testAChangeEveryBeatCantBeFollowed() {
        XCTAssertEqual(DrillHarmony.loop(major([7, 0, 2, 7], beats: 1), beatsPerBar: 4, key: 7),
                       .cannotFollow(.moreThanTwoInABar))
        XCTAssertEqual(DrillHarmony.loop(major([7, 0, 2], beats: 1), beatsPerBar: 3, key: 7),
                       .cannotFollow(.moreThanTwoInABar), "three chords in a 3/4 bar")
        let twoAndOne = [Held(root: 7, quality: .major, beats: 2), Held(root: 0, quality: .major, beats: 1)]
        XCTAssertEqual(names(DrillHarmony.loop(twoAndOne, beatsPerBar: 3, key: 7)), ["G | C"])
    }

    func testAProgressionThatIsntWholeBarsPlaysUntilItIs() {
        let held = [Held(root: 7, quality: .major, beats: 4), Held(root: 0, quality: .major, beats: 2)]
        XCTAssertEqual(names(DrillHarmony.loop(held, beatsPerBar: 4, key: 7)), ["G", "C | G", "G | C"])
    }

    func testChordsTakingMoreThanSixtyFourBarsCantBeFollowed() {
        XCTAssertNotNil(DrillHarmony.loop([Held(root: 0, quality: .major, beats: 4 * 64)], beatsPerBar: 4,
                                          key: 0).followed)
        XCTAssertEqual(DrillHarmony.loop([Held(root: 0, quality: .major, beats: 4 * 65)], beatsPerBar: 4, key: 0),
                       .cannotFollow(.tooLong))
    }

    func testABeatWithNoChordHoldsTheOneBefore() {
        let perBeat: [Held?] = [Held(root: 9, quality: .minor, beats: 1), nil, nil, nil]
        XCTAssertEqual(names(DrillHarmony.loop(perBeat: perBeat, beatsPerBar: 4, key: 9)), ["Am"])
        XCTAssertEqual(DrillHarmony.loop(perBeat: [nil, nil], beatsPerBar: 4, key: 9), .none)
    }

    func testChordsAreSpeltForTheirKey() {
        XCTAssertEqual(names(DrillHarmony.loop(major([5, 10], beats: 4), beatsPerBar: 4, key: 5)), ["F", "B♭"])
    }

    func testAVoicingsChordIsReadFromItsNotes() {
        XCTAssertEqual(Held(ChordVoicing.aMinor, beats: 1), Held(root: 9, quality: .minor, beats: 1))
        XCTAssertEqual(Held(ChordVoicing.gMajor, beats: 2), Held(root: 7, quality: .major, beats: 2))
        XCTAssertEqual(Held.quality(suffix: "m7"), .min7)
        XCTAssertEqual(Held.quality(suffix: "add9"), .major, "a quality the band can't voice plays as the nearest")
        XCTAssertEqual(Held.quality(suffix: "6/9"), .sixth)
        XCTAssertEqual(Held.quality(suffix: nil, intervals: [0, 3, 7]), .minor)
    }

    // MARK: - The drills

    func testAChordDrillIsFollowedAndAScaleHasNoChords() {
        let changes = Exercise(name: "Changes", template: .chords)
        changes.setChordProgression(ChordProgression(changes: [ChordChange(ChordVoicing.gMajor, beats: 2),
                                                               ChordChange(ChordVoicing.cMajor, beats: 2)]))
        XCTAssertEqual(names(changes.drillHarmony(beatsPerBar: 4)), ["G | C"])
        XCTAssertEqual(names(changes.drillHarmony(beatsPerBar: 2)), ["G", "C"], "the meter lays out the bars")

        let scale = Exercise(name: "Scale", template: .scales)
        scale.setFretboardContent(.scale(ScaleRun(scale: .naturalMinor, rootPitchClass: 0, octaves: 1,
                                                  notesPerBeat: 2)))
        XCTAssertEqual(scale.drillHarmony(beatsPerBar: 4), .none)
    }

    func testATriadsRunIsFollowedByTheChordsItPlays() {
        let run = TriadRun(tonic: 0, source: .progression,
                           progression: TriadRun.Progression(name: "Two", steps: [.init(0), .init(9, .minor)]),
                           notesPerBeat: 2)
        let exercise = Exercise(name: "Triads", template: .arpeggios)
        exercise.setFretboardContent(.triads(run))
        XCTAssertEqual(names(exercise.drillHarmony(beatsPerBar: 4)), ["C", "Am"])
    }

    /// A chord that starts between beats can't be followed (D2): triplets whose first chord lasts four
    /// notes, so the second comes in on the second beat's middle note. A beat later, the same two follow.
    func testAChordStartingBetweenBeatsCantBeFollowed() {
        let notes = [FretNote?](repeating: FretNote(string: 1, fret: 0), count: 12)
        func drill(changingAt slot: Int) -> FretboardDrill {
            FretboardDrill(notesPerBeat: 3, notes: notes,
                           chords: [DrillChord(root: 0, suffix: "", slots: 0..<slot),
                                    DrillChord(root: 7, suffix: "", slots: slot..<12)])
        }
        XCTAssertEqual(DrillHarmony.of(drill(changingAt: 4), beatsPerBar: 4), .cannotFollow(.offTheBeat))
        XCTAssertEqual(names(DrillHarmony.of(drill(changingAt: 3), beatsPerBar: 4)), ["C | G"])
    }

    func testAnArpeggioPlaysItsOneChord() {
        let exercise = Exercise(name: "Arpeggio", template: .arpeggios)
        exercise.setFretboardContent(.arpeggio(ArpeggioRun(quality: .minorSeventh, rootPitchClass: 2)))
        XCTAssertEqual(names(exercise.drillHarmony(beatsPerBar: 4)), ["Dm7"])
    }

    // MARK: - In step with the drill (D9)

    /// Notes that load after the count-in come in on the bar the drill is on, not on the loop's first: on an
    /// exercise. The metronome's still start from their first.
    func testChordsLoadingLateComeInOnTheDrillsBar() {
        let loop = ChordLoop(chords: [LoopChord(letter: 0), LoopChord(letter: 4), LoopChord(letter: 5)], key: 0,
                             rhythm: .twoFeel)
        let open = ChordSchedule.Reach(rendered: 0, margin: 0)
        for inStep in [true, false] {
            var schedule = ChordSchedule(sampleRate: 1_000, loop: loop, chordsOn: true, loaded: [],
                                         inStepWithTheDrill: inStep, random: SeededRandom(seed: 1))
            schedule.pass(beats: beats(bars: 0..<3, countIn: 0..<1), reach: open)
            XCTAssertNil(schedule.bar, "chords came in with no notes loaded")
            schedule.becomeReady()
            schedule.pass(beats: beats(bars: 3..<4, countIn: 0..<1), reach: open)
            // Bar 3 of the clock is the drill's third bar after a bar of count-in: index 2.
            XCTAssertEqual(schedule.bar, inStep ? 2 : 0, "in step: \(inStep)")
        }
    }

    private func beats(bars range: Range<Int>, countIn: Range<Int>) -> [MetronomeTimeline.Beat] {
        range.flatMap { bar in
            (0..<4).map { index in
                let sample = Int64(1_000 + (bar * 4 + index) * 100)
                return MetronomeTimeline.Beat(sample: sample, indexInBar: index, beatsPerBar: 4,
                                              andSample: sample + 50, countsIn: countIn.contains(bar))
            }
        }
    }
}
