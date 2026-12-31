import XCTest
@testable import Pocket

/// What the guides of Triads and Stay in position tell the player is true (ADR 0418 D6, ADR 0434 D5), each fact held against
/// every shape and every question it's said of. Triads' other facts are in `QuizGuideFactsTests`.
final class QuizGuideTriadFactsTests: XCTestCase {
    private typealias Stay = StayInPositionQuestion

    /// The chords the puzzle asks for, by their distance from the key's I and their notes.
    private let major: [String: (root: Int, intervals: [Int])] =
        ["I": (0, [0, 4, 7]), "ii": (2, [0, 3, 7]), "iii": (4, [0, 3, 7]), "IV": (5, [0, 4, 7]), "V": (7, [0, 4, 7]),
         "vi": (9, [0, 3, 7])]

    private func notes(_ chord: (root: Int, intervals: [Int])) -> Set<Int> {
        Set(chord.intervals.map { (chord.root + $0) % 12 })
    }

    /// The note at a spot, past the 12th fret too, where the puzzles' neck stops.
    private func pitchClass(_ spot: NeckSpot) -> Int { (QuizNeck.guitar.openMidi[spot.string] + spot.fret) % 12 }

    private func spots(_ shape: TriadShape) -> [NeckSpot] {
        zip(shape.strings, shape.frets).map { NeckSpot(string: $0, fret: $1) }
    }

    /// Everything that's true of three strings is true of a bass's, which are the guitar's A, D and G.
    func testTheWordsAreTheSameOnABass() {
        XCTAssertEqual(QuizGuide.of(.stayInPosition, on: .bass), QuizGuide.of(.stayInPosition))
        XCTAssertEqual(TriadStrings.on(.bass), [.adg])
    }

    // MARK: - Triads: finding one

    func testTheOtherTwoNotesAreWithinThreeFretsOfTheRoot() {
        for instrument in [Instrument.guitar, .bass] {
            says(["Put the root on the string its inversion has it on. "
                    + "The other two notes are within three frets of it"], .triads, on: instrument)
        }
        var seen = 0
        for set in TriadStrings.allCases {
            for root in 0..<12 {
                for minor in [false, true] {
                    for inversion in TriadQuestion.Inversion.allCases {
                        let rootAt = inversion == .root ? 0 : inversion == .first ? 2 : 1
                        for place in TriadQuestion.places(root: root, isMinor: minor, inversion: inversion, on: set,
                                                          neck: .guitar) {
                            XCTAssertEqual(pitchClass(place[rootAt]), root)
                            XCTAssertTrue(place.allSatisfy { abs($0.fret - place[rootAt].fret) <= 3 }, "\(place)")
                            seen += 1
                        }
                    }
                }
            }
        }
        XCTAssertEqual(seen, 206, "216 triads, 12 with nowhere to go and 2 in two places")
    }

    // MARK: - Stay in position

    func testTheNextStringUpHasTheChordsNextNote() {
        says(["The next string up has the next one: root, 3rd, 5th, then the root again",
              "On three strings a chord has three shapes, one for each inversion, one after another up the neck"],
             .stayInPosition)
        for set in TriadStrings.allCases {
            for (name, chord) in major {
                let shapes = TriadShapes.all(root: chord.root, intervals: chord.intervals, on: set, maxFret: 24)
                for shape in shapes {
                    let tones = spots(shape).compactMap { spot in
                        chord.intervals.firstIndex(of: (pitchClass(spot) - chord.root + 12) % 12)
                    }
                    XCTAssertEqual(tones, (0..<3).map { (tones[0] + $0) % 3 }, "\(name) on \(set): \(shape.frets)")
                }
                XCTAssertEqual(Set(shapes.map { shape in shape.frets.map { $0 - shape.frets[0] } }).count, 3)
                for (lower, higher) in zip(shapes, shapes.dropFirst()) {
                    XCTAssertEqual(higher.inversion, (lower.inversion + 1) % 3, "\(name) on \(set)")
                }
            }
        }
    }

    func testTheISharesNotesWithTheOthers() throws {
        says(["The I shares one note with the IV and one with the V, and two with the vi"], .stayInPosition)
        let shared = try ["IV", "V", "vi"].map {
            try notes(XCTUnwrap(major["I"])).intersection(notes(XCTUnwrap(major[$0]))).count
        }
        XCTAssertEqual(shared, [1, 1, 2])
    }

    /// Every change from one chord to the next that the puzzle can ask for: each common progression, in every key it fits, in every
    /// spot on every set of strings.
    private var changes: [(from: [NeckSpot], next: [NeckSpot])] {
        var changes: [(from: [NeckSpot], next: [NeckSpot])] = []
        for set in TriadStrings.allCases {
            for lowest in Stay.spots(on: set) {
                for (_, steps) in Stay.common {
                    for tonic in 0..<12 {
                        let question = Stay(steps: steps, tonic: tonic, isMinor: steps.readsAsMinor, strings: set,
                                            lowest: lowest)
                        let shapes = steps.indices.compactMap { question.places(of: $0).first }
                        guard shapes.count == steps.count else { continue }
                        changes += zip(shapes, shapes.dropFirst()).map { (from: $0, next: $1) }
                    }
                }
            }
        }
        return changes
    }

    /// "Usually": more than four times in five.
    func testAStringsNextNoteIsUsuallyWithinTwoFrets() {
        says(["On each string, the next note is usually there or within two frets"], .stayInPosition)
        let moves = changes.flatMap { zip($0.from, $0.next).map { abs($0.fret - $1.fret) } }
        XCTAssertGreaterThan(moves.count, 12_000)
        XCTAssertGreaterThan(Double(moves.filter { $0 <= 2 }.count) / Double(moves.count), 0.8)
        XCTAssertEqual(moves.max(), 4, "a string never moves further than the spot is wide")
    }

    /// Inside a spot, where the hand is, and not up and down the whole neck: a shape that would keep a shared note can be out of
    /// reach there. So a shared note stays "often" and the rest go a fret or two "usually", each more than four times in five.
    func testSharedNotesOftenStayAndTheOthersUsuallyMoveAFretOrTwo() {
        says(["notes two chords share can often stay where they are, "
                + "and the others usually have only a fret or two to go"], .stayInPosition)
        var shared: [Int] = [], others: [Int] = []
        for (from, next) in changes {
            let kept = Set(next.map(pitchClass))
            for (spot, there) in zip(from, next) {
                let move = abs(spot.fret - there.fret)
                if kept.contains(pitchClass(spot)) { shared.append(move) } else { others.append(move) }
            }
        }
        let stay = Double(shared.filter { $0 == 0 }.count) / Double(shared.count)
        let near = Double(others.filter { $0 <= 2 }.count) / Double(others.count)
        for (share, name) in [(stay, "a shared note staying"), (near, "another within two frets")] {
            XCTAssertGreaterThan(share, 0.8, name)
            XCTAssertLessThan(share, 1, "\(name) isn't always so")
        }
    }

    /// A note of the chord that no shape in the spot uses is heard and left unmarked, and the shape that is there has other notes.
    func testARightNoteWithNoMarkIsInNoShapeThere() {
        says(["It's in the chord, but not in a shape you can finish here. Look for the chord's other notes"],
             .stayInPosition)
        // I, V, vi and IV in C, on the G, B and high E strings from the open strings: its G has a B at the 4th fret and none below.
        let question = Stay(steps: [Numeral.one, .five, .six, .four].map(\.step), tonic: 0, isMinor: false,
                            strings: .gbe, lowest: 0)
        var hunt = StayHunt(question)
        for spot in question.places(of: 0)[0] { _ = hunt.tap(spot) }
        let openG = NeckSpot(string: 2, fret: 0)
        XCTAssertTrue(question.isInTheChord(openG, of: 1))
        XCTAssertEqual(hunt.tap(openG), .heard)
        XCTAssertFalse(question.places(of: 1).joined().contains(openG))
        XCTAssertFalse(hunt.hasStruck)
    }

    // MARK: - What it shows

    /// I, V, vi and IV in C: on a guitar's G, B and high E from the 3rd fret, and on a bass's A, D and G.
    func testItsProgressionIsOneThePuzzleAsksAndItsCaptionsSayWhatMoves() {
        func reads(_ caption: QuizCopy.Caption) -> [String] {
            [caption.title, caption.line.replacingOccurrences(of: QuizCopy.tie, with: " ")]
        }
        let guitar = QuizGuideShapes.position(on: .guitar), bass = QuizGuideShapes.position(on: .bass)
        for shown in [guitar, bass] {
            XCTAssertTrue(shown.isIn(.common, keys: .common, strings: shown.strings, from: Stay.firstSpot))
            XCTAssertEqual(shown.steps.numerals, "I – V – vi – IV")
            XCTAssertEqual(shown.sound.picks.isEmpty, false)
        }
        XCTAssertEqual((0..<4).map { guitar.places(of: $0)[0].map(\.fret) },
                       [[5, 5, 3], [4, 3, 3], [5, 5, 5], [5, 6, 5]])
        XCTAssertEqual((0..<4).map { bass.places(of: $0)[0].map(\.fret) },
                       [[7, 5, 5], [5, 5, 4], [7, 7, 5], [8, 7, 5]])
        XCTAssertEqual((0..<4).map { reads(QuizCopy.caption(guitar, place: $0, preference: .sharps)) }, [
            ["C, root position", "Where the hand starts."],
            ["G, 1st inversion", "From C, one note stays and two move, by up to 2 frets."],
            ["Am, 1st inversion", "From G, every note moves, by up to 2 frets."],
            ["F, 2nd inversion", "From Am, two notes stay and one moves 1 fret."]
        ])
        XCTAssertEqual((0..<4).map { reads(QuizCopy.caption(bass, place: $0, preference: .sharps)) }, [
            ["C, 1st inversion", "Where the hand starts."],
            ["G, 2nd inversion", "From C, one note stays and two move, by up to 2 frets."],
            ["Am, 2nd inversion", "From G, every note moves, by up to 2 frets."],
            ["F, root position", "From Am, two notes stay and one moves 1 fret."]
        ])
    }
}
