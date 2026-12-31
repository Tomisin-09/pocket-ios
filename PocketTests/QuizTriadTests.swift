import XCTest
@testable import Pocket

/// Triads (ADR 0378 D2): a major or minor triad on three strings, and which inversion it is. The shapes are
/// the triad drills' (ADR 0313), on the top three string sets.
final class QuizTriadTests: XCTestCase {

    func testTriadsAreCloseShapesOnTheTopThreeStringSetsWithinThreeFrets() throws {
        var generator = SeededGenerator(seed: 7)
        let sets = TriadStrings.allCases.map(\.strings)
        let asks: [TriadKinds: Set<Bool>] = [.majorAndMinor: [false, true], .majorOnly: [false], .minorOnly: [true]]
        for kinds in TriadKinds.allCases {
            var minors = Set<Bool>(), inversions = Set<TriadQuestion.Inversion>(), stringSets = Set<[Int]>()
            for _ in 0..<400 {
                let made = TriadQuestion.make(kinds: kinds, asked: [], using: &generator)
                let strings = made.notes.map(\.string), frets = made.notes.map(\.fret)
                XCTAssertTrue(sets.contains(strings), "low string to high, on one of the three sets: \(strings)")
                XCTAssertTrue(frets.allSatisfy(QuizNeck.frets.contains))
                XCTAssertLessThanOrEqual((frets.max() ?? 0) - (frets.min() ?? 0), TriadQuestion.span)
                let pitches = try made.notes.map { try XCTUnwrap(QuizNeck.guitar.midi($0)) }
                XCTAssertEqual(pitches, pitches.sorted(), "rising")
                XCTAssertLessThan((pitches.last ?? 0) - (pitches.first ?? 0), 12, "inside one octave")
                XCTAssertEqual(Set(made.tones), [.root, made.isMinor ? .flatThird : .third, .fifth])
                minors.insert(made.isMinor)
                inversions.insert(made.inversion)
                stringSets.insert(strings)
            }
            XCTAssertEqual(minors, asks[kinds], "\(kinds)")
            XCTAssertEqual(inversions, Set(TriadQuestion.Inversion.allCases))
            XCTAssertEqual(stringSets, Set(sets))
        }
    }

    func testATriadsInversionIsTheToneInItsBass() {
        let first = TriadQuestion(root: 0, isMinor: false, notes: [NeckSpot(string: 3, fret: 2),
                                                                   NeckSpot(string: 2, fret: 0),
                                                                   NeckSpot(string: 1, fret: 1)])
        XCTAssertEqual(first.tones, [.third, .fifth, .root], "C major as E, G and C")
        XCTAssertEqual(first.inversion, .first)
        XCTAssertTrue(first.isRight(.first))
        XCTAssertFalse(first.isRight(.root))
        let minor = TriadQuestion(root: 9, isMinor: true, notes: [NeckSpot(string: 2, fret: 2),
                                                                  NeckSpot(string: 1, fret: 1),
                                                                  NeckSpot(string: 0, fret: 0)])
        XCTAssertEqual(minor.tones, [.root, .flatThird, .fifth], "A minor as A, C and E")
        XCTAssertEqual(minor.inversion, .root)
        let second = TriadQuestion(root: 7, isMinor: false, notes: [NeckSpot(string: 4, fret: 5),
                                                                    NeckSpot(string: 3, fret: 5),
                                                                    NeckSpot(string: 2, fret: 4)])
        XCTAssertEqual(second.tones, [.fifth, .root, .third], "G major as D, G and B")
        XCTAssertEqual(second.inversion, .second)
        XCTAssertEqual(second.choices, [.root, .first, .second])
    }

    func testItAsksATriadTheRoundHasntAskedWhileItCan() {
        var generator = SeededGenerator(seed: 8)
        var asked: [TriadQuestion] = []
        for _ in 0..<40 {
            let made = TriadQuestion.make(kinds: .majorAndMinor, asked: asked, using: &generator)
            XCTAssertFalse(asked.contains(made))
            asked.append(made)
        }
    }

    /// With no other triad to be found it asks one it always has, and that keeps to the kinds set as well. Dice that only
    /// ever fall one way make the same triad every time, so the question after the first has to be that one.
    func testTheTriadItFallsBackOnIsOfAKindSet() {
        struct StuckDice: RandomNumberGenerator {
            mutating func next() -> UInt64 { 0x5555_5555_5555_5555 }
        }
        for instrument in [Instrument.guitar, .bass] {
            for kinds in TriadKinds.allCases {
                var dice = StuckDice()
                let first = TriadQuestion.make(kinds: kinds, on: instrument, asked: [], using: &dice)
                let next = TriadQuestion.make(kinds: kinds, on: instrument, asked: [first], using: &dice)
                XCTAssertFalse(next.isTheSameTriad(as: first), "\(kinds)")
                XCTAssertTrue(next.isIn(kinds, asks: .name, strings: .all), "\(kinds)")
                XCTAssertEqual(next.root, 0, "a C")
                XCTAssertEqual(next.tones, [.root, next.isMinor ? .flatThird : .third, .fifth], "\(kinds)")
            }
        }
    }

    func testHearItPlaysTheNotesOneAtATimeThenTogether() {
        let notes = [NeckSpot(string: 2, fret: 5), NeckSpot(string: 1, fret: 5), NeckSpot(string: 0, fret: 3)]
        let triad = TriadQuestion(root: 0, isMinor: false, notes: notes)
        XCTAssertEqual(triad.sound, QuizSound.arpeggioThenChord(notes))
        XCTAssertEqual(triad.sound.picks.map(\.spot), notes + notes)
    }

    /// The tiles under an answer play (2026-12-19), low to high as they show: the three together, then that note.
    func testEachTilePlaysTheTriadThenItsNote() throws {
        let notes = [NeckSpot(string: 2, fret: 5), NeckSpot(string: 1, fret: 5), NeckSpot(string: 0, fret: 3)]
        let triad = TriadQuestion(root: 0, isMinor: false, notes: notes)
        let shape: [Int?] = [3, 5, 5, nil, nil, nil]
        for (index, note) in notes.enumerated() {
            let phrase = try XCTUnwrap(triad.sound(ofNote: index))
            XCTAssertEqual(phrase, QuizSound.chordThenNote(shape, note), "tile \(index)")
            XCTAssertEqual(QuizQuestion.triads(triad).tileSound(index), phrase)
        }
        XCTAssertNil(triad.sound(ofNote: 3), "three tiles")
        XCTAssertNil(QuizQuestion.triads(triad).tileSound(-1))
        let bass = TriadQuestion(root: 0, isMinor: false, notes: notes, instrument: .bass)
        let onGuitar = notes.map { NeckSpot(string: $0.string + 2, fret: $0.fret) }
        XCTAssertEqual(bass.sound(ofNote: 0), QuizSound.chordThenNote(onGuitar, onGuitar[0]),
                       "a bass's notes play on the guitar's strings, as Hear it plays them (D12)")
    }

    func testOnlyTheQuizzesWithTilesHaveTileSounds() {
        let note = NameTheNoteQuestion(spot: NeckSpot(string: 5, fret: 3), options: .openPosition)
        XCTAssertNil(QuizQuestion.nameTheNote(note).tileSound(0))
    }
}
