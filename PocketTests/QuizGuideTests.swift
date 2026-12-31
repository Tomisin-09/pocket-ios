import XCTest
@testable import Pocket

/// The guides' own rules (ADR 0418): every puzzle has one on either instrument, what each shows fits its neck, and what
/// it plays is what the puzzle plays. The facts in their words are `QuizGuideFactsTests`'.
final class QuizGuideTests: XCTestCase {

    private let instruments: [Instrument] = [.guitar, .bass]

    func testEveryPuzzleHasAGuideOnEitherInstrument() {
        for instrument in instruments {
            for quiz in Quiz.allCases {
                let guide = QuizGuide.of(quiz, on: instrument), name = "\(instrument) \(quiz)"
                XCTAssertGreaterThanOrEqual(guide.tips.count, 2, name)
                XCTAssertEqual(Set(guide.tips.map(\.title)).count, guide.tips.count, "\(name): two share a title")
                XCTAssertFalse(guide.why.isEmpty, name)
                XCTAssertFalse(guide.heading.isEmpty, name)
            }
        }
        XCTAssertEqual(Quiz.allCases.map { QuizGuide.of($0).heading }.filter { $0 == "Hear all seven" }.count, 2)
    }

    /// A bass has four strings, all a 4th apart: nothing a guide says there is about a guitar's other two.
    func testABassGuideSaysNothingOfAGuitarsStrings() {
        for quiz in Quiz.allCases
        where quiz.group == .fretboard || [.makeTheMode, .finishTheScale, .chordsInTheScale].contains(quiz) {
            let guide = QuizGuide.of(quiz, on: .bass)
            for words in guide.tips.map(\.text) + guide.why {
                for wrong in ["low E", "high E", "the B string", "G to B", "G and B"] {
                    XCTAssertFalse(words.contains(wrong), "\(quiz): \(words)")
                }
            }
        }
    }

    // MARK: - Two notes

    func testAnIntervalIsShownEverywhereThePuzzleCouldAskForIt() {
        for instrument in instruments {
            let neck = QuizNeck.of(instrument)
            for string in GuideInterval.strings(on: neck) {
                for interval in IntervalSet.range {
                    let shown = GuideInterval(string: string, interval: interval, instrument: instrument)
                    let name = "\(instrument) \(string) \(interval)", note = (neck.midi(shown.root) ?? 0) + interval
                    // Looked for fret by fret, and not by the rule the guide goes by.
                    let all = neck.strings.flatMap { other in QuizNeck.frets.map { NeckSpot(string: other, fret: $0) } }
                        .filter { neck.midi($0) == note }
                    let inReach = all.filter { $0.string != string && abs($0.fret - 5) <= 5 }
                    XCTAssertEqual(Set(shown.places), Set(inReach), name)
                    XCTAssertEqual(shown.places.count, inReach.count, name)
                    XCTAssertEqual(shown.sameString, all.first { $0.string == string }, name)
                    XCTAssertFalse(shown.sound.picks.isEmpty, "\(name) is silent")
                }
            }
            // No root on the top string: nothing the puzzle asks for is in reach of one.
            let top = NeckSpot(string: neck.strings.lowerBound, fret: 5)
            for interval in IntervalSet.range {
                XCTAssertEqual(TwoNotesQuestion.places(for: interval, from: top, on: neck), [], "\(instrument)")
            }
        }
        XCTAssertEqual(GuideInterval.strings(on: .guitar), [5, 4, 3, 2, 1])
        XCTAssertEqual(GuideInterval.strings(on: .bass), [3, 2, 1])
    }

    /// As a caption reads, whichever kind of space is in it.
    private func reads(_ caption: QuizCopy.Caption) -> QuizCopy.Caption {
        .init(title: caption.title, line: caption.line.replacingOccurrences(of: "\u{00A0}", with: " "))
    }

    func testTheCaptionSaysHowFarEachPlaceIs() {
        XCTAssertEqual(reads(QuizCopy.caption(GuideInterval(string: 5, interval: 9))),
                       .init(title: "Major 6th", line: "On the A string: 4 frets up. On the D string: 1 fret back."))
        let third = reads(QuizCopy.caption(GuideInterval(string: 2, interval: 4)))
        XCTAssertEqual(third.line, "Same string: 4 frets up. On the B string: the same fret. On the high E string: "
                       + "5 frets back. Crossing from G to B moves a shape up a fret.")
        XCTAssertEqual(reads(QuizCopy.caption(GuideInterval(string: 1, interval: 12))).line,
                       "Too far to reach from the B string. Put the root on a lower one.")
        // The one place on a lower string: across G and B, the other way.
        XCTAssertEqual(reads(QuizCopy.caption(GuideInterval(string: 1, interval: 1))).line,
                       "Same string: 1 fret up. On the high E string: 4 frets back. On the G string: 5 frets up.")
        XCTAssertEqual(reads(QuizCopy.caption(GuideInterval(string: 3, interval: 7, instrument: .bass))).line,
                       "Same string: 7 frets up. On the A string: 2 frets up. On the D string: 3 frets back.")
    }

    /// No line of a caption breaks between a number and its word: "1" ended one, and "fret back." started the next.
    func testANumberStaysOnItsWordsLine() throws {
        let loose = try NSRegularExpression(pattern: "[0-9] (fret|place)|(fret|[A-G]) [0-9]|[A-G] open")
        for instrument in instruments {
            let necks = QuizNeck.of(instrument)
            let captions = GuideInterval.strings(on: necks).flatMap { string in
                IntervalSet.range.map { interval in
                    QuizCopy.caption(GuideInterval(string: string, interval: interval, instrument: instrument))
                }
            } + (0..<12).map { GuideNote(pitchClass: $0, instrument: instrument) }.flatMap { note in
                [QuizCopy.placesCaption(note), QuizCopy.octavesCaption(note)]
            }
            for caption in captions {
                let line = caption.line, whole = NSRange(line.startIndex..., in: line)
                XCTAssertNil(loose.firstMatch(in: line, range: whole), line)
                XCTAssertTrue(line.contains("\u{00A0}") || line.hasPrefix("Too far"), line)
            }
        }
    }

    // MARK: - One note

    func testANotesOctavesAreJoinedEachAStringApart() {
        for instrument in instruments {
            for pitchClass in 0..<12 {
                let shown = GuideNote(pitchClass: pitchClass, instrument: instrument)
                XCTAssertFalse(shown.octaves.isEmpty, "\(instrument) \(pitchClass)")
                for octave in shown.octaves {
                    XCTAssertEqual(octave.low.string - octave.high.string, 2)
                    XCTAssertEqual((shown.neck.midi(octave.high) ?? 0) - (shown.neck.midi(octave.low) ?? 0), 12)
                    XCTAssertTrue(shown.places.contains(octave.low) && shown.places.contains(octave.high))
                }
                XCTAssertEqual(shown.once.picks.compactMap { GuitarPhrase.midi($0.spot) }, [48 + pitchClass])
                let heard = shown.everywhere.picks.compactMap { GuitarPhrase.midi($0.spot) }
                XCTAssertEqual(heard.count, shown.places.count)
                XCTAssertEqual(heard, heard.sorted(), "low to high")
            }
        }
        XCTAssertEqual(reads(QuizCopy.octavesCaption(GuideNote(pitchClass: 7))).line,
                       "Low E 3, A 10, D 5, G open, G 12, B 8, high E 3. Each line is an octave.")
        XCTAssertEqual(reads(QuizCopy.placesCaption(GuideNote(pitchClass: 1))),
                       .init(title: "C♯ or D♭", line: "The same fret has both names. 6 places, up to fret 12."))
        XCTAssertEqual(reads(QuizCopy.placesCaption(GuideNote(pitchClass: 0))).line, "6 places, up to fret 12.")
    }

    // MARK: - Shapes

    /// Each set's strings have its notes, and the rest are crossed out: on a bass that's the E string alone, whose place in
    /// the list isn't the one it has on a guitar.
    func testOnlyTheStringsWithNoTriadOnThemAreCrossedOut() {
        for instrument in instruments {
            let neck = QuizNeck.of(instrument)
            for strings in TriadStrings.on(neck) {
                for isMinor in [false, true] {
                    let three = QuizGuideShapes.triads(on: strings, isMinor: isMinor, instrument: instrument)
                    let crossed = QuizGuideShapes.unplayed(by: three, on: neck)
                    XCTAssertEqual(crossed.count, neck.strings.count - 3, "\(instrument) \(strings.label)")
                    XCTAssertFalse(three.flatMap(\.notes).contains { crossed.contains($0.string) })
                }
            }
        }
        let bass = QuizGuideShapes.triads(on: .adg, isMinor: false, instrument: .bass)
        XCTAssertEqual(QuizGuideShapes.unplayed(by: bass, on: .bass), [3])
        let guitar = QuizGuideShapes.triads(on: .adg, isMinor: false, instrument: .guitar)
        XCTAssertEqual(QuizGuideShapes.unplayed(by: guitar, on: .guitar), [0, 1, 5])
    }

    /// The neck stays where it is as one mode, or one scale, is tapped after another, and holds all of each.
    func testAShapesNeckHoldsEveryoneItShows() {
        XCTAssertEqual(QuizGuideShapes.modeFrets(on: .guitar), 3...9)
        XCTAssertEqual(QuizGuideShapes.shapeFrets(on: .guitar), 4...8)
        for instrument in instruments {
            let frets = QuizGuideShapes.modeFrets(on: instrument), neck = QuizNeck.of(instrument)
            for (start, mode) in ModeStart.allCases.flatMap({ start in start.offers.scales.map { (start, $0) } }) {
                let shown = QuizGuideShapes.mode(mode, from: start, instrument: instrument)
                let name = "\(instrument) \(mode) from \(start)"
                XCTAssertEqual(shown.scale, start.scale(for: mode), name)
                XCTAssertEqual(Set(shown.moves.values), Set(shown.changes), "\(name): one that moves isn't shown")
                XCTAssertTrue((shown.notes + shown.movedPlaces).allSatisfy { frets.contains($0.fret) }, name)
            }
            for scale in QuizGuideShapes.toFinish {
                XCTAssertTrue(QuizGuideShapes.shape(scale).notes(on: neck).allSatisfy {
                    QuizGuideShapes.shapeFrets(on: neck).contains($0.fret)
                }, "\(instrument) \(scale)")
            }
        }
    }

    /// Every kind on A fits the frets shown, with each of its notes in the shape to be found.
    func testEveryKindIsShownWithAllItsNotes() {
        for kind in ChordKinds.asked {
            let chord = QuizGuideShapes.chord(kind)
            XCTAssertTrue(chord.frets.compactMap { $0 }.allSatisfy((0...5).contains), "\(kind)")
            for tone in chord.tones {
                XCTAssertNotNil(chord.sound(of: tone), "\(kind) \(tone)")
                XCTAssertFalse(QuizCopy.feel(of: tone).isEmpty)
            }
            XCTAssertFalse(QuizCopy.feel(of: kind).isEmpty, "\(kind)")
        }
        let caption = QuizCopy.caption(QuizGuideShapes.chord(.dom7), tone: .flatSeventh, preference: .sharps)
        XCTAssertEqual(caption, .init(title: "A7 is A, C♯, E and G", line: "The ♭7th is G, two frets below a root."))
    }

    // MARK: - Sounds

    func testEveryGapStartsOnTheSameNoteWhicheverWayItGoes() {
        for interval in IntervalSet.range {
            for (direction, way) in [(GapQuestion.Direction.ascending, 1), (.descending, -1)] {
                let heard = QuizGuideShapes.gap(interval, direction).picks.compactMap { GuitarPhrase.midi($0.spot) }
                XCTAssertEqual(heard, [52, 52 + way * interval], "\(interval) \(direction)")
            }
            let both = QuizGuideShapes.gap(interval, .together).picks
            XCTAssertEqual(Set(both.compactMap { GuitarPhrase.midi($0.spot) }), [52, 52 + interval])
        }
    }

    /// A scale over an organ: no root is plucked under it, and the organ holds the root from before the first note until
    /// the last has rung. It's what the puzzle plays (ADR 0418 D3).
    func testAScaleClimbsOverAnOrganThatHoldsItsRoot() throws {
        for scale in ScaleSet.toHear.scales {
            let phrase = QuizSound.scaleOverADrone(scale, root: QuizGuideShapes.root)
            let drone = try XCTUnwrap(phrase.drone, scale.displayName)
            XCTAssertEqual(drone.pitchClass, 9)
            let heard = phrase.picks.compactMap { GuitarPhrase.midi($0.spot) }
            XCTAssertEqual(heard, (scale.intervals + [12]).map { 57 + $0 }, scale.displayName)
            for (step, pick) in phrase.picks.enumerated() {
                XCTAssertEqual(pick.time, 0.5 + 0.3 * Double(step), accuracy: 1e-9, scale.displayName)
            }
            XCTAssertGreaterThan(drone.seconds, phrase.lastPick + 1, "it lets go before the last note has been heard")
            let asked = WhichScaleQuestion(root: QuizGuideShapes.root, scale: scale, scales: .toHear)
            XCTAssertEqual(asked.sound, phrase, "\(scale.displayName) doesn't sound as its puzzle does")
        }
    }

    func testAPhraseKeepsItsDrone() {
        let note = GuitarPhrase.note(NeckSpot(string: 3, fret: 7))
        let held = note.over(drone: 9, for: 3)
        XCTAssertEqual(held.drone, .init(pitchClass: 9, seconds: 3))
        XCTAssertEqual(held.at(level: 0.5).drone, held.drone)
        XCTAssertEqual(held.then(note, after: 1).drone, held.drone)
        XCTAssertNil(note.then(held, after: 1).drone)
        XCTAssertNil(note.drone)
    }

    /// Make the mode's note moves as the mode is heard, on the second of the two steps its guide lights.
    func testTheModeBeginsWhereItsGuideMovesTheNote() {
        for (start, mode) in ModeStart.allCases.flatMap({ start in start.offers.scales.map { (start, $0) } }) {
            let shown = QuizGuideShapes.mode(mode, from: start, instrument: .guitar)
            let eight = QuizSound.scaleOverADrone(shown.scale, root: shown.root).picks.count
            XCTAssertEqual(shown.sound.picks[eight].time, QuizSound.modeStarts, accuracy: 1e-9, mode.displayName)
            XCTAssertEqual(shown.sound.drone?.pitchClass, shown.root, "\(mode.displayName) has no organ under it")
        }
    }

    func testAMoveAndAProgressionStrumAsTheirChordsLight() {
        /// The lowest note of the chord strummed at each place, a place every `chordSeconds`.
        func roots(_ phrase: GuitarPhrase) -> [Int: Int] {
            Dictionary(grouping: phrase.picks) { Int(($0.time / GuitarPhrase.chordSeconds).rounded(.down)) }
                .compactMapValues { picks in picks.compactMap { GuitarPhrase.midi($0.spot) }.min().map { $0 % 12 } }
        }
        for move in GuideMove.groups.flatMap(\.moves) {
            XCTAssertEqual(roots(move.sound), [0: move.from.semitones, 1: move.to.semitones], move.feels)
        }
        for progression in GuideProgression.all {
            let asked = progression.steps.map(progression.key.rootPitchClass).enumerated().map { ($0, $1) }
            XCTAssertEqual(roots(progression.sound), Dictionary(uniqueKeysWithValues: asked))
        }
        XCTAssertEqual(GuideMove.groups.flatMap(\.moves).count, 8)
        XCTAssertEqual(Set(GuideMove.groups.flatMap(\.moves)).count, 8)
    }
}
