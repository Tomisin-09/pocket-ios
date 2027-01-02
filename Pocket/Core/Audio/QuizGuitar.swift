import AVFoundation
import Observation

/// The quizzes' guitar (ADR 0378 D6): the recorded guitar, a phrase at a time, on a small engine of its
/// own, as the metronome's sound preview has (ADR 0114), so a quiz never touches the metronome's. Its voice
/// and its notes are the band's: a `NoteVoice` renders on the audio thread, from the `GuitarBank`, the notes
/// a `QuizGuitarScore` places, handed over by a `NotesFeed` that keeps each set alive until the audio
/// thread has moved past it.
///
/// **A phrase is placed whole,** every string on the sample it sounds at, a slice and a little past what the
/// audio thread has rendered. Nothing is queued ahead on a timer, so the fills that wait with the screen
/// off (`docs/audio-gotchas.md`) never come into it.
///
/// Open it as a quiz screen opens and close it as the screen goes. The notes, about 35 MB, stay loaded
/// until the player itself is let go. An exercise editor's Hear plays through one too (`HearPlayer`,
/// ADR 0381), and a guide from a puzzle's settings (`QuizGuidePlayer`, ADR 0418), each opened on the first tap rather
/// than as its screen opens.
///
/// A phrase can have an organ under it, holding one note (`GuitarPhrase.drone`, ADR 0418 D4 and D7), as Which scale?'s and
/// Make the mode's do: the metronome's drone, rendered beside the strings on the same timeline.
@MainActor
@Observable
final class QuizGuitar {

    enum State: Equatable, Sendable {
        case closed, opening, ready, failed
        /// Stopped, with the sound given back, until the next phrase asked for (`rest`).
        case resting
    }

    /// What the Debug screen shows, so the phone measures itself (`docs/audio-gotchas.md`).
    struct Readings: Equatable, Sendable {
        /// How long the notes took to load, the first time.
        var loadSeconds: Double?
        /// The frames the audio thread was last asked for at once, and the most seen at a reading.
        var latestSlice = 0
        var largestSlice = 0
        /// How far past what had been rendered the latest phrase was placed, in frames.
        var lead: Int64?
        var ioBuffer: Double = 0
        var outputLatency: Double = 0
        var hardwareRate: Double = 0
        /// Strings on the timeline, and sets of notes kept for the audio thread.
        var notes = 0
        var keptSets = 0
    }

    /// The organ under a phrase, in the mix: 8 to 9 LU under the notes, so a scale stands clear of the root it's heard
    /// against (`QuizDroneRenderTests` measures it).
    nonisolated static let droneLevel: Float = 0.5
    /// How long a close waits for the hand's 60 ms stop to play out before the engine stops, and longer for an organ that's
    /// still fading (`organLeft`).
    static let closeDelay = 0.3
    /// How many times, 5 ms apart, a start waits for the audio thread's first slice.
    static let firstSliceChecks = 200

    /// When a phrase starts to be heard, and which call to `play` asked for it.
    struct Heard: Equatable, Sendable {
        let play: Int
        let startsAt: ContinuousClock.Instant
    }

    private(set) var state: State = .closed
    private(set) var readings = Readings()
    /// The latest phrase placed: when it starts to be heard, by the clock. It's placed a little past what
    /// the audio thread has rendered, and the route's output latency comes on top, so a screen that lights
    /// what plays (a progression's chords, ADR 0378) reads this rather than the moment it asked
    /// (`docs/audio-gotchas.md`: a screen shows what is heard). `nil` until a phrase is placed.
    private(set) var heard: Heard?
    /// The voice's frames a second, which every frame count is in.
    var sampleRate: Double { voice.sampleRate }

    /// Not private, for a test to stop as a call does.
    @ObservationIgnored let engine = AVAudioEngine()
    @ObservationIgnored private let voice = NoteVoice()
    @ObservationIgnored private var feed = NotesFeed<QuizGuitarScore>()
    /// Both read by the tests, for how far it has played and what it holds.
    @ObservationIgnored let organ = DroneVoice()
    @ObservationIgnored private(set) var organFeed = DroneFeed()
    /// The organ's last note, kept: all that a question of Which scale? plays is on one root, and so is all of its guide.
    @ObservationIgnored private var organLoop: (pitchClass: Int, loop: DroneLoop)?
    @ObservationIgnored private var bank: GuitarBank?
    @ObservationIgnored private var claim = AudioSessionClaim()
    /// A phrase asked for while the notes were loading, played once they have.
    @ObservationIgnored private var pending: (phrase: GuitarPhrase, play: Int)?
    /// How many times `play` has been called, which numbers each call.
    @ObservationIgnored private var plays = 0
    @ObservationIgnored private var placing: Task<Void, Never>?
    @ObservationIgnored private var closing: Task<Void, Never>?
    @ObservationIgnored private var interruptions: AudioInterruptionObserver?

    /// `atRest` opens it with the first phrase asked for, for a screen that may only be read.
    init(atRest: Bool = false) {
        if atRest { state = .resting }
        voice.attach(to: engine)
        organ.attach(to: engine)
        organ.volume = Self.droneLevel
    }

    /// Load the notes, off the main thread and only the first time, and start the engine. Not for a screen that went before
    /// this could begin: its `close` has been and gone, and nothing would give the sound back after it.
    func open() async {
        guard !Task.isCancelled else { return }
        if beginOpening() { await finishOpening() }
    }

    /// `false` where it's open, or on its way.
    private func beginOpening() -> Bool {
        closing?.cancel()
        closing = nil
        guard state != .opening, state != .ready else { return false }
        state = .opening
        return true
    }

    private func finishOpening() async {
        if interruptions == nil {
            interruptions = AudioInterruptionObserver(onCut: { [weak self] in self?.rest() })
        }
        if bank == nil {
            let began = ContinuousClock.now
            let loaded = await Task.detached(priority: .userInitiated) { GuitarBank.load() }.value
            readings.loadSeconds = Self.seconds(ContinuousClock.now - began)
            bank = loaded
        }
        guard state == .opening else { return }
        guard bank != nil, await startEngine(), state == .opening else {
            guard state == .opening else { return }
            state = .failed
            pending = nil       // by the time it can play, something else may be asked
            return
        }
        state = .ready
        if let pending {
            self.pending = nil
            placing = Task { [weak self] in await self?.place(pending.phrase, play: pending.play) }
        }
    }

    /// Play `phrase`, stopping whatever the last one left sounding. While the notes load it waits for them. One that's
    /// resting starts again for it, and one that wouldn't start tries again: iOS starts no sound during a call, and it may
    /// be over. Returns the call's number, which `heard` names once the phrase is placed.
    @discardableResult
    func play(_ phrase: GuitarPhrase) -> Int {
        plays += 1
        let play = plays
        switch state {
        case .ready:
            placing?.cancel()
            placing = Task { [weak self] in await self?.place(phrase, play: play) }
        case .opening:
            pending = (phrase, play)
        case .failed, .resting:
            pending = (phrase, play)
            if beginOpening() { Task { await finishOpening() } }
        case .closed:
            break
        }
        return play
    }

    /// When the phrase the call numbered `play` starts to be heard, once it's placed: `nil` if it never is,
    /// because a later call, a stop or a close came first, or the engine wouldn't start. A phrase asked for
    /// while the notes load is placed once they have.
    func heard(_ play: Int) async -> Heard? {
        while pending?.play == play, state == .opening, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(10))
        }
        await placing?.value
        return heard?.play == play ? heard : nil
    }

    /// Stop what sounds, as the hand lands on the strings, and drop what was still to be picked.
    func stop() {
        placing?.cancel()
        pending = nil
        feed.update(renderer: voice.renderer, render: 0) { score, reach in score.stop(at: reach.safe) }
        organFeed.update(renderer: organ.renderer, render: 0) { drone, reach in drone.release(from: reach.safe) }
    }

    /// Stop, and once the stop has played out, stop the engine and give up the audio session.
    func close() {
        if state != .closed { letGo(as: .closed) }
    }

    /// The same, until the next phrase is asked for. For when Red Moon leaves the screen, where a running engine would
    /// keep it running too, behind a locked phone, and for a call or Siri, which stop the engine themselves (ADR 0323).
    /// Coming back doesn't open it: a round that's only looked at never takes the sound from the player's music.
    func rest() {
        if state != .closed, state != .resting { letGo(as: .resting) }
    }

    private func letGo(as new: State) {
        stop()
        state = new
        closing?.cancel()
        let wait = max(Self.closeDelay, organLeft)
        closing = Task { [self] in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled, state == .closed || state == .resting else { return }
            engine.stop()
            claim.give(label: "quiz-guitar")
        }
    }

    /// How many seconds until an organ that's been let go has been heard to its end. A stop takes 0.12 s, but at the end of a
    /// scale it's already on its way out, and that fade is 0.6 s. The margin is for the audio thread, which plays a slice at
    /// a time and can be one behind.
    private var organLeft: Double {
        guard let end = organFeed.schedule?.layers.map(\.fades.end).max() else { return 0 }
        let reach = organ.renderer.withShared { DroneFeed.reach($0, render: end) }
        return Double(end - reach.rendered + reach.margin) / organ.sampleRate
            + AVAudioSession.sharedInstance().outputLatency
    }

    /// Read what the audio thread and the session report.
    func refreshReadings() {
        let shared = voice.renderer.withShared { $0 }
        readings.latestSlice = shared.latestSlice
        readings.largestSlice = max(readings.largestSlice, shared.latestSlice)
        let session = AVAudioSession.sharedInstance()
        readings.ioBuffer = session.ioBufferDuration
        readings.outputLatency = session.outputLatency
        readings.hardwareRate = session.sampleRate
        readings.notes = feed.schedule?.notes.count ?? 0
        readings.keptSets = feed.keptStates
    }

    private func place(_ phrase: GuitarPhrase, play: Int) async {
        let loop = await organLoop(under: phrase)
        guard !Task.isCancelled else { return }
        if !engine.isRunning {
            guard await startEngine() else {
                // Not for a phrase the next one cut short, and not over a close or a rest that came meanwhile.
                if !Task.isCancelled, state == .ready { state = .failed }
                return
            }
        }
        guard !Task.isCancelled, state == .ready else { return }
        let renderer = voice.renderer
        feed.fill(renderer: renderer, render: 0, offset: 0, beats: [])
        var lead: Int64?, start: Int64 = 0
        feed.update(renderer: renderer, render: 0) { score, reach in
            score.place(phrase, at: reach.safe)
            lead = reach.margin
            start = reach.safe
        }
        organFeed.hold(loop, from: start, for: phrase.drone?.seconds ?? 0, renderer: organ.renderer)
        readings.lead = lead
        refreshReadings()
        let ahead = Double(lead ?? 0) / max(sampleRate, 1) + AVAudioSession.sharedInstance().outputLatency
        heard = Heard(play: play, startsAt: .now + .seconds(ahead))
    }

    /// The organ holding a phrase's drone, made off the main thread and only the first time.
    private func organLoop(under phrase: GuitarPhrase) async -> DroneLoop? {
        guard let pitchClass = phrase.drone?.pitchClass else { return nil }
        if let organLoop, organLoop.pitchClass == pitchClass { return organLoop.loop }
        let loop = await Task.detached(priority: .userInitiated) { Self.organ(holding: pitchClass) }.value
        organLoop = (pitchClass, loop)
        return loop
    }

    /// The root alone, in the middle register: on a scale's first note from E to B, and an octave under it from C to E♭, so
    /// it's never over the scale. With a 5th on top, as the metronome's drone starts with, Locrian's ♭5 would clash with
    /// the drone rather than lean on the root.
    nonisolated static func organ(holding pitchClass: Int) -> DroneLoop {
        DroneSynth.loop(pitchClass: pitchClass, register: .middle, voicing: .root, sound: .organ)
    }

    /// Start the engine and begin a timeline on it: the voice's own samples. `true` once the audio thread
    /// has rendered a slice on it, so a phrase has a render head to be placed after.
    private func startEngine() async -> Bool {
        claim.take()
        AudioPlumbing.ensurePlaybackSession(label: "quiz-guitar")
        AudioPlumbing.startIfNeeded(engine, label: "quiz-guitar")
        guard engine.isRunning else { return false }
        let renderer = voice.renderer
        feed.begin(QuizGuitarScore(sampleRate: voice.sampleRate), bank: bank, renderer: renderer)
        feed.fill(renderer: renderer, render: 0, offset: 0, beats: [])
        organFeed.begin(DroneSchedule(sampleRate: organ.sampleRate, loop: nil, droneOn: false),
                        renderer: organ.renderer)
        organFeed.fill(renderer: organ.renderer, render: 0, offset: 0, downbeats: [])
        for _ in 0..<Self.firstSliceChecks {
            if renderer.withShared({ $0.renderedThrough }) != nil { return true }
            try? await Task.sleep(for: .milliseconds(5))
        }
        return false
    }

    private static func seconds(_ duration: Duration) -> Double {
        Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
    }
}
