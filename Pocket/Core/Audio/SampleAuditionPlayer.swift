#if DEBUG
import AVFoundation
import Observation

/// Plays recordings against the metronome's click for the audition path (ADR 0327). Debug-only: it
/// exists so the recording session's test batch can be heard on a phone, and it never ships.
///
/// It owns its own small engine, a `ClickVoice` and a `SampleVoice`, apart from the live metronome, the
/// way the timbre preview does (ADR 0114), so it can't disturb a session in progress. The look-ahead
/// runs on its own thread, the way the metronome's has since ADR 0325.
@MainActor
@Observable
final class SampleAuditionPlayer {

    /// What is sounding: a group playing in time, a file played once, or nothing.
    enum Playing: Equatable {
        case group(String)
        case file(String)
    }

    private(set) var playing: Playing?

    var bpm = 90 {
        didSet { driver.update { $0.setTempo(bpm) } }
    }

    var clickOn = true {
        didSet { driver.update { $0.clickOn = clickOn } }
    }

    var rhythm: AuditionRhythm = .everyBeat {
        didSet {
            guard case .group(let group) = playing, let kit = kits[group] else { return }
            play(group: group, kit: kit)
        }
    }

    var volume: Float = 1 {
        didSet { sampleVoice.volume = volume }
    }

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let clickVoice = ClickVoice()
    @ObservationIgnored private let sampleVoice = SampleVoice()
    @ObservationIgnored private let driver = AuditionDriver()
    @ObservationIgnored private var buffers: [String: AVAudioPCMBuffer] = [:]
    @ObservationIgnored private var kits: [String: SampleKit] = [:]
    @ObservationIgnored private var stopTask: Task<Void, Never>?
    /// Whether this player holds the shared session's lease (ADR 0129), so it's released exactly once.
    @ObservationIgnored private var holdsSession = false

    init() {
        clickVoice.attach(to: engine)
        sampleVoice.attach(to: engine)
    }

    /// The decoded recordings, by file id, and the groups they play in.
    func load(samples: [String: [Float]], kits: [String: SampleKit]) {
        stop()
        buffers = samples.compactMapValues { SampleVoice.buffer(from: $0, sampleRate: sampleVoice.sampleRate) }
        self.kits = kits
    }

    /// Play a group's recordings in time, on the chosen rhythm, until stopped.
    func play(group: String) {
        guard let kit = kits[group] else { return }
        play(group: group, kit: kit)
    }

    /// Play one file alone, once, with no click, and stop when it has rung out.
    func playOnce(file: String) {
        guard let buffer = buffers[file] else { return }
        let kit = SampleKit(members: [.init(id: file, layer: nil, take: nil)])
        begin(AuditionSchedule(sampleRate: sampleVoice.sampleRate, bpm: bpm, rhythm: .downbeat, kit: kit,
                               clickOn: false, once: true))
        playing = .file(file)
        let seconds = MetronomeScheduler.lead + Double(buffer.frameLength) / sampleVoice.sampleRate + 0.1
        stopTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    func stop() {
        stopTask?.cancel()
        stopTask = nil
        driver.stop()
        clickVoice.stopAll()
        sampleVoice.stopAll()
        playing = nil
        if holdsSession {
            holdsSession = false
            AudioPlumbing.releaseSession(label: "audition")
        }
    }

    private func play(group: String, kit: SampleKit) {
        begin(AuditionSchedule(sampleRate: sampleVoice.sampleRate, bpm: bpm, rhythm: rhythm, kit: kit,
                               clickOn: clickOn))
        playing = .group(group)
    }

    private func begin(_ schedule: AuditionSchedule) {
        stop()
        AudioPlumbing.retainSession()
        holdsSession = true
        AudioPlumbing.ensurePlaybackSession(label: "audition")
        AudioPlumbing.startIfNeeded(engine, label: "audition")
        clickVoice.loadTimbre(AppSettings.clickTimbre)
        clickVoice.start()
        sampleVoice.start()
        let click = clickVoice.handle
        driver.start(schedule: schedule, click: click, pool: sampleVoice.pool(buffers: buffers, clock: click))
    }
}

/// The audition's look-ahead thread (ADR 0327): `MetronomeScheduler`'s shape, with an
/// `AuditionSchedule` in place of the bare timeline, so recordings are queued beside the clicks.
final class AuditionDriver: @unchecked Sendable {

    private let lock = NSLock()
    /// Guarded by `lock`.
    private var schedule: AuditionSchedule?
    /// Guarded by `lock`. `nil` while stopped.
    private var voices: (click: ClickVoice.Handle, pool: SampleVoice.Pool)?
    private let queue = DispatchQueue(label: "com.redmoon.audition.driver", qos: .userInteractive)
    /// Touched only by `start` and `stop`, from the main actor.
    private var timer: DispatchSourceTimer?

    func start(schedule: AuditionSchedule, click: ClickVoice.Handle, pool: SampleVoice.Pool) {
        stop()
        lock.withLock {
            self.schedule = schedule
            voices = (click, pool)
        }
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: MetronomeScheduler.interval, leeway: .milliseconds(2))
        timer.setEventHandler { @Sendable [weak self] in self?.fill() }
        timer.resume()
        self.timer = timer
    }

    /// Stop filling; returns once a fill in flight has finished.
    func stop() {
        guard let timer else { return }
        timer.cancel()
        self.timer = nil
        lock.withLock {
            voices = nil
            schedule = nil
        }
        queue.sync {}
    }

    /// Change the schedule under the lock: a tempo, the click.
    func update(_ body: (inout AuditionSchedule) -> Void) {
        lock.withLock {
            guard var current = schedule else { return }
            body(&current)
            schedule = current
        }
    }

    private func fill() {
        lock.withLock {
            guard let voices, var current = schedule, let render = voices.click.renderSampleTime() else { return }
            let rate = voices.click.sampleRate
            let hits = current.fill(renderSample: render,
                                    horizonFrames: Int64(MetronomeScheduler.horizon * rate),
                                    leadFrames: Int64(MetronomeScheduler.lead * rate))
            schedule = current
            for hit in hits {
                switch hit {
                case .click(let sampleTime, let level):
                    voices.click.schedule(atSampleTime: sampleTime, level: level)
                case .sound(let sampleTime, let file):
                    voices.pool.schedule(file, atClockSample: sampleTime)
                }
            }
        }
    }
}
#endif
