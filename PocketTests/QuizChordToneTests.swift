import XCTest
@testable import Pocket

/// Chord tones and Chord tones by ear (ADR 0378 D2): a chord's shape with one note ringed, and which tone of
/// the chord it is. The shapes are the band's (ADR 0362 D3), as a progression plays them.
final class QuizChordToneTests: XCTestCase {

    /// Open C, high e first: x32010.
    private let openC: [Int?] = [0, 1, 0, 2, 3, nil]

    func testTheChordsAreTheMockupsTwentySixAndEveryRingedNoteIsOneOfTheAnswers() throws {
        let chords = ChordToneQuestion.chords
        XCTAssertEqual(chords.count, 26)
        XCTAssertEqual(Set(chords.map { "\($0.root) \($0.quality.rawValue)" }).count, 26, "none twice")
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

    func testItAsksTheKindsPickedNeverTheChordJustAskedNorARingedNoteTheRoundHasAsked() {
        var generator = SeededGenerator(seed: 11)
        for kinds in ChordKinds.allCases {
            var asked: [ChordToneQuestion] = []
            var qualities = Set<ChordGrip.Quality>()
            for index in 0..<60 {
                if index.isMultiple(of: 15) { asked = [] }
                let made = ChordToneQuestion.make(kinds: kinds, asked: asked, using: &generator)
                XCTAssertTrue(kinds.qualities.contains(made.quality))
                XCTAssertTrue(ChordToneQuestion.chords.contains { $0.root == made.root && $0.quality == made.quality })
                XCTAssertEqual(made.frets, ProgressionResolver.shape(root: made.root, quality: made.quality).frets)
                XCTAssertNotNil(made.frets[made.ringed], "the ringed string sounds")
                XCTAssertFalse(asked.contains(made), "asked again in the round")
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
        XCTAssertNil(ChordTone(semitonesAboveRoot: 2), "a 9th is none of them")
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
