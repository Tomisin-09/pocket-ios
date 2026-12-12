import AVFoundation
import Observation
import os

/// The metronome's chords (ADR 0358): their settings, the keys' voice on the metronome's engine, and the
/// recorded notes, loaded when Chords is turned on. Only a host that plays the band has them: the
/// free-play metronome.
///
/// The scheduler places the strikes on the metronome's beats; this tells it what to play. Every change
/// is kept at once and heard from the next downbeat, except the level, heard now.
@MainActor
@Observable
final class MetronomeChords {

    private(set) var settings: ChordsSettings
    /// The recorded notes are in memory.
    private(set) var isLoaded = false

    @ObservationIgnored let voice: NoteVoice
    @ObservationIgnored private let scheduler: MetronomeScheduler
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var bank: KeysBank?
    /// What the level is multiplied by: less than 1 while a take records through a speaker (`BandDuck`).
    @ObservationIgnored var duck: Float = 1 {
        didSet { voice.volume = settings.level * duck }
    }
    /// Counts loads and releases, so a load that finishes after Chords was turned off is dropped.
    @ObservationIgnored private var generation = 0
    /// Told the band's key whenever it changes, so a drone that follows the chords can take it.
    @ObservationIgnored var keyChanged: ((Int) -> Void)?

    private static let log = Logger(subsystem: "com.redmoon.metronome", category: "chords")

    init(sampleRate: Double, scheduler: MetronomeScheduler, droneKey: Int, defaults: UserDefaults = .standard) {
        self.scheduler = scheduler
        self.defaults = defaults
        settings = .load(from: defaults, droneKey: droneKey, preference: AppSettings.accidentalPreference)
        voice = NoteVoice(sampleRate: sampleRate, dampSeconds: ChordSchedule.dampSeconds)
        voice.volume = settings.level
        scheduler.attachKeys(voice.renderer)
        if settings.isOn { load() }
    }

    func attach(to engine: AVAudioEngine) { voice.attach(to: engine) }

    /// A play stretch's chords, with the recorded notes if they've loaded. Chords still loading come in
    /// at the first downbeat after.
    func stretchSchedule() -> (schedule: ChordSchedule, bank: KeysBank?) {
        let schedule = ChordSchedule(sampleRate: voice.sampleRate, loop: settings.loop, chordsOn: settings.isOn,
                                     ready: bank != nil)
        return (schedule, bank)
    }

    /// Change a setting. `restart` (*Start from*) begins the new chords at their first bar.
    func change(restart: Bool = false, _ edit: (inout ChordsSettings) -> Void) {
        var next = settings
        edit(&next)
        guard next != settings else { return }
        let previous = settings
        settings = next
        next.save(to: defaults)
        if next.level != previous.level { voice.volume = next.level * duck }
        if next.isOn != previous.isOn {
            let isOn = next.isOn
            scheduler.updateChords { schedule, reach in schedule.setChordsOn(isOn, reach: reach) }
            if isOn { load() } else { release() }
        }
        if next.loop != previous.loop {
            let loop = next.loop
            scheduler.updateChords { schedule, _ in schedule.change(to: loop, restart: restart) }
        }
        if next.loop.key != previous.loop.key { keyChanged?(next.loop.key) }
    }

    /// Pause or stop: what is sounding is damped.
    func fadeOut() {
        scheduler.updateChords { schedule, reach in schedule.finish(reach: reach) }
    }

    /// Whether a damping may still be playing after a stop, so the engine waits for it.
    var mayBeSounding: Bool { settings.isOn }

    /// What the keys did this play stretch, for the phone to show.
    var readings: MetronomeScheduler.KeysReadings { scheduler.keysReadings }

    private func load() {
        generation += 1
        let load = generation
        guard bank == nil else { return }
        Task { [weak self] in
            let loaded = await Task.detached(priority: .userInitiated) { KeysBank.load() }.value
            guard let self, load == self.generation, self.settings.isOn else { return }
            guard let loaded else {
                Self.log.error("The keys' recorded notes are missing or unreadable")
                return
            }
            self.bank = loaded
            self.isLoaded = true
            self.scheduler.setKeysBank(loaded)
        }
    }

    /// Let the notes go. The scheduler keeps them until the audio thread has played every damping that
    /// reads them; the memory goes when the last of those is let go.
    private func release() {
        generation += 1
        bank = nil
        isLoaded = false
    }
}
