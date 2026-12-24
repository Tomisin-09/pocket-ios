import Foundation

/// What *Check they line up* plays: the picked loop, on the player's own recording, round and round (ADR 0395 D7).
///
/// Its player is made on the first **Play**, since a player is an audio engine (ADR 0388). Nothing it plays is
/// practice, so nothing is logged: `takeSoundedRun()` is never read.
@MainActor
@Observable
final class LineUpSound {

    private var player: ContinuousLoopPlayer?
    /// Between the old place and the new one, so the button doesn't read **Play** for a moment on every move.
    private var isMoving = false
    @ObservationIgnored private var restart: Task<Void, Never>?

    var isPlaying: Bool { isMoving || (player?.isPlaying ?? false) }
    var isLoading: Bool { player?.isLoading ?? false }
    /// The recording couldn't be found. Known once **Play** has looked for it.
    var isUnavailable: Bool { player?.isUnavailable ?? false }

    /// Play `stretch` of `song`, in its seconds, or stop.
    func toggle(_ stretch: ClosedRange<TimeInterval>, of song: Song) {
        if isPlaying { return stop() }
        // A song, a routine or the metronome can be sounding under this sheet. The lock screen's own pause stops
        // whichever.
        NowPlayingHub.shared.perform(.pause)
        let player = player ?? ContinuousLoopPlayer(song: song, from: 0, to: song.duration)
        self.player = player
        player.focus(on: stretch)
        player.toggle()
    }

    /// The loop has moved while it plays. Several taps are one move: it starts from the new place once they stop.
    ///
    /// Told even when nothing's playing: the recording can still be opening, or be paused from the lock screen, and what
    /// it plays next is wherever the loop is by then.
    func move(to stretch: ClosedRange<TimeInterval>) {
        guard isPlaying else {
            player?.focus(on: stretch)
            return
        }
        restart?.cancel()
        restart = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled, let self, let player, player.isPlaying else { return }
            isMoving = true
            player.focus(on: stretch)
            player.toggle()
            // It starts on a later turn of the main actor.
            try? await Task.sleep(for: .milliseconds(100))
            isMoving = false
        }
    }

    func stop() {
        restart?.cancel()
        restart = nil
        isMoving = false
        player?.stop()
    }
}
