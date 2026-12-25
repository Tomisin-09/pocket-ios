import XCTest
@testable import Pocket

/// Which chord? (ADR 0379 D5): a chord heard and which kind it is, its shape the band's, played as the puzzle
/// is set to play it, with the mockup's timings.
final class QuizWhichChordTests: XCTestCase {

    private func question(_ root: Int, _ quality: ChordGrip.Quality, kinds: ChordKinds = .allFive,
                          plays: ChordPlays = .both) -> WhichChordQuestion {
        WhichChordQuestion(root: root, quality: quality,
                           frets: ProgressionResolver.shape(root: root, quality: quality).frets,
                           kinds: kinds, plays: plays)
    }

    private func pitchClasses(_ phrase: GuitarPhrase) -> Set<Int> {
        Set(phrase.picks.compactMap { GuitarPhrase.midi($0.spot).map { $0 % 12 } })
    }

    func testItAsksTheKindsPickedNeverTheChordJustAskedAndEachBeforeARepeat() {
        var generator = SeededGenerator(seed: 61)
        for kinds in QuizChordToneTests.kindsToTry {
            let pool = ChordToneQuestion.chords.filter { kinds.qualities.contains($0.quality) }
            var asked: [WhichChordQuestion] = []
            for _ in 0..<(pool.count + 10) {
                let made = WhichChordQuestion.make(kinds: kinds, plays: .picked, asked: asked, using: &generator)
                XCTAssertTrue(kinds.qualities.contains(made.quality), "\(kinds): \(made.quality)")
                XCTAssertEqual(made.choices, kinds.qualities)
                XCTAssertEqual(made.plays, .picked)
                XCTAssertEqual(made.frets, ProgressionResolver.shape(root: made.root, quality: made.quality).frets)
                if let last = asked.last {
                    XCTAssertFalse(last.root == made.root && last.quality == made.quality, "not the one just asked")
                }
                asked.append(made)
            }
            let first = asked.prefix(pool.count).map { "\($0.root) \($0.quality)" }
            XCTAssertEqual(Set(first).count, pool.count, "\(kinds): every chord once before one comes again")
        }
    }

    func testTheAnswerIsTheKindAndTheShapeSoundsItsTones() {
        for chord in ChordToneQuestion.chords {
            let asked = question(chord.root, chord.quality, kinds: .all)
            XCTAssertTrue(asked.isRight(chord.quality))
            XCTAssertEqual(asked.choices.filter(asked.isRight), [chord.quality])
            let tones = Set(asked.tones.map { (chord.root + $0.semitones) % 12 })
            XCTAssertTrue(pitchClasses(asked.sound).isSubset(of: tones), "\(chord): only its own notes")
            XCTAssertTrue(asked.tonesInShape.isSubset(of: Set(asked.tones)))
            XCTAssertTrue(asked.tonesInShape.contains(.root))
        }
    }

    /// Strummed is the shape; picked is each string a pick gap apart, low to high; both strums after the picks.
    func testItPlaysAsSetWithTheMockupsTimings() throws {
        XCTAssertEqual(QuizSound.pickGap, 0.26)
        XCTAssertEqual(QuizSound.strumAfterPicks, 0.35)
        let aMinor = question(9, .minor, plays: .strummed)
        XCTAssertEqual(aMinor.sound, .shape(aMinor.frets))
        let sounding = aMinor.frets.indices.reversed().filter { aMinor.frets[$0] != nil }
        let picked = question(9, .minor, plays: .picked).sound
        XCTAssertEqual(picked.picks.map(\.spot.string), sounding, "low string first")
        XCTAssertEqual(picked.picks.map(\.time), sounding.indices.map { Double($0) * 0.26 })
        let both = question(9, .minor, plays: .both).sound
        let strumStarts = Double(sounding.count) * 0.26 + 0.35
        XCTAssertEqual(both.picks.prefix(sounding.count).map(\.time), picked.picks.map(\.time))
        let strum = both.picks.dropFirst(sounding.count)
        XCTAssertEqual(strum.count, sounding.count)
        XCTAssertEqual(try XCTUnwrap(strum.first).time, strumStarts, accuracy: 0.0001)
    }

    func testAKindsChipPlaysThatKindOnTheSameRootTheSameWay() {
        let aMinor = question(9, .minor, plays: .picked)
        XCTAssertEqual(aMinor.sound(of: .minor), aMinor.sound)
        XCTAssertEqual(pitchClasses(aMinor.sound(of: .major)), [9, 1, 4], "A major")
        XCTAssertEqual(pitchClasses(aMinor.sound(of: .dom7)).sorted(), [1, 4, 7, 9], "A7")
        let aMajor = ProgressionResolver.shape(root: 9, quality: .major).frets
        XCTAssertEqual(aMinor.sound(of: .major), QuizSound.chord(aMajor, plays: .picked))
    }

    func testAToneTilePlaysTheChordThenTheHighestStringWithThatTone() throws {
        let cMajor = question(0, .major)
        let third = try XCTUnwrap(cMajor.sound(of: .third))
        let note = try XCTUnwrap(third.picks.last)
        XCTAssertEqual(GuitarPhrase.midi(note.spot).map { $0 % 12 }, 4, "E")
        let withTheThird = cMajor.frets.indices.filter { cMajor.tone(onString: $0) == .third }
        XCTAssertEqual(withTheThird, [0, 3], "C's open shape: the high e open and the D string's 2nd fret")
        XCTAssertEqual(note.spot.string, withTheThird.min(), "the highest of them")
        XCTAssertEqual(note.time, QuizSound.noteAfterChord, accuracy: 0.0001)
        XCTAssertNil(question(9, .dom7).sound(of: .seventh), "a tone the chord doesn't have")
    }

    func testAQuestionIsKeptAndReadBackAsItWasAndAnUnknownKindIsAnError() throws {
        let kept = [QuizQuestion.whichChord(question(4, .min7, kinds: .sevenths, plays: .strummed)),
                    .whichChord(question(2, .major, kinds: .majorAndMinor, plays: .both))]
        let read = try JSONDecoder().decode([QuizQuestion].self, from: JSONEncoder().encode(kept))
        XCTAssertEqual(read, kept)
        XCTAssertEqual(read.map(\.sound), kept.map(\.sound))
        let json = try XCTUnwrap(String(bytes: try JSONEncoder().encode(question(9, .minor)), encoding: .utf8))
        XCTAssertTrue(json.contains(#""quality":"\#(ChordGrip.Quality.minor.rawValue)""#), json)
        let later = json.replacingOccurrences(of: #""quality":"\#(ChordGrip.Quality.minor.rawValue)""#,
                                              with: #""quality":"aLaterKind""#)
        XCTAssertThrowsError(try JSONDecoder().decode(WhichChordQuestion.self, from: Data(later.utf8)))
    }
}
