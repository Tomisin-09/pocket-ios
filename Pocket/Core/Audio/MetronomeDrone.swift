import AVFoundation
import Observation

/// The band's drone (ADR 0353 D6): its settings, its voice on the engine, and the loop for the key and
/// sound set. A host that plays the band has one: the free-play metronome, and an exercise's run (ADR
/// 0368), whose drone plays its drill's key while it follows it (D4).
///
/// The scheduler brings the drone in and out on the metronome's downbeats; this tells it what to play.
/// A loop is built off the main thread whenever the key, sound, voice or register changes (31 to 77 ms
/// in a Debug build, ADR 0352), and crosses over at the next downbeat.
@MainActor
@Observable
final class MetronomeDrone {

    private(set) var settings: DroneSettings
    /// The key of the drill this drone plays under (ADR 0368 D4): set by an exercise's run, `nil` on the
    /// metronome and under a drill that marks no root.
    private(set) var drillKey: Int?

    @ObservationIgnored let voice: DroneVoice
    @ObservationIgnored private let scheduler: MetronomeScheduler
    /// Where its settings are kept: app settings on the metronome (ADR 0353 D7); `nil` on an exercise,
    /// whose run screen writes them to the exercise on *Save changes* or Start (ADR 0368 D6).
    @ObservationIgnored private let defaults: UserDefaults?
    /// Told after each change: an exercise's engine keeps its click on through it (ADR 0368 D5).
    @ObservationIgnored var changed: (() -> Void)?
    /// What the level is multiplied by: less than 1 while a take records through a speaker (`BandDuck`).
    @ObservationIgnored var duck: Float = 1 {
        didSet { voice.volume = settings.level * duck }
    }
    /// The loop for `playedTone`, once built.
    @ObservationIgnored private var loop: DroneLoop?
    /// What `loop` was built from.
    @ObservationIgnored private var built: DroneSettings.Tone?
    /// What the latest build was started for, so a build isn't started twice for one tone. `nil` until
    /// one is, which is how a test sees that an exercise's drone, off, started none.
    @ObservationIgnored private(set) var requested: DroneSettings.Tone?
    /// Counts builds, so one that finishes after a later one is dropped.
    @ObservationIgnored private var generation = 0

    /// `defaults`: app settings to read its settings from and keep them in; `nil` starts it off, with the
    /// starting settings, and keeps nothing (an exercise's, ADR 0368 D6).
    init(sampleRate: Double, scheduler: MetronomeScheduler, defaults: UserDefaults? = .standard) {
        self.scheduler = scheduler
        self.defaults = defaults
        settings = defaults.map(DroneSettings.load(from:)) ?? DroneSettings()
        voice = DroneVoice(sampleRate: sampleRate)
        voice.volume = settings.level
        scheduler.attachDrone(voice.renderer)
        buildIfNeeded()
    }

    /// The key it plays: the drill's while it follows one (ADR 0368 D4), its own otherwise.
    var playedKey: Int { settings.key(drillKey: drillKey) }

    /// What the loop is built from: its settings, in the key it plays.
    private var playedTone: DroneSettings.Tone { settings.tone(inKey: playedKey) }

    /// Play under a drill that marks `key`, or none (ADR 0368 D4). A following drone moves to it at the
    /// next downbeat, as a new key set by hand does.
    func follow(drillKey key: Int?) {
        guard key != drillKey else { return }
        drillKey = key
        buildIfNeeded()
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
        if let defaults { next.save(to: defaults) }
        if next.level != previous.level { voice.volume = next.level * duck }
        if next.isOn != previous.isOn {
            let isOn = next.isOn
            scheduler.updateDrone { schedule, reach in schedule.setDroneOn(isOn, reach: reach) }
        }
        buildIfNeeded()
        changed?()
    }

    /// Pause or stop: the drone fades out past what the audio thread has rendered.
    func fadeOut() {
        scheduler.updateDrone { schedule, reach in schedule.finish(reach: reach) }
    }

    /// Whether a fade may still be playing after a stop, so the engine waits for it.
    var mayBeSounding: Bool { settings.isOn }

    /// Whether a loop for the settings as they stand is ready (for tests and previews).
    var isReady: Bool { loop != nil && built == playedTone }

    /// Build the loop for what it plays, unless one was started for it already. A drone kept in app
    /// settings builds whether it's on or not, so turning it on mid-play is heard at the next downbeat. An
    /// exercise's waits until it's on: it's set up stopped (ADR 0368 D6), and a run with the drone off,
    /// which is most of them, builds nothing.
    private func buildIfNeeded() {
        guard settings.isOn || defaults != nil, playedTone != requested else { return }
        build()
    }

    private func build() {
        generation += 1
        let build = generation
        let tone = playedTone
        requested = tone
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
