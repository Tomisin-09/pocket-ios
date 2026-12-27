import AVFoundation
import Foundation
import Observation

/// Drives a **loop training run** (ADR 0046, Phase B): the audio counterpart of the metronome
/// `StandaloneMetronomeEngine.run(ramp:)` that powers `ExerciseRunView`. It owns a private
/// `PracticeAudioEngine`, loops the song region, and steps the loop's playback **rate** through a
/// command-anchored `CommandRamp` — warm up → dwell → reach → back off — exactly as an exercise
/// climbs its click tempo, but in `×`-of-original (the ramp's plateaus are integer
/// percent-of-original, mapped here back to a rate).
///
/// The ramp's intervals are **seconds** (a loop has no metronome bars), so the run advances by
/// wall-clock elapsed *while playing* — what the player actually experiences — pausing the clock
/// with the transport. Owning its own engine keeps a Practice run independent of the waveform
/// screen's engine, mirroring `ExerciseRunView`'s isolation.
@MainActor
@Observable
final class LoopRunModel {

    enum Transport { case stopped, playing, paused }

    /// What's looped: a loop's region, or a stretch of a song with no loop of its own (ADR 0289).
    private enum Region {
        case loop(Loop)
        /// Fractions of the song, as a loop's `start` and `end` are.
        case span(Song, start: Double, end: Double)
    }

    private let region: Region
    let engine = PracticeAudioEngine()      // internal so a test can read it

    private(set) var transport: Transport = .stopped
    /// Completed loop passes this run — the ramp's interval clock (one pass = one step). Read from
    /// the engine's rate-independent `loopIteration`, so a plateau holds a fixed number of *reps*
    /// regardless of the tempo it plays at.
    private(set) var elapsedReps = 0
    /// The current playback speed as integer percent-of-original (the ramp's live plateau value).
    private(set) var currentPercent = 100
    /// Whether the song audio is still resolving/loading (imported file or demo sample).
    private(set) var isLoading = false
    /// True when the audio could not be opened — the bookmark no longer resolves (file
    /// moved/deleted, access revoked) or the file failed to read. The run screen says so
    /// and disables Start instead of offering a silent dead run (audit 2026-07-05).
    private(set) var loadFailed = false

    private var ramp: CommandRamp?
    private var timer: Timer?
    private var fileAccess: SecurityScopedAccess?
    private var loaded = false

    /// The lock screen, for a **ramp run** (ADR 0303): claimed on Start, held through pause, let go on
    /// stop. An audition never claims it here: what the lock screen's pause means for one is its
    /// wrapper's call (`ContinuousLoopPlayer`), and a ten-second preview ends before it matters.
    private let nowPlaying = NowPlayingController()
    /// The lock screen's clock: a loop has no timeline of its own, so it reads time spent sounding.
    @ObservationIgnored private var clock = PlayClock()

    /// Fired once when the ramp reaches its natural end (the last plateau's final pass), and only
    /// then — a *manual* `stop()` never invokes it. The routine player (ADR 0066, slice 3) hangs
    /// its auto-advance off this. `nil` for a standalone `LoopRunView`. Not persisted.
    var onFinished: (() -> Void)?
    /// How the owner of an **audition or a slice** ends one an interruption has cut (ADR 0323):
    /// `ContinuousLoopPlayer` stops it as its lock screen's pause does. With no hook, it stops. A ramp
    /// run never reaches this; it pauses itself.
    var onInterrupted: (() -> Void)?

    init(loop: Loop) {
        region = .loop(loop)
        engine.onInterrupted = { [weak self] in self?.wasInterrupted() }
    }

    /// A stretch of `song`, from `start` to `end` as fractions of it, looped the way a loop's region is:
    /// *Watch it on the neck* for a section or the whole song (ADR 0289).
    init(song: Song, start: Double, end: Double) {
        region = .span(song, start: start, end: end)
        engine.onInterrupted = { [weak self] in self?.wasInterrupted() }
    }

    /// The engine has paused itself under an interruption (ADR 0323). A ramp run pauses with it and
    /// holds its place, as the on-screen pause does, so Resume carries on up the same staircase.
    private func wasInterrupted() {
        if ramp != nil {
            if transport == .playing { toggle() }
        } else if let onInterrupted {
            onInterrupted()
        } else if transport == .playing {
            stop()
        }
    }

    /// The song being played. Read through the region rather than kept, so a loop's is read when the audio
    /// loads, as it always was.
    private var song: Song? {
        switch region {
        case .loop(let loop): loop.song
        case .span(let song, _, _): song
        }
    }

    var isRunning: Bool { transport != .stopped }

    /// What the lock screen calls this run: the loop over its song, or for a stretch of a song with no
    /// loop of its own, the song over its artist.
    var lockScreenLabel: NowPlayingLabel {
        switch region {
        case .loop(let loop):
            .loop(named: loop.name, songTitle: loop.song?.title, artist: loop.song?.artist)
        case .span(let song, _, _):
            NowPlayingLabel(title: song.title, subtitle: song.artist)
        }
    }

    /// The live playback speed as a fraction of original (× of original tempo).
    var currentSpeed: Double { Self.rate(forPercent: currentPercent) }

    /// The plateau the run is currently holding — the staircase highlight cursor. `nil` when not
    /// running (the stopped preview reads at one even weight). Driven by loop passes (the ramp's
    /// `.bars` interval reinterpreted as reps, ADR 0046 Phase B).
    func currentPlateau(in ramp: CommandRamp) -> Int? {
        guard isRunning else { return nil }
        return ramp.currentPlateauIndex(elapsedBars: elapsedReps, elapsedSeconds: 0)
    }

    /// Percent (of original) → time-stretch rate, clamped to the engine's playback bounds. The
    /// pure seam the run driver applies each tick — unit-tested rather than the audio itself.
    static func rate(forPercent percent: Int) -> Double {
        (Double(percent) / 100).clamped(to: TempoMath.minSpeed...TempoMath.maxSpeed)
    }

    // MARK: - Audio loading

    /// Resolve the song's audio and arm the loop region. Imported songs resolve their
    /// security-scoped bookmark (held open for the run via `fileAccess`); the demo song renders
    /// the dev sample — mirroring `WaveformPracticeModel.loadAudio`. Skipped in previews and once
    /// loaded.
    func loadIfNeeded() async {
        guard !loaded, !isPreview else { return }
        isLoading = true
        defer { isLoading = false }
        if let song, !song.playsGeneratedSample {
            await loadImportedFile(song: song)
        } else {
            await loadDemoSample()
        }
        armRegion()
        applyPitch()
        loaded = true
    }

    private func loadImportedFile(song: Song) async {
        guard let resolved = SongAudioResolver.resolve(song) else {
            AudioPlumbing.log.error("Loop run: song audio could not be located — unavailable")
            loadFailed = true
            return
        }
        fileAccess = resolved.access
        SongAudioResolver.adoptIfNeeded(song, resolved: resolved)
        do {
            try await engine.load(url: resolved.url)
        } catch {
            AudioPlumbing.log.error("Loop run: song audio failed to load: \(error.localizedDescription)")
            loadFailed = true
        }
    }

    private func loadDemoSample() async {
        let duration = song?.duration ?? 0
        guard let sample = try? await SampleToneGenerator.makeDemoSample(duration: duration) else {
            AudioPlumbing.log.error("Loop run: demo sample render failed — audio unavailable")
            loadFailed = true
            return
        }
        do {
            try await engine.load(url: sample.url)
        } catch {
            AudioPlumbing.log.error("Loop run: demo sample failed to load: \(error.localizedDescription)")
            loadFailed = true
        }
    }

    /// Loop the engine on the region, in seconds, against the loaded file's duration, or on `stretch` while
    /// one is set (ADR 0376).
    private func armRegion() {
        guard engine.duration > 0 else { return }
        if let stretch {
            engine.setLoop(start: stretch.lowerBound, end: stretch.upperBound)
            return
        }
        let bounds: (start: Double, end: Double) = switch region {
        case .loop(let loop): (loop.start, loop.end)
        case .span(_, let start, let end): (start, end)
        }
        engine.setLoop(start: bounds.start * engine.duration, end: bounds.end * engine.duration)
    }

    /// **A stretch looped in place of the region** (ADR 0376 D3), in song seconds: *Count the new part* plays
    /// only the part a loop has grown by, with its lead-in. `nil` loops the region.
    private var stretch: ClosedRange<TimeInterval>?

    /// Loop `stretch` from its start, or the region again from its start with `nil`. Only while stopped: the
    /// count reads a stop as the end of a pass, so a stretch never starts in the middle of one. Before the
    /// audio has loaded it's kept, and armed with the load.
    func setStretch(_ stretch: ClosedRange<TimeInterval>?) {
        guard transport == .stopped, stretch != self.stretch else { return }
        self.stretch = stretch
        guard loaded, !loadFailed else { return }
        armRegion()
        if let start = engine.loopRegion?.start { engine.seek(toSeconds: start) }
    }

    // MARK: - Transport

    /// Start the run: arm the ramp, seed the rate at its warm-up floor, and play the looping
    /// region. The ramp advances by completed loop passes, polled on the tick clock.
    func start(ramp: CommandRamp) {
        self.ramp = ramp
        elapsedReps = 0
        applyRate(forReps: 0, ramp: ramp)
        engine.play()
        transport = .playing
        startTimer()
        clock.reset()
        clock.run(at: PlayClock.now)
        // The lock screen's pause is the on-screen one: the run holds its place and resumes from it.
        nowPlaying.activate(onPlay: { [weak self] in if self?.transport == .paused { self?.toggle() } },
                            onPause: { [weak self] in if self?.transport == .playing { self?.toggle() } },
                            onToggle: { [weak self] in self?.toggle() })
        pushNowPlaying()
    }

    /// Audition the looping region at a **fixed** rate for a pre-start preview (ADR 0071 R4b) — no
    /// ramp, no rep clock, so you *hear* the loop before running it. Reuses the loaded region; the
    /// caller (a `LoopAudioPreviewPlayer`) auto-stops it after a few seconds. No-op unless stopped and
    /// the audio actually loaded, so a failed load never plays silence.
    func startAudition(percent: Int) {
        guard transport == .stopped, loaded, !loadFailed else { return }
        currentPercent = percent
        engine.setRate(Self.rate(forPercent: percent))
        engine.play()
        transport = .playing
    }

    /// Adjust the audition playback rate **live** — the ear-training tempo control (ADR 0104). Stores
    /// the percent (so a next `startAudition` could seed from it) and, while sounding, pushes the new
    /// rate to the engine so slowing/speeding takes effect mid-listen. No-op semantics outside an
    /// audition are fine: it just records the value.
    func setAuditionPercent(_ percent: Int) {
        currentPercent = percent
        guard transport == .playing else { return }
        engine.setRate(Self.rate(forPercent: percent))
    }

    /// The song's own shift (ADR 0305 D4), which every run of its audio plays at. Read through the region
    /// each time, so an edit to the song is heard from the next `applyPitch`.
    var songShift: Int { song?.heardShift ?? 0 }

    /// Active listening's key (D3), on top of the song's. 0 everywhere else.
    private var sessionShift = 0

    /// Move the audio by `semitones` from the song as it plays (ADR 0305 D1): Active listening's key. The
    /// engine plays the two added, never more than six from the recording. Held by the engine, so it stays
    /// across stops and slices and is gone with this model.
    func setSessionShift(_ semitones: Int) {
        sessionShift = semitones
        applyPitch()
    }

    /// Write the song's shift and the session's onto the engine: on load, and when either changes.
    private func applyPitch() {
        engine.setPitch(semitones: KeyShift.total(song: songShift, session: sessionShift))
    }

    // MARK: - Count the notes (ADR 0225)

    /// The loop's clock at this instant, for a tap. `nil` unless the region is looping. Read in actions,
    /// never in a body (ADR 0153).
    func loopClock() -> LoopClockReading? { engine.loopClock() }

    /// Bumped by every slice and every stop, so only the newest slice's end is reported.
    private var sliceToken = 0
    /// The stretch of the song the newest slice plays, for its clock; `nil` once it has ended or been cut.
    private var sliceWindow: (start: TimeInterval, length: TimeInterval)?

    /// Play the song from just before `first` through the moment of `last` (song seconds) at `percent`,
    /// once: one tap's slice when they're the same, a phrase ending on `last` when not (ADR 0227 D2).
    /// Only while stopped: the naming sheet stops the loop first, and a slice never plays over it.
    /// `onFinished` fires when this slice ends on its own, and not if a newer slice or a stop cut it short.
    /// Returns whether it started.
    @discardableResult
    func playSlice(from first: TimeInterval, to last: TimeInterval, percent: Int,
                   onFinished: (@MainActor @Sendable () -> Void)? = nil) -> Bool {
        guard transport == .stopped, loaded, !loadFailed,
              let window = AudioSlice.window(from: first, to: last, duration: engine.duration) else { return false }
        sliceToken += 1
        let token = sliceToken
        let started = engine.playSlice(from: window.start, length: window.length,
                                       rate: Self.rate(forPercent: percent)) { [weak self] in
            guard let self, token == self.sliceToken else { return }
            sliceWindow = nil
            onFinished?()
        }
        sliceWindow = started ? window : nil
        return started
    }

    /// The slice's clock while one plays, for the strip's ring. Read in a `TimelineView` leaf, never in
    /// a body (ADR 0153).
    func sliceClock() -> SliceClockReading? {
        sliceWindow.flatMap { engine.sliceClock(start: $0.start, length: $0.length) }
    }

    /// Cut a slice short. Never touches a playing loop.
    func stopSlice() {
        sliceToken += 1
        sliceWindow = nil
        engine.stopSlice()
    }

    /// Pause / resume the run. The rep counter rides the engine's render position, so it freezes on
    /// pause and resumes on play with no extra bookkeeping.
    func toggle() {
        switch transport {
        case .playing:
            engine.pause()
            transport = .paused
            stopTimer()
            clock.hold(at: PlayClock.now)
        case .paused:
            engine.play()
            transport = .playing
            startTimer()
            clock.run(at: PlayClock.now)
        case .stopped:
            break
        }
        pushNowPlaying()
    }

    /// Turn the song down under a take, or back up (ADR 0414 D1).
    func setSongDuck(_ gain: Float) { engine.setSongDuck(gain) }

    /// End the run: stop the audio, release the session, and reset to setup.
    func stop() {
        engine.stop()
        engine.setSongDuck(1)           // a take never outlives the audio it's played over
        transport = .stopped
        elapsedReps = 0
        ramp = nil
        stopTimer()
        nowPlaying.teardown()           // a no-op for an audition, which never claimed it
        clock.reset()
    }

    /// Tell the lock screen where a ramp run is. Only a run that claimed it is shown (`NowPlayingHub`).
    private func pushNowPlaying() {
        guard ramp != nil else { return }
        let label = lockScreenLabel
        nowPlaying.update(NowPlayingState(title: label.title, artist: label.subtitle, duration: 0,
                                          elapsedTime: clock.elapsed(at: PlayClock.now),
                                          isPlaying: transport == .playing, speed: 1))
    }

    // MARK: - Tick

    private func tick() {
        guard transport == .playing, let ramp else { return }
        elapsedReps = engine.loopIteration
        applyRate(forReps: elapsedReps, ramp: ramp)
        if ramp.isFinished(elapsedBars: elapsedReps, elapsedSeconds: 0) {
            stop()
            // Natural end of the ramp — let an observing session player advance. After `stop()`
            // (which clears the ramp) and never in `stop()` itself, so a manual stop stays silent.
            onFinished?()
        }
    }

    /// Read the ramp's plateau at `reps` and push it to the engine when it changes.
    private func applyRate(forReps reps: Int, ramp: CommandRamp) {
        let percent = ramp.bpm(elapsedBars: reps, elapsedSeconds: 0)
        guard percent != currentPercent || reps == 0 else { return }
        currentPercent = percent
        engine.setRate(Self.rate(forPercent: percent))
    }

    private var isPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
