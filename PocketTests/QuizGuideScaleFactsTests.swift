import XCTest
@testable import Pocket

/// The facts in the guides to the scale and progression puzzles (ADR 0418 D6), held as `QuizGuideFactsTests` holds the
/// rest.
final class QuizGuideScaleFactsTests: XCTestCase {

    private let instruments: [Instrument] = [.guitar, .bass]

    private func low(_ neck: QuizNeck) -> Int { neck.strings.upperBound - 1 }

    // MARK: - Scales

    func testTheSevenAreSplitByTheirThird() {
        says(["With a major 3rd it's Major, Lydian or Mixolydian", "With a minor 3rd it's Natural Minor, Dorian, "
              + "Phrygian or Locrian", "Phrygian and Locrian show theirs first, on the second note"], .whichScale)
        XCTAssertEqual(Set(QuizGuideShapes.majorThird + QuizGuideShapes.minorThird), Set(ScaleSet.toHear.scales))
        for scale in QuizGuideShapes.majorThird { XCTAssertTrue(scale.intervals.contains(4), scale.displayName) }
        for scale in QuizGuideShapes.minorThird { XCTAssertTrue(scale.intervals.contains(3), scale.displayName) }
        /// Which of a scale's notes plain major or minor doesn't have, by place.
        func odd(_ scale: GuitarScale) -> [Int] {
            let plain = MakeTheModeQuestion.start(of: scale).intervals
            return scale.intervals.indices.filter { scale.intervals[$0] != plain[$0] }
        }
        for mode in [GuitarScale.lydian, .mixolydian, .dorian, .phrygian, .locrian] {
            let plain = MakeTheModeQuestion.start(of: mode).intervals
            XCTAssertFalse(odd(mode).isEmpty, mode.displayName)
            for place in odd(mode) { XCTAssertEqual(abs(mode.intervals[place] - plain[place]), 1, mode.displayName) }
            XCTAssertEqual(odd(mode).first == 1, [.phrygian, .locrian].contains(mode), mode.displayName)
        }
        XCTAssertTrue(odd(.major).isEmpty && odd(.naturalMinor).isEmpty)
    }

    func testAModeIsAMajorScaleFromAnotherNote() {
        says(["C major from D to D is D Dorian, and from G to G it's G Mixolydian"], .whichScale)
        func notes(_ scale: GuitarScale, _ root: Int) -> Set<Int> { Set(scale.intervals.map { ($0 + root) % 12 }) }
        XCTAssertEqual(notes(.dorian, 2), notes(.major, 0))
        XCTAssertEqual(notes(.mixolydian, 7), notes(.major, 0))
        let modes = ModeStart.major.offers.scales
        let same = modes.map { mode in
            QuizGuide.sameNotes(as: QuizGuideShapes.mode(mode, from: .major, instrument: .guitar), preference: .sharps)
        }
        for (mode, major) in zip(modes, ["C", "G", "F", "E", "D"]) {
            let words = "A \(mode.displayName) has the same notes as \(major) major. Make A the home note instead of "
                + "\(major), and it's \(mode.displayName)."
            XCTAssertTrue(same.contains(words), "\(words)\n\(same)")
            let tonic = (0..<12).first { NoteSpelling.sharps.name(pitchClass: $0) == major } ?? -1
            XCTAssertEqual(notes(mode, 9), notes(.major, tonic))
        }
    }

    func testTheFourModesChangeAsTheTableSays() throws {
        let table = try XCTUnwrap(QuizGuide.of(.makeTheMode).tips.first).table
        XCTAssertEqual(table.map(\.name), ["Dorian", "Phrygian", "Lydian", "Mixolydian"])
        XCTAssertEqual(table.map(\.value), ["Natural Minor, 6th up", "Natural Minor, 2nd down", "Major, 4th up",
                                            "Major, 7th down"])
        says(["The 2nd is the first note after a root, and the 7th is the last one before it"], .makeTheMode)
        XCTAssertEqual(MakeTheModeQuestion.changes(from: .naturalMinor, to: .phrygian).map(\.from.number), [2])
        XCTAssertEqual(MakeTheModeQuestion.changes(from: .major, to: .mixolydian).map(\.from.number), [7])
    }

    /// The four with a flat, each with the last one's changes and one of its own, and Lydian, whose one change goes up.
    func testFromMajorTheModesAddUpAsTheTableSays() throws {
        let tip = try XCTUnwrap(QuizGuide.of(.makeTheMode).tips.first { $0.title == "From Major, add them up" })
        XCTAssertEqual(tip.table.map(\.name), ["Mixolydian", "Dorian", "Natural Minor", "Phrygian"])
        XCTAssertEqual(tip.table.map(\.value), ["7th down", "and the 3rd", "and the 6th", "and the 2nd"])
        XCTAssertEqual(tip.text, "Each takes the changes of the one before it, and adds one more.")
        XCTAssertEqual(tip.more, "Lydian goes the other way. Only its 4th moves, and it goes up.")
        func changes(_ mode: GuitarScale) -> [ScaleChange] { MakeTheModeQuestion.changes(from: .major, to: mode) }
        var last: [ScaleChange] = []
        for mode in QuizGuideShapes.addingUpFromMajor {
            let now = changes(mode)
            XCTAssertTrue(now.allSatisfy { $0.shift == -1 }, "\(mode): each goes down a fret")
            XCTAssertTrue(last.allSatisfy(now.contains), "\(mode) drops one of the last one's")
            XCTAssertEqual(now.count, last.count + 1, "\(mode)")
            last = now
        }
        XCTAssertEqual(changes(.lydian).map { [$0.from.number, $0.shift] }, [[4, 1]])
        XCTAssertEqual(Set(QuizGuideShapes.addingUpFromMajor + [.lydian]), Set(ModeStart.major.offers.scales),
                       "all it makes from major")
    }

    /// Over every shape and key Make the mode can ask, from either start.
    func testAModesNoteIsInTheShapeAsOftenAsTheGuideSays() {
        says(["The note is in the shape two or three times, and any of them is right"], .makeTheMode)
        says(["The note can be in the shape twice, and either one is right"], .makeTheMode, on: .bass)
        for instrument in instruments {
            let asked = ModeStart.allCases.flatMap { start in
                start.offers.scales.flatMap { MakeTheModeQuestion.questions($0, from: start, .allFive, on: instrument) }
            }
            XCTAssertGreaterThan(asked.count, 250)
            let times = asked.flatMap { question in
                question.changes.map { change in question.moves.values.filter { $0 == change }.count }
            }
            XCTAssertEqual(Set(times), instrument == .guitar ? [2, 3] : [1, 2], "\(instrument)")
        }
    }

    /// Over every shape and key Finish the scale can ask.
    func testAScaleShapesStringsHoldWhatTheGuideSays() {
        says(["The low E and high E strings always have the same frets"], .finishTheScale)
        XCTAssertFalse(QuizGuide.of(.finishTheScale, on: .bass).tips.contains { $0.text.contains("high E") })
        for instrument in instruments {
            says(["A pentatonic shape has two notes on every string. The others have two or three"], .finishTheScale,
                 on: instrument)
            let neck = QuizNeck.of(instrument)
            var seen = 0
            for scale in ScaleSet.toFinish.scales {
                let isPentatonic = scale.intervals.count == 5
                for shape in ScaleShapes.allCases.flatMap({ ScaleShape.drawable(scale, $0, on: neck) }) {
                    let frets = neck.strings.map { string in
                        Set(shape.notes(on: neck).filter { $0.string == string }.map(\.fret))
                    }
                    XCTAssertTrue(frets.allSatisfy { (isPentatonic ? 2...2 : 2...3).contains($0.count) },
                                  "\(scale) \(shape.root) \(shape.position): \(frets)")
                    if instrument == .guitar { XCTAssertEqual(frets.first, frets.last, "the two E strings") }
                    seen += 1
                }
            }
            XCTAssertGreaterThan(seen, 180)
        }
        XCTAssertEqual(Set(QuizGuideShapes.toFinish), Set(ScaleSet.toFinish.scales), "the guide shows all it can ask")
    }

    /// `QuizModesToFinishTests` holds the puzzle to it: every place it's at is one of the three.
    func testAModesOwnNoteIsNamed() {
        for instrument in instruments {
            says(["It's always one of the three: the 6th in Dorian, the ♭2nd in Phrygian, the ♯4th in Lydian and the "
                  + "♭7th in Mixolydian."], .finishTheScale, on: instrument)
        }
        for mode in ScaleSet.toMake.scales {
            let plain = Set(MakeTheModeQuestion.start(of: mode).intervals)
            let own = FinishTheScaleQuestion.own(mode).map(\.semitones)
            XCTAssertEqual(own, mode.intervals.filter { !plain.contains($0) }, mode.displayName)
        }
    }

    func testWhatAPentatonicLeavesOut() {
        says(["Major loses its 4th and 7th, and natural minor its 2nd and ♭6th", "every pair that's one fret apart"],
             .finishTheScale)
        XCTAssertEqual(Set(GuitarScale.major.intervals).subtracting(GuitarScale.majorPentatonic.intervals), [5, 11])
        XCTAssertEqual(Set(GuitarScale.naturalMinor.intervals).subtracting(GuitarScale.minorPentatonic.intervals),
                       [2, 8])
        for scale in [GuitarScale.majorPentatonic, .minorPentatonic] {
            XCTAssertFalse(QuizCopy.steps(of: scale).split(separator: " ").contains("1"), scale.displayName)
        }
        XCTAssertEqual(QuizGuideShapes.toFinish.map(QuizCopy.steps), [
            "2 2 1 2 2 2 1", "2 1 2 2 1 2 2", "2 2 3 2 3", "3 2 2 3 2",
            "2 2 2 1 2 2 1", "2 1 2 2 2 1 2", "2 2 1 2 2 1 2", "1 2 2 2 1 2 2"
        ])
    }

    /// "Its most common shape, with the root on the low E string."
    func testTheShapesHaveTheirRootOnTheLowestString() {
        for instrument in instruments {
            let neck = QuizNeck.of(instrument)
            for scale in QuizGuideShapes.toFinish {
                let shape = QuizGuideShapes.shape(scale)
                XCTAssertTrue(shape.notes(on: neck).contains {
                    $0.string == low(neck) && shape.degree(of: $0, on: neck)?.number == 1
                }, "\(instrument) \(scale)")
                XCTAssertTrue(QuizCopy.caption(shape, on: neck, preference: .sharps).line
                    .contains("the root on the \(instrument == .guitar ? "low E" : "E") string"))
            }
        }
    }

    // MARK: - Progressions

    func testAKeysRootsAreWhereTheGuideSays() {
        says(["In G that's G, A, B, C, so the IV is C", "the IV is on the next string at the same fret",
              "The V is two frets up from there", "I, IV and V are major. ii, iii and vi are minor"], .numbersInAKey)
        let numerals = NumbersQuestion.keyChords
        for instrument in instruments {
            let neck = QuizNeck.of(instrument)
            var patterns: Set<[Int]> = []
            for tonic in NumberKeys.common.tonics {
                let key = GuideKey(key: tonic, instrument: instrument)
                XCTAssertTrue([low(neck), low(neck) - 1].contains(key.home.string))
                XCTAssertEqual(key.root(of: .four), NeckSpot(string: key.home.string - 1, fret: key.home.fret))
                XCTAssertEqual(key.root(of: .five), NeckSpot(string: key.home.string - 1, fret: key.home.fret + 2))
                for numeral in numerals {
                    let spot = key.root(of: numeral)
                    XCTAssertEqual(neck.midi(spot).map { $0 % 12 }, (tonic + numeral.semitones) % 12, "\(numeral)")
                }
                patterns.insert(numerals.flatMap { numeral in
                    let spot = key.root(of: numeral)
                    return [spot.string - key.home.string, spot.fret - key.home.fret]
                })
            }
            XCTAssertEqual(patterns.count, 1, "The pattern on the neck is the same in every key.")
        }
        XCTAssertEqual(numerals.filter { !$0.step.isMinorFamily }, [.one, .four, .five])
        XCTAssertEqual(QuizCopy.chord(.four, in: GuideKey(key: 7).question(.four), preference: .sharps), "C")
    }

    /// Every chord both progression puzzles can play, in every key they're played in.
    func testAProgressionsLowestNoteIsTheChordsRoot() {
        says(["Hum the bottom of each chord. It's always the root here"], .fillTheGaps)
        var seen = 0
        for progression in GuideProgression.all {
            let isMinor = progression.steps.readsAsMinor
            for tonic in isMinor ? QuizProgressions.minorTonics : QuizProgressions.majorTonics {
                let key = ProgressionKey(tonic: tonic, isMinor: isMinor)
                for step in progression.steps {
                    let root = key.rootPitchClass(of: step)
                    let picks = GuitarPhrase.chord(root: root, quality: step.quality).picks
                    let lowest = picks.compactMap { GuitarPhrase.midi($0.spot) }.min()
                    XCTAssertEqual(lowest.map { $0 % 12 }, root, "\(step.numeral) on \(tonic)")
                    seen += 1
                }
            }
        }
        XCTAssertGreaterThan(seen, 100)
    }

    func testWhatPullsHome() {
        says(["V has the note one fret below home in it", "IV has home itself in it",
              "I and vi share two of their three notes",
              "In a major key, I, IV, V and ♭VII are major, and ii, iii and vi are minor"], .fillTheGaps)
        func notes(_ numeral: Numeral) -> Set<Int> {
            Set(ChordTone.of(numeral.step.quality).map { ($0.semitones + numeral.semitones) % 12 })
        }
        XCTAssertTrue(notes(.five).contains(11))
        XCTAssertTrue(notes(.four).contains(0))
        XCTAssertEqual(notes(.one).intersection(notes(.six)).count, 2)
        for numeral in [Numeral.one, .four, .five, .flatSeven] { XCTAssertFalse(numeral.step.isMinorFamily) }
        for numeral in [Numeral.two, .three, .six] { XCTAssertTrue(numeral.step.isMinorFamily) }
        XCTAssertEqual(Numeral.flatSeven.semitones, 10, "♭VII drops two frets from I")
        // In a minor key, only i is minor here.
        for progression in GuideProgression.all where progression.steps.readsAsMinor {
            XCTAssertEqual(progression.steps.filter(\.isMinorFamily).map(\.numeral), ["i"])
        }
    }

    /// The first chord, then the second, is enough: over every four answers the puzzle can offer.
    func testTheSecondChordSettlesAProgressionThatStartsOnOne() {
        says(["If it's minor, it's ii7–V7–Imaj7, vi–IV–I–V, or the one that walks down. Otherwise it starts on I",
              "No two of the four answers go to the same one"], .whichProgression)
        XCTAssertEqual(GuideProgression.all.count, 8)
        for progression in GuideProgression.all {
            let first = progression.steps[0], name = progression.steps.map(\.numeral).joined(separator: "–")
            if first.isMinorFamily {
                let walksDown = progression.steps.readsAsMinor
                XCTAssertTrue(["ii7–V7–Imaj7", "vi–IV–I–V"].contains(name) || walksDown, name)
            } else {
                XCTAssertEqual(first.numeral, "I", name)
            }
        }
        var generator = SeededGenerator(seed: 4)
        var offered: Set<Set<String>> = []
        for _ in 0..<200 {
            let asked = WhichQuestion.make(previous: nil, using: &generator)
            XCTAssertEqual(asked.options.count, 4)
            let seconds = asked.options.filter { $0[0].numeral == "I" }.map { $0[1].numeral }
            XCTAssertEqual(Set(seconds).count, seconds.count, "\(seconds)")
            offered.insert(Set(asked.options.map { $0.map(\.numeral).joined() }))
        }
        XCTAssertEqual(offered.count, 2, "by how many chords they have")
    }

    func testTheProgressionsAreInCExceptTheMinorOne() {
        says(["These are all in C, except the one that starts on i, which is in A minor"], .whichProgression)
        for progression in GuideProgression.all {
            let startsOnI = progression.steps[0].numeral == "i"
            XCTAssertEqual(progression.key,
                           startsOnI ? ProgressionKey(tonic: 9, isMinor: true) : ProgressionKey(tonic: 0))
        }
        XCTAssertEqual(GuideProgression.all.filter { $0.steps[0].numeral == "i" }.count, 1)
    }
}
