import AVFoundation

/// Runs the standalone metronome's look-ahead **off the main thread** (ADR 0325).
///
/// Until 0325 the look-ahead ran from a 20 ms `Timer` on the main run loop. A main-thread `Timer` in
/// the default mode doesn't fire while a scroll view is tracking a finger, and a busy main thread
/// (a sheet opening, a heavy layout pass) delays it, so the click survived only because a 300 ms
/// look-ahead covered the gap. The band coming in 1.7 can't keep that look-ahead: a queued buffer can't
/// be taken back without stopping the node, so every queued drum hit or chord is a change that
/// can't land until it has played. This thread fills a 100 ms look-ahead every 10 ms whatever the
/// main thread is doing.
///
/// The timeline is a value behind a lock: this thread fills it, and the engine writes tempo, grid and
/// flags into it from the main thread. `AVAudioPlayerNode.scheduleBuffer` and the node's render time
/// are safe to call from any thread; nothing here touches the engine graph.
///
/// **The drone rides the same fill** (ADR 0353 D6). Each fill hands the drone the downbeats the
/// timeline passed, under the same lock, so the drone can't come in on a bar the click doesn't
/// share. The drone itself is rendered on the audio thread (`DroneRenderer`); this only says what it
/// plays and when.
final class MetronomeScheduler: @unchecked Sendable {

    /// How far ahead clicks are queued. A change reaches the ear within this.
    static let horizon: TimeInterval = 0.1
    /// How often the look-ahead is topped up.
    static let interval: TimeInterval = 0.01
    /// How far ahead of the render head beat 0 is placed on a (re)start.
    static let lead: TimeInterval = 0.06

    private let lock = NSLock()
    /// Guarded by `lock`.
    private var timeline: MetronomeTimeline
    /// Guarded by `lock`. `nil` while stopped or paused, so a late fill schedules nothing.
    private var voice: ClickVoice.Handle?
    private let queue = DispatchQueue(label: "com.redmoon.metronome.scheduler", qos: .userInteractive)
    /// Touched only by `start` and `stop`, which the engine calls from the main actor.
    private var timer: DispatchSourceTimer?
    /// Guarded by `lock`. Set once, by a host that plays the band.
    private var droneRenderer: DroneRenderer?
    /// Guarded by `lock`. Lives as long as the scheduler, so loops handed over in one play stretch are
    /// kept until the audio thread has moved past them, even after the next has begun.
    private var droneFeed = DroneFeed()
    /// Guarded by `lock`: add to an engine sample to get the click's. Measured once a play stretch.
    private var droneOffset: Int64?

    init(sampleRate: Double, bpm: Int, grid: ClickGrid) {
        timeline = MetronomeTimeline(sampleRate: sampleRate, bpm: bpm, grid: grid)
    }

    /// Read or write the timeline under the lock.
    func withTimeline<Result>(_ body: (inout MetronomeTimeline) -> Result) -> Result {
        lock.lock()
        defer { lock.unlock() }
        return body(&timeline)
    }

    /// Give the scheduler the drone's renderer. Once, before the first start.
    func attachDrone(_ renderer: DroneRenderer) {
        withTimeline { _ in droneRenderer = renderer }
    }

    /// Begin filling `voice` from a fresh play stretch, with `drone` as this stretch's drone if the
    /// band plays. The voice must already be playing.
    func start(voice: ClickVoice.Handle, drone: DroneSchedule? = nil) {
        stop()
        withTimeline { timeline in
            timeline.restart()
            self.voice = voice
            droneOffset = nil
            if let drone, let droneRenderer { droneFeed.begin(drone, renderer: droneRenderer) }
        }
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: Self.interval, leeway: .milliseconds(2))
        timer.setEventHandler { @Sendable [weak self] in self?.fill() }
        timer.resume()
        self.timer = timer
    }

    /// Stop filling. Returns once any fill in flight has finished, so the caller can flush the node
    /// knowing nothing more will be queued on it.
    func stop() {
        guard let timer else { return }
        timer.cancel()
        self.timer = nil
        withTimeline { _ in
            voice = nil
            droneFeed.end()
        }
        queue.sync {}
    }

    /// The click's buffers changed mid-play (a new sound from the band sheet): queue from these.
    func replaceVoice(_ newVoice: ClickVoice.Handle) {
        withTimeline { _ in
            if voice != nil { voice = newVoice }
        }
    }

    /// Change this stretch's drone, given how far the audio thread has rendered. Does nothing while
    /// stopped.
    func updateDrone(_ body: (inout DroneSchedule, DroneSchedule.Reach) -> Void) {
        withTimeline { _ in
            guard let voice, let droneRenderer else { return }
            droneFeed.update(renderer: droneRenderer, render: voice.renderSampleTime() ?? 0, body)
        }
    }

    /// Where the listener is, or `nil` while stopped or before the first beat.
    func heard(latencyFrames: Int64) -> MetronomeTimeline.Heard? {
        lock.lock()
        defer { lock.unlock() }
        guard let voice, let render = voice.renderSampleTime() else { return nil }
        return timeline.heard(renderSample: render, latencyFrames: latencyFrames)
    }

    private func fill() {
        lock.lock()
        defer { lock.unlock() }
        guard let voice, let render = voice.renderSampleTime() else { return }
        let fill = timeline.fillBars(renderSample: render,
                                     horizonFrames: Int64(Self.horizon * voice.sampleRate),
                                     leadFrames: Int64(Self.lead * voice.sampleRate))
        for event in fill.clicks {
            voice.schedule(atSampleTime: event.sampleTime, level: event.level)
        }
        guard let droneRenderer, droneFeed.schedule != nil else { return }
        if droneOffset == nil { droneOffset = DroneFeed.offset(of: voice) }
        droneFeed.fill(renderer: droneRenderer, render: render, offset: droneOffset, downbeats: fill.downbeats)
    }
}
