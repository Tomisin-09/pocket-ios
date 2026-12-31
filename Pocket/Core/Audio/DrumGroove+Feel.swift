import Foundation

/// Where a groove's hits land in a beat (ADR 0390 D2). Where the click plays a note the drums land on it, so the two
/// are never a hair apart. Where it doesn't, the groove keeps its own swing, on the smallest notes it writes: its
/// sixteenths if it has any, its eighths if not. A triplet plays as written whatever the swing (ADR 0361 D2).
extension DrumGroove {

    func sample(of place: Place, in beat: MetronomeTimeline.Beat) -> Int64 {
        switch place {
        case .onBeat: return beat.sample
        case .and: return offbeat(in: beat)
        case .thirds(let thirds): return beat.sample + Self.frames(Double(thirds) / 3 * beat.framesPerBeat)
        case .fourths(let fourth): return sixteenth(fourth, in: beat)
        case .eighths(let eighth): return thirtySecond(eighth, in: beat)
        }
    }

    /// The three sixteenths after `beat`, for the chords over it (ADR 0431 D4): where the groove's own fall. Over one on
    /// triplets, such as Jazz, the *and* is the last of them, where the ride skips, and the *e* and the *a* halfway either side.
    func offbeats(in beat: MetronomeTimeline.Beat) -> [Int64] {
        guard hits(beatsPerBar: beat.beatsPerBar)?.contains(where: { $0.place == .thirds(2) }) == true else {
            return (1...3).map { sixteenth($0, in: beat) }
        }
        let skip = 2.0 / 3
        return [skip / 2, skip, (1 + skip) / 2].map { beat.sample + Self.frames($0 * beat.framesPerBeat) }
    }

    /// The *and*: the click's own where it plays one, or by the groove's swing if it writes nothing smaller.
    private func offbeat(in beat: MetronomeTimeline.Beat) -> Int64 {
        guard swing != .straight, !isFinerThanEighths, beat.ticksPerBeat % 2 != 0 else { return beat.andSample }
        return beat.sample + Self.frames(swing.ratio * beat.framesPerBeat)
    }

    /// The *e* falls in the half before the *and*, the *a* in the half after. 0 is the beat itself, and 4 the next.
    private func sixteenth(_ fourth: Int, in beat: MetronomeTimeline.Beat) -> Int64 {
        let half = offbeat(in: beat)
        let before = Double(half - beat.sample)
        let split = beat.ticksPerBeat % 4 == 0 ? beat.swing : swing.ratio
        switch fourth {
        case 0: return beat.sample
        case 1: return beat.sample + Self.frames(split * before)
        case 3: return half + Self.frames(split * (beat.framesPerBeat - before))
        case 4: return beat.sample + Self.frames(beat.framesPerBeat)
        default: return half
        }
    }

    /// A thirty-second falls halfway between the sixteenths either side of it, wherever those swing to (ADR 0425 D5).
    private func thirtySecond(_ eighth: Int, in beat: MetronomeTimeline.Beat) -> Int64 {
        (sixteenth(eighth / 2, in: beat) + sixteenth(eighth / 2 + 1, in: beat)) / 2
    }

    /// Its own notes decide, never its fill's: they set the swing, and a fill takes its groove's (ADR 0426 D5).
    private var isFinerThanEighths: Bool { hits.contains { $0.place.isFinerThanAnEighth } }

    private static func frames(_ frames: Double) -> Int64 { Int64(frames.rounded()) }
}
