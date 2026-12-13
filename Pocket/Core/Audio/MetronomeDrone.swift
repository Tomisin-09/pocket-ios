import AVFoundation
import Observation

/// The metronome's drone (ADR 0353 D6): its settings, its voice on the metronome's engine, and the
/// loop for the key and sound set. Only a host that plays the band has one: the free-play metronome.
/// An exercise's run shares the engine type and has no drone.
///
/// The scheduler brings the drone in and out on the metronome's downbeats; this tells it what to play.
/// A loop is built off the main thread whenever the key, sound, voice or register changes (31 to 77 ms
/// in a Debug build, ADR 0352), and crosses over at the next downbeat.
@MainActor
@Observable
final class MetronomeDrone {

    private(set) var settings: DroneSettings

    @ObservationIgnored let voice: DroneVoice
    @ObservationIgnored private let scheduler: MetronomeScheduler
    @ObservationIgnored private let defaults: UserDefaults
    /// What the level is multiplied by: less than 1 while a take records through a speaker (`BandDuck`).
    @ObservationIgnored var duck: Float = 1 {
        didSet { voice.volume = settings.level * duck }
    }
    /// The loop for `settings.tone`, once built.
    @ObservationIgnored private var loop: DroneLoop?
    /// What `loop` was built from.
    @ObservationIgnored private var built: DroneSettings.Tone?
    /// Counts builds, so one that finishes after a later one is dropped.
    @ObservationIgnored private var generation = 0

    init(sampleRate: Double, scheduler: MetronomeScheduler, defaults: UserDefaults = .standard) {
        self.scheduler = scheduler
        self.defaults = defaults
        settings = .load(from: defaults)
        voice = DroneVoice(sampleRate: sampleRate)
        voice.volume = settings.level
        scheduler.attachDrone(voice.renderer)
        build()
    }

    func attach(to engine: AVAudioEngine) { voice.attach(to: engine) }

    /// A play stretch's drone: on or off as set, with the loop built so far. One still building comes
    /// in at the first downbeat after it's ready.
    func stretchSchedule() -> DroneSchedule {
        DroneSchedule(sampleRate: voice.sampleRate, loop: loop, droneOn: settings.isOn)
    }

    /// Change a setting. Kept at once; heard at the next downbeat (a new tone, or on), at once (off, a
    /// fade), or now (the level).
    func change(_ edit: (inout DroneSettings) -> Void) {
        var next = settings
        edit(&next)
        guard next != settings else { return }
        let previous = settings
        settings = next
        next.save(to: defaults)
        if next.level != previous.level { voice.volume = next.level * duck }
        if next.isOn != previous.isOn {
            let isOn = next.isOn
            scheduler.updateDrone { schedule, reach in schedule.setDroneOn(isOn, reach: reach) }
        }
        if next.tone != previous.tone { build() }
    }

    /// Pause or stop: the drone fades out past what the audio thread has rendered.
    func fadeOut() {
        scheduler.updateDrone { schedule, reach in schedule.finish(reach: reach) }
    }

    /// Whether a fade may still be playing after a stop, so the engine waits for it.
    var mayBeSounding: Bool { settings.isOn }

    /// Whether a loop for the settings as they stand is ready (for tests and previews).
    var isReady: Bool { loop != nil && built == settings.tone }

    private func build() {
        generation += 1
        let build = generation
        let tone = settings.tone
        let rate = voice.sampleRate
        Task { [weak self] in
            let loop = await Task.detached(priority: .userInitiated) {
                DroneSynth.loop(pitchClass: tone.pitchClass, register: tone.register, voicing: tone.voicing,
                                sound: tone.sound, sampleRate: rate)
            }.value
            guard let self, build == self.generation else { return }
            self.loop = loop
            self.built = tone
            self.scheduler.updateDrone { schedule, _ in schedule.change(to: loop) }
        }
    }
}
