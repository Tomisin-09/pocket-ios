import XCTest
@testable import Pocket

/// How the keys voice a chord (ADR 0358 D3): the 23 types' notes, the right hand's notes for each, and
/// the voice-leading, pinned to what the examples Tomisin chose from played.
final class KeysVoicingTests: XCTestCase {

    // MARK: - The note table

    /// Every type's notes, read as pitch classes, agree with the app's chord namer wherever it names
    /// the same chord: two tables written apart, checked against each other.
    func testChordTonesAgreeWithTheChordNamer() {
        var compared = 0
        for quality in ChordGrip.Quality.allCases {
            let suffix = quality.nameSuffix
            guard let named = ChordQuality.catalog.first(where: { $0.suffix == suffix }) else { continue }
            let classes = Set(quality.chordTones.map { $0 % 12 })
            if quality == .dom13 {
                // The namer spells a 13 as a guitar plays it, without its fifth and ninth (ADR 0329).
                XCTAssertTrue(named.intervals.isSubset(of: classes), "\(quality)")
            } else {
                XCTAssertEqual(classes, named.intervals, "\(quality) (\(suffix))")
            }
            compared += 1
        }
        XCTAssertGreaterThanOrEqual(compared, 15, "too few types compared for this to mean anything")
    }

    func testEveryTypeHasItsRootFirstAndNoRepeatedNote() {
        for quality in ChordGrip.Quality.allCases {
            let tones = quality.chordTones
            XCTAssertEqual(tones.first, 0, "\(quality)")
            XCTAssertEqual(Set(tones.map { $0 % 12 }).count, tones.count, "\(quality)")
        }
        XCTAssertEqual(ChordGrip.Quality.dom7alt.chordTones, [0, 4, 8, 10, 15], "altered 7 is ♯5 ♯9")
    }

    // MARK: - The right hand

    func testSmallChordsPlayEveryNoteAndLargerOnesLeaveTheRootToTheLeftHand() {
        XCTAssertEqual(KeysVoicing.upperClasses(root: 0, quality: .major), [0, 4, 7])
        XCTAssertEqual(KeysVoicing.upperClasses(root: 0, quality: .fifth), [0, 7])
        XCTAssertEqual(KeysVoicing.upperClasses(root: 0, quality: .dom7), [4, 7, 10])
        XCTAssertEqual(KeysVoicing.upperClasses(root: 0, quality: .dom7alt), [3, 4, 8, 10])
    }

    func testNinthsAndThirteenthsDropTheirFifth() {
        XCTAssertEqual(KeysVoicing.upperClasses(root: 0, quality: .dom9), [2, 4, 10])
        XCTAssertEqual(KeysVoicing.upperClasses(root: 0, quality: .min9), [2, 3, 10])
        XCTAssertEqual(KeysVoicing.upperClasses(root: 0, quality: .dom13), [2, 4, 9, 10])
        XCTAssertEqual(KeysVoicing.upperClasses(root: 0, quality: .dom7flat9), [1, 4, 7, 10], "a 7♭9 keeps it")
        XCTAssertEqual(KeysVoicing.upperClasses(root: 2, quality: .dom9), [4, 6, 0], "rising from the root")
    }

    func testNoChordPlaysMoreThanFourNotesAboveItsRoot() {
        for quality in ChordGrip.Quality.allCases {
            XCTAssertLessThanOrEqual(KeysVoicing.upperClasses(root: 5, quality: quality).count, 4, "\(quality)")
        }
    }

    func testTheRootSitsBetweenC2AndB2() {
        XCTAssertEqual(KeysVoicing.bass(root: 0), 36)
        XCTAssertEqual(KeysVoicing.bass(root: 11), 47)
        XCTAssertEqual(KeysVoicing.bass(root: -3), 45)
    }

    func testEveryVoicingIsCloseWithItsLowestNoteBetweenG3AndG4() {
        for quality in ChordGrip.Quality.allCases {
            for root in 0..<12 {
                let notes = KeysVoicing.upper(root: root, quality: quality, after: nil)
                guard let low = notes.first, let high = notes.last else { return XCTFail("\(quality)") }
                XCTAssertTrue((55...67).contains(low), "\(quality) on \(root): \(notes)")
                XCTAssertLessThan(high - low, 12, "close position, inside an octave")
                XCTAssertEqual(notes, notes.sorted())
            }
        }
    }

    // MARK: - Voice-leading, as the examples played it

    /// The right hands `scripts/render-chord-examples.py` (in the session's scratchpad) played, for three
    /// progressions, root first: the app plays the same notes.
    func testTheExamplesVoicingsComeOutNoteForNote() {
        XCTAssertEqual(play([(2, .min7), (7, .dom7), (0, .maj7)]),
                       [[38, 60, 65, 69], [43, 62, 65, 71], [36, 64, 67, 71]])
        XCTAssertEqual(play([(7, .major), (2, .major), (4, .minor), (0, .major)]),
                       [[43, 59, 62, 67], [38, 57, 62, 66], [40, 59, 64, 67], [36, 60, 64, 67]])
        XCTAssertEqual(play([(9, .major), (4, .major), (6, .minor), (2, .major)]),
                       [[45, 61, 64, 69], [40, 59, 64, 68], [42, 61, 66, 69], [38, 62, 66, 69]])
    }

    func testTheSameChordAgainKeepsItsVoicing() {
        let first = KeysVoicing.upper(root: 9, quality: .dom7, after: nil)
        XCTAssertEqual(KeysVoicing.upper(root: 9, quality: .dom7, after: first), first)
    }

    private func play(_ chords: [(Int, ChordGrip.Quality)]) -> [[Int]] {
        var previous: [Int]?
        return chords.map { root, quality in
            let voiced = KeysVoicing.notes(root: root, quality: quality, after: previous)
            previous = voiced.upper
            return [voiced.bass] + voiced.upper
        }
    }
}
