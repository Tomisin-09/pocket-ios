import XCTest
@testable import Pocket

/// The quiz guitar's timeline (ADR 0378 D6), at 1 kHz so a frame is a millisecond: a phrase lands on its
/// samples; each note rings for its pitch's time, then is let go over 0.15 s; a string struck again, or let
/// go by a new chord, stops over 25 ms; a new phrase, or a stop, damps what sounds over 60 ms and drops what
/// was still to come; notes the audio thread is done with are let go; and each note is read from the
/// recording nearest it, with the medium pick, at the level that brings that recording to a note alone's
/// loudness.
final class QuizGuitarScoreTests: XCTestCase {

    private let rate = 1_000.0
    /// How many frames a note at `midi` rings before it's let go, at this rate.
    private func rings(_ midi: Int) -> Int64 { Int64((QuizGuitarScore.ringSeconds(midi: midi) * rate).rounded()) }
    /// C3 on the A string and G3 on the D string.
    private let low = NeckSpot(string: 4, fret: 3)
    private let high = NeckSpot(string: 3, fret: 5)
    /// G, D, Em and C, a chord every 1.15 s.
    private let chords = [LoopChord(letter: 4), LoopChord(letter: 1), LoopChord(letter: 2, quality: .minor),
                          LoopChord(letter: 0)]

    func testAPhraseLandsOnTheSamplesItSoundsAt() {
        var score = QuizGuitarScore(sampleRate: rate)
        score.place(.interval(low, high), at: 5_000)
        XCTAssertEqual(score.notes.map(\.start), [5_000, 5_800])
        XCTAssertEqual(score.notes.map(\.midi), [48, 55], "C3, then G3")
        XCTAssertEqual(score.notes.map(\.string), [4, 3])
        XCTAssertEqual(score.notes.map(\.end), [5_800, 5_800 + rings(55)],
                       "the first lets go as the second is picked, and the second rings its time")
        XCTAssertEqual(score.notes.map(\.damp), [25, 150])
        XCTAssertEqual(score.notes.map(\.share), [1, 1], "each a note alone")
    }

    func testAStrumOfAllSixPlaysEachStringAtASixthOfANotesPower() {
        var score = QuizGuitarScore(sampleRate: rate)
        score.place(.shape([0, 0, 1, 2, 2, 0]), at: 0)
        XCTAssertEqual(score.notes.map(\.start), [0, 11, 22, 33, 44, 55], "open E, low to high")
        XCTAssertEqual(score.notes.map(\.midi), [40, 47, 52, 56, 59, 64])
        for note in score.notes {
            XCTAssertEqual(note.share, Float((1 / 6.0).squareRoot()), accuracy: 1e-6, "string \(note.string)")
        }
    }

    func testAStringStruckAgainStopsItsLastNoteOver25Milliseconds() {
        var score = QuizGuitarScore(sampleRate: rate)
        score.place(.interval(NeckSpot(string: 3, fret: 2), high), at: 1_000)
        XCTAssertEqual(score.notes.map(\.end), [1_800, 1_800 + rings(55)], "stopped where its string is struck again")
        XCTAssertEqual(score.notes[0].damp, 25, "struck again before its time was up")
    }

    /// Hear's notes (ADR 0381) ring for as long as the drill writes them, past their pitch's time: each until
    /// its string is struck again or the next string's pick lets it go, the last until the pass ends.
    func testANoteAPhraseHoldsRingsUntilItsStringIsStruckAgainOrLetGo() {
        var score = QuizGuitarScore(sampleRate: rate)
        let drill = FretboardDrill(notesPerBeat: 1, notes: [FretNote(string: 5, fret: 3), FretNote(string: 5, fret: 5),
                                                            FretNote(string: 4, fret: 3)])
        score.place(.drill(drill, bpm: 20), at: 0)
        XCTAssertEqual(score.notes.map(\.start), [0, 3_000, 6_000])
        XCTAssertEqual(score.notes.map(\.end), [3_000, 6_000, 9_000], "3 s each, past the 2.4 s a low G rings alone")
        XCTAssertEqual(score.notes.map(\.damp), [25, 25, 25])
    }

    func testANewChordLetsGoOfTheStringsItLeavesOutAndStrikesTheRestAgain() {
        var score = QuizGuitarScore(sampleRate: rate)
        score.place(.progression(Array(chords.prefix(2))), at: 0)
        let dStrum = GuitarPhrase.chord(root: 2, quality: .major).picks
        let gNotes = score.notes.filter { $0.start < 1_150 }
        XCTAssertEqual(gNotes.count, 6, "G sounds all six")
        for note in gNotes {
            let restruck = dStrum.first { $0.spot.string == note.string }
            let stopsAt = restruck.map { 1_150 + Int64(($0.time * rate).rounded()) } ?? 1_150
            XCTAssertEqual(note.end, stopsAt, "string \(note.string)")
            XCTAssertEqual(note.damp, 25, "string \(note.string)")
        }
        XCTAssertEqual(Set(gNotes.filter { $0.end == 1_150 }.map(\.string)), [3, 4, 5],
                       "the A and low E let go, and the D, D's first string, struck as the strum begins")
    }

    func testANewPhraseStopsWhatTheLastLeftSoundingAndDropsWhatItHadStillToPlay() {
        var score = QuizGuitarScore(sampleRate: rate)
        score.place(.progression(chords), at: 0)
        let before = score.notes
        score.place(.note(NeckSpot(string: 0, fret: 0)), at: 2_000)
        XCTAssertFalse(score.notes.contains { $0.start > 2_000 }, "Em and C were still to come")
        let kept = score.notes.dropLast()
        XCTAssertEqual(kept.map(\.start), before.filter { $0.start < 2_000 }.map(\.start))
        for note in kept {
            guard let was = before.first(where: { $0.start == note.start && $0.string == note.string }) else {
                XCTFail("string \(note.string) at \(note.start) wasn't placed before")
                continue
            }
            if was.end > 2_000 {
                XCTAssertEqual(note.end, 2_000, "D's string \(note.string), sounding till Em, stops at the new phrase")
                XCTAssertEqual(note.damp, 60, "as the hand lands")
            } else {
                XCTAssertEqual(note.end, was.end, "G's string \(note.string) had already stopped")
                XCTAssertEqual(note.damp, was.damp)
            }
        }
        XCTAssertEqual(kept.filter { $0.end == 2_000 }.count, 4, "D's four strings")
        XCTAssertEqual(score.notes.last, QuizGuitarScore.Note(string: 0, midi: 64, start: 2_000, end: 2_000 + rings(64),
                                                              damp: 150, share: 1))
    }

    func testStopDampsWhatSoundsOverSixtyMillisecondsAndDropsWhatWasStillToCome() {
        var score = QuizGuitarScore(sampleRate: rate)
        score.place(.interval(low, high), at: 0)
        score.stop(at: 500)
        XCTAssertEqual(score.notes.map(\.start), [0], "G3 was still to come")
        XCTAssertEqual(score.notes[0].end, 500)
        XCTAssertEqual(score.notes[0].damp, 60)
    }

    func testANoteTheAudioThreadIsDoneWithIsLetGo() {
        var score = QuizGuitarScore(sampleRate: rate, ringSeconds: 9)
        score.place(.note(low), at: 0)
        score.place(.note(high), at: 1_000)
        let version = score.version
        score.letGo(before: 1_059)
        XCTAssertEqual(score.notes.count, 2, "C3 is still dying away")
        XCTAssertEqual(score.version, version, "nothing let go, nothing new to hand over")
        score.letGo(before: 1_060)
        XCTAssertEqual(score.notes.map(\.start), [1_000], "60 ms after its stop")
        XCTAssertGreaterThan(score.version, version)
        let gone = 1_000 + rings(55) + 150
        score.letGo(before: gone - 1)
        XCTAssertEqual(score.notes.count, 1, "G3 is still dying away")
        score.letGo(before: gone)
        XCTAssertTrue(score.notes.isEmpty, "G3 has rung its time and died away")
    }

    func testANoteThatOutlastsItsRecordingIsLetGoWhenTheRecordingEnds() {
        var score = QuizGuitarScore(sampleRate: rate, ringSeconds: 1)
        score.place(.note(high), at: 0)
        score.letGo(before: 999)
        XCTAssertEqual(score.notes.count, 1)
        score.letGo(before: 1_000)
        XCTAssertTrue(score.notes.isEmpty, "the recording has run out before the hand let go")
    }

    /// Tomisin, on the phone (2026-12-19): the recordings rang on too long, the high strings most. The low E's
    /// open string rings 2.5 s and the high e's 12th fret 1.5 s, the notes between in proportion, then each is
    /// let go over 0.15 s, slower than the hand landing.
    func testEachNoteRingsForItsPitchsTimeThenIsLetGo() {
        XCTAssertEqual(QuizGuitarScore.ringSeconds(midi: 40), 2.5, accuracy: 1e-9, "E2, the low E's open string")
        XCTAssertEqual(QuizGuitarScore.ringSeconds(midi: 76), 1.5, accuracy: 1e-9, "E5, the high e's 12th fret")
        XCTAssertEqual(QuizGuitarScore.ringSeconds(midi: 58), 2.0, accuracy: 1e-9, "half way")
        XCTAssertEqual(QuizGuitarScore.ringSeconds(midi: 30), 2.5, accuracy: 1e-9, "held at the ends")
        XCTAssertEqual(QuizGuitarScore.ringSeconds(midi: 90), 1.5, accuracy: 1e-9)
        for midi in 40..<76 {
            XCTAssertGreaterThan(QuizGuitarScore.ringSeconds(midi: midi), QuizGuitarScore.ringSeconds(midi: midi + 1),
                                 "higher rings shorter, \(midi)")
        }
        var score = QuizGuitarScore(sampleRate: rate)
        score.place(.note(NeckSpot(string: 5, fret: 0)), at: 1_000)
        XCTAssertEqual(score.notes.map(\.end), [3_500], "the low E lets go 2.5 s on")
        XCTAssertEqual(score.notes.map(\.damp), [150], "over 0.15 s")
        score.place(.note(NeckSpot(string: 0, fret: 12)), at: 5_000)
        XCTAssertEqual(score.notes.last?.end, 6_500, "the high e's 12th fret 1.5 s on")
    }

    func testAStrumThinsOutFromTheTop() {
        var score = QuizGuitarScore(sampleRate: rate)
        score.place(.shape([0, 0, 1, 2, 2, 0]), at: 0)
        let ends = score.notes.map(\.end)
        XCTAssertEqual(ends, score.notes.map { $0.start + rings($0.midi) })
        XCTAssertEqual(ends, ends.sorted(by: >), "low E last, high e first: \(ends)")
        XCTAssertTrue(score.notes.allSatisfy { $0.damp == 150 })
    }

    func testEachNoteIsReadFromTheNearestRecordingWithTheMediumPick() throws {
        let medium = [GuitarBank.Given(midi: 52, values: [0.5, 0.5, 0.5]),
                      GuitarBank.Given(midi: 55, values: [0.25, 0.25, 0.25])]
        let hard = [GuitarBank.Given(midi: 52, values: [1, 1, 1]), GuitarBank.Given(midi: 55, values: [1, 1, 1])]
        let bank = GuitarBank.make(medium, hard: hard, sampleRate: 44_100)
        var score = QuizGuitarScore(sampleRate: 48_000)
        score.place(.note(NeckSpot(string: 3, fret: 4)), at: 100)
        let voices = score.voices(bank: bank, engineRate: 48_000)
        let voice = try XCTUnwrap(voices.first)
        XCTAssertEqual(voices.count, 1)
        XCTAssertEqual(voice.samples[0], 0.25, "F♯3 from the medium G3, a semitone away, not E3, two")
        XCTAssertEqual(voice.rate, pow(2, -1.0 / 12) * 44_100 / 48_000, accuracy: 1e-12)
        XCTAssertEqual(voice.start, 100)
        XCTAssertEqual(voice.end, 100 + Int64((QuizGuitarScore.ringSeconds(midi: 54) * 48_000).rounded()),
                       "the audio thread lets F♯3 go after its pitch's time")
        XCTAssertEqual(voice.damp, 7_200, "over 0.15 s")
        XCTAssertEqual(voice.gain, QuizGuitarScore.level(recording: 55), "at G3's recording's level")
        XCTAssertTrue(score.voices(bank: nil, engineRate: 48_000).isEmpty, "nothing plays before the notes load")
    }

    func testEachRecordingIsPlayedAtTheLevelThatBringsItToANoteAlonesLoudness() throws {
        let medium = GuitarBank.recorded + GuitarBank.mediumOnly
        XCTAssertEqual(QuizGuitarScore.recordedLoudness.keys.sorted(), medium, "every medium recording")
        for midi in medium {
            let recorded = try XCTUnwrap(QuizGuitarScore.recordedLoudness[midi])
            let level = Double(QuizGuitarScore.level(recording: midi))
            XCTAssertEqual(recorded + 20 * log10(level), QuizGuitarScore.noteLoudness, accuracy: 1e-4, "MIDI \(midi)")
        }
        XCTAssertGreaterThan(QuizGuitarScore.level(recording: 76), 1, "E5, the quietest, brought up")
        XCTAssertLessThan(QuizGuitarScore.level(recording: 43), 1, "G2, the loudest, brought down")
        XCTAssertLessThan(QuizGuitarScore.level(recording: 84), 1, "C6, recorded louder than E5, brought down")
        XCTAssertEqual(QuizGuitarScore.level(recording: 41), QuizGuitarScore.level(recording: 43),
                       "one the table doesn't know, taken to be as loud as the loudest")
    }

    func testEveryChangeMovesTheVersionOnSoTheFeedHandsItOver() {
        var score = QuizGuitarScore(sampleRate: rate)
        var last = score.version
        score.place(.note(low), at: 0)
        XCTAssertGreaterThan(score.version, last)
        last = score.version
        score.stop(at: 10)
        XCTAssertGreaterThan(score.version, last)
    }
}
