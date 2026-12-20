import XCTest
@testable import Pocket

/// The quiz guitar on the audio thread (ADR 0378 D6), rendered offline as the band's tests render the band,
/// with no real-time engine: a phrase placed by the real score and feed lands a slice and a little past
/// what has been rendered, reaches the output on its samples, and stops the last phrase over 60 ms. Then the
/// shipped notes: every spot a drill reaches, open to the 24th fret, plays from the recording nearest it,
/// each recording is as loud as the score has it, every note alone is as loud as the next, and no phrase
/// clips or hits harder or softer than a note alone.
final class QuizGuitarRenderTests: XCTestCase {

    private let rate = 44_100.0

    /// The shipped notes, decoded once for every test that plays them.
    private static let shipped = GuitarBank.load()

    /// The player as `QuizGuitar` runs it, without an engine: the audio thread asked for `slice` frames at a
    /// time from engine sample 0, and a phrase placed as `QuizGuitar.place` places it.
    private struct Rig {
        let renderer = NoteRenderer()
        let slice: Int
        var feed = NotesFeed<QuizGuitarScore>()
        var out: [Float] = []

        init(bank: GuitarBank, rate: Double, slice: Int = 441) {
            self.slice = slice
            feed.begin(QuizGuitarScore(sampleRate: rate), bank: bank, renderer: renderer)
            feed.fill(renderer: renderer, render: 0, offset: 0, beats: [])
        }

        mutating func render(to frames: Int) {
            while out.count < frames {
                let start = out.count
                let count = min(slice, frames - start)
                out += [Float](repeating: 0, count: count)
                out.withUnsafeMutableBufferPointer { buffer in
                    guard let base = buffer.baseAddress else { return }
                    _ = renderer.render(nodeSample: Int64(start), count: count, into: base + start)
                }
            }
        }

        /// Place `phrase`, returning the sample it starts on.
        mutating func play(_ phrase: GuitarPhrase) -> Int {
            var start: Int64 = 0
            feed.fill(renderer: renderer, render: 0, offset: 0, beats: [])
            feed.update(renderer: renderer, render: 0) { score, reach in
                score.place(phrase, at: reach.safe)
                start = reach.safe
            }
            return Int(start)
        }
    }

    /// Every recording a steady 1 for three seconds: what reaches the output is each note's level from its
    /// first sample, whatever rate it is read at.
    private func steady() -> GuitarBank {
        let values = [Float](repeating: 1, count: 3 * 44_100)
        let notes = GuitarBank.recorded.map { GuitarBank.Given(midi: $0, values: values) }
        return GuitarBank.make(notes, sampleRate: rate)
    }

    /// What the recording of `midi` is played at: a steady 1 from it reaches the output at this.
    private func level(_ midi: Int) -> Float {
        QuizGuitarScore.level(recording: midi)
    }

    // MARK: - When

    func testAPhraseIsPlacedASliceAndALittlePastWhatHasBeenRendered() {
        var awake = Rig(bank: steady(), rate: rate)
        awake.render(to: 4_410)
        XCTAssertEqual(awake.play(.note(NeckSpot(string: 3, fret: 5))),
                       4_410 + DroneFeed.smallestSlice + Int(DroneFeed.marginPadding),
                       "a 10 ms slice: the smallest the margin allows for, and a little")
        var locked = Rig(bank: steady(), rate: rate, slice: 4_096)
        locked.render(to: 8_192)
        XCTAssertEqual(locked.play(.note(NeckSpot(string: 3, fret: 5))), 8_192 + 4_096 + Int(DroneFeed.marginPadding),
                       "a locked phone's 85 ms slice, and a little")
    }

    func testAStrumReachesTheOutputOnItsSamplesElevenMillisecondsAString() {
        var rig = Rig(bank: steady(), rate: rate)
        rig.render(to: 441)
        let start = rig.play(.shape([3, 5, 5, nil, nil, nil]))
        rig.render(to: start + 4_410)
        let share = Float((1 / 3.0).squareRoot())
        // C4 from the C♯4 recording, a semitone away, then E4 and G4 from their own.
        let (gString, bString, eString) = (share * level(61), share * level(64), share * level(67))
        let gap = Int((GuitarStrumming.downGap * rate).rounded())
        XCTAssertEqual(rig.out[start - 1], 0, "nothing before its first sample")
        XCTAssertEqual(rig.out[start], gString, accuracy: 1e-5, "the G string on its sample")
        XCTAssertEqual(rig.out[start + gap - 1], gString, accuracy: 1e-5)
        XCTAssertEqual(rig.out[start + gap], gString + bString, accuracy: 1e-5, "then the B")
        XCTAssertEqual(rig.out[start + 2 * gap - 1], gString + bString, accuracy: 1e-5)
        XCTAssertEqual(rig.out[start + 2 * gap], gString + bString + eString, accuracy: 1e-5, "then the e")
    }

    func testTheSecondNoteOfAnIntervalComesTheGapAfterTheFirst() {
        var rig = Rig(bank: steady(), rate: rate)
        rig.render(to: 441)
        let start = rig.play(.interval(NeckSpot(string: 4, fret: 3), NeckSpot(string: 3, fret: 5)))
        let second = start + Int((GuitarPhrase.intervalGap * rate).rounded())
        let letGo = Int(GuitarHand.frames(GuitarStrumming.restrikeSeconds, rate))
        rig.render(to: second + letGo + 441)
        // C3 from the C♯3 recording, G3 from its own.
        let (cThree, gThree) = (level(49), level(55))
        XCTAssertEqual(rig.out[second - 1], cThree, accuracy: 1e-5, "C3 alone")
        XCTAssertEqual(rig.out[second], cThree + gThree, accuracy: 1e-5, "G3 0.8 s on, as C3 begins to let go")
        XCTAssertEqual(rig.out[second + letGo], gThree, accuracy: 1e-5, "G3 alone 25 ms on")
    }

    func testANewPhraseStopsTheLastOverSixtyMilliseconds() {
        var rig = Rig(bank: steady(), rate: rate)
        rig.render(to: 441)
        let first = rig.play(.note(NeckSpot(string: 0, fret: 0)))
        rig.render(to: first + 22_050)
        let second = rig.play(.note(NeckSpot(string: 5, fret: 0)))
        let damp = Int(GuitarHand.frames(GuitarStrumming.handStopSeconds, rate))
        rig.render(to: second + damp + 441)
        let (eFour, eTwo) = (level(64), level(40))
        XCTAssertEqual(rig.out[second - 1], eFour, accuracy: 1e-5, "the first rings up to the second")
        XCTAssertEqual(rig.out[second], eFour + eTwo, accuracy: 1e-5, "and begins to die as the second comes in")
        XCTAssertEqual(rig.out[second + damp / 2], eFour / 2 + eTwo, accuracy: 1e-3, "half way")
        XCTAssertEqual(rig.out[second + damp], eTwo, accuracy: 1e-5, "gone 60 ms on: the second alone")
    }

    // MARK: - The shipped notes

    /// Every spot a drill reaches, open to the 24th fret, plays from a recording a semitone or less away up
    /// to C♯6, the high e's 21st fret. Above it, C6 read faster: Meta recorded the high e no higher (ADR 0381).
    func testEverySpotOnTheNeckPlaysFromTheRecordingNearestIt() throws {
        let bank = try XCTUnwrap(Self.shipped)
        for string in 0..<6 {
            for fret in DrillContentLimits.frets {
                let midi = try XCTUnwrap(GuitarPhrase.midi(NeckSpot(string: string, fret: fret)))
                let (sample, readRate) = try XCTUnwrap(bank.note(midi: midi, hard: false, engineRate: rate))
                if midi <= 85 {
                    XCTAssertLessThanOrEqual(abs(sample.midi - midi), 1, "string \(string) fret \(fret)")
                } else {
                    XCTAssertEqual(sample.midi, 84, "string \(string) fret \(fret): from C6")
                }
                XCTAssertEqual(readRate, pow(2, Double(midi - sample.midi) / 12), accuracy: 1e-12)
            }
        }
    }

    /// Each recording is as loud as `QuizGuitarScore.recordedLoudness` has it, so each is brought to a note's
    /// loudness by the right amount: a note recorded again fails here until the table is measured again.
    func testEachRecordingIsAsLoudAsTheScoreHasIt() throws {
        let bank = try XCTUnwrap(Self.shipped)
        XCTAssertEqual(bank.medium.map(\.midi), GuitarBank.recorded + GuitarBank.mediumOnly)
        for sample in bank.medium {
            let values = Array(UnsafeBufferPointer(start: sample.samples, count: sample.frames))
            let measured = Self.loudestMoment(values, rate: sample.sampleRate)
            let table = try XCTUnwrap(QuizGuitarScore.recordedLoudness[sample.midi], "MIDI \(sample.midi)")
            XCTAssertEqual(measured, table, accuracy: 0.1, "MIDI \(sample.midi) at \(Self.lufs(measured))")
        }
    }

    /// Every note from E2 to E6, the open low E to the high e's 24th fret, played alone as a quiz or Hear
    /// plays it, hits within `noteSpread` of `QuizGuitarScore.noteLoudness`, whichever recording it is read
    /// from and at whatever rate, and peaks under −1 dBFS. A note sounds the same on any string that has it,
    /// so each is played once.
    func testEveryNoteAloneIsAsLoudAsTheNext() throws {
        let bank = try XCTUnwrap(Self.shipped)
        var spots: [Int: NeckSpot] = [:]
        for string in 0..<6 {
            for fret in DrillContentLimits.frets {
                let spot = NeckSpot(string: string, fret: fret)
                if let midi = GuitarPhrase.midi(spot), spots[midi] == nil { spots[midi] = spot }
            }
        }
        XCTAssertEqual(spots.keys.sorted(), Array(40...88))
        for (midi, spot) in spots.sorted(by: { $0.key < $1.key }) {
            let heard = heard(.note(spot), bank: bank)
            let loudness = Self.loudestMoment(heard, rate: rate)
            XCTAssertEqual(loudness, QuizGuitarScore.noteLoudness, accuracy: Self.noteSpread,
                           "MIDI \(midi) at \(Self.lufs(loudness))")
            XCTAssertLessThan(Self.peak(heard), -1, "MIDI \(midi) peaks under −1 dBFS")
        }
    }

    /// Each kind of phrase from the shipped notes: none peaks above −1 dBFS, and each hits within
    /// `phraseSpread` of a note alone, so a round doesn't jump in level from a note to a chord. E5, brought
    /// up the most, is in two of them.
    func testNoPhraseClipsAndEachIsAboutAsLoudAsOneNote() throws {
        let bank = try XCTUnwrap(Self.shipped)
        let low = NeckSpot(string: 4, fret: 3)
        let high = NeckSpot(string: 3, fret: 5)
        let phrases: [(String, GuitarPhrase)] = [
            ("C3 then G3", .interval(low, high)),
            ("C3 and G3 together", .interval(low, high, together: true)),
            ("E4 and E5 together", .interval(NeckSpot(string: 1, fret: 5), NeckSpot(string: 0, fret: 12),
                                             together: true)),
            ("a triad on the top three", .shape([3, 5, 5, nil, nil, nil])),
            ("the top three at the 12th fret", .shape([12, 12, 12, nil, nil, nil])),
            ("open E", .shape([0, 0, 1, 2, 2, 0])),
            ("G, D, Em, C", .progression([LoopChord(letter: 4), LoopChord(letter: 1),
                                          LoopChord(letter: 2, quality: .minor), LoopChord(letter: 0)]))
        ]
        for (name, phrase) in phrases {
            let heard = heard(phrase, bank: bank)
            let loudness = Self.loudestMoment(heard, rate: rate)
            XCTAssertLessThan(Self.peak(heard), -1, "\(name) peaks under −1 dBFS")
            XCTAssertEqual(loudness, QuizGuitarScore.noteLoudness, accuracy: Self.phraseSpread,
                           "\(name) at \(Self.lufs(loudness))")
        }
    }

    // MARK: - Measuring

    /// How far, in LU, a note alone may hit from `QuizGuitarScore.noteLoudness`.
    static let noteSpread = 0.5
    /// How far, in LU, a phrase may hit from a note alone. A chord hits a little harder, up to 1.6 LU in
    /// G, D, Em, C: its strings an octave apart, open E's three Es, add up to more than their power. Its
    /// share being wrong would be 7.8.
    static let phraseSpread = 2.0

    /// `phrase` played from `bank`, from its first sample to two seconds past its last pick.
    private func heard(_ phrase: GuitarPhrase, bank: GuitarBank) -> [Float] {
        var rig = Rig(bank: bank, rate: rate)
        rig.render(to: 441)
        let start = rig.play(phrase)
        rig.render(to: start + Int((phrase.lastPick + 2) * rate))
        return Array(rig.out[start...])
    }

    /// The loudest 400 ms of `samples`, K-weighted, in LUFS, looked for every 10 ms: EBU's maximum momentary
    /// loudness. How hard a note or a phrase hits, not how long it rings, which is what a round's level
    /// jumping would be heard as.
    private static func loudestMoment(_ samples: [Float], rate: Double) -> Double {
        let weighted = DrumRenderTests.kWeighted(samples, rate: rate)
        var squares = [Double](repeating: 0, count: weighted.count + 1)
        for index in weighted.indices { squares[index + 1] = squares[index] + weighted[index] * weighted[index] }
        let block = Int(0.4 * rate)
        let step = Int(0.01 * rate)
        let lastStart = max(0, weighted.count - block)
        // A loop with typed lets: CI's Xcode 16.4 gave up type-checking this as one `map { … }.max() ?? 0`.
        // Starting from 0 changes nothing: a sum of squares never falls, so no window's power is below it.
        var loudest = 0.0
        for start in stride(from: 0, through: lastStart, by: step) {
            let end = min(weighted.count, start + block)
            let power: Double = (squares[end] - squares[start]) / Double(block)
            if power > loudest { loudest = power }
        }
        return -0.691 + 10 * log10(loudest + 1e-20)
    }

    /// The highest sample of `samples`, in dBFS.
    private static func peak(_ samples: [Float]) -> Float {
        20 * log10(samples.reduce(Float(0)) { max($0, abs($1)) })
    }

    private static func lufs(_ value: Double) -> String {
        "\(value.formatted(.number.precision(.fractionLength(1)))) LUFS"
    }
}
