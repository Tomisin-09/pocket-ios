import AVFoundation
import Observation
import os

/// The metronome's chords (ADR 0358, 0362): their settings, the voice that plays them on the metronome's
/// engine, and the recorded notes of the sound playing them, the keys or the guitar, loaded when Chords is
/// turned on. Only a host that plays the band has them: the free-play metronome.
///
/// The scheduler places the strikes on the metronome's beats; this tells it what to play. Every change
/// is kept at once and heard from the next downbeat, except the level, heard now.
@MainActor
@Observable
final class MetronomeChords {

    private(set) var settings: ChordsSettings
    /// The sounds whose recorded notes are in memory.
    private(set) var loaded: Set<ChordSound> = []

    /// The recorded notes of the sound playing are in memory.
    var isLoaded: Bool { loaded.contains(settings.loop.sound) }

    @ObservationIgnored let voice: NoteVoice
    @ObservationIgnored private let scheduler: MetronomeScheduler
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var keys: KeysBank?
    @ObservationIgnored private var guitar: GuitarBank?
    /// The sounds whose notes are being loaded, so each loads once.
    @ObservationIgnored private var loading: Set<ChordSound> = []
    /// What the level is multiplied by: less than 1 while a take records through a speaker (`BandDuck`).
    @ObservationIgnored var duck: Float = 1 {
        didSet { voice.volume = settings.level * duck }
    }
    /// Counts releases, so a load that finishes after Chords was turned off is dropped.
    @ObservationIgnored private var generation = 0
    /// Told the band's key whenever it changes, so a drone that follows the chords can take it.
    @ObservationIgnored var keyChanged: ((Int) -> Void)?

    private static let log = Logger(subsystem: "com.redmoon.metronome", category: "chords")

    init(sampleRate: Double, scheduler: MetronomeScheduler, droneKey: Int, defaults: UserDefaults = .standard) {
        self.scheduler = scheduler
        self.defaults = defaults
        settings = .load(from: defaults, droneKey: droneKey, preference: AppSettings.accidentalPreference)
        voice = NoteVoice(sampleRate: sampleRate)
        voice.volume = settings.level
        scheduler.attachChords(voice.renderer)
        if settings.isOn { load(settings.loop.sound) }
    }

    func attach(to engine: AVAudioEngine) { voice.attach(to: engine) }

    /// A play stretch's chords, with the recorded notes if they've loaded. Chords still loading come in
    /// at the first downbeat after. A new play keeps only the notes of the sound it plays.
    func stretchSchedule() -> (schedule: ChordSchedule, bank: ChordsBank?) {
        if settings.loop.sound == .keys { guitar = nil } else { keys = nil }
        let bank = heldBank()
        loaded = bank?.sounds ?? []
        let schedule = ChordSchedule(sampleRate: voice.sampleRate, loop: settings.loop, chordsOn: settings.isOn,
                                     loaded: loaded)
        return (schedule, bank)
    }

    private func heldBank() -> ChordsBank? {
        keys == nil && guitar == nil ? nil : ChordsBank(keys: keys, guitar: guitar)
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
            if isOn { load(next.loop.sound) } else { release() }
        } else if next.isOn, next.loop.sound != previous.loop.sound {
            load(next.loop.sound)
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

    /// What the chords did this play stretch, for the phone to show.
    var readings: MetronomeScheduler.ChordsReadings { scheduler.chordsReadings }

    /// Load `sound`'s notes, unless they're loaded or loading. The scheduler gets them with whatever else
    /// is held, so a change of sound can land at a downbeat with the other still sounding.
    private func load(_ sound: ChordSound) {
        guard !loaded.contains(sound), !loading.contains(sound) else { return }
        loading.insert(sound)
        let load = generation
        Task { [weak self] in
            var keys: KeysBank?
            var guitar: GuitarBank?
            switch sound {
            case .keys: keys = await Task.detached(priority: .userInitiated) { KeysBank.load() }.value
            case .guitar: guitar = await Task.detached(priority: .userInitiated) { GuitarBank.load() }.value
            }
            guard let self, load == self.generation, self.settings.isOn else { return }
            self.loading.remove(sound)
            guard keys != nil || guitar != nil else {
                Self.log.error("The \(sound.rawValue, privacy: .public) recorded notes are missing or unreadable")
                return
            }
            if let keys { self.keys = keys }
            if let guitar { self.guitar = guitar }
            guard let bank = self.heldBank() else { return }
            self.loaded = bank.sounds
            self.scheduler.setChordsBank(bank)
        }
    }

    /// Let the notes go. The scheduler keeps them until the audio thread has played every damping that
    /// reads them; the memory goes when the last of those is let go.
    private func release() {
        generation += 1
        keys = nil
        guitar = nil
        loading = []
        loaded = []
    }
}
