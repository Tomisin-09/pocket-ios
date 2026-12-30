import AVFoundation

/// The standalone metronome's **plumbing** — the `AVAudioEngine` lifecycle, the look-ahead
/// driver timer, and the lock-screen / Control Center push — split out of
/// `StandaloneMetronomeEngine.swift` for file length (like the `+Automator` config split).
/// The transport (`start` / `pause` / `resume` / `stop`) and the beat/grid math stay in the
/// core file; this is the machinery they drive, so these handles are internal, not private.
extension StandaloneMetronomeEngine {

    #if DEBUG
    /// How many have been made since launch, so a test can tell that drawing a screen made none (ADR 0388).
    private(set) static var madeSoFar = 0
    /// The last of them, for a test that has just opened a screen and can't reach into it.
    private(set) static weak var lastMade: StandaloneMetronomeEngine?
    #endif

    /// Counts this one, in a Debug build.
    func countMade() {
        #if DEBUG
        Self.madeSoFar += 1
        Self.lastMade = self
        #endif
    }

    /// The primary play/pause/resume control: stopped → play, playing → pause,
    /// paused → resume.
    func toggle() {
        switch transport {
        case .stopped: start()
        case .playing: pause()
        case .paused: resume()
        }
    }

    /// Call this click by the exercise it plays for (ADR 0402), at once if it's on the lock screen already.
    func nameOnLockScreen(_ name: String) {
        guard name != lockScreenName else { return }
        lockScreenName = name
        pushNowPlaying()
    }

    /// Take the lock screen as a play begins, and answer its play and pause. A preview leaves it alone (ADR 0430 D4).
    func claimLockScreen() {
        guard bandHost != .preview else { return }
        nowPlaying.activate(onPlay: { [weak self] in self?.resume() },
                            onPause: { [weak self] in self?.pause() },
                            onToggle: { [weak self] in self?.toggle() })
        pushNowPlaying()
    }

    /// Push the click's state to the lock screen / Control Center.
    func pushNowPlaying() {
        guard transport != .stopped, bandHost != .preview else { return }
        nowPlaying.update(lockScreenState)
    }

    /// The title is what it plays for (ADR 0402), the secondary line is the live tempo + meter, and the rate freezes the
    /// clock when paused.
    var lockScreenState: NowPlayingState {
        NowPlayingState(title: lockScreenName, artist: "\(bpm) BPM · \(timeSignature.name)", duration: 0,
                        elapsedTime: elapsed, isPlaying: transport == .playing, speed: 1)
    }

    /// The main-thread driver: the session clock, the ramp and the dots. Added in the **common**
    /// modes so it keeps running while a scroll view tracks a finger (`scheduledTimer` uses the
    /// default mode only). The clicks don't depend on it (ADR 0325).
    func startTimer() {
        stopTimer()
        let timer = Timer(timeInterval: 0.02, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    /// Returns whether it runs.
    func startEngineIfNeeded() -> Bool {
        AudioPlumbing.startIfNeeded(engine, label: "metronome")
    }

    func configureSession() {
        // Claim the shared session for this run — released by `stop()`, and paired by the transport
        // guards on both (one lease per run). The lease is what stops an *outgoing* run screen
        // deactivating the session an incoming one has just activated (ADR 0129 device pass, bug 1);
        // it is taken before the guard below because the claim holds whatever the category is.
        AudioPlumbing.retainSession()
        // Don't stomp a record-capable session an armed take set up (ADR 0069): the metronome plays
        // fine under `.playAndRecord`, and forcing `.playback` here mid-run would kill the in-flight
        // recording. The guard used to live inline here, on the assumption that `PracticeAudioEngine`
        // configures once at load and so didn't need it; that assumption was wrong, so it now lives
        // in `ensurePlaybackSession` and every producer gets it. The restore to `.playback` after a
        // take ends is still done explicitly by `RecordingController`, not here.
        AudioPlumbing.ensurePlaybackSession(label: "metronome")
    }
}
