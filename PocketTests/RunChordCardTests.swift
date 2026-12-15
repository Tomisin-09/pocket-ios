import XCTest
@testable import Pocket

/// The run screen's chord card (ADR 0369 D5): each chord's numeral read against the loop's key, minor when
/// the loop starts on the tonic's minor; the bar heard; what VoiceOver reads; and the card before the chords
/// come in. The counting itself is `ChordCard`'s, tested in `ChordCardTests`.
final class RunChordCardTests: XCTestCase {

    private let aMinor = LoopChord(letter: 5, quality: .minor)
    private let dMinor = LoopChord(letter: 1, quality: .minor)
    private let eMinor = LoopChord(letter: 2, quality: .minor)
    private let cMajor = LoopChord(letter: 0)
    private let gMajor = LoopChord(letter: 4)
    private let fMajor = LoopChord(letter: 3)

    /// The mockup's loop: A Minor Pentatonic's own, Am–Dm–Am–Em.
    private var pentatonic: ChordLoop {
        ChordLoop(chords: [aMinor, dMinor, aMinor, eMinor], key: 9, rhythm: .twoFeel)
    }

    // MARK: - The numerals

    /// The mockup's frame: bar 2, Dm **iv**, next Am **i** in 3.
    func testAMinorLoopReadsInItsMinorKey() {
        let card = RunChordCard(playing: pentatonic, bar: 1, beatInBar: 1, beatsPerBar: 4)
        XCTAssertEqual(card.key, .aMinor)
        XCTAssertEqual(card.nowLabel, "Bar 2 of 4")
        XCTAssertEqual(card.card.now, "Dm")
        XCTAssertEqual(card.nowNumeral?.numeral, "iv")
        XCTAssertEqual(card.nowNumeral?.degree, 4, "the colour comes from the degree")
        XCTAssertEqual(card.nowNumeral?.isKeysOwn, true)
        XCTAssertEqual(card.card.next, "Am")
        XCTAssertEqual(card.nextNumeral?.numeral, "i")
        XCTAssertEqual(card.nextNumeral?.degree, 1)
        XCTAssertEqual(card.card.nextLabel, "Next · in 3")
        XCTAssertEqual(card.spoken, "Bar 2 of 4, chord now Dm, iv, next Am, i, in 3 beats")
    }

    func testAMajorLoopReadsInItsMajorKey() {
        let pop = ChordLoop(chords: [cMajor, gMajor, aMinor, fMajor], key: 0, rhythm: .twoFeel)
        let card = RunChordCard(playing: pop, bar: 1, beatInBar: 0, beatsPerBar: 4)
        XCTAssertEqual(card.key, .cMajor)
        XCTAssertEqual(card.nowNumeral?.numeral, "V")
        XCTAssertEqual(card.nowNumeral?.degree, 5)
        XCTAssertEqual(card.nextNumeral?.numeral, "vi")
        XCTAssertEqual(card.nextNumeral?.degree, 6)
    }

    /// A seventh keeps its seventh: A7 in the blues in A is **I7**.
    func testASeventhCarriesItsSeventh() {
        let blues = ChordLoop(chords: [LoopChord(letter: 5, quality: .dom7), LoopChord(letter: 1, quality: .dom7)],
                              key: 9, rhythm: .twoFeel)
        let card = RunChordCard(playing: blues, bar: 0, beatInBar: 0, beatsPerBar: 4)
        XCTAssertEqual(card.key, .aMajor)
        XCTAssertEqual(card.nowNumeral?.numeral, "I7")
        XCTAssertEqual(card.nextNumeral?.numeral, "IV7")
    }

    /// A root in the key with another kind is outlined; one outside the key has no degree, so it's silver.
    func testChordsOffTheKeyReadAsTheyDoOnTheNeck() {
        let loop = ChordLoop(chords: [cMajor, LoopChord(letter: 1), LoopChord(letter: 6, accidental: -1)],
                             key: 0, rhythm: .twoFeel)
        let second = RunChordCard(playing: loop, bar: 1, beatInBar: 0, beatsPerBar: 4)
        XCTAssertEqual(second.nowNumeral?.numeral, "II")
        XCTAssertEqual(second.nowNumeral?.isOutlined, true, "D major isn't C major's own ii")
        XCTAssertEqual(second.nextNumeral?.numeral, "♭VII")
        XCTAssertNil(second.nextNumeral?.degree, "B♭ is outside C major")
    }

    /// The loop moved into a drill's key reads in that key, not the one it was written in.
    func testTheKeyIsTheLoopsAsPlayed() {
        var moved = pentatonic
        moved.setKey(11)
        let card = RunChordCard(playing: moved, bar: 1, beatInBar: 0, beatsPerBar: 4)
        XCTAssertEqual(card.key, .bMinor)
        XCTAssertEqual(card.card.now, "Em")
        XCTAssertEqual(card.nowNumeral?.numeral, "iv")
    }

    /// A split bar's second chord is next, read like any other (ADR 0372).
    func testASplitBarsSecondChordIsNext() {
        let bars = [LoopBar(aMinor), LoopBar(dMinor, split: LoopSplit(beat: 2, chord: eMinor))]
        let loop = ChordLoop(bars: bars, key: 9, rhythm: .twoFeel)
        let card = RunChordCard(playing: loop, bar: 1, beatInBar: 0, beatsPerBar: 4)
        XCTAssertEqual(card.card.next, "Em")
        XCTAssertEqual(card.nextNumeral?.numeral, "v")
        XCTAssertEqual(card.card.beatsToNext, 2)
    }

    // MARK: - What it says

    func testOneChordIsTheOnlyChord() {
        let held = ChordLoop(chords: [aMinor], key: 9, rhythm: .twoFeel)
        let card = RunChordCard(playing: held, bar: 0, beatInBar: 2, beatsPerBar: 4)
        XCTAssertEqual(card.spoken, "Bar 1 of 1, chord now Am, i, the only chord")
    }

    func testAnEmptyBarHasNoNumeral() {
        let breaks = ChordLoop(chords: [cMajor, nil, gMajor], key: 0, rhythm: .twoFeel)
        let card = RunChordCard(playing: breaks, bar: 1, beatInBar: 0, beatsPerBar: 4)
        XCTAssertNil(card.card.now)
        XCTAssertNil(card.nowNumeral)
        XCTAssertEqual(card.spoken, "Bar 2 of 3, chord now no chord, next G, V, in 4 beats")
    }

    func testTheBarHeardIsKeptInsideTheLoop() {
        XCTAssertEqual(RunChordCard(playing: pentatonic, bar: 9, beatInBar: 0, beatsPerBar: 4).nowLabel,
                       "Bar 4 of 4")
        XCTAssertEqual(RunChordCard(playing: pentatonic, bar: -1, beatInBar: 0, beatsPerBar: 4).nowLabel,
                       "Bar 1 of 4")
    }

    // MARK: - Before the chords come in

    func testBeforeTheChordsComeInNowIsADashAndNextIsBarOne() {
        let card = RunChordCard(waitingFor: pentatonic, beatsToEntry: 4)
        XCTAssertEqual(card.nowLabel, "Now")
        XCTAssertNil(card.card.now)
        XCTAssertNil(card.nowNumeral)
        XCTAssertEqual(card.card.next, "Am")
        XCTAssertEqual(card.nextNumeral?.numeral, "i")
        XCTAssertEqual(card.card.nextLabel, "Next · in 4")
        XCTAssertEqual(card.spoken, "Chords start in 4 beats, with Am, i")
        XCTAssertEqual(RunChordCard(waitingFor: pentatonic, beatsToEntry: nil).spoken, "Chords start with Am, i")
    }

    func testAnEmptyFirstBarIsSaid() {
        let breaks = ChordLoop(chords: [nil, gMajor], key: 0, rhythm: .twoFeel)
        XCTAssertEqual(RunChordCard(waitingFor: breaks, beatsToEntry: 1).spoken, "Chords start in 1 beat, bar 1 empty")
    }
}
