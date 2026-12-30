import XCTest
@testable import Pocket

/// **A drill's phrase** (ADR 0367 D4): how many bars it takes to come round, for each kind of drill in D4's
/// table, worked out from the drill as it is set up now, its meter and any rest included. What the phrase does
/// to the holds is `HoldsByThePhraseTests`'.
final class DrillPhraseTests: XCTestCase {

    // MARK: - Drawn drills

    /// A drawn drill is whole bars: Draw your own finishes its last bar with rests (0336 D3). The seeded
    /// *Phrase test*, 17 quarters and 3 rests, is 5 bars, which the UI test leans on.
    func testADrawnDrillsPhraseIsItsBars() {
        let drill = PhraseDrillSeed.drill
        XCTAssertEqual(drill.noteCount, 20)
        XCTAssertEqual(drill.phraseBars(beatsPerBar: 4), 5)
        // In 3/4 the same 20 beats end partway through a bar: no phrase.
        XCTAssertNil(drill.phraseBars(beatsPerBar: 3))
        // Re-barred into 3/4, it is whole bars again (0336 D4): 17 quarters and a rest, 6 bars of 3.
        XCTAssertEqual(drill.rebarred(from: 4, to: 3).phraseBars(beatsPerBar: 3), 6)
    }

    /// A drawn drill with a length per note (ADR 0341) is measured in twelfths: a dotted figure padded to
    /// whole bars of 4/4 comes round on them.
    func testADrawnDrillWithLengthsIsMeasuredInItsLengths() {
        let note = FretNote(string: 2, fret: 5)
        // An eighth, a quarter and a sixteenth, three times: 21 twelfths, not a whole beat.
        let lengths = Array(repeating: [6, 12, 3], count: 3).flatMap { $0 }
        let drill = FretboardDrill(notesPerBeat: 4, notes: Array(repeating: note, count: lengths.count),
                                   lengths: lengths)
        XCTAssertNil(drill.phraseBars(beatsPerBar: 4), "63 twelfths isn't whole bars")
        XCTAssertEqual(drill.paddedToWholeBars(beatsPerBar: 4).phraseBars(beatsPerBar: 4), 2)
    }

    // MARK: - Generated runs (D1, D4)

    /// The ADR's scale: 14 eighths straight on is 7 beats, so it comes round on beat 1 once every 7 bars,
    /// which is no phrase. Resting, it is 2 bars; after a bar's rest, 3.
    func testTheADRsScaleHasAPhraseOnlyWhenItRests() {
        var scale = ScaleRun(scale: .naturalMinor, rootPitchClass: 9, octaves: 1, notesPerBeat: 2)
        XCTAssertNil(FretboardContent.scale(scale).phraseBars(instrument: .guitar, beatsPerBar: 4))
        scale.repeats = .onBeatOne
        XCTAssertEqual(FretboardContent.scale(scale).phraseBars(instrument: .guitar, beatsPerBar: 4), 2)
        scale.repeats = .afterABarsRest
        XCTAssertEqual(FretboardContent.scale(scale).phraseBars(instrument: .guitar, beatsPerBar: 4), 3)
    }

    /// A sequence plays its way home (ADR 0427 D1), so it's often whole bars going straight on. G major in 3rds is thirteen
    /// pairs up and thirteen down, 52 quarters. Straight, it's 28, which is whole bars too.
    func testASequencesPhraseIsBothWaysOfIt() {
        let inThirds = FretboardContent.scale(.gMajorInThirds)
        XCTAssertEqual(inThirds.drill(instrument: .guitar, beatsPerBar: 4).noteCount, 52)
        XCTAssertEqual(inThirds.phraseBars(instrument: .guitar, beatsPerBar: 4), 13)
        XCTAssertNil(inThirds.phraseBars(instrument: .guitar, beatsPerBar: 3), "52 beats in 3/4")
    }

    /// Every resting run comes round in whole bars, whatever the recipe, rhythm or meter: its phrase is its
    /// length over the bar.
    func testEveryRestingRunHasAPhrase() {
        for beatsPerBar in [4, 3, 7] {
            for notesPerBeat in 1...4 {
                var run = FretboardRun.chromaticWarmup
                run.notesPerBeat = notesPerBeat
                run.repeats = .onBeatOne
                var scale = ScaleRun.aMinorPentatonic
                scale.notesPerBeat = notesPerBeat
                scale.repeats = .onBeatOne
                var arpeggio = ArpeggioRun.aMinorSeventh
                arpeggio.notesPerBeat = notesPerBeat
                arpeggio.repeats = .afterABarsRest
                for content in [FretboardContent.run(run), .scale(scale), .arpeggio(arpeggio)] {
                    let drill = content.drill(instrument: .guitar, beatsPerBar: beatsPerBar)
                    let bars = drill.noteCount / (notesPerBeat * beatsPerBar)
                    XCTAssertEqual(content.phraseBars(instrument: .guitar, beatsPerBar: beatsPerBar), bars,
                                   "\(content) in \(beatsPerBar), \(notesPerBeat) a beat")
                }
            }
        }
    }

    /// A run going straight on has a phrase when its length happens to be whole bars: 16 sixteenths is 1 bar,
    /// and 12 sixteenths is 3 beats, which is none in 4/4 and 1 bar in 3/4.
    func testAStraightOnRunHasAPhraseOnlyWhenItIsWholeBars() {
        let note = FretNote(string: 3, fret: 5)
        let sixteen = FretboardDrill(notesPerBeat: 4, notes: Array(repeating: note, count: 16))
        XCTAssertEqual(sixteen.phraseBars(beatsPerBar: 4), 1)
        let twelve = FretboardDrill(notesPerBeat: 4, notes: Array(repeating: note, count: 12))
        XCTAssertNil(twelve.phraseBars(beatsPerBar: 4))
        XCTAssertEqual(twelve.phraseBars(beatsPerBar: 3), 1)
        XCTAssertNil(FretboardDrill(notesPerBeat: 2, notes: []).phraseBars(beatsPerBar: 4), "an empty drill")
    }

    /// A Triads run through a progression goes by the progression's bars, even climbing the neck in three
    /// passes, where the drill itself is three times as long (D4's one judgement).
    func testATriadsProgressionGoesByTheProgressionsBars() throws {
        let progression = TriadRun.Progression(name: "Five bars", steps: [
            ProgressionStep(0, bars: 2), ProgressionStep(7), ProgressionStep(9, .minor), ProgressionStep(5)
        ])
        for placement in TriadRun.Placement.allCases {
            let run = TriadRun(tonic: 0, source: .progression, progression: progression, placement: placement)
            XCTAssertEqual(run.progressionBars, 5)
            XCTAssertEqual(FretboardContent.triads(run).phraseBars(instrument: .guitar, beatsPerBar: 4), 5,
                           "\(placement)")
        }
        let climbing = TriadRun(tonic: 0, source: .progression, progression: progression, placement: .upTheNeck)
        let drill = FretboardContent.triads(climbing).drill(instrument: .guitar, beatsPerBar: 4)
        XCTAssertEqual(drill.phraseBars(beatsPerBar: 4), 15, "the climb isn't three passes of the progression")
    }

    /// A Triads run through the key's chords is measured like any run: a resting one comes round in bars.
    func testATriadsRunThroughTheKeyIsMeasuredLikeAnyRun() {
        var run = TriadRun(tonic: 0, notesPerBeat: 3, roundTrip: true)
        XCTAssertNil(run.progressionBars)
        run.repeats = .onBeatOne
        let drill = FretboardContent.triads(run).drill(instrument: .guitar, beatsPerBar: 4)
        XCTAssertEqual(FretboardContent.triads(run).phraseBars(instrument: .guitar, beatsPerBar: 4),
                       drill.noteCount / 12)
    }

    // MARK: - Chords and strums

    /// A chord progression's phrase is its length, if that is whole bars.
    func testAChordProgressionsPhraseIsItsLength() {
        XCTAssertEqual(ChordProgression.gMajorPop.phraseBars(beatsPerBar: 4), 4)
        let fives = ChordProgression(changes: Array(repeating: ChordChange(.gMajor, beats: 3), count: 5))
        XCTAssertNil(fives.phraseBars(beatsPerBar: 4), "15 beats in 4/4")
        XCTAssertEqual(fives.phraseBars(beatsPerBar: 3), 5)
        XCTAssertNil(ChordProgression.empty.phraseBars(beatsPerBar: 4))
    }

    /// A strum pattern's phrase is its length, if that is whole bars.
    func testAStrumPatternsPhraseIsItsLength() {
        XCTAssertEqual(StrumPattern.folk.phraseBars(beatsPerBar: 4), 1)
        let threeBeats = StrumPattern(slotsPerBeat: 2, slots: Array(repeating: .down, count: 6))
        XCTAssertNil(threeBeats.phraseBars(beatsPerBar: 4))
        XCTAssertEqual(threeBeats.phraseBars(beatsPerBar: 3), 1)
    }

    /// Strum and chords come round when both do: the least common multiple of the two, if it is whole bars.
    func testStrumAndChordsComeRoundTogether() {
        XCTAssertEqual(StrumChordSheet.popGroove.phraseBars(beatsPerBar: 4), 4, "a 1-bar groove over 4 bars")
        // A 3-beat groove over 4 bars of chords meets them every 48 beats: 12 bars.
        let threeBeats = StrumPattern(slotsPerBeat: 2, slots: Array(repeating: .down, count: 6))
        let sheet = StrumChordSheet(strumPattern: threeBeats, chordProgression: .gMajorPop)
        XCTAssertEqual(sheet.phraseBars(beatsPerBar: 4), 12)
        // A groove of a beat and a half over one 3-beat chord meets it every 3 beats: no phrase in 4/4.
        let beatAndAHalf = StrumPattern(slotsPerBeat: 2, slots: Array(repeating: .down, count: 3))
        let short = StrumChordSheet(strumPattern: beatAndAHalf,
                                    chordProgression: ChordProgression(changes: [ChordChange(.gMajor, beats: 3)]))
        XCTAssertNil(short.phraseBars(beatsPerBar: 4))
        XCTAssertEqual(short.phraseBars(beatsPerBar: 3), 1)
        // A sheet with no chords comes round with its groove.
        XCTAssertEqual(StrumChordSheet.empty.phraseBars(beatsPerBar: 4), 1)
    }

    // MARK: - The exercise

    /// The exercise asks its own kind of drill, in its own meter, and a phrase longer than the longest hold is
    /// none: here a 7-sixteenth groove over 64 chords of 15 beats meets them after 1,680 bars.
    func testTheExercisesPhrase() throws {
        let drawn = Exercise(name: "Drawn", template: .picking)
        drawn.setFretboardContent(.custom(PhraseDrillSeed.drill))
        XCTAssertEqual(drawn.phrase, 5)
        XCTAssertNil(drawn.drillPhrase(beatsPerBar: 3), "the run screen's held meter isn't the stored one")

        let chords = Exercise(name: "Chords", template: .chords)
        chords.setChordProgression(.gMajorPop)
        XCTAssertEqual(chords.phrase, 4)

        let strum = Exercise(name: "Strum", template: .strumming)
        strum.setStrumPattern(.folk)
        XCTAssertEqual(strum.phrase, 1)

        XCTAssertNil(Exercise(name: "Click", template: .basic).phrase, "no drill, no phrase")

        let sevens = StrumPattern(slotsPerBeat: 4, slots: Array(repeating: .down, count: 7))
        let long = ChordProgression(changes: Array(repeating: ChordChange(.gMajor, beats: 15), count: 64))
        let sheet = StrumChordSheet(strumPattern: sevens, chordProgression: long)
        XCTAssertEqual(sheet.phraseBars(beatsPerBar: 4), 1_680)
        let both = Exercise(name: "Both", template: .strumChords)
        both.setStrumChordSheet(sheet)
        XCTAssertNil(both.phrase, "a phrase no hold could play once")
    }

    // MARK: - The seed

    /// The seed is put in only when a test asks, and taken out of every other UI-test launch, so no other
    /// test finds it in the library.
    func testThePhraseDrillSeedIsTakenOutUnlessAsked() {
        XCTAssertEqual(PhraseDrillSeed.action(for: ["-uiTesting", "-seedPhraseDrill"]), .seed)
        XCTAssertEqual(PhraseDrillSeed.action(for: ["-uiTesting"]), .remove)
        XCTAssertEqual(PhraseDrillSeed.action(for: []), .none)
    }
}
