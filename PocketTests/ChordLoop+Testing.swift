@testable import Pocket

extension ChordLoop {
    /// A loop of one chord a bar (`nil` an empty bar), as every loop was before ADR 0372 split them.
    init(chords: [LoopChord?], key: Int, rhythm: ChordRhythm) {
        self.init(bars: chords.map { LoopBar($0) }, key: key, rhythm: rhythm)
    }

    /// The same, with a rhythm for the sound that plays it.
    init(chords: [LoopChord?], on sound: ChordSound, _ rhythm: ChordRhythm) {
        self.init(bars: chords.map { LoopBar($0) }, key: 0, rhythm: .default, sound: sound)
        picked = rhythm
    }
}

extension MetronomeTimeline.Beat {
    /// The beats of `bars` on a toy clock: 1 000 frames to a beat from frame 10 000, the *and* 500 after, so a millisecond
    /// is a frame at 60 BPM.
    static func toy(bars: Range<Int>, perBar: Int = 4) -> [Self] {
        bars.flatMap { bar in
            (0..<perBar).map { index in
                let sample = Int64(10_000 + (bar * perBar + index) * 1_000)
                return Self(sample: sample, indexInBar: index, beatsPerBar: perBar, andSample: sample + 500,
                            framesPerBeat: 1_000)
            }
        }
    }
}

/// A strike of a chord at a frame, for a test that plays the hands by themselves.
struct Struck {
    let frame: Int64
    let strike: ChordStrike
    let chord: LoopChord

    init(_ frame: Int64, _ strike: ChordStrike, _ chord: LoopChord) {
        (self.frame, self.strike, self.chord) = (frame, strike, chord)
    }
}
