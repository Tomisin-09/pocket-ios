import XCTest
@testable import Pocket

/// The guitar beside the keys (ADR 0362): its strums (D2), the one held back until a muted strum
/// sounds right (D7), the shapes it plays (D3), the strings each stroke crosses and how far apart (D4),
/// the sound and the guitar's rhythm kept with the loop, and the recorded notes it plays from (D6). Pure.
final class GuitarStrummingTests: XCTestCase {

    private let qualities: [ChordGrip.Quality] = [
        .major, .minor, .diminished, .augmented, .dom7, .min7, .maj7, .fifth, .sus2, .sus4, .sixth, .dom9,
        .maj9, .min9, .min7flat5, .dim7, .minMaj7, .min6, .dom13, .dom7flat9, .dom7sharp9, .dom7sharp5, .dom7alt
    ]

    // MARK: - The strums (D2)

    /// The strums offered are the app's own patterns with no muted strum, each a 4/4 bar of eighths. The ones that mute are
    /// held back (D7), and *Boom-chick* is now the bass and then the chord (ADR 0431 D2).
    func testTheGuitarStrumsTheAppsPatternsThatDontMute() throws {
        let mutes = { (pattern: StrumPattern) in pattern.slots.contains { $0.direction == .mute } }
        let offered = ChordRhythm.shelves(for: .guitar).flatMap(\.rhythms)
        XCTAssertEqual(offered.compactMap(\.strum), StrumPattern.presets.map(\.pattern).filter { !mutes($0) })
        XCTAssertEqual(offered.filter { $0.strum != nil }.map(\.label), ["Folk", "Down-up", "Reggae"])
        let heldBack = ChordRhythm.allCases.filter { !$0.isOffered(by: .guitar) && !$0.isOffered(by: .keys) }
        XCTAssertEqual(heldBack, [.syncopated])
        XCTAssertTrue(try mutes(XCTUnwrap(ChordRhythm.syncopated.strum)), "because it mutes")
        for strum in ChordRhythm.allCases.compactMap(\.strum) {
            XCTAssertEqual(strum.slotsPerBeat, 2)
            XCTAssertEqual(strum.slots.count, 8)
        }
        XCTAssertTrue(ChordRhythm.shelves(for: .keys).flatMap(\.rhythms).allSatisfy { $0.strum == nil },
                      "the keys have no strings to strum")
    }

    /// Folk is D – D U – U D U, and Reggae the up-strums alone, turned up to sit with the rest.
    func testAStrumsSlotsAreItsStrikes() throws {
        let folk = try XCTUnwrap(ChordRhythm.folk.strum).strikes
        XCTAssertEqual(folk.map(\.place), [0, 1, 1.5, 2.5, 3, 3.5])
        XCTAssertEqual(folk.map(\.stroke), [.strumDown, .strumDown, .strumUp, .strumUp, .strumDown, .strumUp])
        XCTAssertTrue(folk.allSatisfy { !$0.isLoud && $0.beats == nil })
        let syncopated = try XCTUnwrap(ChordRhythm.syncopated.strum).strikes
        XCTAssertEqual(syncopated.map(\.stroke), [.strumDown, .strumDown, .mutedUp, .strumUp, .strumDown, .strumUp])
        XCTAssertEqual(syncopated.filter(\.isLoud).map(\.place), [2.5], "its accent")

        var loop = ChordLoop(chords: [LoopChord(letter: 4)], key: 7, rhythm: .twoFeel)
        loop.sound = .guitar
        let gains = { (rhythm: ChordRhythm, beats: Int) -> Set<Float>? in
            loop.guitarRhythm = rhythm
            return loop.strikes(beatsPerBar: beats).map { Set($0.map(\.gain)) }
        }
        XCTAssertEqual(gains(.reggae, 4), [GuitarStrumming.upsAloneGain])
        XCTAssertEqual(Double(GuitarStrumming.upsAloneGain), 2.818, accuracy: 0.001, "9 dB")
        XCTAssertEqual(gains(.folk, 4), [1], "downs carry it")
        XCTAssertNil(gains(.reggae, 3), "On 1 in 3/4, and no louder than any other")
    }

    // MARK: - Kept with the loop

    func testEachSoundKeepsItsOwnRhythm() {
        var loop = ChordLoop(chords: [LoopChord(letter: 4)], key: 7, rhythm: .charleston)
        XCTAssertEqual(loop.sound, .keys, "the keys play until the guitar is chosen")
        XCTAssertEqual(loop.picked, .charleston)
        XCTAssertEqual(loop.summary(beatsPerBar: 4), "G · Charleston")

        loop.sound = .guitar
        XCTAssertEqual(loop.picked, .folk, "the guitar starts on Folk")
        XCTAssertEqual(loop.summary(beatsPerBar: 4), "G · Folk")
        XCTAssertEqual(loop.summary(beatsPerBar: 3), "G · On 1", "what's heard in 3/4")

        loop.pick(.push, beatsPerBar: 4)
        XCTAssertEqual(loop.guitarRhythm, .push)
        XCTAssertNil(loop.strikes(beatsPerBar: 4), "a comp is played by its figure")
        loop.sound = .keys
        XCTAssertEqual(loop.picked, .charleston, "back on the keys, their own rhythm")
    }

    func testTheSoundAndTheGuitarsRhythmAreKept() throws {
        var loop = ChordLoop(chords: [LoopChord(letter: 4), nil], key: 7, rhythm: .push)
        loop.sound = .guitar
        loop.guitarRhythm = .reggae
        let data = try JSONEncoder().encode(loop)
        XCTAssertEqual(try JSONDecoder().decode(ChordLoop.self, from: data), loop)

        let older = #"{"bars":[{"letter":4,"accidental":0,"quality":"major"}],"key":7,"rhythm":"push"}"#
        let read = try JSONDecoder().decode(ChordLoop.self, from: Data(older.utf8))
        XCTAssertEqual(read.sound, .keys, "a loop kept before the guitar plays on the keys")
        XCTAssertEqual(read.guitarRhythm, .folk)

        let newer = #"{"bars":[null],"key":0,"rhythm":"push","sound":"banjo","guitarRhythm":"polka"}"#
        let unknown = try JSONDecoder().decode(ChordLoop.self, from: Data(newer.utf8))
        XCTAssertEqual(unknown.sound, .keys, "a sound this build doesn't know")
        XCTAssertEqual(unknown.guitarRhythm, .folk)
        XCTAssertEqual(unknown.rhythm, .push, "and the rest still reads")
    }

    /// Every rhythm either sound offers is kept, and one only the other offers reads as the sound's own first.
    func testARhythmTheSoundIsntOfferedReadsAsItsFirst() throws {
        for sound in ChordSound.allCases {
            for rhythm in ChordRhythm.allCases {
                let name = rhythm.rawValue
                let json = #"{"bars":[null],"key":0,"rhythm":"\#(name)","guitarRhythm":"\#(name)"}"#
                let read = try JSONDecoder().decode(ChordLoop.self, from: Data(json.utf8))
                let kept = sound == .keys ? read.rhythm : read.guitarRhythm
                let first: ChordRhythm = sound == .keys ? .default : .guitarDefault
                XCTAssertEqual(kept, rhythm.isOffered(by: sound) ? rhythm : first, "\(rhythm) on \(sound)")
            }
        }
    }

    // MARK: - The shapes (D3)

    func testTheGuitarPlaysTheOpenShapeWhereOneFits() {
        XCTAssertEqual(GuitarStrumming.strings(root: 7, quality: .major), [67, 59, 55, 50, 47, 43], "open G")
        XCTAssertEqual(GuitarStrumming.strings(root: 4, quality: .minor), [64, 59, 55, 52, 47, 40], "open Em")
        XCTAssertEqual(GuitarStrumming.strings(root: 0, quality: .major), [64, 60, 55, 52, 48, nil], "open C")
        XCTAssertEqual(GuitarStrumming.strings(root: 2, quality: .major), [66, 62, 57, 50, nil, nil], "open D")
    }

    func testOtherwiseTheLowestGrip() {
        XCTAssertEqual(GuitarStrumming.strings(root: 10, quality: .major), [65, 62, 58, 53, 46, nil],
                       "B♭: the A-shape at the first fret")
        XCTAssertEqual(GuitarStrumming.strings(root: 7, quality: .minor), [67, 62, 58, 55, 50, 43],
                       "Gm: the E-shape at the third")
        XCTAssertEqual(GuitarStrumming.strings(root: 3, quality: .major), [70, 67, 63, 58, 51, nil],
                       "E♭: the A-shape at the sixth")
    }

    /// Every chord the bars can hold sounds, from its root, on frets 0 to 13: what the recorded notes cover.
    func testEveryChordHasAShapeOnTheFretsRecorded() throws {
        XCTAssertEqual(qualities.count, 23)
        for quality in qualities {
            for root in 0..<12 {
                let strings = GuitarStrumming.strings(root: root, quality: quality)
                let sounding = strings.enumerated().compactMap { index, midi in midi.map { (index, $0) } }
                XCTAssertGreaterThanOrEqual(sounding.count, 2, "\(root) \(quality)")
                let lowest = try XCTUnwrap(sounding.map(\.1).min())
                XCTAssertEqual(lowest % 12, root, "\(root) \(quality) is in root position")
                for (string, midi) in sounding {
                    let fret = midi - ChordVoicing.openMidi[string]
                    XCTAssertTrue((0...13).contains(fret), "\(root) \(quality) \(string)")
                }
            }
        }
    }

    // MARK: - The strokes (D4)

    func testADownStrumCrossesEveryStringLowToHigh() {
        let crossed = GuitarStrumming.crossed(GuitarStrumming.strings(root: 7, quality: .major), by: .strumDown)
        XCTAssertEqual(crossed.map(\.string), [5, 4, 3, 2, 1, 0])
        XCTAssertEqual(crossed.map(\.midi), [43, 47, 50, 55, 59, 67])
        for (order, string) in crossed.enumerated() {
            XCTAssertEqual(string.delay, Double(order) * 0.011, accuracy: 1e-12)
        }
        let dChord = GuitarStrumming.crossed(GuitarStrumming.strings(root: 2, quality: .major), by: .strumDown)
        XCTAssertEqual(dChord.map(\.string), [3, 2, 1, 0], "only the strings the shape sounds")
    }

    func testAnUpStrumCrossesTheTopThreeHighToLow() {
        let crossed = GuitarStrumming.crossed(GuitarStrumming.strings(root: 2, quality: .major), by: .strumUp)
        XCTAssertEqual(crossed.map(\.string), [0, 1, 2])
        XCTAssertEqual(crossed.map(\.delay), [0, 0.009, 0.018])
        XCTAssertEqual(GuitarStrumming.upGain, 0.5012, accuracy: 1e-4, "6 dB down")
    }

    func testAMutedStrumCrossesFasterAndItsSecondTakeSlower() {
        let gChord = GuitarStrumming.strings(root: 7, quality: .major)
        let down = GuitarStrumming.crossed(gChord, by: .mutedDown)
        XCTAssertEqual(down.map(\.string), [5, 4, 3, 2, 1, 0])
        XCTAssertEqual(down[1].delay, 0.008, accuracy: 1e-12)
        XCTAssertEqual(GuitarStrumming.crossed(gChord, by: .mutedDown, take: 1)[1].delay, 0.009, accuracy: 1e-12)
        let upward = GuitarStrumming.crossed(gChord, by: .mutedUp)
        XCTAssertEqual(upward.map(\.string), [0, 1, 2, 3], "the top four, high to low")
        XCTAssertEqual(upward[1].delay, 0.007, accuracy: 1e-12)
        XCTAssertEqual(GuitarStrumming.crossed(gChord, by: .mutedUp, take: 1)[1].delay, 0.008, accuracy: 1e-12)
    }

    /// A muted strum goes the way the hand is going: down on a beat, up on an *and*.
    func testAMutedSlotFollowsTheHand() {
        XCTAssertEqual(GuitarStrumming.stroke(StrumSlot(.mute), onAnd: false), .mutedDown)
        XCTAssertEqual(GuitarStrumming.stroke(StrumSlot(.mute), onAnd: true), .mutedUp)
        XCTAssertEqual(GuitarStrumming.stroke(StrumSlot(.down), onAnd: true), .strumDown)
        XCTAssertEqual(GuitarStrumming.stroke(StrumSlot(.up), onAnd: false), .strumUp)
        XCTAssertNil(GuitarStrumming.stroke(StrumSlot(.rest), onAnd: false))
    }

    // MARK: - The recorded notes (D6)

    /// The cut's 13 notes from E2 to E5, three semitones apart, each with the medium and the hard pick, and
    /// G5, B♭5 and C6 with the medium alone (ADR 0381): C6 under its own name, not E6's.
    func testEachRecordedNoteShipsUnderItsNameAndPick() {
        XCTAssertEqual(GuitarBank.recorded, [40, 43, 46, 49, 52, 55, 58, 61, 64, 67, 70, 73, 76])
        XCTAssertEqual(GuitarBank.mediumOnly, [79, 82, 84])
        XCTAssertEqual(GuitarBank.resourceName(midi: 40, hard: false), "guitar_e2_m")
        XCTAssertEqual(GuitarBank.resourceName(midi: 46, hard: true), "guitar_bb2_h")
        XCTAssertEqual(GuitarBank.resourceName(midi: 55, hard: false), "guitar_g3_m")
        XCTAssertEqual(GuitarBank.resourceName(midi: 73, hard: true), "guitar_cs5_h")
        XCTAssertEqual(GuitarBank.resourceName(midi: 79, hard: false), "guitar_g5_m")
        XCTAssertEqual(GuitarBank.resourceName(midi: 82, hard: false), "guitar_bb5_m")
        XCTAssertEqual(GuitarBank.resourceName(midi: 84, hard: false), "guitar_c6_m")
        let medium = GuitarBank.recorded + GuitarBank.mediumOnly
        XCTAssertEqual(Set(medium.map { GuitarBank.resourceName(midi: $0, hard: false) }).count, 16)
    }

    /// Every note of every shape is played from a recording a semitone or less away, whichever string
    /// either is on: the open B string, MIDI 59, from the G string's B♭3.
    func testEveryShapesNotesArePlayedFromARecordingASemitoneAway() throws {
        let silent = GuitarBank.recorded.map { GuitarBank.Given(midi: $0, values: [0, 0, 0]) }
        let bank = GuitarBank.make(silent, sampleRate: 44_100)
        XCTAssertEqual(bank.note(midi: 59, hard: false, engineRate: 44_100)?.sample.midi, 58)
        for quality in qualities {
            for root in 0..<12 {
                for case let midi? in GuitarStrumming.strings(root: root, quality: quality) {
                    let (sample, rate) = try XCTUnwrap(bank.note(midi: midi, hard: true, engineRate: 48_000))
                    XCTAssertLessThanOrEqual(abs(sample.midi - midi), 1, "\(root) \(quality): MIDI \(midi)")
                    XCTAssertEqual(rate, pow(2, Double(midi - sample.midi) / 12) * 44_100 / 48_000, accuracy: 1e-12)
                }
            }
        }
    }

    /// The nearest recording plays a note, and of two as near, the lower.
    func testTheNearestRecordingPlaysANoteTheLowerOfTwoAsNear() throws {
        let bank = GuitarBank.make([.init(midi: 58, values: [0, 0]), .init(midi: 60, values: [0, 0]),
                                    .init(midi: 64, values: [0, 0])], sampleRate: 1_000)
        let between = try XCTUnwrap(bank.note(midi: 59, hard: false, engineRate: 1_000))
        XCTAssertEqual(between.sample.midi, 58)
        XCTAssertEqual(between.rate, pow(2, 1.0 / 12), accuracy: 1e-12)
        XCTAssertEqual(bank.note(midi: 63, hard: false, engineRate: 1_000)?.sample.midi, 64)
        XCTAssertEqual(bank.note(midi: 61, hard: false, engineRate: 1_000)?.sample.midi, 60)
    }

    /// Each pick's notes are read from its own recordings.
    func testEachPickIsReadFromItsOwnRecordings() throws {
        let bank = GuitarBank.make([.init(midi: 64, values: [0.5, 0.5])],
                                   hard: [.init(midi: 64, values: [1, 1])], sampleRate: 1_000)
        let medium = try XCTUnwrap(bank.note(midi: 64, hard: false, engineRate: 1_000))
        let hard = try XCTUnwrap(bank.note(midi: 64, hard: true, engineRate: 1_000))
        XCTAssertEqual(medium.sample.samples[0], 0.5)
        XCTAssertEqual(hard.sample.samples[0], 1)
    }

    /// A muted string's two takes: the medium note's first 120 ms, choked over 11 ms or 12 ms.
    func testAMutedStringIsItsMediumNoteChoked() throws {
        let bank = GuitarBank.make([.init(midi: 64, values: Array(repeating: 0.5, count: 1_000))],
                                   hard: [.init(midi: 64, values: Array(repeating: 1, count: 1_000))],
                                   sampleRate: 1_000)
        for (take, choke) in [(0, 11.0), (1, 12.0)] {
            let (sample, _) = try XCTUnwrap(bank.muted(midi: 64, take: take, engineRate: 1_000))
            XCTAssertEqual(sample.frames, 120, "120 ms")
            XCTAssertEqual(sample.samples[0], 0.5, accuracy: 1e-6, "from the medium pick")
            XCTAssertEqual(Double(sample.samples[22]), 0.5 * exp(-22 / choke), accuracy: 1e-6, "take \(take)")
        }
        XCTAssertNil(bank.muted(midi: 64, take: 2, engineRate: 1_000))
    }
}
