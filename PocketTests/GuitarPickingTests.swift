import XCTest
@testable import Pocket

/// The guitar's picking hand (ADR 0431 D2): which string each stroke plays on the shapes the guitar holds, how loud, and what
/// it stops. Strings count from the high e, 0, to the low E, 5. Pure.
final class GuitarPickingTests: XCTestCase {

    private let openG = GuitarStrumming.strings(root: 7, quality: .major)
    private let openC = GuitarStrumming.strings(root: 0, quality: .major)
    private let openD = GuitarStrumming.strings(root: 2, quality: .major)
    private let picked: [ChordStroke] = [.bass, .fifth, .alternate, .middle, .note(0), .note(1), .note(2)]

    private func strings(_ shape: [Int?], _ stroke: ChordStroke) -> [Int] {
        GuitarStrumming.crossed(shape, by: stroke).map(\.string)
    }

    func testTheChordWithoutItsBassAndItsTopThree() {
        let upper = GuitarStrumming.crossed(openG, by: .upper)
        XCTAssertEqual(upper.map(\.string), [4, 3, 2, 1, 0], "all but the lowest, low to high")
        XCTAssertEqual(upper[1].delay, 0.008, accuracy: 1e-12)
        let pluck = GuitarStrumming.crossed(openG, by: .pluck)
        XCTAssertEqual(pluck.map(\.string), [2, 1, 0])
        XCTAssertEqual(pluck[2].delay, 0.004, accuracy: 1e-12, "together, as fingers are")
    }

    /// The bass, its answer on the next string, and the top three one at a time.
    func testOneStringAtATime() {
        XCTAssertEqual(picked.map { strings(openG, $0) }, [[5], [4], [4], [3], [2], [1], [0]])
        XCTAssertEqual(picked.map { strings(openC, $0) }, [[4], [3], [4], [3], [2], [1], [0]],
                       "from the A string Travis's thumb comes back to the bass")
        XCTAssertEqual(picked.map { strings(openD, $0) }, [[3], [2], [3], [2], [2], [1], [0]])
    }

    /// Every chord the bars can hold has a string for every stroke, whatever its shape: a power chord has two or three. Only
    /// a shape's own notes are played, and the first is its root.
    func testEveryShapeHasAStringForEveryStroke() {
        for quality in ChordGrip.Quality.allCases {
            for root in 0..<12 {
                let shape = GuitarStrumming.strings(root: root, quality: quality)
                for stroke in picked + [.upper, .pluck] {
                    let crossed = GuitarStrumming.crossed(shape, by: stroke)
                    XCTAssertFalse(crossed.isEmpty, "\(root) \(quality) \(stroke)")
                    XCTAssertTrue(crossed.allSatisfy { shape[$0.string] == $0.midi }, "\(root) \(quality) \(stroke)")
                }
                let bass = GuitarStrumming.crossed(shape, by: .bass).map { $0.midi % 12 }
                XCTAssertEqual(bass, [root], "\(root) \(quality)")
            }
        }
    }

    func testHowLoudEachStrokeIs() {
        XCTAssertEqual(GuitarStrumming.gain(of: .strumDown), 1)
        XCTAssertEqual(GuitarStrumming.gain(of: .upper), 1)
        XCTAssertEqual(Double(GuitarStrumming.gain(of: .strumUp)), 0.501, accuracy: 0.001)
        XCTAssertEqual(Double(GuitarStrumming.gain(of: .pluck)), 1.413, accuracy: 0.001)
        for stroke in picked { XCTAssertEqual(Double(GuitarStrumming.gain(of: stroke)), 1.738, accuracy: 0.001) }
    }

    // MARK: - What a picked string stops

    private func played(_ strikes: [Struck]) -> [ChordSchedule.Note] {
        var hand = GuitarHand(sampleRate: 1_000)
        var notes: [ChordSchedule.Note] = []
        for each in strikes {
            hand.play(each.strike, each.chord, at: each.frame, framesPerBeat: 1_000, notes: &notes)
        }
        return notes
    }

    /// Each string rings over the others until it's picked again, over 25 ms.
    func testPickedStringsRingOverEachOther() {
        let gMajor = LoopChord(letter: 4)
        let notes = played([Struck(0, ChordStrike(0, .bass), gMajor), Struck(500, ChordStrike(0.5, .note(0)), gMajor),
                            Struck(1_000, ChordStrike(1, .note(1)), gMajor),
                            Struck(1_500, ChordStrike(1.5, .note(0)), gMajor)])
        XCTAssertEqual(notes.map(\.voice), [5, 2, 1, 2].map { ChordSchedule.Voice.string($0, hard: false) })
        XCTAssertEqual(notes.map(\.end), [.max, 1_500, .max, .max])
        XCTAssertEqual(notes[1].damp, 25)
    }

    /// A new chord stops the strings it doesn't pick straight away, since the hand has moved off them.
    func testANewChordStopsTheStringsOfTheLast() {
        let notes = played([Struck(0, ChordStrike(0, .strumDown), LoopChord(letter: 4)),
                            Struck(1_000, ChordStrike(0, .bass), LoopChord(letter: 0))])
        XCTAssertEqual(notes.count, 7)
        XCTAssertEqual(Set(notes.dropLast().map(\.end)), [1_000])
        XCTAssertEqual(notes.last?.midi, 48)
    }

    /// A strike with a length ends under the hand, all its strings together.
    func testAStrikeWithALengthEndsUnderTheHand() {
        let notes = played([Struck(0, ChordStrike(0, .upper, for: 0.7), LoopChord(letter: 4))])
        XCTAssertEqual(Set(notes.map(\.end)), [700])
        XCTAssertEqual(Set(notes.map(\.damp)), [60])
        XCTAssertEqual(notes.map(\.start), [0, 8, 16, 24, 32])
    }
}
