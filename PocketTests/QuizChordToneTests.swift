import XCTest
@testable import Pocket

/// Chord tones and Chord tones by ear (ADR 0378 D2): a chord's shape with one note ringed, and which tone of
/// the chord it is. The shapes are the band's (ADR 0362 D3), as a progression plays them.
final class QuizChordToneTests: XCTestCase {

    /// Open C, high e first: x32010.
    private let openC: [Int?] = [0, 1, 0, 2, 3, nil]

    /// Each quick pick, a few chips on their own, and the kinds the puzzles began with.
    static var kindsToTry: [ChordKinds] {
        [.majorAndMinor, .sevenths, .suspended, .allFive, .all]
            + [[.sus2], [.sus4], [.min7], [.major, .sus4]].compactMap(ChordKinds.init)
    }

    func testTheChordsAreTheMockupsAndTheSuspendedOnesAndEveryRingedNoteIsOneOfTheAnswers() throws {
        let chords = ChordToneQuestion.chords
        XCTAssertEqual(chords.count, 36, "the mockup's twenty-six, and ten suspended (ADR 0404 D5)")
        XCTAssertEqual(chords.filter { ChordKinds.suspended.contains($0.quality) }.count, 10)
        XCTAssertEqual(Set(chords.map { "\($0.root) \($0.quality.rawValue)" }).count, 36, "none twice")
        for chord in chords {
            let frets = ProgressionResolver.shape(root: chord.root, quality: chord.quality).frets
            XCTAssertEqual(frets.count, 6)
            let sounding = frets.indices.filter { frets[$0] != nil }
            XCTAssertGreaterThanOrEqual(sounding.count, 3, "\(chord)")
            for string in sounding {
                let question = ChordToneQuestion(root: chord.root, quality: chord.quality, frets: frets,
                                                 ringed: string)
                let note = try XCTUnwrap(QuizNeck.guitar.midi(question.ringedSpot), "\(chord), string \(string)")
                let tone = try XCTUnwrap(ChordTone(semitonesAboveRoot: note - chord.root), "\(chord), \(string)")
                XCTAssertTrue(question.choices.contains(tone), "\(chord): string \(string) is its \(tone)")
                XCTAssertEqual(question.tone, tone)
                XCTAssertTrue(question.tonesInShape.contains(tone))
            }
            let any = ChordToneQuestion(root: chord.root, quality: chord.quality, frets: frets, ringed: sounding[0])
            XCTAssertTrue(any.tonesInShape.isSubset(of: Set(any.choices)), "\(chord)")
            XCTAssertTrue(any.tonesInShape.contains(.root), "\(chord)")
        }
    }

    /// The neck shows every note of every shape. It was fixed at frets 0 to 5, and the band's D major 7,
    /// x-5-7-6-7-5, rang a note at the 6th that the neck didn't draw.
    func testTheNeckShowsEveryNoteOfEveryShape() {
        for chord in ChordToneQuestion.chords {
            let frets = ProgressionResolver.shape(root: chord.root, quality: chord.quality).frets
            let question = ChordToneQuestion(root: chord.root, quality: chord.quality, frets: frets,
                                             ringed: frets.firstIndex { $0 != nil } ?? 0)
            let shown = question.firstFret...(question.firstFret + TwoNotesQuestion.fretsShown - 1)
            for fret in frets.compactMap({ $0 }) {
                XCTAssertTrue(shown.contains(fret), "\(chord): fret \(fret) is outside \(shown)")
            }
        }
        let dMajorSeven = ProgressionResolver.shape(root: 2, quality: .maj7).frets
        XCTAssertGreaterThan(dMajorSeven.compactMap { $0 }.max() ?? 0, 5, "the case that found it still reaches past 5")
    }

    /// A tone is as likely as the others to the end, so one that few strings ring can come again on a string it's had.
    func testItAsksTheKindsPickedNeverTheChordJustAskedAndARingedNoteAgainOnlyOnceItsToneHasRunOut() {
        var generator = SeededGenerator(seed: 11)
        for kinds in Self.kindsToTry {
            var asked: [ChordToneQuestion] = []
            var qualities = Set<ChordGrip.Quality>()
            for index in 0..<60 {
                if index.isMultiple(of: 15) { asked = [] }
                let made = ChordToneQuestion.make(kinds: kinds, asked: asked, using: &generator)
                XCTAssertTrue(kinds.qualities.contains(made.quality))
                XCTAssertTrue(ChordToneQuestion.chords.contains { $0.root == made.root && $0.quality == made.quality })
                XCTAssertEqual(made.frets, ProgressionResolver.shape(root: made.root, quality: made.quality).frets)
                XCTAssertNotNil(made.frets[made.ringed], "the ringed string sounds")
                if asked.contains(made) {
                    let left = everyRing(like: made).filter { !asked.contains($0) }
                    XCTAssertTrue(left.allSatisfy { $0.root == asked.last?.root }, "\(made) again, and never \(left)")
                }
                if let last = asked.last {
                    XCTAssertFalse(last.root == made.root && last.quality == made.quality, "the chord just asked")
                }
                asked.append(made)
                qualities.insert(made.quality)
            }
            XCTAssertEqual(qualities, Set(kinds.qualities), "\(kinds)")
        }
        XCTAssertEqual(ChordKinds.majorAndMinor.qualities, [.major, .minor])
        XCTAssertEqual(ChordKinds.sevenths.qualities, [.dom7, .maj7, .min7])
    }

    /// Each ringed note of the same tone, in every chord of the same kind.
    private func everyRing(like made: ChordToneQuestion) -> [ChordToneQuestion] {
        ChordToneQuestion.chords.filter { $0.quality == made.quality }.flatMap { chord in
            let frets = ProgressionResolver.shape(root: chord.root, quality: chord.quality).frets
            return frets.indices.filter { frets[$0] != nil }.map {
                ChordToneQuestion(root: chord.root, quality: chord.quality, frets: frets, ringed: $0)
            }
        }
        .filter { $0.tone == made.tone }
    }

    /// ADR 0404 D5: a sus chord has a 2nd or a 4th where the 3rd was, and its shape rings one.
    func testTheSuspendedChordsHaveA2ndOrA4thAndNo3rd() {
        XCTAssertEqual(ChordTone.of(.sus2), [.root, .second, .fifth])
        XCTAssertEqual(ChordTone.of(.sus4), [.root, .fourth, .fifth])
        for chord in ChordToneQuestion.chords where ChordKinds.suspended.contains(chord.quality) {
            let frets = ProgressionResolver.shape(root: chord.root, quality: chord.quality).frets
            let question = ChordToneQuestion(root: chord.root, quality: chord.quality, frets: frets,
                                             ringed: frets.firstIndex { $0 != nil } ?? 0)
            XCTAssertEqual(question.tonesInShape, Set(ChordTone.of(chord.quality)), "\(chord): the shape has all three")
            XCTAssertLessThanOrEqual(frets.compactMap { $0 }.max() ?? 0, 5, "\(chord): as low as the others")
        }
        let line = QuizCopy.suspendedLine(root: 9, quality: .sus4, preference: .sharps)
        XCTAssertEqual(line, "Asus4: the 4th stands in for the 3rd, and wants to fall to it.")
        XCTAssertEqual(QuizCopy.suspendedLine(root: 9, quality: .sus2, preference: .sharps),
                       "Asus2: the 2nd stands in for the 3rd, so it's neither major nor minor.")
        XCTAssertNil(QuizCopy.suspendedLine(root: 9, quality: .minor, preference: .sharps))
    }

    /// The kinds are kept as the words an earlier build wrote where it could have written them, and never none.
    func testTheKindsAreKeptAsAnEarlierBuildWroteThemAndNeverNone() throws {
        func read(_ json: String) throws -> ChordKinds {
            try JSONDecoder().decode(ChordKinds.self, from: Data(json.utf8))
        }
        XCTAssertEqual(try read(#""majorAndMinor""#), .majorAndMinor)
        XCTAssertEqual(try read(#""sevenths""#), .sevenths)
        XCTAssertEqual(try read(#""allFive""#), .allFive)
        XCTAssertThrowsError(try read(#""aLaterSet""#))
        XCTAssertThrowsError(try read(#"["aLaterKind"]"#))
        XCTAssertEqual(try read(#"["sus4","aLaterKind","major"]"#).qualities, [.major, .sus4], "in the sheet's order")
        for kinds in Self.kindsToTry {
            let json = try XCTUnwrap(String(bytes: JSONEncoder().encode(kinds), encoding: .utf8))
            XCTAssertEqual(try read(json), kinds)
            let isWord = [.majorAndMinor, .sevenths, .allFive].contains(kinds)
            XCTAssertEqual(json.hasPrefix("["), !isWord, "\(json): an earlier build reads its own words")
        }
        XCTAssertNil(ChordKinds([]))
        XCTAssertNil(ChordKinds([.fifth]), "no puzzle asks about a power chord")
        XCTAssertNil(try XCTUnwrap(ChordKinds([.sus2])).flipping(.sus2), "never none")
        XCTAssertEqual(ChordKinds.sevenths.flipping(.major)?.qualities, [.major, .dom7, .maj7, .min7])
        XCTAssertEqual(ChordKinds.sevenths.flipping(.maj7)?.qualities, [.dom7, .min7])
    }

    func testTheRingedNotesToneIsTheAnswer() {
        let third = ChordToneQuestion(root: 0, quality: .major, frets: openC, ringed: 3)
        XCTAssertEqual(third.ringedSpot, NeckSpot(string: 3, fret: 2))
        XCTAssertEqual(third.tone, .third, "E3 in open C")
        XCTAssertEqual(third.choices, [.root, .third, .fifth])
        XCTAssertTrue(third.isRight(.third))
        XCTAssertFalse(third.isRight(.fifth))
        XCTAssertEqual(ChordToneQuestion(root: 0, quality: .major, frets: openC, ringed: 2).tone, .fifth)
        XCTAssertEqual(ChordToneQuestion(root: 0, quality: .major, frets: openC, ringed: 1).tone, .root)
        let openA7: [Int?] = [0, 2, 0, 2, 0, nil]
        let seventh = ChordToneQuestion(root: 9, quality: .dom7, frets: openA7, ringed: 2)
        XCTAssertEqual(seventh.tone, .flatSeventh, "the open G in A7")
        XCTAssertEqual(seventh.choices, [.root, .third, .fifth, .flatSeventh])
        XCTAssertEqual(ChordTone.of(.minor), [.root, .flatThird, .fifth])
        XCTAssertEqual(ChordTone.of(.min7), [.root, .flatThird, .fifth, .flatSeventh])
        XCTAssertEqual(ChordTone.of(.maj7), [.root, .third, .fifth, .seventh])
        XCTAssertEqual(ChordTone(semitonesAboveRoot: -1), .seventh)
        XCTAssertEqual(ChordTone(semitonesAboveRoot: 15), .flatThird)
        XCTAssertEqual(ChordTone(semitonesAboveRoot: 14), .second)
        XCTAssertNil(ChordTone(semitonesAboveRoot: 8), "a ♯5th is none of them")
    }

    func testHearItPlaysTheChordThenTheNoteAndByEarThatIsTheQuestion() {
        let third = ChordToneQuestion(root: 0, quality: .major, frets: openC, ringed: 3)
        XCTAssertEqual(third.sound, QuizSound.chordThenNote(openC, NeckSpot(string: 3, fret: 2)))
        XCTAssertEqual(QuizQuestion.chordTones(third).sound, third.sound)
        XCTAssertEqual(QuizQuestion.chordTonesByEar(third).sound, third.sound)
        XCTAssertEqual(QuizQuestion.chordTonesByEar(third).quiz, .chordTonesByEar)
        XCTAssertNotEqual(QuizQuestion.chordTones(third), .chordTonesByEar(third), "one question, two quizzes")
        XCTAssertTrue(Quiz.chordTonesByEar.playsWhenAsked)
        XCTAssertFalse(Quiz.chordTones.playsWhenAsked)
    }

    /// Tomisin, on the phone (2026-12-19): the tiles under an answer play, so the other tones can be heard. The
    /// answer's tile plays what *Hear it* plays; another plays the chord, then the highest string sounding its
    /// tone; a tone the shape leaves out has no place on the neck and plays nothing.
    func testEachToneTilePlaysTheChordThenThatToneOnTheHighestStringThatSoundsIt() {
        let third = ChordToneQuestion(root: 0, quality: .major, frets: openC, ringed: 3)
        XCTAssertEqual(third.choices, [.root, .third, .fifth])
        XCTAssertEqual(third.sound(of: .third), third.sound, "the answer's tile, the ringed E on the D string")
        XCTAssertEqual(third.sound(of: .root), QuizSound.chordThenNote(openC, NeckSpot(string: 1, fret: 1)),
                       "C on the B string, above the A string's")
        XCTAssertEqual(third.sound(of: .fifth), QuizSound.chordThenNote(openC, NeckSpot(string: 2, fret: 0)),
                       "the open G")
        let topE = ChordToneQuestion(root: 0, quality: .major, frets: openC, ringed: 0)
        XCTAssertEqual(topE.sound(of: .third), topE.sound, "ringed on the high e, it plays the high e")
        for (index, tone) in third.choices.enumerated() {
            XCTAssertEqual(QuizQuestion.chordTones(third).tileSound(index), third.sound(of: tone), "\(tone)")
            XCTAssertEqual(QuizQuestion.chordTonesByEar(third).tileSound(index), third.sound(of: tone), "\(tone)")
        }
        XCTAssertNil(QuizQuestion.chordTones(third).tileSound(3), "no fourth tile")
        XCTAssertNil(QuizQuestion.chordTones(third).tileSound(-1))
    }

    func testEveryTileOfEveryChordPlaysItsOwnToneAndOnlyTonesInTheShapePlay() throws {
        var leftOut = 0
        for chord in ChordToneQuestion.chords {
            let frets = ProgressionResolver.shape(root: chord.root, quality: chord.quality).frets
            let ringed = try XCTUnwrap(frets.indices.first { frets[$0] != nil })
            let question = ChordToneQuestion(root: chord.root, quality: chord.quality, frets: frets, ringed: ringed)
            for tone in question.choices {
                let name = "\(chord.root) \(chord.quality) \(tone)"
                guard question.tonesInShape.contains(tone) else {
                    XCTAssertNil(question.sound(of: tone), name)
                    leftOut += 1
                    continue
                }
                let phrase = try XCTUnwrap(question.sound(of: tone), name)
                let last = try XCTUnwrap(phrase.picks.last, name)
                let midi = try XCTUnwrap(GuitarPhrase.midi(last.spot), name)
                XCTAssertEqual(ChordTone(semitonesAboveRoot: midi - chord.root), tone, name)
                XCTAssertEqual(last.time, QuizSound.noteAfterChord, accuracy: 1e-9, name)
                XCTAssertEqual(Array(phrase.picks.dropLast()), GuitarPhrase.shape(frets).picks,
                               "the chord first, \(name)")
            }
        }
        XCTAssertGreaterThan(leftOut, 0, "no shape leaves a tone out, so the faded tile's silence went unchecked")
    }
}
