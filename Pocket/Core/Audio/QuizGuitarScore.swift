import Foundation

/// The quiz guitar's timeline (ADR 0378 D6): every string placed so far, on the sample the audio thread
/// plays it at, and where each stops. A string struck again stops its last note over 25 ms, and so does a
/// string a phrase lets go of (ADR 0362 D4). A new phrase stops whatever the last left sounding, as the
/// hand lands on the strings (60 ms), and drops whatever the last still had to play, so one question's
/// sound never runs on under the next one's, beyond a note already being let go, which takes 0.15 s.
///
/// **A note rings for a time set by its pitch, then the hand lets it go** (`ringSeconds(midi:)`). The
/// recordings ring on for four to six seconds, and on the phone (2026-12-19) Tomisin heard that as too
/// long, single notes and chords alike, the high strings most: they're brought up the most to a note
/// alone's loudness, up to 9.6 dB for E5, and their tails come up with them. A note a phrase holds rings
/// until a lift stops it instead: Hear's, for as long as the drill writes it (ADR 0381).
///
/// **Every note alone is as loud as the next.** The recordings aren't: at their loudest 400 ms, G2 comes in
/// at −15.3 LUFS and E5 at −32.6, and C6 back up at −17.8. The band only ever strums them, and a strum
/// sounds like a guitar that way; a quiz plays a note alone, where E5 would come 17 LU under G2. So each
/// recording is brought from its own loudness to `noteLoudness`, here only: the band plays them as they are.
///
/// Pure: `QuizGuitar` keeps one in a `NotesFeed`, which hands its notes to a `NoteRenderer` whenever they
/// change and keeps each set alive until the audio thread has moved past it.
struct QuizGuitarScore: Sendable {

    /// Where a note alone lands at its loudest 400 ms, K-weighted (ITU-R BS.1770), in LUFS: about as hard as
    /// the band's guitar strums an open chord. A strum shares it between its strings (`GuitarPhrase`).
    static let noteLoudness = -23.0

    /// Each medium recording's loudest 400 ms at full scale, K-weighted, in LUFS, as measured: the 13 both
    /// picks were recorded for, then G5, B♭5 and C6 (ADR 0381). `QuizGuitarRenderTests` holds the recordings
    /// to it.
    static let recordedLoudness: [Int: Double] = [
        40: -21.9, 43: -15.3, 46: -20.2, 49: -23.2, 52: -20.7, 55: -18.0, 58: -23.8,
        61: -24.3, 64: -25.7, 67: -24.5, 70: -26.5, 73: -27.3, 76: -32.6,
        79: -24.6, 82: -23.2, 84: -17.8
    ]

    /// What the recording of `midi` is played at, so a note alone lands at `noteLoudness`. One the table
    /// doesn't know is taken to be as loud as the loudest, so it never comes in over the rest.
    static func level(recording midi: Int) -> Float {
        let loudness = recordedLoudness[midi] ?? loudestRecording
        return Float(pow(10, (noteLoudness - loudness) / 20))
    }

    private static let loudestRecording = recordedLoudness.values.max() ?? noteLoudness

    /// How long the low E's open string rings before the hand lets it go, and the high e's 12th fret: the
    /// two ends of the recording (D6). The notes between ring for times in proportion to their pitch, so a
    /// strum thins out from the top, as a guitar's does.
    static let lowestRing = 2.5
    static let highestRing = 1.5
    /// How long a note takes to die away once let go: slower than the hand landing on the strings (60 ms),
    /// so a note fades rather than stops.
    static let letGoSeconds = 0.15

    /// How long a note at `midi` rings before it's let go: `lowestRing` at E2, `highestRing` at E5 and above.
    static func ringSeconds(midi: Int) -> Double {
        let along = min(max(Double(midi - 40) / Double(76 - 40), 0), 1)
        return lowestRing + (highestRing - lowestRing) * along
    }

    /// One string sounding, on the timeline.
    struct Note: Equatable, Sendable {
        let string: Int
        let midi: Int
        var start: Int64
        /// Where its damping begins: where the hand lets it go (`ringSeconds(midi:)`), or sooner where it's
        /// stopped. `Int64.max` would ring until stopped.
        var end: Int64 = .max
        /// How many frames it takes to die away once stopped: at least 1.
        var damp: Int64 = 1
        /// Its share of a note alone's level, as the phrase picks it: 1 alone, 1/√n of n picked together.
        let share: Float
    }

    let sampleRate: Double
    /// The longest a recorded note sounds, in frames, so one that has rung out is let go.
    let ringFrames: Int64
    private(set) var notes: [Note] = []
    /// Moves on whenever `notes` changes, so the feed hands the audio thread a new set.
    private(set) var version = 0

    init(sampleRate: Double, ringSeconds: Double = ChordSchedule.ringSeconds) {
        self.sampleRate = sampleRate
        ringFrames = Int64(ringSeconds * sampleRate)
    }

    /// What happens at a moment of a phrase.
    private enum Event {
        case lift([Int])
        case pick(NeckSpot, share: Float, held: Bool)

        /// At one moment, the hand lets go before a string is picked.
        var rank: Int {
            switch self {
            case .lift: 0
            case .pick: 1
            }
        }
    }

    /// Play `phrase` from `start`, a sample the audio thread hasn't reached.
    mutating func place(_ phrase: GuitarPhrase, at start: Int64) {
        stop(at: start)
        let rate = sampleRate
        let sample = { (seconds: Double) in start + Int64((seconds * rate).rounded()) }
        var events = phrase.lifts.map { (sample: sample($0.time), event: Event.lift($0.strings)) }
        events += phrase.picks.map {
            (sample: sample($0.time), event: Event.pick($0.spot, share: $0.share, held: $0.held))
        }
        let ordered = events.enumerated().sorted { lhs, rhs in
            (lhs.element.sample, lhs.element.event.rank, lhs.offset)
                < (rhs.element.sample, rhs.element.event.rank, rhs.offset)
        }
        let restrike = GuitarHand.frames(GuitarStrumming.restrikeSeconds, sampleRate)
        let letGo = GuitarHand.frames(Self.letGoSeconds, sampleRate)
        for (_, timed) in ordered {
            switch timed.event {
            case .lift(let strings):
                stop(Set(strings), at: timed.sample, damp: restrike)
            case let .pick(spot, share, held):
                guard let midi = GuitarPhrase.midi(spot) else { continue }
                stop([spot.string], at: timed.sample, damp: restrike)
                let rings = GuitarHand.frames(Self.ringSeconds(midi: midi), sampleRate)
                notes.append(Note(string: spot.string, midi: midi, start: timed.sample,
                                  end: held ? .max : timed.sample + rings, damp: letGo, share: share))
            }
        }
        version += 1
    }

    /// Stop everything from `sample` on, as the hand lands on the strings: what sounds dies away over
    /// 60 ms, and what was still to be picked is dropped.
    mutating func stop(at sample: Int64) {
        let handStop = GuitarHand.frames(GuitarStrumming.handStopSeconds, sampleRate)
        notes.removeAll { $0.start >= sample }
        for index in notes.indices where notes[index].end > sample {
            notes[index].end = sample
            notes[index].damp = handStop
        }
        version += 1
    }

    /// Forget the notes the audio thread is done with: died away once stopped, or rung out.
    mutating func letGo(before rendered: Int64) {
        let count = notes.count
        notes.removeAll { note in
            (note.end != .max && note.end + note.damp <= rendered) || note.start + ringFrames <= rendered
        }
        if notes.count != count { version += 1 }
    }

    /// Stop what `strings` are sounding at `sample`, over `damp` frames.
    private mutating func stop(_ strings: Set<Int>, at sample: Int64, damp: Int64) {
        for index in notes.indices where strings.contains(notes[index].string)
            && notes[index].start <= sample && notes[index].end > sample {
            notes[index].end = sample
            notes[index].damp = damp
        }
    }
}

/// The quiz guitar's notes as the audio thread plays them (ADR 0378 D6): the band's recordings, read by the
/// band's renderer.
extension QuizGuitarScore: PlayedNotes {

    /// The notes are loaded before a phrase can be placed: nothing waits for them.
    mutating func becomeReady(with bank: GuitarBank) {}

    /// There are no beats to pass: each fill only lets go of what the audio thread is done with.
    mutating func pass(beats: [MetronomeTimeline.Beat], reach: DroneSchedule.Reach) {
        letGo(before: reach.rendered)
    }

    func voices(bank: GuitarBank?, engineRate: Double) -> [NoteRenderer.Note] {
        Self.voices(notes, bank: bank, engineRate: engineRate)
    }

    /// Each note from the recorded note nearest it, with the medium pick, brought to a note's loudness.
    static func voices(_ notes: [Note], bank: GuitarBank?, engineRate: Double) -> [NoteRenderer.Note] {
        guard let bank else { return [] }
        return notes.compactMap { note in
            bank.note(midi: note.midi, hard: false, engineRate: engineRate).map { recorded in
                NoteRenderer.Note(samples: recorded.sample.samples, frames: recorded.sample.frames,
                                  rate: recorded.rate, start: note.start, end: note.end,
                                  gain: note.share * level(recording: recorded.sample.midi), damp: note.damp)
            }
        }
    }
}
