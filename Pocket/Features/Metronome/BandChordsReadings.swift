#if DEBUG
import SwiftUI

/// The keys' readings while they play, for a phone pass with the screen off (`docs/audio-gotchas.md`):
/// strikes this play, how many were placed late, the slice the phone last asked for, the look-ahead
/// that called for and the most it reached this play (with the screen off). Under them the fills
/// (`FillProbe`): the longest wait between two, the most the render head jumped, the click's clock against
/// the engine's, and the latest late strikes with what their fills saw. Debug builds only.
struct BandChordsReadings: View {
    let chords: MetronomeChords

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { _ in
            let readings = chords.readings
            let rate = chords.voice.sampleRate
            let milliseconds = { (frames: Int64) in Int((Double(frames) / rate * 1_000).rounded()) }
            VStack(alignment: .leading, spacing: 2) {
                Text("Debug · late \(readings.late) of \(readings.strikes) strikes · slice \(readings.latestSlice)"
                     + " · look-ahead \(milliseconds(readings.horizon)) ms,"
                     + " most \(milliseconds(readings.mostHorizon)) ms")
                Text(Self.fills(readings.probe))
                ForEach(Array(readings.probe.late.enumerated()), id: \.offset) { _, late in
                    Text(Self.line(late))
                }
            }
            .font(.pocketMono(.caption2))
            .foregroundStyle(PocketColor.textSecondary)
        }
    }

    private static func fills(_ probe: FillProbe.Readings) -> String {
        let drift = probe.drift.map { "\($0.lowerBound) to \($0.upperBound)" } ?? "none"
        let ahead = probe.chordsAhead.map { "\($0.lowerBound) to \($0.upperBound) ms" } ?? "none"
        let waking = String(format: "%d ms at %.2f s", probe.longestWaitWaking,
                            Double(probe.longestWaitWakingAfter) / 1_000)
        return "Fills · longest wait \(probe.longestWait) ms, waking \(waking)"
            + " · most idle \(probe.longestIdle), lock \(probe.longestLockWait), click \(probe.longestClick),"
            + " band \(probe.longestBand) ms · jump \(probe.largestJump) ms · drift \(drift) · chords ahead \(ahead)"
    }

    private static func line(_ late: FillProbe.Late) -> String {
        let since = late.since.map {
            String(format: "%.2f s after %@", Double($0.milliseconds) / 1_000, $0.woke ? "waking" : "sleeping")
        } ?? "before sleeping"
        return "Late \(late.howLate) ms, \(since) · wait \(late.wait) ms (idle \(late.idle), lock \(late.lockWait)),"
            + " head moved \(late.moved) ms, slice \(late.slice) ms"
    }
}
#endif
