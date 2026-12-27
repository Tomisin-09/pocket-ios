import AVFoundation
import Observation
import os

/// A drill's own notes under its run (ADR 0416): their switch and level, the voice that plays them on the run's engine,
/// and the recorded guitar, loaded when they're turned on. An exercise's run has them; the free-play metronome has no
/// drill to play.
///
/// The scheduler places the notes on the metronome's beats; this tells it what to play. A change is heard from the next
/// downbeat, except the level, heard now, and turning them off, which damps the strings.
@MainActor
@Observable
final class MetronomeNotes {

    private(set) var settings = NotesSettings()
    /// The drill's notes, or `nil` for one the recorded guitar can't play: a bass's, chords to strum, no drill at all.
    private(set) var line: DrillLine?
    /// The recorded notes are in memory.
    private(set) var isLoaded = false

    @ObservationIgnored let voice: NoteVoice
    @ObservationIgnored private let scheduler: MetronomeScheduler
    /// Told after each change: the engine keeps its click on through it (ADR 0368 D5).
    @ObservationIgnored var changed: (() -> Void)?
    @ObservationIgnored private var bank: GuitarBank?
    /// What the level is multiplied by: less than 1 while a take records through a speaker (`BandDuck`).
    @ObservationIgnored var duck: Float = 1 {
        didSet { voice.volume = settings.level * duck }
    }
    /// Counts loads and releases, so a load that finishes after the notes were turned off is dropped.
    @ObservationIgnored private var generation = 0

    private static let log = Logger(subsystem: "com.redmoon.metronome", category: "notes")

    init(sampleRate: Double, scheduler: MetronomeScheduler) {
        self.scheduler = scheduler
        voice = NoteVoice(sampleRate: sampleRate)
        voice.volume = settings.level
        scheduler.attachNotes(voice.renderer)
    }

    func attach(to engine: AVAudioEngine) { voice.attach(to: engine) }

    /// Whether the notes play: turned on, with a drill to play. A drill moved to the bass keeps the switch as it was, and
    /// rests.
    var plays: Bool { settings.isOn && line != nil }

    /// A play stretch's notes, with the recordings if they've loaded. Notes still loading come in at the first downbeat
    /// after, where the drill has got to.
    func stretchSchedule() -> (schedule: DrillNotesSchedule, bank: GuitarBank?) {
        (DrillNotesSchedule(sampleRate: voice.sampleRate, line: line, isOn: settings.isOn, ready: bank != nil), bank)
    }

    /// Change a setting.
    func change(_ edit: (inout NotesSettings) -> Void) {
        var next = settings
        edit(&next)
        guard next != settings else { return }
        let previous = settings
        settings = next
        if next.level != previous.level { voice.volume = next.level * duck }
        if next.isOn != previous.isOn {
            let isOn = next.isOn
            scheduler.updateNotes { schedule, reach in schedule.setOn(isOn, reach: reach) }
            holdBank()
        }
        changed?()
    }

    /// Play `drill`'s notes: the exercise's, as it's drawn. `nil` where there are none to play.
    func follow(_ drill: FretboardDrill?) {
        let next = drill.flatMap(DrillLine.init)
        guard next != line else { return }
        line = next
        scheduler.updateNotes { schedule, _ in schedule.change(to: next) }
        holdBank()
        changed?()
    }

    /// Pause or stop: what's sounding is damped.
    func fadeOut() {
        scheduler.updateNotes { schedule, reach in schedule.finish(reach: reach) }
    }

    /// Whether a damping may still be playing after a stop, so the engine waits for it.
    var mayBeSounding: Bool { plays }

    /// The recordings, held while there's something to play them for.
    private func holdBank() {
        if plays { load() } else { release() }
    }

    private func load() {
        guard bank == nil else { return }
        generation += 1
        let load = generation
        Task { [weak self] in
            let loaded = await Task.detached(priority: .userInitiated) { GuitarBank.load() }.value
            guard let self, load == self.generation, self.plays else { return }
            guard let loaded else {
                Self.log.error("The guitar's recorded notes are missing or unreadable")
                return
            }
            self.bank = loaded
            self.isLoaded = true
            self.scheduler.setNotesBank(loaded)
        }
    }

    /// Let the recordings go. The scheduler keeps them until the audio thread has played every damping that reads them;
    /// the memory goes when the last of those is let go.
    private func release() {
        generation += 1
        bank = nil
        isLoaded = false
    }
}
