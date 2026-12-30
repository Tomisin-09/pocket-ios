import XCTest
@testable import Pocket

/// ADR 0334: the name the New exercise form fills in from the options, and how it follows them.
final class SuggestedExerciseNameTests: XCTestCase {
    private typealias Name = SuggestedExerciseName

    // MARK: - Following (D4)

    func testFollowsWhileTheFieldStillReadsTheOldSuggestion() {
        XCTAssertEqual(Name.follow("A minor pentatonic · fret 5", from: "A minor pentatonic · fret 5",
                                   to: "A minor pentatonic · fret 8"), "A minor pentatonic · fret 8")
    }

    func testKeepsWhatThePlayerTyped() {
        XCTAssertEqual(Name.follow("Slow blues box", from: "A minor pentatonic · fret 5",
                                   to: "A minor pentatonic · fret 8"), "Slow blues box")
        XCTAssertEqual(Name.follow("A minor pentatonic · fret 5 slow", from: "A minor pentatonic · fret 5",
                                   to: "A blues · fret 5"), "A minor pentatonic · fret 5 slow",
                       "an edit to the suggestion is the player's")
    }

    func testAClearedFieldPicksTheSuggestionBackUp() {
        XCTAssertEqual(Name.follow("", from: "G–C changes", to: "G–C–D changes"), "G–C–D changes")
        XCTAssertEqual(Name.follow("  ", from: "G–C changes", to: "G–C–D changes"), "G–C–D changes")
    }

    func testFollowingIntoNothingEmptiesTheField() {
        // Switching a Scales drill to Draw your own leaves nothing to read: the scale's name goes.
        XCTAssertEqual(Name.follow("A minor pentatonic · fret 5", from: "A minor pentatonic · fret 5", to: nil), "")
        XCTAssertEqual(Name.follow("My drawing", from: "A minor pentatonic · fret 5", to: nil), "My drawing")
    }

    // MARK: - Scales

    func testTheFlagshipBoxReadsItsRootFret() {
        XCTAssertEqual(Name.name(for: .aMinorPentatonic, instrument: .guitar), "A minor pentatonic · fret 5")
    }

    func testASequenceIsNamedOnlyWhenItIsNotStraight() {
        var run = ScaleRun.aMinorPentatonic
        run.sequenceRaw = SequencePattern.thirds.rawValue
        XCTAssertEqual(Name.name(for: run, instrument: .guitar), "A minor pentatonic · fret 5 · skip one")
        run.sequenceRaw = SequencePattern.groupsOfFour.rawValue
        XCTAssertEqual(Name.name(for: run, instrument: .guitar), "A minor pentatonic · fret 5 · groups of 4")
        XCTAssertEqual(Name.name(for: ScaleRun.gMajorInThirds, instrument: .guitar), "G major · fret 3 · in 3rds",
                       "a 3rd every time, so it's called one (ADR 0427 D2)")
        let arpeggio = ArpeggioRun(quality: .minorSeventh, rootPitchClass: 9,
                                   position: ArpeggioRun.aMinorSeventh.position, sequence: .groupsOfThree)
        XCTAssertEqual(Name.name(for: arpeggio, instrument: .guitar), "A minor 7 arpeggio · fret 5 · groups of 3")
    }

    /// It says what the run plays. One that can't play the sequence chosen goes straight, and isn't named for it.
    func testASequenceTheRunCantPlayIsntNamed() {
        let pentatonic = ScaleRun(scale: .minorPentatonic, rootPitchClass: 9,
                                  position: ScaleRun.aMinorPentatonic.position, sequence: .sixths)
        XCTAssertEqual(Name.name(for: pentatonic, instrument: .guitar), "A minor pentatonic · fret 5")
        let major = ScaleRun(scale: .major, rootPitchClass: 7, sequence: .sixths)
        XCTAssertEqual(Name.name(for: major, instrument: .guitar), "G major · fret 3 · in 6ths")
    }

    func testTheNeckSpanningLayoutsNameTheirShape() {
        XCTAssertEqual(Name.name(for: ScaleRun(scale: .dorian, rootPitchClass: 2, position: 2, layout: .threePerString),
                                 instrument: .guitar), "D Dorian · 3 per string · pattern 2")
        let extended = ScaleRun.aMinorPentatonicExtended
        XCTAssertEqual(Name.name(for: extended, instrument: .guitar),
                       "A minor pentatonic · extended · \(extended.extendedShape.shapeLetter) shape")
    }

    func testScaleNamesAreInSentenceCaseButTheModesKeepTheirCapital() {
        XCTAssertEqual(Name.sentenceCase("Phrygian Dominant"), "Phrygian dominant")
        XCTAssertEqual(Name.sentenceCase("Mixolydian"), "Mixolydian", "not mixoLydian")
        XCTAssertEqual(Name.sentenceCase("Bebop Major"), "bebop major")
        XCTAssertEqual(Name.sentenceCase("Locrian ♮2"), "Locrian ♮2")
        XCTAssertEqual(Name.sentenceCase("Diminished (half–whole)"), "diminished (half–whole)")
    }

    /// D2: the place is the fret the editor shows. Held across every scale, key and position on guitar,
    /// and every scale and key on bass, against the editor's own position label.
    func testThePlaceAgreesWithTheEditorsPositionLabel() {
        for scale in GuitarScale.allCases {
            for root in 0..<12 {
                for position in 1...scale.positionCount {
                    let run = ScaleRun(scale: scale, rootPitchClass: root, position: position)
                    assertPlace(of: Name.name(for: run, instrument: .guitar), matches: run.positionLabel,
                                "\(scale) root \(root) position \(position)")
                }
                let bass = ScaleRun(scale: scale, rootPitchClass: root)
                assertPlace(of: Name.name(for: bass, instrument: .bass),
                            matches: bass.positionLabel(for: .bass), "bass \(scale) root \(root)")
            }
        }
    }

    // MARK: - Arpeggios and triads

    func testAnArpeggioNamesItsQualityAndRootFret() {
        XCTAssertEqual(Name.name(for: .aMinorSeventh, instrument: .guitar), "A minor 7 arpeggio · fret 5")
        let run = ArpeggioRun(quality: .halfDiminished, rootPitchClass: 11, position: 1)
        XCTAssertTrue(Name.name(for: run, instrument: .guitar).hasPrefix("B half-diminished 7 arpeggio · "))
    }

    func testArpeggioPlacesAgreeWithTheEditor() {
        for quality in ArpeggioQuality.allCases {
            for root in 0..<12 {
                for position in 1...5 {
                    let run = ArpeggioRun(quality: quality, rootPitchClass: root, position: position)
                    assertPlace(of: Name.name(for: run, instrument: .guitar), matches: run.positionLabel,
                                "\(quality) root \(root) position \(position)")
                }
                let bass = ArpeggioRun(quality: quality, rootPitchClass: root)
                assertPlace(of: Name.name(for: bass, instrument: .bass),
                            matches: bass.positionLabel(for: .bass), "bass \(quality) root \(root)")
            }
        }
    }

    func testTriadsNameTheKeyAndStrings() {
        var run = TriadRun.starter
        run.placement = .upTheNeck
        XCTAssertEqual(Name.name(for: run, preference: .sharps), "Triads in C major · G-B-e")
        run.source = .oneChord
        run.strings = .dgb
        XCTAssertEqual(Name.name(for: run, preference: .sharps), "C triads · D-G-B")
    }

    func testTriadsKeptToARangeNameTheFrets() {
        XCTAssertEqual(TriadRun.starter.placement, .stayInFrets, "the run the form opens on keeps to a range")
        var run = TriadRun.starter
        run.lowFret = 5
        run.highFret = 8
        XCTAssertEqual(Name.name(for: run, preference: .sharps), "Triads in C major · G-B-e · frets 5–8")
    }

    func testATriadProgressionUsesTheEditorsTitle() {
        var run = TriadRun.starter
        run.placement = .upTheNeck
        run.source = .progression
        run.progression = TriadRun.defaultProgression
        XCTAssertEqual(Name.name(for: run, preference: .sharps),
                       "\(run.title(preference: .sharps)) · G-B-e")
    }

    // MARK: - Runs

    func testARunNamesItsFingersAndFret() {
        XCTAssertEqual(Name.name(for: .chromaticWarmup, instrument: .guitar), "1-2-3-4 · fret 1")
    }

    func testARunNamesItsStringsOnlyWhenItDoesNotCrossTheNeckLowToHigh() {
        var run = FretboardRun.chromaticWarmup
        run.fromString = 4
        XCTAssertEqual(Name.name(for: run, instrument: .guitar), "1-2-3-4 · fret 1 · A to high e")
        run.fromString = 0
        run.toString = 5
        XCTAssertEqual(Name.name(for: run, instrument: .guitar), "1-2-3-4 · fret 1 · high e to low E")
    }

    func testAGuitarRunOnBassReadsTheBassNeck() {
        // A low E → high e run is clamped to low E → G on four strings, the whole bass neck.
        XCTAssertEqual(Name.name(for: .chromaticWarmup, instrument: .bass), "1-2-3-4 · fret 1")
    }

    func testAMovingRunSaysHowItMoves() {
        var run = FretboardRun.chromaticWarmup
        run.fretShiftPerPass = 2
        XCTAssertEqual(Name.name(for: run, instrument: .guitar), "1-2-3-4 · fret 1",
                       "a climb with one pass doesn't move")
        run.passCount = 3
        XCTAssertEqual(Name.name(for: run, instrument: .guitar), "1-2-3-4 · fret 1 · climbing")
        run.fretShiftPerString = 1
        XCTAssertEqual(Name.name(for: run, instrument: .guitar), "1-2-3-4 · fret 1 · climbing · diagonal")
    }

    func testAnEmptyFingerPatternSuggestsNothing() {
        var run = FretboardRun.chromaticWarmup
        run.fingers = []
        XCTAssertNil(Name.name(for: run, instrument: .guitar))
    }

    // MARK: - Chords and strumming

    func testChordsAreListedInOrder() {
        XCTAssertEqual(Name.name(for: progression(.gMajor, .cMajor, .dMajor)), "G–C–D changes")
    }

    func testAChordHeldOverIsNamedOnce() {
        XCTAssertEqual(Name.name(for: progression(.gMajor, .gMajor, .cMajor, .gMajor)), "G–C–G changes")
    }

    func testFiveChordsTrailOff() {
        XCTAssertEqual(Name.name(for: progression(.gMajor, .cMajor, .dMajor, .eMinor, .aMinor)),
                       "G–C–D–Em… changes")
        XCTAssertEqual(Name.name(for: progression(.gMajor, .cMajor, .dMajor, .eMinor)), "G–C–D–Em changes")
    }

    func testAVoicingsNoteInBracketsIsLeftOff() {
        XCTAssertEqual(Name.chordSymbol("Fmaj7 (no barre)"), "Fmaj7")
        XCTAssertEqual(Name.chordSymbol("C triad"), "C triad")
        XCTAssertEqual(Name.chordSymbol("Am"), "Am")
    }

    func testNoChordsSuggestNothing() {
        XCTAssertNil(Name.name(for: ChordProgression.empty))
    }

    func testEveryPresetGrooveHasAName() {
        XCTAssertEqual(Name.presetNames.count, StrumPattern.presets.count)
        for preset in StrumPattern.presets {
            XCTAssertNotNil(Name.presetName(of: preset.pattern), preset.name)
        }
        XCTAssertEqual(Name.name(for: .folk), "Folk strum")
    }

    func testAPresetCutToTheBarStillGoesByItsName() {
        // The editor drops a preset in resized to the meter: Folk in 3/4 is still Folk.
        XCTAssertEqual(Name.name(for: StrumPattern.folk.resized(slotsPerBeat: 2, beatsPerBar: 3)), "Folk strum")
    }

    func testTheirOwnGrooveIsSpelledBeatByBeat() {
        XCTAssertEqual(Name.name(for: .downstrokes(beatsPerBar: 4)), "D D D D strum")
        let own = StrumPattern(slotsPerBeat: 2, slots: [.down, .up, .rest, .up, .mute, .rest, .rest, .rest])
        XCTAssertEqual(Name.name(for: own), "DU U x strum", "a beat of rests is skipped")
    }

    func testAGrooveOfRestsSuggestsNothing() {
        XCTAssertNil(Name.name(for: .empty(beatsPerBar: 4)))
    }

    func testChordsAndStrumNameBoth() {
        let chords = progression(.gMajor, .cMajor, .dMajor)
        XCTAssertEqual(Name.name(for: StrumChordSheet(strumPattern: .folk, chordProgression: chords)),
                       "G–C–D · Folk strum")
        XCTAssertEqual(Name.name(for: StrumChordSheet(strumPattern: .empty(beatsPerBar: 4), chordProgression: chords)),
                       "G–C–D strum")
        XCTAssertNil(Name.name(for: StrumChordSheet(strumPattern: .folk, chordProgression: .empty)))
    }

    // MARK: - What has no suggestion (D3)

    func testADrawnDrillAndNoPayloadSuggestNothing() {
        XCTAssertNil(Name.suggestion(for: .fretboard(.custom(.spiderWalk)), instrument: .guitar, preference: .sharps))
        XCTAssertNil(Name.suggestion(for: nil, instrument: .guitar, preference: .sharps))
    }

    func testTheFormReadsNoPayloadForTemplatesWithoutOptions() {
        for template in [ExerciseTemplate.basic, .rhythm, .earTraining, .theory, .freeform] {
            XCTAssertNil(ConfigureExerciseForm.nameSource(editor: template.bespokeEditor, fretboard: nil,
                                                          strum: .folk, chords: .empty, sheet: .empty),
                         "\(template)")
        }
    }

    // MARK: - Helpers

    private func progression(_ voicings: ChordVoicing...) -> ChordProgression {
        ChordProgression(changes: voicings.map { ChordChange($0) })
    }

    /// The last part of a name against the editor's label: `Root on low E · Fret 5` and `From fret 5`
    /// read `fret 5`, and `Root: open low E` reads `open`.
    private func assertPlace(of name: String, matches label: String, _ message: String,
                             file: StaticString = #filePath, line: UInt = #line) {
        let place = name.components(separatedBy: Name.separator).last ?? ""
        let expected: String
        if label.hasPrefix("Root: open") {
            expected = "open"
        } else if let fret = label.split(separator: " ").last.flatMap({ Int($0) }) {
            expected = "fret \(fret)"
        } else {
            return XCTFail("unexpected label \(label) — \(message)", file: file, line: line)
        }
        XCTAssertEqual(place, expected, "\(label) — \(message)", file: file, line: line)
    }
}
