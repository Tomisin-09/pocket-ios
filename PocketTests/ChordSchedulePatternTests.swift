import XCTest
@testable import Pocket

/// The written rhythms on the band's clock (ADR 0431): their strikes and lengths, Bossa's two bars, a split bar's second
/// chord, the player's own rhythm, other meters, and landing with the drums between the beats (D4). On the toy clock of
/// `MetronomeTimeline.Beat.toy`.
final class ChordSchedulePatternTests: XCTestCase {

    private let open = ChordSchedule.Reach(rendered: 0, margin: 0)
    private let cMajor = LoopChord(letter: 0)
    private let fMajor = LoopChord(letter: 3)
    private let gMajor = LoopChord(letter: 4)

    private func schedule(_ loop: ChordLoop) -> ChordSchedule {
        ChordSchedule(sampleRate: 1_000, loop: loop, chordsOn: true, ready: true, random: SeededRandom(seed: 1))
    }

    private func played(_ loop: ChordLoop, bars: Range<Int> = 0..<1, perBar: Int = 4) -> ChordSchedule {
        var chords = schedule(loop)
        chords.pass(beats: MetronomeTimeline.Beat.toy(bars: bars, perBar: perBar), reach: open)
        return chords
    }

    /// Where strikes begin, in beats from the first downbeat.
    private func places(_ schedule: ChordSchedule,
                        _ isWanted: (ChordSchedule.Note) -> Bool = { _ in true }) -> [Double] {
        Set(schedule.notes.filter(isWanted).map { Double($0.start - 10_000) / 1_000 }).sorted()
    }

    private func isLow(_ note: ChordSchedule.Note) -> Bool { KeysVoicing.isLow(note.midi) }

    // MARK: - On the clock

    func testBoomChicksBassAndChordEachStopOnTime() {
        let chords = played(ChordLoop(chords: [cMajor], on: .keys, .boomChick))
        XCTAssertEqual(chords.notes.filter(isLow).map(\.midi), [36, 43], "C, then its G")
        XCTAssertEqual(chords.notes.filter(isLow).map(\.end), [11_000, 13_000])
        XCTAssertEqual(places(chords) { !isLow($0) }, [1, 3])
        XCTAssertEqual(Set(chords.notes.filter { !isLow($0) }.map { $0.end - $0.start }), [700])
        XCTAssertEqual(places(played(ChordLoop(chords: [cMajor], on: .keys, .boomChick), perBar: 3)), [0, 1, 2], "3/4")
        XCTAssertEqual(places(played(ChordLoop(chords: [cMajor], on: .keys, .boomChick), perBar: 5)), [0],
                       "On 1 in 5/4")
    }

    func testStabsFallBetweenTheEighths() {
        let chords = played(ChordLoop(chords: [cMajor], on: .guitar, .stabs))
        XCTAssertEqual(places(chords) { $0.voice == .string(2, hard: false) }, [0, 0.75, 1.5, 2.5, 3.25])
    }

    func testTwoFeelInSixEightAndTwelveEight() {
        XCTAssertEqual(places(played(ChordLoop(chords: [cMajor], on: .keys, .twoFeel), perBar: 6)), [0, 3])
        XCTAssertEqual(places(played(ChordLoop(chords: [cMajor], on: .keys, .twoFeel), perBar: 12)), [0, 6])
    }

    /// Reggae's up-strums are turned up; the On 1 it plays in 3/4 isn't, as it was before (ADR 0431 D2).
    func testReggaeInThreeFourIsNoLouderThanOnOne() {
        XCTAssertEqual(Set(played(ChordLoop(chords: [cMajor], on: .guitar, .reggae), perBar: 3).notes.map(\.gain)), [1])
        let gains = Set(played(ChordLoop(chords: [cMajor], on: .guitar, .reggae)).notes.map(\.gain))
        XCTAssertEqual(gains, [GuitarStrumming.upGain * GuitarStrumming.upsAloneGain])
    }

    // MARK: - Bossa's two bars

    private func isRightHand(_ note: ChordSchedule.Note) -> Bool { !isLow(note) }

    /// They go round by themselves, whatever the loop's length, and begin again where the chords begin again.
    func testBossasTwoBarsGoRoundAndBeginAgainWithTheChords() {
        var chords = played(ChordLoop(chords: [cMajor, fMajor, gMajor], on: .keys, .bossa), bars: 0..<4)
        XCTAssertEqual(places(chords, isRightHand), [0, 1, 2.5, 4.5, 5.5, 7, 8, 9, 10.5, 12.5, 13.5, 15])
        chords.change(to: ChordLoop(chords: [gMajor, cMajor], on: .keys, .bossa), restart: true)
        chords.pass(beats: MetronomeTimeline.Beat.toy(bars: 4..<5), reach: open)
        XCTAssertEqual(places(chords, isRightHand).suffix(3), [16, 17, 18.5], "Start from: its first bar")
    }

    /// A bossa nova groove counts its two bars the same way, so the chords and the rim click always fall the same way round.
    func testBossasBarsAreTheDrums() {
        let loop = ChordLoop(chords: [cMajor, fMajor, gMajor], on: .keys, .bossa)
        var chords = schedule(loop)
        var phrase = DrumPhrase()
        for bar in 0..<10 {
            if bar == 5 { chords.change(to: loop, restart: true) }
            let beats = MetronomeTimeline.Beat.toy(bars: bar..<(bar + 1))
            chords.pass(beats: beats, reach: open)
            phrase.count(chords.marking(beats)[0], afterAFill: false)
            let first = Double(bar * 4)
            let isFirstBar = places(chords, isRightHand).contains(first)
            XCTAssertEqual(isFirstBar, phrase.bar % 2 == 0, "bar \(bar)")
        }
    }

    // MARK: - A split bar

    private func split(_ rhythm: ChordRhythm, on sound: ChordSound = .keys, own: [Int]? = nil) -> ChordLoop {
        var loop = ChordLoop(chords: [cMajor], on: sound, rhythm)
        loop.bars[0].split = LoopSplit(beat: 2, chord: fMajor)
        if let own { loop.own.set(own.compactMap(OwnRhythm.Slot.init), beatsPerBar: 4) }
        return loop
    }

    /// A pattern begins again with the second chord, which comes in on its own bass.
    func testAPatternBeginsAgainWithTheSecondChord() {
        let chords = played(split(.upAndDown))
        XCTAssertEqual(places(chords), [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5])
        XCTAssertEqual(chords.notes.filter(isLow).map(\.midi), [36, 41], "C, and F on beat 3")
        XCTAssertEqual(chords.notes.filter(isLow).map(\.start), [10_000, 12_000])
        XCTAssertTrue(chords.notes.filter { $0.start < 12_000 }.allSatisfy { $0.end <= 12_000 }, "and C stops there")
    }

    /// The player's own keeps its place, and a chord it has nothing under is still struck once, where it comes in.
    func testTheirOwnRhythmKeepsItsPlaceAndNoChordIsLost() {
        XCTAssertEqual(places(played(split(.own, own: [1, 0, 0, 1, 0, 0, 1, 0]))), [0, 1.5, 3], "3-3-2")
        let alone = played(split(.own, own: [1, 0, 0, 0, 0, 0, 0, 0]))
        XCTAssertEqual(places(alone), [0, 2])
        XCTAssertEqual(alone.notes.filter(isLow).map(\.midi), [36, 41])
        XCTAssertEqual(places(played(split(.own, own: [0, 0, 0, 0, 0, 1, 0, 0]))), [0, 2.5])
    }

    /// That one strike is as loud as the rest of its bar: turned down with a busy bar on the keys, and on the guitar a plain
    /// down-strum beside up-strums that are turned up.
    func testTheChordThatComesInByItselfIsAsLoudAsItsBar() {
        let keys = played(split(.own, own: [1, 1, 1, 1, 0, 0, 0, 0]))
        XCTAssertEqual(places(keys), [0, 0.5, 1, 1.5, 2])
        XCTAssertEqual(Set(keys.notes.map(\.gain)), [KeysHands.busyGain])
        let guitar = played(split(.own, on: .guitar, own: [0, 1, 0, 1, 0, 0, 0, 0]))
        let onThree = guitar.notes.filter { (12_000..<13_000).contains($0.start) }
        XCTAssertEqual(Set(onThree.map(\.gain)), [1])
        XCTAssertEqual(Set(guitar.notes.filter { $0.start < 12_000 && $0.start > 10_400 }.map(\.gain)),
                       [GuitarStrumming.upGain * GuitarStrumming.upsAloneGain])
    }

    /// With every eighth left out the chords rest, and what was sounding stops there.
    func testWithNothingLeftInItTheChordsRest() {
        var loop = ChordLoop(chords: [cMajor], on: .keys, .own)
        var chords = played(loop)
        loop.own.set(Array(repeating: .out, count: 8), beatsPerBar: 4)
        chords.change(to: loop, restart: false)
        chords.pass(beats: MetronomeTimeline.Beat.toy(bars: 1..<3), reach: open)
        XCTAssertEqual(places(chords).last, 3.5)
        XCTAssertTrue(chords.notes.allSatisfy { $0.end <= 14_000 })
    }

    // MARK: - With the drums between the beats (D4)

    /// Both schedules through the same beats, as the scheduler fills them: the drums say where the off-beats fall, the chords
    /// are placed on them, and then the drums.
    private func together(_ rhythm: ChordRhythm, _ groove: String, bars: Range<Int> = 0..<2)
        -> (chords: ChordSchedule, drums: DrumSchedule) {
        var chords = schedule(ChordLoop(chords: [cMajor], on: .keys, rhythm))
        var drums = DrumSchedule(sampleRate: 1_000, groove: .named(DrumGroove.Name(groove)), isOn: true, ready: true)
        for beat in MetronomeTimeline.Beat.toy(bars: bars) {
            chords.pass(beats: drums.marking([beat]), reach: open)
            drums.pass(beats: chords.marking([beat]), reach: open)
        }
        return (chords, drums)
    }

    /// Over Jazz, Charleston's second strike is on the ride's skip note, not a sixth of a beat before where it would be.
    func testCharlestonLandsOnJazzsRide() {
        let skip = 1 + 2.0 / 3
        let (chords, drums) = together(.charleston, "jazz", bars: 0..<1)
        XCTAssertEqual(places(chords)[1], skip, accuracy: 0.001)
        let ride = drums.hits.filter { $0.sound == DrumSound(.ride, .soft) }.map(\.start)
        XCTAssertTrue(ride.contains(Int64(10_000 + (skip * 1_000).rounded())), "\(ride)")
    }

    /// Where each groove puts the *e*, the *and* and the *a*, by the smallest notes it writes and its own swing.
    func testEachGroovesOffbeats() {
        let beat = MetronomeTimeline.Beat.toy(bars: 0..<1)[0]
        let offbeats = { (name: String) in
            DrumGroove.named(DrumGroove.Name(name)).offbeats(in: beat).map { $0 - 10_000 }
        }
        for straight in ["rock", "funk", "bossa_nova", "sangotedo", "deco"] {
            XCTAssertEqual(offbeats(straight), [250, 500, 750], straight)
        }
        XCTAssertEqual(offbeats("rnb"), [300, 500, 800])
        XCTAssertEqual(offbeats("afrobeats"), [275, 500, 775])
        for hard in ["boom_bap", "lofi"] { XCTAssertEqual(offbeats(hard), [333, 500, 833], hard) }
        for triplets in ["jazz", "walking_jazz", "shuffle"] {
            XCTAssertEqual(offbeats(triplets), [333, 667, 833], triplets)
        }
    }

    /// In 12/8 the shuffle's triplets are the metronome's own beats, so nothing between them moves.
    func testAShuffleSwingsInFourFourAlone() {
        let shuffle = DrumGroove.named(DrumGroove.Name("shuffle"))
        XCTAssertEqual(shuffle.offbeats(in: MetronomeTimeline.Beat.toy(bars: 0..<1, perBar: 12)[0]),
                       [10_250, 10_500, 10_750])
    }

    /// A groove that's waiting is heard from the next downbeat, and the chords land with it from there. One that's off, not
    /// loaded or in another meter moves nothing.
    func testTheChordsGoWithTheGrooveThatWillBePlaying() {
        let andOf = { (beats: [MetronomeTimeline.Beat]) in beats.map { $0.sample(ofFourth: 2) - $0.sample } }
        let rock = DrumGroove.named(.rock)
        var drums = DrumSchedule(sampleRate: 1_000, groove: rock, isOn: true, ready: true)
        drums.pass(beats: Array(MetronomeTimeline.Beat.toy(bars: 0..<1).prefix(2)), reach: open)
        drums.change(to: .jazz)
        let rest = Array(MetronomeTimeline.Beat.toy(bars: 0..<2).dropFirst(2).prefix(4))
        XCTAssertEqual(andOf(drums.marking(rest)), [500, 500, 667, 667])

        let threes = MetronomeTimeline.Beat.toy(bars: 0..<1, perBar: 3)
        let beats = MetronomeTimeline.Beat.toy(bars: 0..<1)
        XCTAssertEqual(DrumSchedule(sampleRate: 1_000, groove: .jazz, isOn: true, ready: true).marking(threes), threes)
        XCTAssertEqual(DrumSchedule(sampleRate: 1_000, groove: .jazz, isOn: false, ready: true).marking(beats), beats)
        XCTAssertEqual(DrumSchedule(sampleRate: 1_000, groove: .jazz, isOn: true, ready: false).marking(beats), beats)
    }

    /// With no drums they go with the click: its own *and*, and sixteenths where it plays them.
    func testWithNoDrumsTheyGoWithTheClick() {
        var beat = MetronomeTimeline.Beat(sample: 0, indexInBar: 0, beatsPerBar: 4, andSample: 600,
                                          framesPerBeat: 1_000)
        XCTAssertEqual((0...3).map(beat.sample(ofFourth:)), [0, 300, 600, 800])
        beat.offbeats = [333, 667, 833]
        XCTAssertEqual((0...3).map(beat.sample(ofFourth:)), [0, 333, 667, 833])
    }
}
