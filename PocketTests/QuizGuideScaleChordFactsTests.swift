import XCTest
@testable import Pocket

/// The facts in Chords in the scale's guide (ADR 0436 D6), each held for every chord in every shape the puzzle can ask about, on
/// a guitar and on a bass, as `QuizGuideFactsTests` holds the rest.
final class QuizGuideScaleChordFactsTests: XCTestCase {
    private typealias Question = ChordInScaleQuestion

    private let instruments: [Instrument] = [.guitar, .bass]
    private let all = NumberSet.allSix.numerals

    private func every(on instrument: Instrument) -> [Question] {
        Question.places(.allFive, on: instrument)
            .map { Question($0, asksFor: .chord, numbers: .allSix, instrument: instrument) }
    }

    /// What a note is in the scale: 1 for the root, up to 7.
    private func number(_ spot: NeckSpot, _ asked: Question) -> Int? {
        asked.shape.degree(of: spot, on: asked.neck)?.number
    }

    func testAChordIsEveryOtherNoteFromItsOwnNumber() throws {
        for instrument in instruments {
            says(["Start on the chord's own number and skip one each time"], .chordsInTheScale, on: instrument)
            let tips = QuizGuide.of(.chordsInTheScale, on: instrument).tips
            let rows = try XCTUnwrap(tips.first { !$0.table.isEmpty }).table
            XCTAssertEqual(rows.map(\.name), ["I", "ii", "iii", "IV", "V", "vi"])
            XCTAssertEqual(rows.map(\.value), ["root, 3rd and 5th", "2nd, 4th and 6th", "3rd, 5th and 7th",
                                               "4th, 6th and root", "5th, 7th and 2nd", "6th, root and 3rd"])
            for asked in every(on: instrument) {
                let own = try XCTUnwrap(all.firstIndex(of: asked.numeral))
                XCTAssertEqual(asked.degrees.map(\.number), [0, 2, 4].map { (own + $0) % 7 + 1 })
                XCTAssertEqual(Set(asked.chord.compactMap { number($0, asked) }), Set(asked.degrees.map(\.number)))
            }
        }
    }

    /// A square is on the lit strings whatever's asked. Counting up from any of them comes to the chord's own note, the one
    /// that's an answer, and counting down does where the strings run out first.
    func testCountingFromTheSquareFindsTheChordsOwnNote() throws {
        for instrument in instruments {
            says(["The square is 1. Count up the scale from it to the chord's number",
                  "If you run out of strings, count down instead",
                  "The other two notes are on the other two strings, one on each"], .chordsInTheScale, on: instrument)
            for asked in every(on: instrument) {
                let neck = asked.neck, lit = Set(asked.strings.strings(on: neck))
                let own = try XCTUnwrap(asked.chord.first { asked.tone(of: $0) == .root })
                let wanted = number(own, asked)
                XCTAssertEqual(wanted, try XCTUnwrap(all.firstIndex(of: asked.numeral)) + 1)
                // Low to high, these strings have the scale with none left out, so counting along them counts the numbers.
                let along = asked.notes.filter { lit.contains($0.string) }
                    .sorted { (neck.midi($0) ?? 0) < (neck.midi($1) ?? 0) }
                let numbers = along.compactMap { number($0, asked) }
                for (lower, higher) in zip(numbers, numbers.dropFirst()) {
                    XCTAssertEqual(higher, lower % 7 + 1, "\(asked.place)")
                }
                let squares = numbers.indices.filter { numbers[$0] == 1 }
                XCTAssertFalse(squares.isEmpty, "\(asked.place)")
                for square in squares {
                    let above = along[square...].first { number($0, asked) == wanted }
                    let below = along[...square].last { number($0, asked) == wanted }
                    XCTAssertEqual(above ?? below, own, "\(asked.place)")
                }
                XCTAssertEqual(Set(asked.chord.map(\.string)), lit)
            }
        }
    }

    /// A note of the chord that's only heard is one the chord has on another of the lit strings.
    func testARightNoteWithNoMarkIsOnAnotherOfTheStrings() {
        for instrument in instruments {
            says(["The chord has that note on another of the three strings"], .chordsInTheScale, on: instrument)
            var heard = 0
            for asked in every(on: instrument) {
                for string in asked.strings.strings(on: asked.neck) {
                    for tap in asked.frets.map({ NeckSpot(string: string, fret: $0) })
                    where asked.look(at: tap, found: []) == .heard {
                        heard += 1
                        let own = asked.chord.first { asked.tone(of: $0) == asked.tone(of: tap) }
                        XCTAssertNotNil(own, "\(asked.place)")
                        XCTAssertNotEqual(own?.string, string, "\(asked.place)")
                    }
                }
            }
            XCTAssertEqual(heard, instrument == .bass ? 109 : 318)
        }
    }

    func testARingedSquareIsTheOneTheFourOrTheSix() {
        for instrument in instruments {
            says(["Look at the squares. If one's ringed, the chord is the I, the IV or the vi. If none is, it's "
                  + "the ii, the iii or the V"], .chordsInTheScale, on: instrument)
            for asked in every(on: instrument) {
                XCTAssertEqual(asked.chord.contains { number($0, asked) == 1 },
                               [.one, .four, .six].contains(asked.numeral), "\(asked.place)")
            }
        }
    }

    func testEachStringHasTwoOrThreeOfTheScaleAndOneIsTheChords() {
        for instrument in instruments {
            says(["Every string has two or three notes of it, one or two frets apart. The chord has one of them, "
                  + "so there's one or two left on each"], .chordsInTheScale, on: instrument)
            var left: Set<Int> = []
            for asked in every(on: instrument) {
                for string in asked.strings.strings(on: asked.neck) {
                    let frets = asked.notes.filter { $0.string == string }.map(\.fret).sorted()
                    XCTAssertTrue([2, 3].contains(frets.count), "\(asked.place)")
                    for (lower, higher) in zip(frets, frets.dropFirst()) {
                        XCTAssertTrue([1, 2].contains(higher - lower), "\(asked.place)")
                    }
                    XCTAssertEqual(asked.chord.filter { $0.string == string }.count, 1)
                    left.insert(asked.missing.filter { $0.string == string }.count)
                }
            }
            XCTAssertEqual(left, [1, 2])
        }
    }

    func testThreeAreMajorAndThreeMinorAndAllOfThemAreInEveryShape() {
        for instrument in instruments {
            says(["three of its chords come out major, the I, IV and V, and three minor, the ii, iii and vi",
                  "The seventh is diminished, and this puzzle leaves it out",
                  "A key's own chords use nothing but its scale", "without leaving the shape"], .chordsInTheScale,
                 on: instrument)
            XCTAssertEqual(all.filter { $0.step.quality.triadIntervals == [0, 4, 7] }, [.one, .four, .five])
            XCTAssertEqual(all.filter { $0.step.quality.triadIntervals == [0, 3, 7] }, [.two, .three, .six])
            let neck = QuizNeck.of(instrument)
            for shape in ScaleShape.drawable(.major, .allFive, on: neck) {
                let there = Set(shape.notes(on: neck).compactMap { shape.degree(of: $0, on: neck)?.number })
                for numeral in all {
                    let chord = Question.degrees(of: numeral).map(\.number)
                    XCTAssertTrue(there.isSuperset(of: chord), "\(shape) \(numeral)")
                }
            }
        }
        // "The scale's steps aren't all the same size", which is what makes the difference.
        let notes = GuitarScale.major.intervals
        XCTAssertEqual(Set(zip(notes, notes.dropFirst() + [12]).map { $1 - $0 }), [1, 2])
        // Every other note from each of the seven: the seventh's is the one that's neither major nor minor.
        let stacks = notes.indices.map { own in [0, 2, 4].map { (notes[(own + $0) % 7] - notes[own] + 12) % 12 } }
        XCTAssertEqual(stacks, [[0, 4, 7], [0, 3, 7], [0, 3, 7], [0, 4, 7], [0, 4, 7], [0, 3, 7], [0, 3, 6]])
        XCTAssertEqual(all.map(\.semitones), Array(notes.dropLast()), "it asks about the first six")
    }

    /// All six chords of A major in one shape on one set of strings, so only the ring moves.
    func testItShowsAllSixInOneShape() {
        XCTAssertEqual(QuizGuide.of(.chordsInTheScale).heading, "See all six")
        for instrument in instruments {
            let shown = QuizGuideShapes.chordsInTheScale(on: instrument)
            XCTAssertEqual(shown.map(\.numeral), all, "\(instrument)")
            XCTAssertEqual(Set(shown.map(\.key)), [9])
            XCTAssertEqual(Set(shown.map(\.position)).count, 1)
            XCTAssertEqual(Set(shown.map(\.strings)).count, 1)
            XCTAssertTrue(shown.allSatisfy { $0.instrument == instrument && $0.chord.count == 3 })
            XCTAssertEqual(shown.map { QuizCopy.caption($0, preference: .sharps).title },
                           ["The I, A", "The ii, Bm", "The iii, C♯m", "The IV, D", "The V, E", "The vi, F♯m"])
        }
        XCTAssertEqual(QuizGuideShapes.chordsInTheScale(on: .guitar).first?.position,
                       ScaleShape.mostCommon(.major, root: 9).position)
        let four = QuizGuideShapes.chordsInTheScale(on: .guitar)[3]
        XCTAssertEqual(QuizCopy.caption(four, preference: .sharps).line,
                       "D is D, F♯ and A: the 4th, 6th and root of A\(QuizCopy.tie)major.")
    }
}
