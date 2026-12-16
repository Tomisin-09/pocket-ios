import XCTest
@testable import Pocket

/// Two chords in a bar (ADR 0372): where a split starts in each meter, splitting, joining and moving it,
/// what the bar says, the key and the summary, a preset's comparison, the old shape still reading, and the
/// playing view's chord card counting by beats.
final class LoopBarTests: XCTestCase {

    private let aMajor = LoopChord(letter: 5)
    private let eMajor = LoopChord(letter: 2)
    private let cMajor = LoopChord(letter: 0)

    /// A | E split on beat 3, then C.
    private var split: ChordLoop {
        ChordLoop(bars: [LoopBar(aMajor, split: LoopSplit(beat: 2, chord: eMajor)), LoopBar(cMajor)], key: 9,
                  rhythm: .onOne)
    }

    // MARK: - Where a split starts (D2)

    func testASplitStartsHalfwayRoundedUp() {
        let beats = [2, 3, 4, 5, 6, 7].map { LoopBar.splitBeat(beatsPerBar: $0) + 1 }
        XCTAssertEqual(beats, [2, 3, 3, 4, 4, 5], "beat 2 in 2/4, 3 in 3/4 and 4/4, 4 in 5/4 and 6/8, 5 in 7/8")
    }

    func testTheSecondChordPlaysFromItsBeatAndNotInABarTooShort() {
        let bar = LoopBar(aMajor, split: LoopSplit(beat: 3, chord: eMajor))
        XCTAssertEqual((0..<4).map { bar.chord(atBeat: $0) }, [aMajor, aMajor, aMajor, eMajor])
        XCTAssertEqual((0..<3).map { bar.chord(atBeat: $0) }, [aMajor, aMajor, aMajor], "3/4 never reaches beat 4")
    }

    // MARK: - The picker's edits (D3)

    func testSplitCopiesTheFirstChordAndJoinTakesTheSecondAway() {
        var loop = ChordLoop(chords: [aMajor, cMajor], key: 9, rhythm: .onOne)
        loop.split(bar: 0, beatsPerBar: 4)
        XCTAssertEqual(loop.bars[0].split, LoopSplit(beat: 2, chord: aMajor))
        loop.setChord(eMajor, atBar: 0, part: 1)
        XCTAssertEqual(loop.bars[0].name, "A | E")
        XCTAssertEqual(loop.bars[0].spoken, "A, then E from beat 3")
        loop.split(bar: 0, beatsPerBar: 3)
        XCTAssertEqual(loop.bars[0].split?.chord, eMajor, "a split bar isn't split again")
        loop.join(bar: 0)
        XCTAssertEqual(loop.bars[0], LoopBar(aMajor))
        loop.setChord(eMajor, atBar: 0, part: 1)
        XCTAssertEqual(loop.bars[0], LoopBar(aMajor), "a whole bar has no second chord to set")
    }

    func testTheSecondChordMovesBetweenBeatTwoAndTheLast() {
        var loop = split
        loop.setSplitBeat(9, atBar: 0, beatsPerBar: 4)
        XCTAssertEqual(loop.bars[0].split?.beat, 3, "beat 4 at the latest")
        loop.setSplitBeat(0, atBar: 0, beatsPerBar: 4)
        XCTAssertEqual(loop.bars[0].split?.beat, 1, "beat 2 at the soonest")
    }

    func testClearJoinsAndANewBarCopiesTheSplit() {
        var loop = split
        loop.setBarCount(1)
        loop.setBarCount(2)
        XCTAssertEqual(loop.bars[1], loop.bars[0], "the new bar repeats the last, split and all")
        loop.clear()
        XCTAssertEqual(loop.bars, [LoopBar(), LoopBar()])
        XCTAssertFalse(loop.hasChords)
    }

    func testAnEmptyHalfStillCountsAsChords() {
        let loop = ChordLoop(bars: [LoopBar(nil, split: LoopSplit(beat: 2, chord: eMajor))], key: 9, rhythm: .onOne)
        XCTAssertTrue(loop.hasChords)
        XCTAssertEqual(loop.bars[0].name, "– | E")
    }

    // MARK: - Key, the tile and presets (D7)

    func testKeyMovesBothChordsAndTheTileNamesThemInOrder() {
        var loop = split
        XCTAssertEqual(loop.chordsSummary, "A–E–C")
        loop.setKey(11)
        XCTAssertEqual(loop.bars.map(\.name), ["B | F♯", "D"])
        XCTAssertEqual(loop.steps.count, 3)
    }

    func testAPresetComparesTheSplitsBeat() {
        var later = split
        later.setSplitBeat(3, atBar: 0, beatsPerBar: 4)
        XCTAssertFalse(split.holdsTheSameBars(as: later), "the second chord comes in on another beat")
        var joined = split
        joined.join(bar: 0)
        XCTAssertFalse(split.holdsTheSameBars(as: joined))
        var moved = split
        moved.setKey(2)
        XCTAssertTrue(split.holdsTheSameBars(as: moved), "the same bars in another key")
    }

    // MARK: - Kept as an app setting (D8)

    func testASplitBarIsWrittenAndReadBack() throws {
        let data = try JSONEncoder().encode(split)
        XCTAssertEqual(try JSONDecoder().decode(ChordLoop.self, from: data).bars, split.bars)
    }

    func testBarsSavedAsOneChordStillRead() throws {
        let json = #"{"bars":[{"letter":5,"accidental":0,"quality":"major"},null],"key":9}"#
        let loop = try JSONDecoder().decode(ChordLoop.self, from: Data(json.utf8))
        XCTAssertEqual(loop.bars, [LoopBar(aMajor), LoopBar()])
    }

    // MARK: - The chord card counts by beats (D5)

    func testTheCardsNowAndNextChangeAtTheSecondChord() {
        let start = ChordCard(playing: split, bar: 0, beatInBar: 0, beatsPerBar: 4)
        XCTAssertEqual([start.now, start.next], ["A", "E"])
        XCTAssertEqual(start.beatsToNext, 2)
        XCTAssertEqual(start.strip.map(\.chord), ["A | E", "C"])

        let half = ChordCard(playing: split, bar: 0, beatInBar: 2, beatsPerBar: 4)
        XCTAssertEqual([half.now, half.next], ["E", "C"])
        XCTAssertEqual(half.beatsToNext, 2)

        let round = ChordCard(playing: split, bar: 1, beatInBar: 1, beatsPerBar: 4)
        XCTAssertEqual([round.now, round.next], ["C", "A"])
        XCTAssertEqual(round.beatsToNext, 3, "round the loop to bar 1")
    }
}
