import AVFoundation
import Observation
import os

/// The band's drums (ADR 0361): their settings, the drums' voice on the engine, and the recorded hits,
/// loaded when the groove is turned on. A host that plays the band has them: the free-play metronome, and
/// an exercise's run (ADR 0368).
///
/// The scheduler places the hits on the metronome's beats; this tells it what to play. Every change is
/// kept at once and heard from the next downbeat, except the level, heard now. A take doesn't turn the
/// drums down (D5): they keep their level, as the click does.
@MainActor
@Observable
final class MetronomeGroove {

    private(set) var settings: GrooveSettings
    /// The recorded hits are in memory.
    private(set) var isLoaded = false

    @ObservationIgnored let voice: NoteVoice
    @ObservationIgnored private let scheduler: MetronomeScheduler
    /// Where its settings are kept: app settings on the metronome; `nil` on an exercise (ADR 0368 D6).
    @ObservationIgnored private let defaults: UserDefaults?
    /// Told after each change: an exercise's engine keeps its click on through it (ADR 0368 D5).
    @ObservationIgnored var changed: (() -> Void)?
    /// How many bars pass from one fill to the next, from the next play: a preview's come sooner (ADR 0430 D4).
    @ObservationIgnored var barsToAFill = DrumPhrase.barsToAFill
    /// How many bars it plays, from the next play, for a preview whose chords end a beat after it; `nil` plays on.
    @ObservationIgnored var barsToPlay: Int?
    /// Keep the recorded hits while it's off, from now on: a preview turns the drums on and off from one tap to the next, and
    /// they take a third of a second to load (ADR 0431 D6).
    @ObservationIgnored var staysLoaded = false {
        didSet { if staysLoaded { load() } }
    }
    @ObservationIgnored private var bank: DrumBank?
    /// The load under way, stopped if the groove is turned off before it's done.
    @ObservationIgnored private var loading: Task<Void, Never>?

    private static let log = Logger(subsystem: "com.redmoon.metronome", category: "groove")

    /// `defaults`: app settings to read its settings from and keep them in; `nil` starts it off, with the
    /// starting settings, and keeps nothing (an exercise's, ADR 0368 D6).
    init(sampleRate: Double, scheduler: MetronomeScheduler, defaults: UserDefaults? = .standard) {
        self.scheduler = scheduler
        self.defaults = defaults
        settings = defaults.map(GrooveSettings.load(from:)) ?? GrooveSettings()
        voice = NoteVoice(sampleRate: sampleRate)
        voice.volume = settings.level
        scheduler.attachDrums(voice.renderer)
        if settings.isOn { load() }
    }

    func attach(to engine: AVAudioEngine) { voice.attach(to: engine) }

    /// The groove picked.
    var groove: DrumGroove { DrumGroove.named(settings.groove) }

    /// Whether the groove plays in a meter of `beatsPerBar`. One that doesn't rests.
    func fits(beatsPerBar: Int) -> Bool { groove.fits(beatsPerBar: beatsPerBar) }

    /// How the groove picked stands in the meter, for the tile and the page (ADR 0389 D2).
    func standing(in meter: TimeSignature) -> GrooveStanding {
        GrooveStanding(settings.groove, beatsPerBar: meter.beats)
    }

    /// What the tile says: the groove, or why the drums rest.
    func summary(meter: TimeSignature) -> String { standing(in: meter).tile(in: meter.name) }

    /// A play stretch's drums, with the recorded hits if they've loaded. Drums still loading come in at
    /// the first downbeat after.
    func stretchSchedule() -> (schedule: DrumSchedule, bank: DrumBank?) {
        let schedule = DrumSchedule(sampleRate: voice.sampleRate, groove: groove, isOn: settings.isOn,
                                    ready: bank != nil, fills: settings.fills, barsToAFill: barsToAFill,
                                    barsToPlay: barsToPlay)
        return (schedule, bank)
    }

    /// Change a setting.
    func change(_ edit: (inout GrooveSettings) -> Void) {
        var next = settings
        edit(&next)
        guard next != settings else { return }
        let previous = settings
        settings = next
        if let defaults { next.save(to: defaults) }
        if next.level != previous.level { voice.volume = next.level }
        if next.isOn != previous.isOn {
            let isOn = next.isOn
            scheduler.updateDrums { schedule, reach in schedule.setOn(isOn, reach: reach) }
            if isOn { load() } else if !staysLoaded { release() }
        }
        if next.groove != previous.groove {
            let groove = self.groove
            scheduler.updateDrums { schedule, _ in schedule.change(to: groove) }
        }
        if next.fills != previous.fills {
            let fills = next.fills
            scheduler.updateDrums { schedule, _ in schedule.setFills(fills) }
        }
        changed?()
    }

    /// Pause or stop: what is ringing is stopped.
    func fadeOut() {
        scheduler.updateDrums { schedule, reach in schedule.finish(reach: reach) }
    }

    /// Whether hits may still be dying away after a stop, so the engine waits for them.
    var mayBeSounding: Bool { settings.isOn }

    private func load() {
        guard bank == nil, loading == nil else { return }
        loading = Task { [weak self] in
            let loaded = await Task.detached(priority: .userInitiated) { DrumBank.load() }.value
            guard let self, !Task.isCancelled else { return }
            self.loading = nil
            guard let loaded else {
                Self.log.error("The drums' recorded hits are missing or unreadable")
                return
            }
            self.bank = loaded
            self.isLoaded = true
            self.scheduler.setDrumBank(loaded)
        }
    }

    /// Let the hits go. The scheduler keeps them until the audio thread has played every hit that reads
    /// them; the memory goes when the last of those is let go.
    private func release() {
        loading?.cancel()
        loading = nil
        bank = nil
        isLoaded = false
    }
}
