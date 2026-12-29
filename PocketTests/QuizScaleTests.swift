import XCTest
@testable import Pocket

/// The three scale puzzles (ADR 0404 D6): Which scale?, Make the mode and Finish the scale, and the degrees and
/// names they're built on. The shapes are the app's own scale boxes, which `PublishedShapesTests` holds to the
/// published ones.
final class QuizScaleTests: XCTestCase {

    private func spot(_ string: Int, _ fret: Int) -> NeckSpot { NeckSpot(string: string, fret: fret) }

    private func marks(_ scale: GuitarScale) -> String { ScaleDegree.of(scale).map(\.mark).joined(separator: " ") }

    /// A spot's pitch class on a neck.
    private func pitchClass(_ spot: NeckSpot, on neck: QuizNeck) -> Int? { neck.midi(spot).map { $0 % 12 } }

    // MARK: - Degrees and names

    func testEachScalesDegreesAreTheTextbooks() {
        XCTAssertEqual(marks(.major), "R 2 3 4 5 6 7")
        XCTAssertEqual(marks(.naturalMinor), "R 2 ♭3 4 5 ♭6 ♭7")
        XCTAssertEqual(marks(.dorian), "R 2 ♭3 4 5 6 ♭7")
        XCTAssertEqual(marks(.phrygian), "R ♭2 ♭3 4 5 ♭6 ♭7")
        XCTAssertEqual(marks(.lydian), "R 2 3 ♯4 5 6 7", "never a ♭5: Lydian has a 5th of its own")
        XCTAssertEqual(marks(.mixolydian), "R 2 3 4 5 6 ♭7")
        XCTAssertEqual(marks(.locrian), "R ♭2 ♭3 4 ♭5 ♭6 ♭7")
        XCTAssertEqual(marks(.minorPentatonic), "R ♭3 4 5 ♭7")
        XCTAssertEqual(marks(.majorPentatonic), "R 2 3 5 6")
        for scale in ScaleSet.toHear.scales + ScaleSet.toFinish.scales {
            XCTAssertEqual(ScaleDegree.of(scale).map(\.semitones), scale.intervals, "\(scale)")
        }
    }

    func testAScaleNamesEveryNoteOnceAndPlainly() throws {
        func names(_ root: Int, _ scale: GuitarScale, with other: [GuitarScale] = [],
                   _ preference: NoteSpelling = .sharps) -> String? {
            ScaleSpelling.plain(root: root, for: [scale] + other, preference: preference).map { spelling in
                ScaleDegree.of(scale).map(spelling.name).joined(separator: " ")
            }
        }
        XCTAssertEqual(names(9, .naturalMinor), "A B C D E F G")
        XCTAssertEqual(names(9, .dorian, with: [.naturalMinor]), "A B C D E F♯ G")
        XCTAssertEqual(names(4, .dorian), "E F♯ G A B C♯ D")
        XCTAssertEqual(names(0, .lydian), "C D E F♯ G A B")
        XCTAssertEqual(names(5, .mixolydian), "F G A B♭ C D E♭")
        XCTAssertEqual(names(10, .major, .sharps), "B♭ C D E♭ F G A", "never A♯ major, whatever the player's way")
        XCTAssertEqual(names(1, .naturalMinor, .flats), "C♯ D♯ E F♯ G♯ A B", "nor D♭ minor")
        XCTAssertNil(names(6, .major), "F♯ major has an E♯, and G♭ major a C♭")
        XCTAssertEqual(names(6, .majorPentatonic, .flats), "G♭ A♭ B♭ D♭ E♭", "its pentatonic has neither")
        XCTAssertEqual(names(6, .majorPentatonic, .sharps), "F♯ G♯ A♯ C♯ D♯", "even, so the player's way")
        for scale in ScaleSet.toHear.scales + ScaleSet.toFinish.scales {
            var keys = 0
            for root in 0...11 {
                guard let all = names(root, scale)?.split(separator: " ").map(String.init) else { continue }
                keys += 1
                XCTAssertEqual(Set(all.map { $0.prefix(1) }).count, all.count, "\(all): each letter once")
                XCTAssertTrue(Set(all).isDisjoint(with: ["E♯", "B♯", "C♭", "F♭"]), "\(all)")
                XCTAssertTrue(all.allSatisfy { $0.count <= 2 }, "\(all): no double sharps or flats")
            }
            XCTAssertGreaterThanOrEqual(keys, 10, "\(scale) has a plain name in nearly every key")
        }
    }

    // MARK: - Which scale?

    /// The scale just asked can come again, since it's the answer, and then it's on another root. That holds once it has
    /// been on every root too, which three hundred questions see to.
    func testWhichScaleAsksThosePickedAndNeverTheVerySameTwiceRunning() {
        var generator = SeededGenerator(seed: 81)
        for scales in [ScaleSet.firstToHear, .toHear, ScaleSet([.lydian, .major]) ?? .toHear] {
            var asked: [WhichScaleQuestion] = []
            for _ in 0..<300 {
                let made = WhichScaleQuestion.make(scales: scales, asked: asked, using: &generator)
                XCTAssertTrue(scales.contains(made.scale))
                XCTAssertEqual(made.choices, scales.scales)
                XCTAssertTrue(WhichScaleQuestion.roots.contains(made.root))
                XCTAssertNotEqual(made.root, asked.last?.root)
                let roots = Set(asked.map(\.root))
                if roots.contains(made.root) {
                    XCTAssertEqual(roots.count, WhichScaleQuestion.roots.count,
                                   "a root that had one scale and came back with another gave that one away")
                }
                XCTAssertTrue(made.isRight(made.scale))
                XCTAssertEqual(made.choices.filter(made.isRight), [made.scale])
                asked.append(made)
            }
        }
    }

    /// Each of the seven, on each root it's asked on: an octave climbed over an organ that holds the root (ADR 0418 D4).
    /// It holds from before the first note until the last has rung, and as long for every scale on a root, or how long
    /// it lasts would say which it is.
    func testAScaleClimbsAnOctaveOverAnOrganThatHoldsItsRoot() throws {
        XCTAssertEqual(WhichScaleQuestion.roots, Array(0...11), "every key")
        for root in WhichScaleQuestion.roots {
            var lengths = Set<Double>()
            for scale in ScaleSet.toHear.scales {
                let phrase = WhichScaleQuestion(root: root, scale: scale, scales: .toHear).sound
                let picks = phrase.picks.sorted { $0.time < $1.time }
                XCTAssertTrue(picks.allSatisfy { QuizNeck.frets.contains($0.spot.fret) })
                let climb = try picks.map { try XCTUnwrap(GuitarPhrase.midi($0.spot)) }
                let first = try XCTUnwrap(climb.first), top = try XCTUnwrap(climb.last)
                XCTAssertEqual(first % 12, root)
                XCTAssertEqual(climb.map { $0 - first }, scale.intervals + [12], "\(scale) on \(root)")
                let drone = try XCTUnwrap(phrase.drone, "\(scale) on \(root) has nothing under it")
                XCTAssertEqual(drone.pitchClass, root, "\(scale) on \(root)")
                XCTAssertGreaterThan(try XCTUnwrap(picks.first).time, DroneSchedule.entrySeconds, "in before the climb")
                XCTAssertEqual(drone.seconds, phrase.lastPick + QuizGuitarScore.ringSeconds(midi: top), accuracy: 1e-9)
                lengths.insert(drone.seconds)
            }
            XCTAssertEqual(lengths.count, 1, "on \(root) one scale's organ outlasts another's")
        }
        XCTAssertEqual(WhichScaleQuestion(root: 9, scale: .dorian, scales: .toHear).sound(of: .major),
                       QuizSound.scaleOverADrone(.major, root: 9), "a chip plays its own on the same root")
    }

    // MARK: - Make the mode

    func testEachModeIsOneNoteFromTheScaleItStartsAs() {
        func change(_ mode: GuitarScale) -> String {
            let start = MakeTheModeQuestion.start(of: mode)
            let changes = MakeTheModeQuestion.changes(from: start, to: mode)
            return "\(start): \(changes.map { "\($0.from.mark) to \($0.to.mark)" }.joined(separator: ", "))"
        }
        XCTAssertEqual(change(.dorian), "naturalMinor: ♭6 to 6")
        XCTAssertEqual(change(.phrygian), "naturalMinor: 2 to ♭2")
        XCTAssertEqual(change(.lydian), "major: 4 to ♯4")
        XCTAssertEqual(change(.mixolydian), "major: 7 to ♭7")
        for mode in ScaleSet.toMake.scales {
            let start = Set(MakeTheModeQuestion.start(of: mode).intervals)
            XCTAssertEqual(start.symmetricDifference(mode.intervals).count, 2, "\(mode): one note moved, no more")
        }
    }

    /// Every question there is, on both necks: moving the note everywhere it is in the shape makes the mode.
    func testMovingTheNoteEverywhereItIsMakesTheMode() throws {
        for instrument in [Instrument.guitar, .bass] {
            for mode in ScaleSet.toMake.scales {
                let common = MakeTheModeQuestion.questions(mode, .mostCommon, on: instrument)
                let all = MakeTheModeQuestion.questions(mode, .allFive, on: instrument)
                XCTAssertGreaterThanOrEqual(common.count, 5, "\(mode) on \(instrument): a few keys")
                XCTAssertGreaterThan(Set(all.map(\.position)).count, 3, "\(mode) on \(instrument): the other shapes")
                XCTAssertTrue(common.allSatisfy(all.contains))
                for question in all {
                    let notes = question.notes, places = question.places
                    XCTAssertFalse(places.isEmpty)
                    let moved = notes.map { places.contains($0) ? question.moved($0) : $0 }
                    XCTAssertEqual(Set(moved).count, notes.count, "\(question): no note lands on another")
                    XCTAssertTrue(moved.allSatisfy { QuizNeck.frets.contains($0.fret) }, "\(question)")
                    let made = try Set(moved.map { try XCTUnwrap(pitchClass($0, on: question.neck)) })
                    let wanted = Set(mode.intervals.map { (question.root + $0) % 12 })
                    XCTAssertTrue(made.isSubset(of: wanted), "\(question): only the mode's notes")
                    if instrument == .guitar { XCTAssertEqual(made, wanted, "\(question): and all of them") }
                    for note in notes {
                        XCTAssertTrue(question.answers(note))
                        XCTAssertEqual(question.isRight(note), places.contains(note))
                    }
                    XCTAssertFalse(question.answers(spot(0, 13)))
                }
            }
        }
    }

    /// The shape on Tomisin's page: A natural minor, whose 6th, F, goes up to F♯.
    func testAMinorBecomesDorianAtItsFs() {
        let question = MakeTheModeQuestion(root: 9, mode: .dorian,
                                           position: ScaleShape.mostCommon(.naturalMinor, root: 9).position)
        XCTAssertEqual(question.scale, .naturalMinor)
        XCTAssertTrue(question.notes.contains(spot(2, 4)), "the B on the G string at 4, as it's played (ADR 0403)")
        XCTAssertFalse(question.notes.contains(spot(3, 9)))
        XCTAssertEqual(question.places, [spot(4, 8), spot(1, 6)], "both Fs, the low one first")
        XCTAssertEqual(question.moved(spot(1, 6)), spot(1, 7))
        XCTAssertTrue(question.isRight(spot(4, 8)))
        XCTAssertFalse(question.isRight(spot(5, 5)), "the root")
        XCTAssertFalse(question.answers(spot(1, 7)), "a fret that isn't in the shape only plays")
    }

    /// The scale, then the mode, from either start and on every root it's asked on, over one organ that holds their root from
    /// before the first note until the last has rung (ADR 0418 D7). Neither has its root plucked under it, and nothing of
    /// the scale rings on into the mode.
    func testMakeTheModePlaysTheScaleThenTheModeOverAnOrgan() throws {
        for (start, mode) in ModeStart.allCases.flatMap({ start in start.offers.scales.map { (start, $0) } }) {
            for root in 0...11 {
                let question = MakeTheModeQuestion(root: root, mode: mode, position: 1, from: start)
                let name = "\(mode) on \(root), from \(question.scale)"
                let sound = question.sound
                let starts = [(question.scale, 0.5), (mode, 3.9)]
                for (place, (scale, start)) in starts.enumerated() {
                    let alone = QuizSound.scaleOverADrone(scale, root: root).picks
                    let heard = sound.picks.dropFirst(place * 8).prefix(8)
                    XCTAssertEqual(heard.map(\.spot), alone.map(\.spot), "\(name): as Which scale? plays \(scale)")
                    XCTAssertEqual(heard.map(\.share), alone.map(\.share), name)
                    for (step, pick) in heard.enumerated() {
                        XCTAssertEqual(pick.time, start + 0.3 * Double(step), accuracy: 1e-9, name)
                    }
                }
                XCTAssertEqual(sound.picks.count, 16, "\(name): eight notes and eight, and no root under them")
                let organ = try XCTUnwrap(sound.drone, name)
                XCTAssertEqual(organ.pitchClass, root, name)
                let last = try XCTUnwrap(sound.picks.last)
                let rings = QuizGuitarScore.ringSeconds(midi: try XCTUnwrap(GuitarPhrase.midi(last.spot)))
                XCTAssertEqual(organ.seconds, last.time + rings, accuracy: 1e-9, "\(name): until the last has rung")
                let top = sound.picks[7].spot.string, opens = sound.picks[8].spot.string
                XCTAssertNotEqual(top, opens, name)
                XCTAssertTrue(sound.lifts.contains { abs($0.time - 3.9) < 1e-9 && $0.strings.contains(top) },
                              "\(name): the scale's last note rings on under the mode")
                XCTAssertFalse(sound.lifts.contains { abs($0.time - 3.9) < 1e-9 && $0.strings.contains(opens) }, name)
            }
        }
    }

    func testMakeTheModeAsksThosePickedInTheShapesPickedNeverTheSameTwiceRunning() {
        var generator = SeededGenerator(seed: 82)
        for shapes in ScaleShapes.allCases {
            for modes in [ScaleSet.toMake, ScaleSet([.lydian]) ?? .toMake] {
                var asked: [MakeTheModeQuestion] = []
                var positions = Set<Int>()
                for _ in 0..<80 {
                    let made = MakeTheModeQuestion.make(modes: modes, shapes: shapes, asked: asked, using: &generator)
                    XCTAssertTrue(modes.contains(made.mode))
                    XCTAssertNotEqual(made, asked.last)
                    if modes.scales.count > 1 { XCTAssertNotEqual(made.mode, asked.last?.mode) }
                    if shapes == .mostCommon {
                        XCTAssertEqual(made.shape, .mostCommon(made.scale, root: made.root))
                    }
                    positions.insert(made.position)
                    asked = asked.suffix(19) + [made]
                }
                if shapes == .allFive { XCTAssertGreaterThan(positions.count, 3) }
            }
        }
    }

    // MARK: - Finish the scale

    func testFinishTheScaleLeavesOutThreeNotesOfItsShapeAndNeverARoot() throws {
        var generator = SeededGenerator(seed: 83)
        for instrument in [Instrument.guitar, .bass] {
            for shapes in ScaleShapes.allCases {
                var asked: [FinishTheScaleQuestion] = []
                for index in 0..<120 {
                    if index.isMultiple(of: 20) { asked = [] }
                    let made = FinishTheScaleQuestion.make(scales: .toFinish, shapes: shapes, on: instrument,
                                                           asked: asked, using: &generator)
                    XCTAssertEqual(made.instrument, instrument)
                    XCTAssertEqual(made.missing.count, 3, "\(made)")
                    XCTAssertEqual(made.missing.count + made.given.count, made.notes.count)
                    XCTAssertTrue(made.missing.allSatisfy(made.notes.contains))
                    for missing in made.missing {
                        XCTAssertNotEqual(pitchClass(missing, on: made.neck), made.root, "never a root")
                        XCTAssertTrue(made.isInTheScale(missing))
                    }
                    XCTAssertTrue(made.given.contains { pitchClass($0, on: made.neck) == made.root },
                                  "\(made): a root shows, so there's something to go by")
                    XCTAssertTrue(made.notes.allSatisfy { QuizNeck.frets.contains($0.fret) })
                    XCTAssertNotEqual(made.scale, asked.last?.scale)
                    asked.append(made)
                }
            }
        }
    }

    /// With one scale picked its shapes run out in a round of twenty, and the one just drawn still waits its turn.
    func testOneScaleAloneNeverDrawsTheSameShapeTwiceRunning() throws {
        var generator = SeededGenerator(seed: 85)
        for scale in ScaleSet.toFinish.scales {
            let shapes = Set(ScaleShape.drawable(scale, .mostCommon, on: .guitar))
            var asked: [FinishTheScaleQuestion] = []
            for _ in 0..<60 {
                let made = FinishTheScaleQuestion.make(scales: try XCTUnwrap(ScaleSet([scale])), shapes: .mostCommon,
                                                       asked: asked, using: &generator)
                XCTAssertTrue(shapes.contains(made.shape))
                XCTAssertNotEqual(made.shape, asked.last?.shape)
                asked.append(made)
            }
            XCTAssertEqual(Set(asked.map(\.shape)), shapes, "\(scale): every one of them comes up")
        }
    }

    func testTheFinishedShapePlaysLowToHigh() {
        let shape = ScaleShape.mostCommon(.minorPentatonic, root: 9)
        let question = FinishTheScaleQuestion(root: 9, scale: .minorPentatonic, position: shape.position,
                                              missing: [spot(4, 7), spot(2, 5), spot(0, 8)])
        XCTAssertEqual(question.notes.count, 12, "A minor pentatonic at the 5th fret, two a string")
        XCTAssertEqual(question.sound.picks.map(\.spot), question.notes)
        XCTAssertFalse(question.isInTheScale(spot(5, 6)))
        XCTAssertTrue(question.isInTheScale(spot(3, 10)), "a C the shape has on the next string")
    }

}

// MARK: - The sets, what's kept, and a line's sound

extension QuizScaleTests {
    func testAScaleSetIsNeverNoneAndStaysInTheAppsOrder() throws {
        XCTAssertNil(ScaleSet([]))
        XCTAssertEqual(ScaleSet([.dorian, .major, .dorian])?.scales, [.major, .dorian])
        XCTAssertEqual(ScaleSet.firstToHear.flipping(.locrian)?.scales,
                       [.major, .naturalMinor, .dorian, .mixolydian, .locrian])
        XCTAssertNil(try XCTUnwrap(ScaleSet([.lydian])).flipping(.lydian))
        XCTAssertEqual(ScaleSet.toHear.kept(from: .toMake)?.scales, [.dorian, .phrygian, .lydian, .mixolydian])
        XCTAssertNil(ScaleSet([.lydian])?.kept(from: .toHear, atLeast: 2))
        XCTAssertNil(ScaleSet([.locrian])?.kept(from: .toFinish))
        let read = try JSONDecoder().decode(ScaleSet.self, from: Data(#"["lydian","aLaterScale","major"]"#.utf8))
        XCTAssertEqual(read.scales, [.major, .lydian])
        XCTAssertThrowsError(try JSONDecoder().decode(ScaleSet.self, from: Data(#"["aLaterScale"]"#.utf8)))
    }

    func testAScaleQuestionIsKeptAndReadBackAsItWas() throws {
        var generator = SeededGenerator(seed: 84)
        let questions: [QuizQuestion] = [Instrument.guitar, .bass].flatMap { instrument in
            [.whichScale(.make(scales: .toHear, asked: [], using: &generator)),
             .makeTheMode(.make(modes: .toMake, shapes: .allFive, on: instrument, asked: [], using: &generator)),
             .makeTheMode(.make(modes: .toMakeFromMajor, from: .major, shapes: .allFive, on: instrument, asked: [],
                                using: &generator)),
             .finishTheScale(.make(scales: .toFinish, shapes: .allFive, on: instrument, asked: [],
                                   using: &generator))]
        }
        let read = try JSONDecoder().decode([QuizQuestion].self, from: JSONEncoder().encode(questions))
        XCTAssertEqual(read, questions)
        XCTAssertEqual(read.map(\.quiz), [.whichScale, .makeTheMode, .makeTheMode, .finishTheScale, .whichScale,
                                          .makeTheMode, .makeTheMode, .finishTheScale])
        XCTAssertEqual(read.map(\.instrument), [nil, .guitar, .guitar, .guitar, nil, .bass, .bass, .bass])
        XCTAssertEqual(read.map(\.sound), questions.map(\.sound))
    }

    /// A scale's line lets each string go as the next is picked, so it climbs and never rings into a chord.
    func testALineLetsGoOfTheStringItLeaves() {
        let line = GuitarPhrase.line([spot(4, 5), spot(4, 7), spot(3, 5)], every: 0.3)
        XCTAssertEqual(line.picks.map(\.spot), [spot(4, 5), spot(4, 7), spot(3, 5)])
        XCTAssertEqual(line.picks.map(\.time), [0, 0.3, 0.6])
        XCTAssertEqual(line.lifts, [GuitarPhrase.Lift(strings: [4], time: 0.6)], "the same string needs no letting go")
        let softer = line.at(level: 0.5)
        XCTAssertEqual(softer.picks.map(\.share), line.picks.map { $0.share * 0.5 })
        XCTAssertEqual(softer.lifts, line.lifts)
        XCTAssertEqual(GuitarPhrase.lettingGo([0, 1]).lifts, [GuitarPhrase.Lift(strings: [0, 1], time: 0)])
        XCTAssertTrue(GuitarPhrase.lettingGo([0, 1]).picks.isEmpty)
    }
}
