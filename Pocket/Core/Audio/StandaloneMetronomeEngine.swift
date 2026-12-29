import AVFoundation
import Observation
import QuartzCore

/// The **standalone** metronome's audio engine (ADR 0043, slice 3). Unlike the in-song
/// click (which rides a song's playback clock through `PracticeAudioEngine`), this owns
/// its **own** `AVAudioEngine` and reuses `ClickVoice` + the pure `MetronomeBeats`
/// generator: there is no song to follow, so it generates its own grid from a tempo and a
/// time signature and sounds it on the audio hardware clock.
///
/// **Steadiness comes from the sample clock.** Every click is scheduled at an *absolute*
/// sample position on the click node's timeline (`MetronomeTimeline`), so the tempo is locked to
/// the audio hardware and can't wander with timer jitter. The look-ahead is filled by
/// `MetronomeScheduler` on its own thread (ADR 0325), so a busy or scrolling main thread can't
/// starve it. The on-screen **flash** is derived from the same render clock, shifted back by the
/// output latency so the lit dot lands on the click you actually hear rather than leading it.
///
/// Three transport states, two clocks. **Stopped → playing → paused**: pausing freezes the
/// session and silences the click but keeps it resumable; stopping zeroes everything. A
/// **wall-clock** session timer (`elapsed`, accumulated across pause/resume) is the ephemeral
/// tracker and a tempo change never resets it. The **sample-clock** grid starts fresh on a start or
/// a resume; a tempo change splices into it and a meter change waits for the next downbeat, so
/// nothing already queued is ever taken back (ADR 0325). Lock-screen / Control Center play-pause is wired through the
/// shared `NowPlayingController`, and the `audio` background mode (ADR 0025) keeps the click sounding while locked.
/// The beat math is the unit-tested `MetronomeBeats` / `TimeSignature`.
@MainActor
@Observable
final class StandaloneMetronomeEngine {

    /// Where the transport is. `playing` and `paused` both hold a live session; only
    /// `stopped` has a zeroed clock.
    enum Transport { case stopped, playing, paused }

    /// Tempo bounds — the same musical range tap-tempo clamps to
    /// (`TempoMath.minTapBPM...maxTapBPM`), so a dialled and a tapped tempo agree.
    /// `nonisolated` so pure helpers (the log slider scale) and tests can read this
    /// constant off the main actor.
    nonisolated static let bpmRange: ClosedRange<Int> = 30...300

    /// The free-play launch tempo — the default `bpm`, the automator's floor, and `reset()`'s target.
    nonisolated static let defaultBPM = 90

    /// The command-tempo prefill when creating an exercise fresh in Practice (V1 feedback #3) — a
    /// deliberately conservative "fastest you can play it cleanly" starting point, distinct from the
    /// free-play `defaultBPM`. The automator "Save as exercise" seam overrides it with the
    /// discovered breakdown tempo, so this only seeds a hand-created drill.
    nonisolated static let defaultCommandBPM = 50

    private(set) var transport: Transport = .stopped {
        didSet { if transport != oldValue { onTransport?() } }
    }
    /// Fired as the transport changes, or a ramp the tempo, with the app in front or not (ADR 0405 D9).
    @ObservationIgnored var onTransport: (() -> Void)?
    /// When it last started.
    @ObservationIgnored private(set) var startedAt: Date?
    /// Working tempo (absolute BPM). Set only via `setBPM`/`adjustBPM` (clamped); observable.
    private(set) var bpm = defaultBPM
    /// How the bar is counted and filled (ADR 0326): the meter, the beat row, grouping, subdivision and
    /// swing, as one value whose rules are tested without audio. Written only through `changeFeel`;
    /// read through the accessors below and the `+Feel` split.
    private(set) var feel = ClickFeel()
    /// The current meter: its beats, note value and name.
    var timeSignature: TimeSignature { feel.signature }
    /// What each beat of the bar sounds as, downbeat first (ADR 0325). Kept apart from the meter so an
    /// edited row doesn't change the meter's name; always as long as the meter has beats.
    var beatStates: [BeatState] { feel.beats }
    /// Sub-beat clicks per beat (ADR 0043, slice 5) — `.none`, eighths, triplets, sixteenths.
    var subdivision: Subdivision { feel.subdivision }

    // Automator (ADR 0043, slice 4) — an optional ramp that climbs the BPM over the sitting. The live ramp
    // math is the pure `MetronomeAutomator`; when on, the ramp drives `bpm` each tick toward the ceiling. The
    // config is read by the views and written through the setters in the `+Automator` split (so internal, not
    // `private(set)`): don't set it from the UI directly; go through `setAutomator…` so validation runs.
    var automatorEnabled = false
    var automatorStepBPM = 5
    var automatorIntervalCount = 4
    var automatorUnit: MetronomeIntervalUnit = .bars
    var automatorCeiling = 110
    /// Loaded exercise's **command** tempo (ADR 0045); `nil` ⇒ free-play linear ramp. When set
    /// the ramp is command-anchored (warm-up → dwell → summit → backoff).
    var automatorCommandBPM: Int?
    /// The explicit training routine a Practice run drives (ADR 0046): a `CommandRamp` handed
    /// straight to the engine, overriding the free-play automator as the tempo driver so
    /// training bypasses the automator setters (the 0045 coupling). Don't set from the UI — go
    /// through `run(ramp:)`; cleared on `stop`. `var` for the `+Automator` split.
    var trainingRamp: CommandRamp?
    /// The ramp's **floor** — the tempo it started from (captured on Start). The floor is
    /// always the current metronome tempo at the moment you start the run.
    private(set) var automatorStartBPM = defaultBPM

    /// Fired when a **training** ramp reaches its natural end (`finishRamp`), never on a manual
    /// `stop()` — the routine player (ADR 0066) hangs auto-advance off it.
    var onRampFinished: (() -> Void)?

    // Explicit free-play **run** state (ADR 0048). Arming (the segmented control) only
    // *configures* the ramp and shows its staircase; the climb begins on an explicit Start —
    // optionally after a short beat-synced **count-in** — and `automatorRunning` is the gate the
    // tick uses to actually drive the tempo. Written by the `+Automator` split, so internal.
    var automatorRunning = false
    var automatorCountingIn = false
    var countInStartBeat = -1
    var countInTarget = 0

    /// The most recently *heard* beat, counted from the start of the play stretch (-1 before the
    /// first). A tempo, meter or subdivision change no longer restarts it (ADR 0325), so a drill
    /// reading it keeps its place.
    private(set) var currentBeat = -1
    /// The heard beat's place in its bar, 0 for the downbeat, in the meter that was sounding: what
    /// the dots light (-1 before the first beat). Read this rather than `currentBeat % beats`, which
    /// stops being the bar position once a meter change has landed mid-stretch.
    private(set) var beatInBar = -1
    /// The heard tick's place in its beat, 0 for the beat itself: what the dots between beats light
    /// (ADR 0326).
    private(set) var tickInBeat = 0
    /// The bar the withdrawal cycle is on at the heard beat (ADR 0132 §7), for `heardWithdrawalLevel`.
    private(set) var heardDrillBar: Int?
    /// The playing view's reading of the click as heard (ADR 0363): written by the `+Stage` split.
    var stage = MetronomeStage()
    /// Wall-clock seconds of active practice this sitting — accumulated across pause/resume,
    /// frozen while paused, zeroed on stop (ADR 0043). Survives tempo changes. Not persisted.
    private(set) var elapsed: TimeInterval = 0

    /// Convenience for the views: the click is actively sounding.
    var isPlaying: Bool { transport == .playing }

    // The AVAudioEngine / now-playing / timer plumbing is driven from the `+Driver` and `+Band` splits,
    // so these handles are internal (not private), like the automator state.
    let engine = AVAudioEngine()
    let clickVoice: ClickVoice
    /// Fills the click's look-ahead off the main thread (ADR 0325). The `+Timeline` split hands it
    /// the grid; the main-thread `timer` below only drives the session clock, the ramp and the dots.
    let scheduler: MetronomeScheduler
    /// Which parts of the band it plays, and where they're kept (`BandHost`, in `+Band`).
    let bandHost: BandHost
    /// The drone, on a host that plays the band (ADR 0353 D6, 0368); `nil` on every other.
    let drone: MetronomeDrone?
    /// The chords (ADR 0358, 0369), on a host that plays the band; `nil` on every other.
    let chords: MetronomeChords?
    /// The drums (ADR 0361), on a host that plays the band; `nil` on every other.
    let groove: MetronomeGroove?
    /// The drill's own notes (ADR 0416), on an exercise's run; `nil` on every other.
    let notes: MetronomeNotes?
    /// The click's level in the mix (ADR 0353 D5). Written through `setClickLevel` in `+Band`.
    var clickLevel: Float = 1
    /// The click turned off on the Mix page, leaving the band (D5), but for a count-in (ADR 0423). The metronome opens
    /// clicking; an exercise keeps it, and turns it off only while another part plays (ADR 0368 D5, 0369 D7).
    var clickMuted = false
    /// What the pitched parts are turned down by, from the next play stretch (`+Band`, ADR 0360 D2).
    var bandDuck: Float = 1
    let nowPlaying = NowPlayingController()
    /// What the lock screen calls it: *Metronome*, or the exercise it plays for (ADR 0402). Set through `+Driver`.
    @ObservationIgnored var lockScreenName = "Metronome"
    var timer: Timer?
    /// When set (a strum-pattern audio preview, ADR 0071 R5), the click follows this pattern's slots
    /// instead of the meter — cleared on `stop`. Built in the `+Strum` split.
    var strumSchedule: StrumSchedule?
    // Click withdrawal (ADR 0132), driven by the `+Withdrawal` split: the **host's opt-in** — only the
    // free-play metronome tool sets it, so no other screen inherits this by sharing the type — and the
    // tick the cycle counts bar 0 from, re-captured and never carried across a phase re-anchor.
    var allowsClickWithdrawal = false
    /// Pauses the click when a call or another app's audio stops it (ADR 0323): the `+Interruption` split.
    @ObservationIgnored var interruptions: AudioInterruptionObserver?
    @ObservationIgnored var sessionNeedsReassert = false

    /// Active-practice time banked before the current play stretch (grows on each pause).
    private var accumulatedSession: TimeInterval = 0
    /// Wall-clock anchor for the *current* play stretch; `elapsed = accumulated + (now − this)`.
    private var sessionStart: CFTimeInterval = 0
    /// The output's delay in frames: the dot and the card are read this far behind the render head (`+Interruption`).
    @ObservationIgnored var latencyFrames: AVAudioFramePosition = 0

    // Automator ramp progress, measured *since the ramp engaged* (independent of the
    // session timer, which a tempo change must not disturb). Both are integrated from the
    // tick delta so they survive the per-step phase re-anchors; bars accrue at the live
    // tempo (`delta · bpm/60 / beatsPerBar`).
    private(set) var automatorBarsElapsed = 0.0   // `private(set)`: +Automator reads for the plateau cursor
    private(set) var automatorSecondsElapsed = 0.0
    private var lastTickTime: CFTimeInterval = 0

    /// `band`: the parts of the band it plays. The click alone unless told: a tempo preview, a freeform
    /// block, a strum preview. The metronome has the whole band; an exercise's run its own (ADR 0368).
    init(band host: BandHost = .none) {
        let voice = ClickVoice()
        clickVoice = voice
        let rate = voice.clockSampleRate
        let scheduler = MetronomeScheduler(sampleRate: rate, bpm: Self.defaultBPM, grid: .standard)
        self.scheduler = scheduler
        bandHost = host
        drone = host == .none ? nil : MetronomeDrone(sampleRate: rate, scheduler: scheduler, defaults: host.defaults)
        chords = drone.map {
            MetronomeChords(sampleRate: rate, scheduler: scheduler, droneKey: $0.settings.pitchClass,
                            defaults: host.defaults)
        }
        groove = host == .none ? nil : MetronomeGroove(sampleRate: rate, scheduler: scheduler, defaults: host.defaults)
        notes = host == .exercise ? MetronomeNotes(sampleRate: rate, scheduler: scheduler) : nil
        clickVoice.attach(to: engine)
        attachBand()
        if host == .metronome {
            clickLevel = AppSettings.clickLevel
            clickVoice.volume = clickLevel
        }
        interruptions = AudioInterruptionObserver(onCut: { [weak self] in self?.wasInterrupted() },
                                                  onRouteChange: { [weak self] in self?.readOutputDelay() })
        countMade()
    }

    // MARK: - Transport

    func start() {
        guard transport == .stopped else { return }
        configureSession()
        guard startEngineIfNeeded() else { return wasRefused() }
        clickVoice.loadTimbre(AppSettings.clickTimbre)   // pick up a Settings change (ADR 0114)
        clickVoice.start()
        readOutputDelay()
        accumulatedSession = 0
        elapsed = 0
        startedAt = .now
        beginPlayStretch()
        if isRampActive { engageAutomator() }
        nowPlaying.activate(onPlay: { [weak self] in self?.resume() },
                            onPause: { [weak self] in self?.pause() },
                            onToggle: { [weak self] in self?.toggle() })
        pushNowPlaying()
    }

    /// Pause the click but keep the session: freeze the timer, silence the voice, and leave
    /// it resumable from the lock screen or the on-screen button.
    func pause() {
        guard transport == .playing else { return }
        accumulatedSession += CACurrentMediaTime() - sessionStart
        elapsed = accumulatedSession
        transport = .paused
        silence()
        pushNowPlaying()
    }

    /// Resume from pause: restart the click on a fresh phase anchor (next downbeat lands
    /// cleanly) and continue the session clock.
    func resume() {
        guard transport == .paused, restartAudio() else { return }
        clickVoice.start()
        readOutputDelay()               // headphones may have gone, or come, while paused (`+Interruption`)
        beginPlayStretch()
        pushNowPlaying()
    }

    /// Stop and **reset** the session to zero — the destructive end, distinct from pause.
    func stop() { stop(leavingSession: false) }

    /// `leavingSession`: something else has begun to play, and may be counting on the audio session (ADR 0405 D4).
    func stop(leavingSession: Bool) {
        guard transport != .stopped else { return }
        transport = .stopped
        silence()
        nowPlaying.teardown()
        clearRun()
        accumulatedSession = 0
        elapsed = 0
        halt(leavingSession: leavingSession)    // the engine and the session, once a drone's fade has played (`+Band`)
    }

    /// Enter (or re-enter) the playing state: a fresh play stretch and beat grid, then both drivers.
    /// The grid is synced before the scheduler starts, because its first fill runs at once on its own
    /// thread; the restart drops the withdrawal cycle's origin, which re-origins with the phase
    /// (ADR 0132 §8).
    private func beginPlayStretch() {
        transport = .playing
        sessionStart = CACurrentMediaTime()
        lastTickTime = sessionStart
        clearHeard()
        syncTimeline()
        applyBandDuck()
        scheduler.start(voice: clickVoice.handle, band: bandSchedules())
        startTimer()
    }

    /// Stop both drivers, flush the click and fade the band. The band's fades are handed over before
    /// the scheduler stops, which waits out any fill in flight, so nothing is queued on the node after it
    /// is flushed; the audio thread plays the fades out by itself.
    private func silence() {
        stopTimer()
        fadeOutBand()
        scheduler.stop()
        clickVoice.stopAll()
        clearHeard()
    }

    private func clearHeard() {
        currentBeat = -1
        beatInBar = -1
        tickInBeat = 0
        heardDrillBar = nil
        beginStage()
    }

    /// Engage the ramp: capture the **current tempo as the floor** and reset the bar/second
    /// progress so the climb begins from here (no tempo jump — the floor *is* where you are).
    /// Internal so the `+Automator` split can call it.
    func engageAutomator() {
        automatorStartBPM = bpm
        automatorBarsElapsed = 0
        automatorSecondsElapsed = 0
        lastTickTime = CACurrentMediaTime()
    }

    // MARK: - Tempo & signature

    /// Set the tempo **manually** (steppers / slider / tap), clamped to `bpmRange`. A manual
    /// tempo change **re-bases an armed automator on the new floor** — it stays armed and the
    /// ramp restarts from here, rather than switching off (the floor is always the current
    /// tempo, ADR 0043). No-op when the BPM doesn't actually change, so slider jitter landing
    /// on the same value never resets a live ramp.
    func setBPM(_ value: Int) {
        guard applyTempo(value) else { return }
        if automatorEnabled { engageAutomator() }
        pushNowPlaying()
    }

    /// Apply a **manual** tempo (steppers / slider / tap), clamped. Returns whether it changed.
    ///
    /// Spliced, not restarted (ADR 0325): until then a manual change flushed the queued clicks and
    /// snapped to a fresh accented beat 0, which can't be done to a ringing chord or cymbal without
    /// cutting it off. Now the bar carries on at the new spacing, as an automator step always has
    /// (ADR 0047). It still restarts the withdrawal cycle full: after a manual disruption you
    /// re-establish the pulse before it withdraws again (ADR 0132 §8).
    @discardableResult
    private func applyTempo(_ value: Int) -> Bool {
        guard applyAutomatorTempo(value) else { return false }
        scheduler.withTimeline { $0.drillOriginTick = nil }
        return true
    }

    /// Apply an **automator step** phase-continuously (ADR 0047): the last queued tick keeps its
    /// sample and the next lands a new interval after it, so the downbeat stays a downbeat.
    @discardableResult
    private func applyAutomatorTempo(_ value: Int) -> Bool {
        let clamped = min(Self.bpmRange.upperBound, max(Self.bpmRange.lowerBound, value))
        guard clamped != bpm else { return false }
        bpm = clamped
        scheduler.setTempo(clamped)
        return true
    }

    /// Change how the bar is counted and filled, by one of `ClickFeel`'s edits. Playing, what changes
    /// the bar's shape (a meter, a subdivision, a grouping) starts on the next downbeat, which also
    /// restarts the withdrawal cycle full (ADR 0132 §8); the rest reaches the next tick not yet queued
    /// (ADR 0325 D3, 0326 D3). The setters in the `+Feel` split all come through here.
    func changeFeel(_ edit: (inout ClickFeel) -> Void) {
        var next = feel
        edit(&next)
        guard next != feel else { return }
        let meterChanged = next.signature != feel.signature
        feel = next
        syncTimeline()
        if meterChanged { meterDidChange() }
    }

    // MARK: - Driving

    /// One main-thread step (~every 20 ms while playing): advance the session clock and the ramp,
    /// hand the scheduler the grid as it now stands, and light the most recent *heard* beat. The
    /// clicks themselves are queued by the scheduler's own thread (ADR 0325).
    func tick() {
        let now = CACurrentMediaTime()
        elapsed = accumulatedSession + max(0, now - sessionStart)

        // Ramp: accrue progress at the live tempo and apply the resolved BPM — a training
        // routine (run(ramp:)) or the free-play automator. Done before scheduling so a step's
        // new phase is set up within this same tick. While the free-play run is **counting in**
        // (ADR 0048) the climb is held at the floor — `advanceCountIn()` reports that and engages
        // the climb on the count-in's final downbeat.
        if isRampActive, !advanceCountIn() {
            let delta = max(0, now - lastTickTime)
            automatorSecondsElapsed += delta
            automatorBarsElapsed += delta * (Double(bpm) / 60.0) / Double(max(1, timeSignature.beats))
            let elapsedBars = Int(automatorBarsElapsed)
            let ramp = activeRamp
            let target = ramp.bpm(elapsedBars: elapsedBars, elapsedSeconds: automatorSecondsElapsed)
            if applyAutomatorTempo(target) { pushNowPlaying(); onTransport?() }
            // The climb has a defined end — finish at the top rather than run on (ADR 0043/0045).
            if ramp.isFinished(elapsedBars: elapsedBars, elapsedSeconds: automatorSecondsElapsed) {
                finishRamp()
                return
            }
        }
        lastTickTime = now
        syncTimeline()

        // The most recent beat the listener has actually heard (render head minus output latency),
        // so the lit dot lands on the click rather than leading it.
        guard let hearing = scheduler.hearing(latencyFrames: latencyFrames) else { return }
        let heard = hearing.beat
        if heard.beat != currentBeat { currentBeat = heard.beat }
        if heard.beatInBar != beatInBar { beatInBar = heard.beatInBar }
        if heard.tickInBeat != tickInBeat { tickInBeat = heard.tickInBeat }
        if heard.drillBar != heardDrillBar { heardDrillBar = heard.drillBar }
        hearStage(hearing)
    }
}
