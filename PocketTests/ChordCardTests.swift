import XCTest
@testable import Pocket

/// What the chord card says (ADR 0363 D2): Now, Next and the beats until it through held chords, empty bars,
/// a loop of one chord and the loop going round; the strip filling; the line and its dots; and the card
/// before the chords come in.
final class ChordCardTests: XCTestCase {

    private let aSeven = LoopChord(letter: 5, quality: .dom7)
    private let dSeven = LoopChord(letter: 1, quality: .dom7)
    private let eSeven = LoopChord(letter: 2, quality: .dom7)
    private let cMajor = LoopChord(letter: 0)
    private let gMajor = LoopChord(letter: 4)

    private func loop(_ bars: [LoopChord?]) -> ChordLoop { ChordLoop(chords: bars, key: 9, rhythm: .twoFeel) }

    /// The built-in 12-bar blues in A, one chord a bar.
    private var blues: ChordLoop {
        loop([aSeven, aSeven, aSeven, aSeven, dSeven, dSeven, aSeven, aSeven, eSeven, dSeven, aSeven, eSeven])
    }

    // MARK: - Next and its count

    /// The frame's own case: the start of D7's two bars.
    func testNextIsTheNextChangeCountedInBeats() {
        let card = ChordCard(playing: blues, bar: 4, beatInBar: 0, beatsPerBar: 4)
        XCTAssertEqual(card.now, "D7")
        XCTAssertEqual(card.next, "A7")
        XCTAssertEqual(card.beatsToNext, 8, "D7 is held two bars")
        XCTAssertEqual(card.nextLabel, "Next · in 8")
        XCTAssertEqual(card.spoken, "Chord now D7, next A7 in 8 beats, line 2 of 3")
    }

    func testAHeldChordIsCountedThroughToTheChange() {
        XCTAssertEqual(ChordCard(playing: blues, bar: 0, beatInBar: 2, beatsPerBar: 4).beatsToNext, 14)
        XCTAssertEqual(ChordCard(playing: blues, bar: 5, beatInBar: 3, beatsPerBar: 4).beatsToNext, 1)
        XCTAssertEqual(ChordCard(playing: blues, bar: 5, beatInBar: 3, beatsPerBar: 4).spoken,
                       "Chord now D7, next A7 in 1 beat, line 2 of 3")
    }

    func testTheLoopGoesRoundToFindNext() {
        let last = ChordCard(playing: blues, bar: 11, beatInBar: 1, beatsPerBar: 4)
        XCTAssertEqual(last.next, "A7")
        XCTAssertEqual(last.beatsToNext, 3)
        let held = ChordCard(playing: loop([aSeven, eSeven, aSeven]), bar: 2, beatInBar: 0, beatsPerBar: 4)
        XCTAssertEqual(held.next, "E7", "A7 at the end and A7 at the start are one chord held")
        XCTAssertEqual(held.beatsToNext, 8)
    }

    /// An empty bar is a dash, counted down to like any chord, and said as *no chord*.
    func testAnEmptyBarIsADashCountedDownToLikeAnyChord() {
        let breaks = loop([cMajor, nil, nil, gMajor])
        let before = ChordCard(playing: breaks, bar: 0, beatInBar: 0, beatsPerBar: 4)
        XCTAssertNil(before.next)
        XCTAssertEqual(before.beatsToNext, 4)
        XCTAssertEqual(before.spoken, "Chord now C, next no chord in 4 beats")
        let inside = ChordCard(playing: breaks, bar: 1, beatInBar: 0, beatsPerBar: 4)
        XCTAssertNil(inside.now)
        XCTAssertEqual(inside.next, "G")
        XCTAssertEqual(inside.beatsToNext, 8, "the empty bars are held like a chord")
        XCTAssertEqual(inside.strip.map(\.chord), ["C", nil, nil, "G"])
    }

    func testALoopThatNeverChangesChordShowsNextWithNoCount() {
        for chords in [loop([aSeven]), loop([aSeven, aSeven, aSeven, aSeven, aSeven])] {
            let card = ChordCard(playing: chords, bar: 0, beatInBar: 1, beatsPerBar: 4)
            XCTAssertEqual(card.now, "A7")
            XCTAssertEqual(card.next, "A7")
            XCTAssertNil(card.beatsToNext)
            XCTAssertEqual(card.nextLabel, "Next")
            XCTAssertEqual(card.spoken, "Chord now A7, the only chord")
        }
        XCTAssertEqual(ChordCard(playing: loop([nil, nil]), bar: 1, beatInBar: 0, beatsPerBar: 4).spoken, "No chords")
    }

    // MARK: - The strip and the line

    func testTheStripIsTheLineBeingPlayedFillingBeatByBeat() {
        let card = ChordCard(playing: blues, bar: 5, beatInBar: 1, beatsPerBar: 4)
        XCTAssertEqual(card.strip.map(\.chord), ["D7", "D7", "A7", "A7"])
        XCTAssertEqual(card.strip.map(\.isNow), [false, true, false, false])
        XCTAssertEqual(card.strip.map(\.filled), [1, 0.5, 0, 0], "bar 5 played; bar 6 half heard")
        XCTAssertEqual(card.line, 1)
        let short = ChordCard(playing: loop([aSeven, aSeven, aSeven, aSeven, aSeven, dSeven]), bar: 5, beatInBar: 3,
                              beatsPerBar: 4)
        XCTAssertEqual(short.strip.map(\.chord), ["A7", "D7"], "the last line has the bars left")
        XCTAssertEqual(short.strip.map(\.filled), [1, 1])
    }

    /// A dot a line up to eight lines; past that, the words alone; and no line at all for four bars or fewer.
    func testTheLineHasADotALineUpToEight() {
        func card(bars: Int) -> ChordCard {
            ChordCard(playing: loop(Array(repeating: aSeven, count: bars - 1) + [dSeven]), bar: 0, beatInBar: 0,
                      beatsPerBar: 4)
        }
        XCTAssertFalse(card(bars: 4).namesLine)
        XCTAssertEqual(card(bars: 4).spoken, "Chord now A7, next D7 in 12 beats", "one line goes unsaid")
        XCTAssertTrue(card(bars: 5).namesLine)
        XCTAssertEqual(card(bars: 5).lines, 2)
        XCTAssertTrue(card(bars: 32).showsLineDots)
        XCTAssertEqual(card(bars: 32).lines, 8)
        XCTAssertFalse(card(bars: 33).showsLineDots, "nine lines: the words alone")
        XCTAssertTrue(card(bars: 33).namesLine)
        XCTAssertEqual(card(bars: 36).lines, 9)
    }

    // MARK: - Before the chords come in

    func testBeforeTheChordsComeInNowIsADashAndNextCountsDownToBarOne() {
        let card = ChordCard(waitingFor: blues, beatsToEntry: 3)
        XCTAssertNil(card.now)
        XCTAssertEqual(card.next, "A7")
        XCTAssertEqual(card.nextLabel, "Next · in 3")
        XCTAssertEqual(card.strip.map(\.chord), ["A7", "A7", "A7", "A7"])
        XCTAssertEqual(card.strip.map(\.filled), [0, 0, 0, 0])
        XCTAssertFalse(card.strip.contains(where: \.isNow))
        XCTAssertEqual(card.line, 0)
        XCTAssertEqual(card.spoken, "Chords start in 3 beats, with A7")
        XCTAssertEqual(ChordCard(waitingFor: loop([nil, aSeven]), beatsToEntry: nil).spoken, "Chords start bar 1 empty")
    }

    func testTheBeatsToEntryAreACountInsOrToTheNextDownbeat() {
        XCTAssertEqual(ChordCard.beatsToEntry(countdown: 7, beatInBar: 1, beatsPerBar: 4), 7,
                       "a count-in's, waited out")
        XCTAssertEqual(ChordCard.beatsToEntry(countdown: nil, beatInBar: 1, beatsPerBar: 4), 3)
        XCTAssertEqual(ChordCard.beatsToEntry(countdown: nil, beatInBar: 0, beatsPerBar: 3), 3)
        XCTAssertNil(ChordCard.beatsToEntry(countdown: nil, beatInBar: -1, beatsPerBar: 4), "nothing heard yet")
    }
}
