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
        }
    }

    /// The *and*: the click's own where it plays one, or by the groove's swing if it writes nothing smaller.
    private func offbeat(in beat: MetronomeTimeline.Beat) -> Int64 {
        guard swing != .straight, !writesSixteenths, beat.ticksPerBeat % 2 != 0 else { return beat.andSample }
        return beat.sample + Self.frames(swing.ratio * beat.framesPerBeat)
    }

    /// The *e* falls in the half before the *and*, the *a* in the half after.
    private func sixteenth(_ fourth: Int, in beat: MetronomeTimeline.Beat) -> Int64 {
        let half = offbeat(in: beat)
        let before = Double(half - beat.sample)
        let split = beat.ticksPerBeat % 4 == 0 ? beat.swing : swing.ratio
        switch fourth {
        case 1: return beat.sample + Self.frames(split * before)
        case 3: return half + Self.frames(split * (beat.framesPerBeat - before))
        default: return half
        }
    }

    private var writesSixteenths: Bool { hits.contains { $0.place.isSixteenth } }

    private static func frames(_ frames: Double) -> Int64 { Int64(frames.rounded()) }
}
