import AVFoundation
import Observation
import os

/// The metronome's chords (ADR 0358, 0362): their settings, the voice that plays them on the metronome's
/// engine, and the recorded notes of the sound playing them, the keys or the guitar, loaded when Chords is
/// turned on. The free-play metronome has them, and an exercise's run (ADR 0369), whose chords are its
/// drill's own while they follow it (D1), and count bars from the drill's first (D9).
///
/// The scheduler places the strikes on the metronome's beats; this tells it what to play. Every change
/// is kept at once and heard from the next downbeat, except the level, heard now.
@MainActor
@Observable
final class MetronomeChords {

    private(set) var settings: ChordsSettings
    /// The sounds whose recorded notes are in memory.
    private(set) var loaded: Set<ChordSound> = []
    /// The exercise's drill's own chords, as the band can follow them or why it can't (ADR 0369 D1, D2):
    /// set by an exercise's run, `.none` on the metronome.
    private(set) var drillHarmony: DrillHarmony = .none
    /// The key the drill marks, which a loop of the drill's own is kept in (D1): `nil` on the metronome.
    private(set) var drillKey: Int?
    /// The drill is minor (`FretboardDrill.readsAsMinor`): a loop of its own starts on i–iv–i–v (D1).
    private(set) var drillIsMinor = false
    /// The loop is the one every exercise starts with, none of its own kept: set as an exercise's band is put
    /// on, and over at the first change to the loop of its own. A minor drill plays its minor start in its
    /// place, and keeps nothing until it is changed, so opening one arms nothing to save.
    private(set) var loopIsTheStart = false

    /// The recorded notes of the sound playing are in memory.
    var isLoaded: Bool { loaded.contains(settings.loop.sound) }

    /// Whether they're on their way (`bandIsGettingReady`).
    var isLoading: Bool { !loading.isEmpty }

    /// The drill's chords, while the band can follow them.
    var drillLoop: ChordLoop? { drillHarmony.followed }

    /// Whether the band plays the drill's chords (D1): following, with chords to follow.
    var followsDrillChords: Bool { settings.followsDrill && drillLoop != nil }

    /// The bars an exercise's holds keep in step with (ADR 0369 D4): its own loop's, while it plays and
    /// *Keep in step with the chords* is on; `nil` otherwise.
    var barsInStep: Int? { settings.barsInStep(followingTheDrill: followsDrillChords) }

    /// What plays: the drill's chords while it follows them, with the sound and the rhythms set on the
    /// page, or the loop of its own.
    var playedLoop: ChordLoop {
        guard followsDrillChords, var followed = drillLoop else { return ownLoop }
        followed.rhythm = settings.loop.rhythm
        followed.sound = settings.loop.sound
        followed.guitarRhythm = settings.loop.guitarRhythm
        followed.own = settings.loop.own
        return followed
    }

    /// The loop of its own as it plays: in the key the drill marks, if it marks one (ADR 0369 D1). It is
    /// kept in the key it was last changed in, as the drone plays the drill's key without keeping it (0368
    /// D4), so opening a moved drill changes nothing to save.
    private var ownLoop: ChordLoop {
        var own = settings.loop
        if drillIsMinor, loopIsTheStart { own = own.startingInMinor(preference: AppSettings.accidentalPreference) }
        if let drillKey { own.setKey(drillKey, preference: AppSettings.accidentalPreference) }
        return own
    }

    @ObservationIgnored let voice: NoteVoice
    @ObservationIgnored private let scheduler: MetronomeScheduler
    /// Where its settings are kept: app settings on the metronome (ADR 0358 D8); `nil` on an exercise,
    /// whose run screen keeps them on the exercise (ADR 0369 D10).
    @ObservationIgnored private let defaults: UserDefaults?
    /// Counting bars from the drill's first, not from the bar the chords come in on (ADR 0369 D9).
    @ObservationIgnored private let inStepWithTheDrill: Bool
    /// Told after each change: an exercise's engine keeps its click on through it (ADR 0368 D5).
    @ObservationIgnored var changed: (() -> Void)?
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

    /// `defaults`: app settings to read its settings from and keep them in; `nil` starts it off, with the
    /// starting chords, keeps nothing and counts bars from the drill's first (an exercise's, ADR 0369).
    init(sampleRate: Double, scheduler: MetronomeScheduler, droneKey: Int, defaults: UserDefaults? = .standard) {
        self.scheduler = scheduler
        self.defaults = defaults
        inStepWithTheDrill = defaults == nil
        let preference = AppSettings.accidentalPreference
        settings = defaults.map { .load(from: $0, droneKey: droneKey, preference: preference) }
            ?? ChordsSettings(droneKey: droneKey, preference: preference)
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
        let schedule = ChordSchedule(sampleRate: voice.sampleRate, loop: playedLoop, chordsOn: settings.isOn,
                                     loaded: loaded, inStepWithTheDrill: inStepWithTheDrill)
        return (schedule, bank)
    }

    private func heldBank() -> ChordsBank? {
        keys == nil && guitar == nil ? nil : ChordsBank(keys: keys, guitar: guitar)
    }

    /// Change a setting. `restart` (*Start from*) begins the new chords at their first bar.
    func change(restart: Bool = false, _ edit: (inout ChordsSettings) -> Void) {
        // Changed as it plays: a loop of the drill's own in the drill's key (ADR 0369 D1), so a chord picked
        // by name lands in the bar that shows it.
        var shown = settings
        if !followsDrillChords { shown.loop = ownLoop }
        var next = shown
        edit(&next)
        // And kept there, whatever *Start from* brought.
        if let drillKey, !(next.followsDrill && drillLoop != nil) {
            next.loop.setKey(drillKey, preference: AppSettings.accidentalPreference)
        }
        guard next != shown else { return }
        let previous = settings
        let playedBefore = playedLoop
        // What was changed is the loop shown, a minor drill's minor start included, and it's kept from now on.
        if !followsDrillChords { loopIsTheStart = false }
        settings = next
        if let defaults { next.save(to: defaults) }
        if next.level != previous.level { voice.volume = next.level * duck }
        if next.isOn != previous.isOn {
            let isOn = next.isOn
            scheduler.updateChords { schedule, reach in schedule.setChordsOn(isOn, reach: reach) }
            if isOn { load(next.loop.sound) } else { release() }
        } else if next.isOn, next.loop.sound != previous.loop.sound {
            load(next.loop.sound)
        }
        replay(from: playedBefore, restart: restart)
        changed?()
    }

    /// Play under an exercise's drill (ADR 0369 D1): its chords to follow, if the band can, and the key it
    /// marks, which a loop of its own plays in. Heard from the next downbeat, as a change by hand is.
    func follow(drill harmony: DrillHarmony, drillKey key: Int?, minor: Bool = false) {
        guard harmony != drillHarmony || key != drillKey || minor != drillIsMinor else { return }
        let playedBefore = playedLoop
        drillHarmony = harmony
        drillKey = key
        drillIsMinor = minor
        replay(from: playedBefore, restart: false)
    }

    /// Put on the chords an exercise keeps (ADR 0369 D10). `isTheStart` when it keeps none of its own, so a
    /// minor drill plays its minor start (`loopIsTheStart`). Compared as kept, so putting the same band on
    /// again, as Start does, changes nothing.
    func putOn(_ kept: ChordsSettings, isTheStart: Bool) {
        let playedBefore = playedLoop
        loopIsTheStart = false
        change { $0 = kept }
        loopIsTheStart = isTheStart
        replay(from: playedBefore, restart: false)
    }

    /// What plays changed: the scheduler takes it from the next downbeat, and a drone following the chords
    /// their key.
    private func replay(from before: ChordLoop, restart: Bool) {
        let played = playedLoop
        guard played != before else { return }
        scheduler.updateChords { schedule, _ in schedule.change(to: played, restart: restart) }
        if played.key != before.key { keyChanged?(played.key) }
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
