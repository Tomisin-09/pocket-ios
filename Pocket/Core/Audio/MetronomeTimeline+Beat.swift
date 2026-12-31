import Foundation

extension MetronomeTimeline {

    /// One beat as the band reads it: where it falls in the bar, where its *and* falls, how long it is,
    /// and what click withdrawal does to its bar.
    struct Beat: Equatable, Sendable {
        let sample: Int64
        /// 0 is the downbeat.
        let indexInBar: Int
        let beatsPerBar: Int
        /// Halfway to the next beat, swung as the click's eighths are: on a click in eighths the *and*
        /// is a tick and takes its swing; on sixteenths it is the beat's third sixteenth, which swing
        /// leaves where it is; on quarters and triplets it is halfway, straight. Placed at the tempo of
        /// the moment, so a tempo change before it arrives moves it by a fraction of that change.
        let andSample: Int64
        /// One of the count-in's beats (`countInBeats`): nothing that isn't playing yet comes in on it.
        var countsIn = false
        /// The beat's length in frames, at the tempo of the moment: where a triplet's notes fall
        /// (ADR 0361 D2).
        var framesPerBeat: Double = 0
        /// What click withdrawal leaves of the beat's bar (ADR 0132): the drums thin with the click
        /// (ADR 0361 D4). `.full` with no withdrawal running.
        var withdrawal: ClickWithdrawal.Level = .full
        /// The click's ticks to a beat, and where the second of each pair of them lands (0.5 when it doesn't swing):
        /// where it plays sixteenths, a groove's land on them (ADR 0390 D2).
        var ticksPerBeat = 1
        var swing = 0.5
        /// The bar of the chords' loop that begins here, put on a downbeat for the drums by `ChordSchedule.marking`.
        /// `nil` with no chords playing.
        var chords: ChordsBar?
        /// Where the groove playing puts the three sixteenths between this beat and the next, for the chords, put on by
        /// `DrumSchedule.marking`. Empty with no drums playing.
        var offbeats: [Int64] = []

        var isDownbeat: Bool { indexInBar == 0 }

        /// Where a chord struck `fourth` fourths of the beat on goes (ADR 0431 D4): with the drums, or by the click's own
        /// swing with none playing.
        func sample(ofFourth fourth: Int) -> Int64 {
            offbeats.indices.contains(fourth - 1) ? offbeats[fourth - 1] : sample(ofPart: fourth, of: 4, swung: true)
        }
    }

    /// Which bar of the chords' loop a bar is: what a fill waits for (ADR 0426 D3).
    struct ChordsBar: Equatable, Sendable {
        /// 0 is the loop's first.
        let index: Int
        /// The bars in the loop.
        let count: Int

        var isFirst: Bool { index == 0 }
        var isLast: Bool { index == count - 1 }
    }
}

extension ChordSchedule {

    /// `beats`, each downbeat saying which bar of the loop it begins. The scheduler fills the chords first, so what they
    /// did at a downbeat is known when the drums come to it (ADR 0426 D3).
    func marking(_ beats: [MetronomeTimeline.Beat]) -> [MetronomeTimeline.Beat] {
        beats.map { beat in
            guard beat.isDownbeat, let passed = downbeats.last(where: { $0.sample == beat.sample }),
                  let bar = passed.bar else { return beat }
            var marked = beat
            marked.chords = MetronomeTimeline.ChordsBar(index: bar, count: passed.loop.bars.count)
            return marked
        }
    }
}

extension DrumSchedule {

    /// `beats`, each saying where the groove that will play on it puts the notes between the beats. The scheduler fills the
    /// chords first, and a groove waiting to be heard comes in with the next downbeat, so it's asked beat by beat.
    func marking(_ beats: [MetronomeTimeline.Beat]) -> [MetronomeTimeline.Beat] {
        var heard = playing ? groove : nil
        return beats.map { beat in
            if beat.isDownbeat { heard = nextGroove(after: heard) }
            guard let heard, heard.fits(beatsPerBar: beat.beatsPerBar) else { return beat }
            var marked = beat
            marked.offbeats = heard.offbeats(in: beat)
            return marked
        }
    }
}
