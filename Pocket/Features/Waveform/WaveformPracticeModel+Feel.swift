import Foundation

// MARK: - Feeling the song (ADR 0441)

/// The two haptics that follow the song rather than confirm a tap. Each has a switch of its own in Settings ▸ Sound & feel, off
/// until it's turned on, and both stop with **Haptics**. What's gone over is worked out in the pure `SongLines`.
extension WaveformPracticeModel {

    /// Where each bar starts, as fractions of the song. None without a tempo and a 1, as with the gridlines (ADR 0051).
    var barLines: [Double] { beatGrid.filter(\.isDownbeat).map(\.fraction) }

    /// Where what's going round starts, saved as a loop or only marked out. `nil` with nothing going round.
    var roundStart: Double? { duration > 0 ? engine.loopRegion.map { $0.start / duration } : nil }

    /// One display frame of the song playing on: a tap as it comes to a bar. `bars` is handed in, because working them out has no
    /// place on a 120 Hz path.
    func feelBar(from old: Double, to new: Double, bars: [Double]) {
        guard !bars.isEmpty, engine.isPlaying, !isScrubbing, duration > 0 else { return }
        if SongLines.reachesBar(bars, from: old, to: new, loopStart: roundStart, aSecond: 1 / duration) {
            haptic(.medium)
        }
    }

    /// The playhead under a finger on the waveform: where it goes, and a tick for what it goes over.
    func scrub(to fraction: Double) {
        seekToFraction(fraction)
        feelDrag(to: fraction)
    }

    /// The same on the minimap, where the bars are too close together to be told apart.
    func scrubMinimap(to fraction: Double) {
        if dragFelt == nil, AppSettings.hapticsWhileDragging {
            dragFelt = (DragDetents(landmarks: landmarkCandidates()), nil)
        }
        scrub(to: fraction)
    }

    /// What's under the finger is worked out once for each touch. Nothing moves while it's down.
    func beginFeelingDrag() {
        guard AppSettings.hapticsWhileDragging else { return }
        let visible = viewport.end - viewport.start
        dragFelt = (DragDetents(landmarks: landmarkCandidates(), beats: beatGrid, visible: visible), nil)
    }

    func endFeelingDrag() { dragFelt = nil }

    /// Nothing for the first step, which is the playhead coming to the finger.
    private func feelDrag(to fraction: Double) {
        guard let drag = dragFelt else { return }
        dragFelt?.last = fraction
        guard let last = drag.last, let felt = drag.detents.felt(from: last, to: fraction) else { return }
        haptic(felt == .landmark ? .light : .selection)
    }
}
