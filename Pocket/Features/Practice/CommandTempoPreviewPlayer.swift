import Foundation

/// A short, self-contained **metronome audio preview** (ADR 0071 R4): plays a steady click at a
/// given command tempo for a few seconds so you can *hear* what an exercise is aiming at straight
/// from its detail sheet — without opening the run screen and starting a real session. It owns its
/// **own** `StandaloneMetronomeEngine`, so a preview never disturbs a live practice engine, and it
/// **auto-stops** after `previewSeconds` (a preview, not a run — the full working→command→reach climb
/// stays on the run screen). No evaluation (ADR 0070): it's an audition, nothing is measured.
@MainActor
@Observable
final class CommandTempoPreviewPlayer {
    /// How long a preview plays before stopping itself, seconds — the top of the ADR 0071 5–10s window.
    static let previewSeconds = 10

    /// Internal, not private, so tests can read what a preview is set to play without starting it.
    let engine = StandaloneMetronomeEngine()
    private var stopTask: Task<Void, Never>?

    /// Whether a preview is currently sounding — drives the play/stop button glyph.
    var isPlaying: Bool { engine.transport == .playing }

    /// Toggle a preview of `exercise`'s click at `bpm`, as a run plays it (ADR 0365 D4): its meter, row
    /// and grouping (ADR 0326 D7), its subdivision and its swing. Start a fresh steady click
    /// (auto-stopping after `previewSeconds`), or stop one already sounding. Tapping mid-preview stops
    /// it; tapping again restarts cleanly at the current tempo.
    func toggle(bpm: Int, exercise: Exercise) {
        if isPlaying { stop(); return }
        arm(bpm: bpm, exercise: exercise)
        engine.start()
        stopTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.previewSeconds))
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    /// Set the click a preview plays, without starting it: `exercise`'s, at `bpm`.
    func arm(bpm: Int, exercise: Exercise) {
        engine.setClick(of: exercise)
        engine.setBPM(bpm)
    }

    /// Stop the preview and cancel its pending auto-stop. Idempotent — safe to call on disappear.
    func stop() {
        stopTask?.cancel()
        stopTask = nil
        engine.stop()
    }
}
