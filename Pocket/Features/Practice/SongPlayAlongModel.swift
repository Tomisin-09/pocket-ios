import AVFoundation
import Foundation
import Observation

/// Drives a **song-block play-along** in a routine (ADR 0066 / 0071): the audio-only counterpart of
/// `LoopRunModel`, but for a whole-song run-through rather than a looped region. A song block is an
/// open jam, so there is **no ramp** (ADR 0071) — one fixed play-along speed you set, applied to the
/// time-stretched audio and adjustable live. It owns a private `PracticeAudioEngine`, keeping a
/// Practice song run independent of the waveform screen, exactly as the loop run does.
///
/// **Completion is settings-driven.** By default the song **loops** (replays from the top when it
/// reaches the end) and only a Skip advances the routine — the "open jam" default. With *Loop song
/// blocks* off (`AppSettings.routineSongLoop`) it plays through once and then advances like any other
/// block via `onFinished`. Whole-song looping is done by **replaying on the natural end**, not by the
/// engine's crossfaded loop buffer — that buffer holds the whole region in memory, which is fine for a
/// short loop but hundreds of MB for a full song. A brief seam at the song boundary is natural for a
/// jam loop.
///
/// **No evaluation surface (ADR 0070):** it plays and reports position, nothing about how well.
@MainActor
@Observable
final class SongPlayAlongModel {

    enum Transport { case stopped, playing, paused }

    let song: Song
    private let engine = PracticeAudioEngine()

    private(set) var transport: Transport = .stopped
    /// Whether the song audio is still resolving/loading (imported file or demo sample).
    private(set) var isLoading = false
    /// True when the audio could not be opened — the bookmark no longer resolves or the file failed
    /// to read. The view says so and disables Start rather than offering a silent dead run.
    private(set) var loadFailed = false

    /// The fixed play-along speed as integer percent of original — set on Start and adjustable live;
    /// no ramp (ADR 0071).
    private(set) var percent = 100

    /// Whether the whole song loops (jam) vs plays through once — read from settings on Start.
    private var looping = true

    /// Fired once when a **non-looping** song reaches its natural end — the routine player hangs its
    /// auto-advance off this (a looping song never fires it; a Skip advances instead). `nil` standalone.
    var onFinished: (() -> Void)?

    private var fileAccess: SecurityScopedAccess?
    private var loaded = false

    /// The lock screen (ADR 0303): claimed on Start, held through pause, let go on stop or at the end of
    /// a song that doesn't loop. Its pause and play are the on-screen ones.
    private let nowPlaying = NowPlayingController()

    /// The practice log's clock (ADR 0324): how long the song has sounded on this visit, across every
    /// pause. Kept here rather than on the screen because a pause from the lock screen reaches the engine
    /// in the background, where a view's `onChange` may not run until the app comes back (ADR 0321 D2).
    @ObservationIgnored private var sounded = SoundedTime()

    init(song: Song) {
        self.song = song
        engine.onInterrupted = { [weak self] in self?.wasInterrupted() }
        // Whatever moved the transport — a button, the lock screen, a call (ADR 0323), the song ending —
        // the count follows what the engine is doing now.
        engine.onPlayingChange = { [weak self] in self?.syncSoundedTime() }
    }

    /// Bring the count up to what the engine is playing.
    private func syncSoundedTime() {
        if engine.isPlaying {
            sounded.began(at: .now, uptime: PlayClock.now)
        } else {
            sounded.ended(uptime: PlayClock.now)
        }
    }

    /// What this visit logs (ADR 0324): from when the song first sounded, for as long as it sounded,
    /// with every pause left out, then start over. `nil` when it never played. Taken by the screen on
    /// Done or at the song's end, never here: Skip and exit log nothing (ADR 0266 D4).
    func takeSoundedRun() -> DateInterval? { sounded.take(uptime: PlayClock.now) }

    /// A call or another app's audio has paused the engine (ADR 0323): the play-along pauses with it,
    /// keeping its place, so Play picks the song up where it stopped. Nothing resumes by itself.
    private func wasInterrupted() {
        guard transport == .playing else { return }
        transport = .paused
        pushNowPlaying()
    }

    var isRunning: Bool { transport != .stopped }
    /// Live playhead / total, in seconds — passthrough to the engine (observed through it).
    var currentTime: TimeInterval { engine.currentTime }
    var duration: TimeInterval { engine.duration }

    /// Playback-speed bounds as integer percent — `TempoMath`'s axis, one ceiling for every speed
    /// surface (ADR 0124).
    static let percentRange = TempoMath.percentRange

    /// Percent (of original) → time-stretch rate, clamped to the engine's playback bounds.
    static func rate(forPercent percent: Int) -> Double {
        (Double(percent) / 100).clamped(to: TempoMath.minSpeed...TempoMath.maxSpeed)
    }

    // MARK: - Audio loading

    /// Resolve the song's audio via `SongAudioResolver` — Pocket's own copy, else the legacy
    /// bookmark (held open for the run via `fileAccess`); the demo song renders the dev sample —
    /// mirroring `LoopRunModel`.
    /// Skipped in previews and once loaded. Seeds the working `percent` from the song's resume speed.
    func loadIfNeeded() async {
        percent = clampPercent(Int((song.resumeSpeed * 100).rounded()))
        guard !loaded, !isPreview else { return }
        isLoading = true
        defer { isLoading = false }
        if song.playsGeneratedSample {
            await loadDemoSample()
        } else {
            await loadImportedFile()
        }
        // The song's shift (ADR 0305 D4): a play-along plays the song as it's set to sound.
        engine.setPitch(semitones: song.heardShift)
        loaded = true
    }

    private func loadImportedFile() async {
        guard let resolved = SongAudioResolver.resolve(song) else {
            AudioPlumbing.log.error("Song play-along: audio could not be located — unavailable")
            loadFailed = true
            return
        }
        fileAccess = resolved.access
        SongAudioResolver.adoptIfNeeded(song, resolved: resolved)
        do {
            try await engine.load(url: resolved.url)
        } catch {
            AudioPlumbing.log.error("Song play-along: audio failed to load: \(error.localizedDescription)")
            loadFailed = true
        }
    }

    private func loadDemoSample() async {
        guard let sample = try? await SampleToneGenerator.makeDemoSample(duration: song.duration) else {
            AudioPlumbing.log.error("Song play-along: demo sample render failed — audio unavailable")
            loadFailed = true
            return
        }
        do {
            try await engine.load(url: sample.url)
        } catch {
            AudioPlumbing.log.error("Song play-along: demo sample failed to load: \(error.localizedDescription)")
            loadFailed = true
        }
    }

    // MARK: - Transport

    /// Start the play-along at the given fixed speed. In loop mode the song replays from the top on
    /// its natural end; otherwise the end advances the routine via `onFinished`.
    func start(percent: Int, loopWholeSong: Bool) {
        self.percent = clampPercent(percent)
        looping = loopWholeSong
        engine.setRate(Self.rate(forPercent: self.percent))
        engine.onReachedEnd = { [weak self] in self?.handleReachedEnd() }
        engine.play()
        transport = .playing
        nowPlaying.activate(onPlay: { [weak self] in if self?.transport == .paused { self?.toggle() } },
                            onPause: { [weak self] in if self?.transport == .playing { self?.toggle() } },
                            onToggle: { [weak self] in self?.toggle() })
        pushNowPlaying()
    }

    /// Pause / resume playback.
    func toggle() {
        switch transport {
        case .playing:
            engine.pause()
            transport = .paused
        case .paused:
            engine.play()
            transport = .playing
        case .stopped:
            break
        }
        pushNowPlaying()
    }

    /// End the run: stop the audio and release the session, back to setup.
    func stop() {
        engine.onReachedEnd = nil
        engine.stop()
        transport = .stopped
        nowPlaying.teardown()
    }

    /// Jump the playhead by `seconds` (± ), clamped to the song bounds.
    func skip(by seconds: TimeInterval) {
        engine.seek(toSeconds: (currentTime + seconds).clamped(to: 0...max(0, duration)))
        pushNowPlaying()
    }

    /// Change the live play-along speed (no ramp) — applies to the engine immediately.
    func setPercent(_ value: Int) {
        percent = clampPercent(value)
        engine.setRate(Self.rate(forPercent: percent))
        pushNowPlaying()
    }

    /// The song reached its natural end. Loop mode replays from the top (a jam); otherwise advance
    /// the routine. `handleReachedEnd` in the engine has already reset the playhead to 0.
    private func handleReachedEnd() {
        if looping {
            engine.play()
            pushNowPlaying()            // the clock goes back to 0:00 with the song
        } else {
            transport = .stopped
            nowPlaying.teardown()       // the song is over; the next block claims the lock screen itself
            onFinished?()
        }
    }

    /// Tell the lock screen where the song is. The clock runs at the play-along speed, as the song
    /// player's does (ADR 0025), so it keeps step with the audio between pushes.
    private func pushNowPlaying() {
        guard transport != .stopped else { return }
        nowPlaying.update(NowPlayingState(title: song.title, artist: song.artist, duration: duration,
                                          elapsedTime: currentTime, isPlaying: transport == .playing,
                                          speed: Self.rate(forPercent: percent)))
    }

    private func clampPercent(_ value: Int) -> Int {
        min(Self.percentRange.upperBound, max(Self.percentRange.lowerBound, value))
    }

    private var isPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }
}
