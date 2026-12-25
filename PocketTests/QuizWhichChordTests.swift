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

    /// Every kind starts on the same low note (below), and the very same chord is never asked twice running, so the root
    /// just heard would say this is another kind.
    func testItAsksTheKindsPickedNeverOnTheRootJustHeardAndEachOfAKindBeforeARepeat() {
        var generator = SeededGenerator(seed: 61)
        for kinds in QuizChordToneTests.kindsToTry {
            var asked: [WhichChordQuestion] = []
            for _ in 0..<120 {
                let made = WhichChordQuestion.make(kinds: kinds, plays: .picked, asked: asked, using: &generator)
                let ofItsKind = ChordToneQuestion.chords.filter { $0.quality == made.quality }.map(\.root)
                let had = Set(asked.filter { $0.quality == made.quality }.map(\.root))
                XCTAssertTrue(ofItsKind.contains(made.root), "\(made.root) \(made.quality) isn't one of the chords")
                if had.contains(made.root) {
                    let left = Set(ofItsKind).subtracting(had)
                    XCTAssertTrue(left.isSubset(of: asked.suffix(1).map(\.root)), "\(made) again before \(left)")
                }
                XCTAssertTrue(kinds.qualities.contains(made.quality), "\(kinds): \(made.quality)")
                XCTAssertEqual(made.choices, kinds.qualities)
                XCTAssertEqual(made.plays, .picked)
                XCTAssertEqual(made.frets, ProgressionResolver.shape(root: made.root, quality: made.quality).frets)
                XCTAssertNotEqual(made.root, asked.last?.root)
                asked.append(made)
            }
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

    /// Any two kinds on a root start on the same low note, so it's never how low a chord is that tells them apart. The
    /// band's one sus2 shape sat an octave up from E to G.
    func testEveryKindOnARootIsAsLowAsTheOthers() throws {
        for root in 0...11 {
            guard ChordToneQuestion.chords.contains(where: { $0.root == root }) else { continue }
            let lowest = try ChordKinds.asked.map { kind in
                let asked = question(root, .major, kinds: .all, plays: .strummed)
                let phrase = asked.sound(of: kind)
                let tones = Set(ChordTone.of(kind).map { (root + $0.semitones) % 12 })
                XCTAssertTrue(pitchClasses(phrase).isSubset(of: tones), "\(kind) on \(root): only its own notes")
                XCTAssertTrue(phrase.picks.allSatisfy { QuizNeck.frets.contains($0.spot.fret) })
                return try XCTUnwrap(phrase.picks.compactMap { GuitarPhrase.midi($0.spot) }.min())
            }
            XCTAssertEqual(Set(lowest).count, 1, "\(root): \(lowest)")
            XCTAssertEqual(lowest.first.map { $0 % 12 }, root)
        }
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
