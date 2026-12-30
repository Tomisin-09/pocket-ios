import AVFoundation

/// Runs the standalone metronome's look-ahead **off the main thread** (ADR 0325).
///
/// Until 0325 the look-ahead ran from a 20 ms `Timer` on the main run loop. A main-thread `Timer` in
/// the default mode doesn't fire while a scroll view is tracking a finger, and a busy main thread
/// (a sheet opening, a heavy layout pass) delays it, so the click survived only because a 300 ms
/// look-ahead covered the gap. The band coming in 1.7 can't keep that look-ahead: a queued buffer can't
/// be taken back without stopping the node, so every queued drum hit or chord is a change that
/// can't land until it has played. This thread fills a 100 ms look-ahead every 10 ms whatever the
/// main thread is doing; asleep, with the chords playing, it looks further (`horizonFrames`, ADR 0358 D7).
///
/// The timeline is a value behind a lock: this thread fills it, and the engine writes tempo, grid and
/// flags into it from the main thread. `AVAudioPlayerNode.scheduleBuffer` and the node's render time
/// are safe to call from any thread; nothing here touches the engine graph.
///
/// **The drone, the chords, the drums and a drill's notes ride the same fill** (ADR 0353 D6, 0358 D7, 0361, 0362,
/// 0416). Each fill hands the drone the downbeats the timeline passed, and the others every beat, under the same
/// lock, so none of them can come in on a bar the click doesn't share. All are rendered on the audio thread
/// (`DroneRenderer`, and a `NoteRenderer` each for the others); this only says what they play and when.
final class MetronomeScheduler: @unchecked Sendable {

    /// How far ahead clicks are queued while the phone is awake. A change reaches the ear within this.
    /// Asleep, the band calls for more (`horizonFrames`).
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
    /// Guarded by `lock`: add to an engine sample to get the click's. Measured once a play stretch, and
    /// shared by the whole band, whose nodes run on the same engine clock.
    private var droneOffset: Int64?
    /// Guarded by `lock`. Set once, by a host that plays the band.
    private var chordsRenderer: NoteRenderer?
    /// Guarded by `lock`. Lives as long as the scheduler, as the drone's does.
    private var chordsFeed = ChordsFeed()
    /// Guarded by `lock`. Set once, by a host that plays the band.
    private var drumsRenderer: NoteRenderer?
    /// Guarded by `lock`. Lives as long as the scheduler, as the drone's does.
    private var drumsFeed = DrumsFeed()
    /// Guarded by `lock`. Set once, by an exercise's run (ADR 0416).
    private var notesRenderer: NoteRenderer?
    /// Guarded by `lock`. Lives as long as the scheduler, as the drone's does.
    private var notesFeed = DrillNotesFeed()
    /// Guarded by `lock`: the look-ahead of the latest fill, for the readings.
    private var latestHorizon: Int64 = 0
    /// The furthest any fill has looked this play: the Debug readout's, so a pass with the screen off can
    /// read it once the phone is unlocked, when the latest is back to `horizon`.
    private var mostHorizon: Int64 = 0
    /// Guarded by `lock`: keeps the asleep look-ahead for a while after the phone wakes.
    private var lookAhead = LookAheadSlice()
    #if DEBUG
    /// Guarded by `lock`: the fills, timed for the Debug readout (`FillProbe`).
    private var probe = FillProbe()
    #endif

    init(sampleRate: Double, bpm: Int, grid: ClickGrid) {
        timeline = MetronomeTimeline(sampleRate: sampleRate, bpm: bpm, grid: grid)
    }

    /// Read or write the timeline under the lock.
    func withTimeline<Result>(_ body: (inout MetronomeTimeline) -> Result) -> Result {
        lock.lock()
        defer { lock.unlock() }
        return body(&timeline)
    }

    /// Change the tempo. A drill's notes are placed a beat at a time, so those of the beat it changes in move with the
    /// clicks they fall on (ADR 0416 D7).
    func setTempo(_ bpm: Int) {
        withTimeline { timeline in
            guard let change = timeline.setTempo(bpm), let voice, let notesRenderer else { return }
            notesFeed.update(renderer: notesRenderer, render: voice.renderSampleTime() ?? 0) { schedule, reach in
                schedule.retime(change, reach: reach)
            }
        }
    }

    /// Give the scheduler the drone's renderer. Once, before the first start.
    func attachDrone(_ renderer: DroneRenderer) {
        withTimeline { _ in droneRenderer = renderer }
    }

    /// Give the scheduler the chords' renderer. Once, before the first start.
    func attachChords(_ renderer: NoteRenderer) {
        withTimeline { _ in chordsRenderer = renderer }
    }

    /// Give the scheduler the drums' renderer. Once, before the first start.
    func attachDrums(_ renderer: NoteRenderer) {
        withTimeline { _ in drumsRenderer = renderer }
    }

    /// Give the scheduler the drill's notes' renderer. Once, before the first start.
    func attachNotes(_ renderer: NoteRenderer) {
        withTimeline { _ in notesRenderer = renderer }
    }

    /// This play stretch's band, for a host that plays it.
    struct Band {
        var drone: DroneSchedule?
        var chords: (schedule: ChordSchedule, bank: ChordsBank?)?
        var drums: (schedule: DrumSchedule, bank: DrumBank?)?
        var notes: (schedule: DrillNotesSchedule, bank: GuitarBank?)?
    }

    /// Begin filling `voice` from a fresh play stretch, with `band` as this stretch's if the band plays.
    /// The voice must already be playing.
    func start(voice: ClickVoice.Handle, band: Band = Band()) {
        stop()
        withTimeline { timeline in
            timeline.restart()
            self.voice = voice
            droneOffset = nil
            mostHorizon = 0
            lookAhead = LookAheadSlice()
            #if DEBUG
            probe = FillProbe()
            #endif
            if let drone = band.drone, let droneRenderer { droneFeed.begin(drone, renderer: droneRenderer) }
            if let chords = band.chords, let chordsRenderer {
                chordsFeed.begin(chords.schedule, bank: chords.bank, renderer: chordsRenderer)
            }
            if let drums = band.drums, let drumsRenderer {
                drumsFeed.begin(drums.schedule, bank: drums.bank, renderer: drumsRenderer)
            }
            if let notes = band.notes, let notesRenderer {
                notesFeed.begin(notes.schedule, bank: notes.bank, renderer: notesRenderer)
            }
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
            chordsFeed.end()
            drumsFeed.end()
            notesFeed.end()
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

    /// Change this stretch's chords, given how far the audio thread has rendered. Does nothing while
    /// stopped.
    func updateChords(_ body: (inout ChordSchedule, ChordSchedule.Reach) -> Void) {
        withTimeline { _ in
            guard let voice, let chordsRenderer else { return }
            chordsFeed.update(renderer: chordsRenderer, render: voice.renderSampleTime() ?? 0, body)
        }
    }

    /// The recorded notes have loaded: hand them to this stretch's chords. Does nothing while stopped.
    func setChordsBank(_ bank: ChordsBank) {
        withTimeline { _ in
            guard let voice, let chordsRenderer else { return }
            chordsFeed.setBank(bank, renderer: chordsRenderer, render: voice.renderSampleTime() ?? 0)
        }
    }

    /// Change this stretch's drums, given how far the audio thread has rendered. Does nothing while
    /// stopped.
    func updateDrums(_ body: (inout DrumSchedule, DrumSchedule.Reach) -> Void) {
        withTimeline { _ in
            guard let voice, let drumsRenderer else { return }
            drumsFeed.update(renderer: drumsRenderer, render: voice.renderSampleTime() ?? 0, body)
        }
    }

    /// The recorded hits have loaded: hand them to this stretch's drums. Does nothing while stopped.
    func setDrumBank(_ bank: DrumBank) {
        withTimeline { _ in
            guard let voice, let drumsRenderer else { return }
            drumsFeed.setBank(bank, renderer: drumsRenderer, render: voice.renderSampleTime() ?? 0)
        }
    }

    /// Change this stretch's notes, given how far the audio thread has rendered. Does nothing while stopped.
    func updateNotes(_ body: (inout DrillNotesSchedule, DrillNotesSchedule.Reach) -> Void) {
        withTimeline { _ in
            guard let voice, let notesRenderer else { return }
            notesFeed.update(renderer: notesRenderer, render: voice.renderSampleTime() ?? 0, body)
        }
    }

    /// The recorded guitar has loaded: hand it to this stretch's notes. Does nothing while stopped.
    func setNotesBank(_ bank: GuitarBank) {
        withTimeline { _ in
            guard let voice, let notesRenderer else { return }
            notesFeed.setBank(bank, renderer: notesRenderer, render: voice.renderSampleTime() ?? 0)
        }
    }

    /// What the chords did this play stretch, for the phone to show (`docs/audio-gotchas.md`).
    struct ChordsReadings: Equatable, Sendable {
        var strikes = 0
        var late = 0
        /// The most audio the phone last asked the chords for at once, in frames.
        var latestSlice = 0
        /// How far ahead the latest fill looked, in frames.
        var horizon: Int64 = 0
        /// The furthest a fill has looked this play, in frames.
        var mostHorizon: Int64 = 0
        #if DEBUG
        var probe = FillProbe.Readings()
        #endif
    }

    var chordsReadings: ChordsReadings {
        withTimeline { _ in
            var readings = ChordsReadings(strikes: chordsFeed.schedule?.strikes ?? 0,
                                          late: chordsFeed.schedule?.lateStrikes ?? 0,
                                          latestSlice: chordsRenderer?.withShared { $0.latestSlice } ?? 0,
                                          horizon: latestHorizon, mostHorizon: mostHorizon)
            #if DEBUG
            readings.probe = probe.readings
            #endif
            return readings
        }
    }

    /// A slice this long or longer is the phone asleep: 85 ms, against 10 to 21 ms awake.
    static let asleepSlice: TimeInterval = 0.04
    /// How long a fill may wait while the phone is asleep or waking, which the look-ahead covers on top of
    /// its slices. Asleep, the fills that come every 10 ms awake waited 300 to 370 ms at times, and as the
    /// phone woke (the phone pass of 2026-12-13); awake they waited 37 ms at most.
    static let asleepWait: TimeInterval = 0.5

    static func isAsleep(slice: Int, sampleRate: Double) -> Bool {
        Double(slice) >= asleepSlice * sampleRate
    }

    /// How far ahead to fill, in frames: `horizon`, or more while the audio thread renders large slices.
    ///
    /// A locked phone renders 85 ms at a time (`docs/audio-gotchas.md`), and a strike can't be placed
    /// before what the audio thread may have rendered plus a slice (`NotesFeed.reach`). The drums' hits
    /// are placed the same way (ADR 0361 D3). A fill first meets a beat up to a slice inside the look-ahead,
    /// since the render head moves a slice at a time, and the audio thread can be as much as a slice past
    /// the render head. So a strike is on time only if the look-ahead is three slices and a little more,
    /// and asleep, as much again as a fill may wait (`asleepWait`): 768 ms at 44.1 kHz. Awake, slices are
    /// 10 to 21 ms and this is `horizon`. A change made while asleep takes longer to be heard, but a
    /// sleeping phone can't be touched; at the moment it falls asleep, one strike may still be late
    /// (ADR 0358 D7). `LookAheadSlice` keeps the asleep slice for a while after the phone wakes.
    static func horizonFrames(sampleRate: Double, latestSlice: Int) -> Int64 {
        let slices = 3 * Int64(latestSlice) + 2 * DroneFeed.marginPadding
        let waiting = isAsleep(slice: latestSlice, sampleRate: sampleRate) ? Int64(asleepWait * sampleRate) : 0
        return max(Int64(horizon * sampleRate), slices + waiting)
    }

    /// What the listener hears, read from one render head so the two agree: the beat, and the chords' downbeat,
    /// whose bar is the one the card shows (ADR 0363 D8). `nil` before the chords' first.
    struct Hearing: Equatable, Sendable {
        let beat: MetronomeTimeline.Heard
        let chord: ChordSchedule.Downbeat?
    }

    /// Where the listener is, or `nil` while stopped or before the first beat.
    func hearing(latencyFrames: Int64) -> Hearing? {
        lock.lock()
        defer { lock.unlock() }
        guard let voice, let render = voice.renderSampleTime() else { return nil }
        return Hearing(render: render, latencyFrames: latencyFrames, timeline: timeline, chords: chordsFeed.schedule)
    }

    private func fill() {
        #if DEBUG
        let fired = DispatchTime.now().uptimeNanoseconds
        #endif
        lock.lock()
        defer { lock.unlock() }
        guard let voice, let render = voice.renderSampleTime() else { return }
        let chordsSlice = chordsFeed.schedule == nil ? 0 : chordsRenderer?.withShared { $0.latestSlice } ?? 0
        let drumsSlice = drumsFeed.schedule == nil ? 0 : drumsRenderer?.withShared { $0.latestSlice } ?? 0
        let notesSlice = notesFeed.schedule == nil ? 0 : notesRenderer?.withShared { $0.latestSlice } ?? 0
        let slice = max(chordsSlice, drumsSlice, notesSlice)
        #if DEBUG
        let locked = DispatchTime.now().uptimeNanoseconds
        var clicked = locked
        defer {
            let rendered = chordsRenderer?.withShared { $0.renderedThrough }
            probe.record(FillProbe.Fill(fired: fired, locked: locked, clicked: clicked,
                                        ended: DispatchTime.now().uptimeNanoseconds, render: render, slice: slice,
                                        sampleRate: voice.sampleRate,
                                        lateStrikes: chordsFeed.schedule?.lateStrikes ?? 0,
                                        lateness: chordsFeed.schedule?.latestLateness ?? 0,
                                        offset: DroneFeed.offset(of: voice),
                                        chordsAhead: rendered.map { $0 - render }))
        }
        #endif
        let sized = lookAhead.slice(latest: slice, render: render, sampleRate: voice.sampleRate)
        latestHorizon = Self.horizonFrames(sampleRate: voice.sampleRate, latestSlice: sized)
        mostHorizon = max(mostHorizon, latestHorizon)
        let fill = timeline.fillBars(renderSample: render, horizonFrames: latestHorizon,
                                     leadFrames: Int64(Self.lead * voice.sampleRate))
        for event in fill.clicks {
            voice.schedule(atSampleTime: event.sampleTime, level: event.level)
        }
        #if DEBUG
        clicked = DispatchTime.now().uptimeNanoseconds
        #endif
        fillBand(fill, render: render, voice: voice)
    }

    /// Hand each part that's playing the beats this fill passed. Called under `lock`.
    private func fillBand(_ fill: MetronomeTimeline.Fill, render: Int64, voice: ClickVoice.Handle) {
        guard droneFeed.schedule != nil || chordsFeed.schedule != nil || drumsFeed.schedule != nil
                || notesFeed.schedule != nil else { return }
        if droneOffset == nil { droneOffset = DroneFeed.offset(of: voice) }
        if let droneRenderer, droneFeed.schedule != nil {
            droneFeed.fill(renderer: droneRenderer, render: render, offset: droneOffset,
                           downbeats: fill.downbeatBeats)
        }
        if let chordsRenderer, chordsFeed.schedule != nil {
            chordsFeed.fill(renderer: chordsRenderer, render: render, offset: droneOffset, beats: fill.beats)
        }
        if let drumsRenderer, drumsFeed.schedule != nil {
            // After the chords, whose bar a fill waits for (ADR 0426 D3).
            let beats = chordsFeed.schedule?.marking(fill.beats) ?? fill.beats
            drumsFeed.fill(renderer: drumsRenderer, render: render, offset: droneOffset, beats: beats)
        }
        if let notesRenderer, notesFeed.schedule != nil {
            notesFeed.fill(renderer: notesRenderer, render: render, offset: droneOffset, beats: fill.beats)
        }
    }
}

/// The slice the scheduler's look-ahead is sized for (`MetronomeScheduler.horizonFrames`): the latest, except
/// that an asleep phone's is kept for `holdSeconds` of the click's time after the phone wakes. The fills go on
/// waiting as it wakes: on the phone pass of 2026-12-13 a fill waited 323 ms just as the slice fell, and a strum
/// placed on the awake look-ahead of 100 ms came in 90 ms late. Pure, so the timeline tests can run it.
struct LookAheadSlice: Sendable {
    /// How long the asleep look-ahead is kept after the phone wakes.
    static let holdSeconds = 3.0

    /// The asleep slice, and the click sample it is kept until.
    private var held: (slice: Int, until: Int64)?

    /// The slice to size this fill's look-ahead for, given the latest one and the click's render head.
    mutating func slice(latest: Int, render: Int64, sampleRate: Double) -> Int {
        if MetronomeScheduler.isAsleep(slice: latest, sampleRate: sampleRate) {
            held = (latest, render + Int64(Self.holdSeconds * sampleRate))
            return latest
        }
        guard let kept = held, render < kept.until else {
            held = nil
            return latest
        }
        return kept.slice
    }
}

extension MetronomeScheduler.Hearing {
    /// Both read at one position, the render head less the output latency, which is where the beat row's lit
    /// dot is read (ADR 0325): so the card changes chord on the downbeat the dot lights. `nil` before the first
    /// beat. Pure, so the latency is tested without an audio engine.
    init?(render: Int64, latencyFrames: Int64, timeline: MetronomeTimeline, chords: ChordSchedule?) {
        guard let beat = timeline.heard(renderSample: render, latencyFrames: latencyFrames) else { return nil }
        self.init(beat: beat, chord: chords?.downbeat(heardAt: render - latencyFrames))
    }
}
