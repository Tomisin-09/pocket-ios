import XCTest
@testable import Pocket

/// What each tap on the Groove and Chords pages plays before Start (ADR 0430 D4): for how long, how fast, and which bar
/// of the page is lit while it does.
final class BandPreviewTests: XCTestCase {

    private let four = ClickFeel()

    private func feel(_ beats: Int, _ noteValue: Int) -> ClickFeel {
        ClickFeel(signature: .forStored(beats: beats, noteValue: noteValue, accentBeats: [0]))
    }

    private func chord(_ letter: Int, _ quality: ChordGrip.Quality = .major) -> LoopChord {
        LoopChord(letter: letter, quality: quality)
    }

    /// C, nothing, F, G.
    private var loop: ChordLoop {
        var loop = ChordLoop(chords: [chord(0), chord(1), chord(3), chord(4)], key: 0, rhythm: .push)
        loop.bars[1] = LoopBar()
        return loop
    }

    // MARK: - A groove

    func testAGrooveIsTwoBarsAtItsOwnTempoInTheClicksFeel() {
        var swung = four
        swung.setSubdivision(.eighths)
        swung.setSwing(.medium)
        let rock = BandPreview.groove(.rock, in: swung)
        XCTAssertEqual(rock?.subject, .groove(.rock))
        XCTAssertEqual(rock?.feel, swung, "heard as Start would play it")
        XCTAssertEqual(rock?.bpm, 100)
        XCTAssertEqual(rock?.beats, 8)
        XCTAssertEqual(rock?.endBeat, 8, "nothing after them")
        XCTAssertNil(rock?.chords)
        XCTAssertEqual(rock?.playsFill, false)
    }

    func testAFillIsAskedForAndOnlyWhereThereIsOne() {
        XCTAssertEqual(BandPreview.groove(.rock, fill: true, in: four)?.playsFill, true)
        XCTAssertEqual(BandPreview.groove(DrumGroove.Name("funk"), fill: true, in: four)?.playsFill, false)
    }

    /// The shuffle in four is a third of its eighths; the ballad rests in four, so it's heard in six.
    func testAGrooveIsHeardInTheMeterOrInItsOwn() {
        let shuffle = BandPreview.groove(DrumGroove.Name("shuffle"), in: four)
        XCTAssertEqual(shuffle?.bpm, 120)
        XCTAssertEqual(shuffle?.beats, 8)
        let ballad = BandPreview.groove(DrumGroove.Name("ballad"), in: four)
        XCTAssertEqual(ballad?.feel.signature.name, "6/8")
        XCTAssertEqual(ballad?.bpm, 214)
        XCTAssertEqual(ballad?.beats, 12)
    }

    func testAGrooveFromANewerAppHasNothingToHear() {
        XCTAssertNil(BandPreview.groove(DrumGroove.Name("samba"), in: four))
    }

    // MARK: - Chords

    /// Once through at the player's tempo, then an empty bar's downbeat, which damps the last chord. Push would otherwise
    /// bring the first back in on the last *and*.
    func testTheLoopIsPlayedOnceThrough() throws {
        let heard = try XCTUnwrap(BandPreview.loop(loop, in: four, bpm: 72))
        XCTAssertEqual(heard.bpm, 72)
        XCTAssertEqual(heard.beats, 16)
        XCTAssertEqual(heard.endBeat, 17)
        XCTAssertEqual(heard.chords?.bars, loop.bars + [LoopBar()])
        XCTAssertEqual(heard.chords?.rhythm, .push, "as it's set")
        XCTAssertEqual((0..<5).map { heard.shownBar($0) }, [0, 1, 2, 3, nil])
        XCTAssertNil(heard.groove)
        var empty = loop
        empty.clear()
        XCTAssertNil(BandPreview.loop(empty, in: four, bpm: 72))
    }

    func testARhythmIsHeardOverTheFirstTwoBarsThatHaveAChord() throws {
        let heard = try XCTUnwrap(BandPreview.rhythm(of: loop, in: four, bpm: 90))
        XCTAssertEqual(heard.chords?.bars.map(\.name), ["C", "F", nil])
        XCTAssertEqual((0..<3).map { heard.shownBar($0) }, [0, 2, nil], "the bars of the page they are")
        XCTAssertEqual(heard.beats, 8)

        let one = ChordLoop(chords: [chord(5, .minor)], key: 9, rhythm: .onOne)
        XCTAssertEqual(BandPreview.rhythm(of: one, in: four, bpm: 90)?.chords?.bars.map(\.name), ["Am", "Am", nil])
        var empty = loop
        empty.clear()
        XCTAssertNil(BandPreview.rhythm(of: empty, in: four, bpm: 90))
    }

    /// With a groove it's four bars, on from the first that has a chord and round again, at the groove's own tempo
    /// (ADR 0431 D6). An empty bar on the way stays empty: the drums keep going under it.
    func testARhythmWithItsGrooveIsFourBarsAtTheGroovesTempo() throws {
        let rock = DrumGroove.named(.rock)
        let heard = try XCTUnwrap(BandPreview.rhythm(of: loop, with: rock, in: four))
        XCTAssertEqual(heard.subject, .rhythmWithDrums)
        XCTAssertEqual(heard.groove, .rock)
        XCTAssertEqual(heard.bpm, 100)
        XCTAssertEqual(heard.beats, 16)
        XCTAssertEqual(heard.endBeat, 17)
        XCTAssertFalse(heard.playsFill)
        XCTAssertEqual(heard.chords?.rhythm, .push, "as it's set")
        XCTAssertEqual(heard.chords?.bars.map(\.name), ["C", nil, "F", "G", nil])

        var late = ChordLoop(chords: [nil, chord(3), chord(4)], key: 0, rhythm: .onOne)
        XCTAssertEqual(BandPreview.rhythm(of: late, with: rock, in: four)?.bars, [1, 2, 0, 1])
        late = ChordLoop(chords: [chord(5, .minor)], key: 9, rhythm: .onOne)
        XCTAssertEqual(BandPreview.rhythm(of: late, with: rock, in: four)?.bars, [0, 0, 0, 0])

        XCTAssertNil(BandPreview.rhythm(of: loop, with: .named(DrumGroove.Name("ballad")), in: four), "it rests in 4/4")
        late.clear()
        XCTAssertNil(BandPreview.rhythm(of: late, with: rock, in: four))
    }

    /// Struck once whatever the rhythm, for two seconds or as near as the metronome's tempos come.
    func testABarIsStruckOnceAndRings() throws {
        let heard = try XCTUnwrap(BandPreview.bar(2, of: loop, in: four))
        XCTAssertEqual(heard.subject, .chord)
        XCTAssertEqual(heard.chords?.bars.map(\.name), ["F", nil])
        XCTAssertEqual(heard.chords?.picked, .onOne)
        var strummed = loop
        strummed.sound = .guitar
        XCTAssertEqual(BandPreview.bar(2, of: strummed, in: four)?.chords?.picked, .onOne)
        XCTAssertEqual(heard.shownBar(0), 2)
        XCTAssertEqual(heard.bpm, 120)
        XCTAssertEqual(heard.beats, 4)
        XCTAssertEqual(BandPreview.bar(2, of: loop, in: feel(12, 8))?.bpm, 300, "2.4 seconds: no tempo is faster")
        XCTAssertNil(BandPreview.bar(1, of: loop, in: four), "an empty bar")
        XCTAssertNil(BandPreview.bar(9, of: loop, in: four))
    }

    /// A split bar tapped plays both its chords. The one being picked is heard alone, whichever half it's for.
    func testASplitBarIsBothItsChordsAndAPickIsOne() throws {
        var split = loop
        split.split(bar: 0, beatsPerBar: 4)
        split.setChord(chord(5, .minor), atBar: 0, part: 1)
        XCTAssertEqual(BandPreview.bar(0, of: split, in: four)?.chords?.bars.first, split.bars[0])
        let picked = try XCTUnwrap(BandPreview.chord(chord(5, .minor), inBar: 0, of: split, in: four))
        XCTAssertEqual(picked.chords?.bars.first, LoopBar(chord(5, .minor)))
        XCTAssertNil(picked.chords?.bars.first?.split)
        XCTAssertEqual(picked.shownBar(0), 0)
    }
}
