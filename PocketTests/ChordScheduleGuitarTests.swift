import XCTest
@testable import Pocket

/// The guitar on the metronome's clock (ADR 0362): its comp strikes as down-strums and its strums' strokes
/// on the beats and *ands*, each string one voice, the muted strums, a change of sound landing at a
/// downbeat, and a sound still loading. On a toy clock: 1 000 frames a second, a beat every 1 000 frames
/// from frame 10 000, its *and* 500 frames after, so a millisecond is a frame.
final class ChordScheduleGuitarTests: XCTestCase {

    private let rate = 1_000.0
    private let open = ChordSchedule.Reach(rendered: 0, margin: 0)

    private let gMajor = LoopChord(letter: 4)
    private let dMajor = LoopChord(letter: 1)
    private let cMajor = LoopChord(letter: 0)

    private func guitar(_ bars: [LoopChord?], _ rhythm: GuitarRhythm) -> ChordLoop {
        var loop = ChordLoop(chords: bars, key: 7, rhythm: .twoFeel)
        loop.sound = .guitar
        loop.guitarRhythm = rhythm
        return loop
    }

    private func schedule(_ loop: ChordLoop, loaded: Set<ChordSound> = [.keys, .guitar]) -> ChordSchedule {
        ChordSchedule(sampleRate: rate, loop: loop, chordsOn: true, loaded: loaded, random: SeededRandom(seed: 1))
    }

    private func beats(bars range: Range<Int>, perBar: Int = 4) -> [MetronomeTimeline.Beat] {
        range.flatMap { bar in
            (0..<perBar).map { index in
                let sample = Int64(10_000 + (bar * perBar + index) * 1_000)
                return MetronomeTimeline.Beat(sample: sample, indexInBar: index, beatsPerBar: perBar,
                                              andSample: sample + 500)
            }
        }
    }

    /// The strings struck, stroke by stroke: each stroke's notes under the beat or *and* it starts on.
    private func strokes(_ schedule: ChordSchedule) -> [Int64: [ChordSchedule.Note]] {
        Dictionary(grouping: schedule.notes.filter { if case .string = $0.voice { true } else { false } },
                   by: { $0.start / 500 * 500 })
    }

    private func muted(_ schedule: ChordSchedule) -> [ChordSchedule.Note] {
        schedule.notes.filter { if case .muted = $0.voice { true } else { false } }
    }

    // MARK: - Comp: a down-strum for each strike

    func testAGuitarStrikeIsADownStrumLowToHigh() throws {
        var chords = schedule(guitar([gMajor, dMajor], .onOne))
        chords.pass(beats: beats(bars: 0..<2), reach: open)
        XCTAssertEqual(strokes(chords).keys.sorted(), [10_000, 14_000], "On 1: a strum each bar")
        let gStrum = try XCTUnwrap(strokes(chords)[10_000])
        XCTAssertEqual(gStrum.map(\.start), [10_000, 10_011, 10_022, 10_033, 10_044, 10_055], "11 ms apart")
        XCTAssertEqual(gStrum.map(\.midi), [43, 47, 50, 55, 59, 67], "the open G, low to high")
        XCTAssertEqual(gStrum.map(\.voice), [5, 4, 3, 2, 1, 0].map { ChordSchedule.Voice.string($0, hard: true) },
                       "the strike that brings the chord in, with the hard pick")
        XCTAssertEqual(gStrum.map(\.gain), Array(repeating: 1, count: 6))
    }

    /// Each string is one voice: struck again, its last note stops where the new one starts, over 25 ms; a
    /// down-strum stops the strings its shape leaves out, at the strum.
    func testEachStringStopsWhenStruckAgainOrLeftOut() throws {
        var chords = schedule(guitar([gMajor, dMajor], .onOne))
        chords.pass(beats: beats(bars: 0..<2), reach: open)
        let gStrum = try XCTUnwrap(strokes(chords)[10_000])
        XCTAssertEqual(gStrum.map(\.end), [14_000, 14_000, 14_000, 14_011, 14_022, 14_033],
                       "the low E and A stop at the D strum; D, G, B and e where it reaches each")
        XCTAssertEqual(gStrum.map(\.damp), Array(repeating: 25, count: 6))
        let dStrum = try XCTUnwrap(strokes(chords)[14_000])
        XCTAssertEqual(dStrum.map(\.midi), [50, 57, 62, 66], "the open D: four strings")
        XCTAssertEqual(dStrum.map(\.end), Array(repeating: .max, count: 4), "and they ring on")
    }

    func testTwoFeelStrikesTheChordHardThenMedium() throws {
        var chords = schedule(guitar([gMajor], .twoFeel))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        XCTAssertEqual(try XCTUnwrap(strokes(chords)[10_000]).first?.voice, .string(5, hard: true))
        XCTAssertEqual(try XCTUnwrap(strokes(chords)[12_000]).first?.voice, .string(5, hard: false))
    }

    /// Push strums the next bar's chord on the *and* of 4 with the hard pick; its own strike on 3 is medium.
    func testPushStrumsTheNextChordEarlyAndHard() throws {
        var chords = schedule(guitar([gMajor, cMajor], .push))
        chords.pass(beats: beats(bars: 0..<2), reach: open)
        let pushed = try XCTUnwrap(strokes(chords)[13_500])
        XCTAssertEqual(pushed.map(\.midi), [48, 52, 55, 60, 64], "the open C")
        XCTAssertTrue(pushed.allSatisfy { if case .string(_, hard: true) = $0.voice { true } else { false } })
        XCTAssertEqual(try XCTUnwrap(strokes(chords)[16_000]).first?.voice, .string(4, hard: false))
    }

    // MARK: - Strums

    func testFolkStrumsItsPatternOnTheBeatsAndAnds() throws {
        var chords = schedule(guitar([gMajor], .folk))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        let all = strokes(chords)
        XCTAssertEqual(all.keys.sorted(), [10_000, 11_000, 11_500, 12_500, 13_000, 13_500], "D – D U – U D U")
        let upStrum = try XCTUnwrap(all[11_500])
        XCTAssertEqual(upStrum.map(\.midi), [67, 59, 55], "an up: the top three, high to low")
        XCTAssertEqual(upStrum.map(\.start), [11_500, 11_509, 11_518], "9 ms apart")
        XCTAssertEqual(upStrum.map(\.gain), Array(repeating: GuitarStrumming.upGain, count: 3), "6 dB down")
        XCTAssertEqual(try XCTUnwrap(all[10_000]).first?.voice, .string(5, hard: false),
                       "the bar's first too: Folk accents none")
        XCTAssertEqual(try XCTUnwrap(all[11_000]).first?.voice, .string(5, hard: false), "the rest, medium")
        let lowE = try XCTUnwrap(all[10_000]).first
        XCTAssertEqual(lowE?.end, 11_000, "an up leaves the low strings ringing until the next down")
    }

    /// Down-up plays every eighth on the medium pick, the bar's first included: on the hard pick it stood
    /// out, and the up-strum an eighth later cut it short (ADR 0362 D4, `guitar-banks/11` and `12`).
    func testDownUpStrumsEveryEighthOnTheMediumPick() throws {
        var chords = schedule(guitar([gMajor], .downUp))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        let all = strokes(chords)
        XCTAssertEqual(all.keys.sorted(), [10_000, 10_500, 11_000, 11_500, 12_000, 12_500, 13_000, 13_500],
                       "D U D U D U D U")
        let picks = all.values.joined().map { note -> Bool? in
            if case let .string(_, hard) = note.voice { hard } else { nil }
        }
        XCTAssertEqual(Set(picks), [false], "every stroke on the medium pick")
    }

    func testSyncopatedAccentsItsUpWithTheHardPick() throws {
        var chords = schedule(guitar([gMajor], .syncopated))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        XCTAssertEqual(try XCTUnwrap(strokes(chords)[12_500]).map(\.voice),
                       [0, 1, 2].map { ChordSchedule.Voice.string($0, hard: true) }, "> U")
        XCTAssertEqual(try XCTUnwrap(strokes(chords)[13_500]).first?.voice, .string(0, hard: false))
    }

    /// A muted strum stops the chord over 60 ms, then each string it crosses gives a choked pick, lasting
    /// 120 ms. Boom-chick's mutes are on the *ands*, so they go up: the top four, high to low, 7 ms apart,
    /// the second take 8 ms; the takes alternate.
    func testBoomChicksMutesStopTheChordAndGoUp() throws {
        var chords = schedule(guitar([gMajor], .boomChick))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        let first = try XCTUnwrap(strokes(chords)[10_000])
        XCTAssertEqual(first.map(\.end), Array(repeating: 10_500, count: 6), "the mute on the and of 1")
        XCTAssertEqual(first.map(\.damp), Array(repeating: 60, count: 6), "over 60 ms")
        let mutes = muted(chords)
        XCTAssertEqual(mutes.count, 16, "four mutes, four strings each")
        XCTAssertEqual(mutes.prefix(4).map(\.start), [10_500, 10_507, 10_514, 10_521])
        XCTAssertEqual(mutes.prefix(4).map(\.voice), [0, 1, 2, 3].map { ChordSchedule.Voice.muted($0, take: 0) })
        XCTAssertEqual(mutes.prefix(4).map(\.midi), [67, 59, 55, 50])
        XCTAssertEqual(mutes[4].voice, .muted(0, take: 1), "the next mute is the other take")
        XCTAssertEqual(mutes[5].start, 11_508, "8 ms apart")
        XCTAssertEqual(mutes[8].voice, .muted(0, take: 0))
        XCTAssertTrue(mutes.allSatisfy { $0.end == $0.start + 120 && $0.damp == 1 })
    }

    /// Syncopated's mute is on the *and* of 2, so it goes up too.
    func testSyncopatedsMuteGoesUp() {
        var chords = schedule(guitar([gMajor], .syncopated))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        XCTAssertEqual(muted(chords).map(\.start), [11_500, 11_507, 11_514, 11_521])
    }

    /// A muted down, which a mute on a beat would play: every string the shape sounds, low to high, 8 ms
    /// apart, its second take 9 ms.
    func testAMutedDownCrossesEveryStringLowToHigh() {
        var hand = GuitarHand(sampleRate: rate)
        var notes: [ChordSchedule.Note] = []
        hand.play(.mutedDown, gMajor, at: 1_000, hard: false, notes: &notes)
        hand.play(.mutedDown, gMajor, at: 2_000, hard: false, notes: &notes)
        XCTAssertEqual(notes.prefix(6).map(\.start), [1_000, 1_008, 1_016, 1_024, 1_032, 1_040])
        XCTAssertEqual(notes.prefix(6).map(\.midi), [43, 47, 50, 55, 59, 67])
        XCTAssertEqual(notes[6].voice, .muted(5, take: 1))
        XCTAssertEqual(notes[7].start, 2_009)
    }

    func testInOtherMetersTheGuitarStrumsOnOne() {
        var chords = schedule(guitar([gMajor, dMajor], .folk))
        chords.pass(beats: beats(bars: 0..<2, perBar: 3), reach: open)
        XCTAssertEqual(strokes(chords).keys.sorted(), [10_000, 13_000])
    }

    func testAnEmptyBarStopsTheStringsAtItsDownbeat() throws {
        var chords = schedule(guitar([gMajor, nil], .onOne))
        chords.pass(beats: beats(bars: 0..<2), reach: open)
        let gStrum = try XCTUnwrap(strokes(chords)[10_000])
        XCTAssertEqual(gStrum.map(\.end), Array(repeating: 14_000, count: 6))
        XCTAssertEqual(gStrum.map(\.damp), Array(repeating: 60, count: 6), "under the hand")
    }

    func testStoppingStopsTheStringsUnderTheHand() throws {
        var chords = schedule(guitar([gMajor], .onOne))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        chords.finish(reach: ChordSchedule.Reach(rendered: 11_200, margin: 0))
        let gStrum = try XCTUnwrap(strokes(chords)[10_000])
        XCTAssertEqual(gStrum.map(\.end), Array(repeating: 11_200, count: 6))
        XCTAssertEqual(gStrum.map(\.damp), Array(repeating: 60, count: 6))
    }

    // MARK: - A change of sound

    /// Switched while playing, the guitar comes in at the next downbeat in the loop's place, and the keys
    /// stop there.
    func testASoundChangeLandsAtTheNextDownbeat() throws {
        var keys = ChordLoop(chords: [gMajor, dMajor, cMajor], key: 7, rhythm: .onOne)
        var chords = schedule(keys)
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        keys.sound = .guitar
        keys.guitarRhythm = .onOne
        chords.change(to: keys, restart: false)
        chords.pass(beats: beats(bars: 1..<2), reach: open)
        let struckKeys = chords.notes.filter { $0.voice == .key }
        XCTAssertEqual(Set(struckKeys.map(\.start)), [10_000], "the keys' G in bar 1")
        XCTAssertTrue(struckKeys.allSatisfy { $0.end == 14_000 && $0.damp == nil }, "stopped where the guitar starts")
        XCTAssertEqual(try XCTUnwrap(strokes(chords)[14_000]).map(\.midi), [50, 57, 62, 66], "bar 2's D, on guitar")
    }

    /// A sound whose notes are still loading strikes nothing, the bars counting on; it comes in at the
    /// first downbeat after they have loaded.
    func testASoundStillLoadingComesInAtTheDownbeatAfter() throws {
        var loop = ChordLoop(chords: [gMajor, dMajor, cMajor], key: 7, rhythm: .onOne)
        var chords = schedule(loop, loaded: [.keys])
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        loop.sound = .guitar
        loop.guitarRhythm = .onOne
        chords.change(to: loop, restart: false)
        chords.pass(beats: beats(bars: 1..<2), reach: open)
        XCTAssertTrue(strokes(chords).isEmpty, "nothing to play it with yet")
        XCTAssertTrue(chords.notes.filter { $0.voice == .key }.allSatisfy { $0.end == 14_000 })
        chords.becomeReady([.guitar])
        chords.pass(beats: Array(beats(bars: 1..<3).dropFirst(4)), reach: open)
        XCTAssertEqual(strokes(chords).keys.sorted(), [18_000])
        XCTAssertEqual(try XCTUnwrap(strokes(chords)[18_000]).map(\.midi), [48, 52, 55, 60, 64], "bar 3's C")
    }

    /// Chords turned on with the guitar chosen wait for its notes, not the keys'.
    func testTheGuitarWaitsForItsOwnNotes() {
        var chords = schedule(guitar([gMajor], .onOne), loaded: [.keys])
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        XCTAssertNil(chords.bar)
        chords.becomeReady([.guitar])
        chords.pass(beats: beats(bars: 1..<2), reach: open)
        XCTAssertEqual(strokes(chords).keys.sorted(), [14_000])
    }

    // MARK: - What the audio thread plays

    func testEachNoteIsReadFromItsRecordingAtItsLevel() throws {
        let keys = KeysBank.make([67: [0, 0, 0]], sampleRate: rate)
        let given = { (value: Float) in
            GuitarBank.recorded.map { GuitarBank.Given(midi: $0, values: [value, value]) }
        }
        let strings = GuitarBank.make(given(0.5), hard: given(1), sampleRate: rate)
        let bank = ChordsBank(keys: keys, guitar: strings)
        var chords = schedule(guitar([gMajor], .boomChick))
        chords.pass(beats: beats(bars: 0..<1), reach: open)
        let played = chords.voices(bank: bank, engineRate: rate)
        XCTAssertEqual(played.count, chords.notes.count)
        let first = try XCTUnwrap(played.first)
        XCTAssertEqual(first.gain, GuitarBank.noteGain)
        XCTAssertEqual(first.damp, 60)
        XCTAssertEqual(first.samples[0], 0.5, "a strum's first, from the medium pick")
        let mute = try XCTUnwrap(played.last)
        XCTAssertEqual(mute.gain, GuitarBank.noteGain * GuitarBank.mutedGain)
        XCTAssertEqual(mute.damp, 1)
        var comp = schedule(guitar([gMajor], .twoFeel))
        comp.pass(beats: beats(bars: 0..<1), reach: open)
        let struck = comp.voices(bank: bank, engineRate: rate)
        XCTAssertEqual(try XCTUnwrap(struck.first).samples[0], 1, "a comp's first strike, from the hard pick")
        XCTAssertEqual(try XCTUnwrap(struck.first { $0.start == 12_000 }).samples[0], 0.5, "its second, the medium")
        XCTAssertTrue(chords.voices(bank: ChordsBank(keys: keys, guitar: nil), engineRate: rate).isEmpty,
                      "no guitar notes, nothing to play")
    }
}
