import Foundation

/// The guitar's two hands on the chords' notes (ADR 0362 D4): the fretting hand holds a chord's shape and
/// the strumming hand crosses its strings. Each string is one voice. A string struck again stops its last
/// note over 25 ms, and so does a string left out of a down-strum or of the first stroke of a new chord. A
/// muted strum stops every string over 60 ms, then gives each string it crosses a choked pick; its two
/// takes alternate, downs and ups each in turn. A picked note (ADR 0431 D2) stops only its own string. Pure: `ChordSchedule`
/// holds one and hands it its notes.
struct GuitarHand: Sendable {

    let sampleRate: Double
    /// The chord the fretting hand holds, and the notes its shape gives each string.
    private var held: LoopChord?
    private var strings: [Int?] = []
    /// Muted strums played so far, down and up.
    private var mutedDowns = 0
    private var mutedUps = 0

    /// `seconds` in frames at `sampleRate`, at least one.
    static func frames(_ seconds: Double, _ sampleRate: Double) -> Int64 {
        max(1, Int64((seconds * sampleRate).rounded()))
    }

    init(sampleRate: Double) { self.sampleRate = sampleRate }

    /// One strike at `start`, its strings each a few milliseconds on: what it stops and what it sounds. One with a length
    /// ends under the hand.
    mutating func play(_ strike: ChordStrike, _ chord: LoopChord, at start: Int64, framesPerBeat: Double,
                       notes: inout [ChordSchedule.Note]) {
        let stroke = strike.stroke
        let newChord = chord != held
        if newChord || strings.isEmpty {
            strings = GuitarStrumming.strings(root: chord.pitchClass, quality: chord.quality)
        }
        held = chord
        let rate = sampleRate
        let reaching = { (delay: Double) in start + Int64((delay * rate).rounded()) }
        let handStop = Self.frames(GuitarStrumming.handStopSeconds, sampleRate)
        if stroke.isMuted {
            let take = stroke == .mutedDown ? mutedDowns % 2 : mutedUps % 2
            if stroke == .mutedDown { mutedDowns += 1 } else { mutedUps += 1 }
            Self.stop(Set(strings.indices), at: start, damp: handStop, in: &notes)
            let lasts = Self.frames(GuitarStrumming.mutedSeconds, sampleRate)
            for string in GuitarStrumming.crossed(strings, by: stroke, take: take) {
                let sounds = reaching(string.delay)
                notes.append(ChordSchedule.Note(midi: string.midi, start: sounds, end: sounds + lasts,
                                                voice: .muted(string.string, take: take), damp: 1))
            }
            return
        }
        let restrike = Self.frames(GuitarStrumming.restrikeSeconds, sampleRate)
        let crossed = GuitarStrumming.crossed(strings, by: stroke)
        if stroke == .strumDown || newChord {
            Self.stop(Set(strings.indices).subtracting(crossed.map(\.string)), at: start, damp: restrike, in: &notes)
        }
        let end = strike.end(from: start, framesPerBeat: framesPerBeat)
        for string in crossed {
            let sounds = reaching(string.delay)
            Self.stop([string.string], at: sounds, damp: restrike, in: &notes)
            notes.append(ChordSchedule.Note(midi: string.midi, start: sounds, end: end.map { max($0, sounds) } ?? .max,
                                            voice: .string(string.string, hard: strike.isLoud),
                                            gain: GuitarStrumming.gain(of: stroke) * strike.gain, damp: handStop))
        }
    }

    /// Stop what `strings` are still sounding at `sample`, over `damp` frames.
    private static func stop(_ strings: Set<Int>, at sample: Int64, damp: Int64, in notes: inout [ChordSchedule.Note]) {
        for index in notes.indices where notes[index].start <= sample && notes[index].end > sample {
            guard case .string(let string, _) = notes[index].voice, strings.contains(string) else { continue }
            notes[index].end = sample
            notes[index].damp = damp
        }
    }
}
