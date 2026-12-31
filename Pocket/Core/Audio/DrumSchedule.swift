import Foundation

/// When the drums play, on the metronome's clock (ADR 0361): every beat the timeline passes, and the
/// hits the groove places on it. Like the chords' schedule, this only says what plays: `NoteRenderer`
/// plays it on the audio thread.
///
/// **They come in on the first downbeat of a play**, count-in or not (D3): the count-in is the click and
/// the drums. Turned on, or given a new groove, while playing, they come in at the next downbeat. In a
/// meter the groove isn't written in they rest, and come in again at the next downbeat that fits (D2).
///
/// **Withdrawal thins them as it thins the click** (D4): a bar the click keeps only the downbeat of keeps
/// only the groove's hits on beat 1, and a bar the click leaves silent has none. What rings, rings on.
///
/// **A hit rings until its recording runs out**, except the hi-hat's: a stroke of it stops the one
/// before, over `chokeSeconds` (D7). Stopping, or turning the drums off, takes out what hasn't been heard
/// and stops what is ringing, the same way.
///
/// **Nothing is placed where the audio thread has been.** A hit due before `Reach.safe` is left out and
/// counted (`missedHits`): on time or not at all (D3).
///
/// **A groove of two bars keeps its place** (ADR 0390 D4): the bars are counted from the play's first, or from the first
/// after the count-in it opened with (`DrumPhrase`).
///
/// **With Fills on, a groove that has a fill plays it in place of every eighth bar** (ADR 0426), and thins in it as in any
/// other. It never comes in on one: turned on or picked for that bar, it plays its own.
///
/// Pure: the scheduler calls it from its own thread under its lock.
struct DrumSchedule: Sendable {

    /// How fast a hit dies once stopped: a hand on a cymbal, or the hi-hat closing.
    static let chokeSeconds = 0.03
    /// The longest a hit can ring: the cut's longest recording, the ride's (ADR 0357).
    static let ringSeconds = 8.0

    /// One hit, on the click's timeline.
    struct Hit: Equatable, Sendable {
        let sound: DrumSound
        /// Which of the sound's takes: counted up, and read modulo the takes there are.
        let take: Int
        let start: Int64
        /// Where its damping begins: `Int64.max` unless it was stopped.
        var end: Int64 = .max
        /// The groove's trim, as the hit was struck.
        let gain: Float
    }

    typealias Reach = DroneSchedule.Reach

    let sampleRate: Double
    let ringFrames: Int64
    private(set) var groove: DrumGroove
    private var pending: DrumGroove?
    private(set) var isOn: Bool
    /// The hits are loaded: the drums can't come in before.
    private var ready: Bool
    /// The drums have come in: hits are being placed.
    private(set) var playing = false
    private var finishing = false
    private var takes: [DrumSound: Int] = [:]
    /// Fills is on (ADR 0426).
    private var fills: Bool
    /// This bar is the groove's fill.
    private var filling = false
    private var phrase = DrumPhrase()
    /// The bars left to play, for a preview (ADR 0430 D4); `nil` plays on.
    private var barsLeft: Int?
    private(set) var hits: [Hit] = []
    /// Moves on whenever `hits` changes, so the scheduler knows to hand the audio thread a new set.
    private(set) var version = 0
    /// Hits left out because the audio thread had passed them.
    private(set) var missedHits = 0
    /// Every hit placed this play, for the missed ones to be read against.
    private(set) var placedHits = 0

    init(sampleRate: Double, groove: DrumGroove, isOn: Bool, ready: Bool, fills: Bool = false,
         barsToAFill: Int = DrumPhrase.barsToAFill, barsToPlay: Int? = nil) {
        self.sampleRate = sampleRate
        self.groove = groove
        self.isOn = isOn
        self.ready = ready
        self.fills = fills
        phrase.barsToAFill = barsToAFill
        barsLeft = barsToPlay.map { $0 + 1 }
        ringFrames = Int64(Self.ringSeconds * sampleRate)
    }

    var chokeFrames: Int64 { max(1, Int64((Self.chokeSeconds * sampleRate).rounded())) }

    /// Stopped, and the last damping has been played.
    var finished: Bool { finishing && hits.isEmpty }

    // MARK: - Changes

    /// A new groove: from the next downbeat, or at once if the drums haven't come in.
    mutating func change(to newGroove: DrumGroove) {
        guard playing else {
            groove = newGroove
            pending = nil
            return
        }
        pending = newGroove == groove ? nil : newGroove
    }

    /// Fills on or off: from the next bar, so one that has begun plays out.
    mutating func setFills(_ fills: Bool) { self.fills = fills }

    /// The hits have loaded: drums waiting for them come in at the next downbeat.
    mutating func becomeReady() { ready = true }

    mutating func becomeReady(with _: DrumBank) { becomeReady() }

    /// Off stops what is sounding; on brings the drums in at the next downbeat.
    mutating func setOn(_ isOn: Bool, reach: Reach) {
        guard isOn != self.isOn, !finishing else { return }
        self.isOn = isOn
        if !isOn {
            playing = false
            stop(from: reach.safe)
        }
    }

    /// Stop or pause: what is sounding is stopped, and nothing more is placed.
    mutating func finish(reach: Reach) {
        finishing = true
        playing = false
        stop(from: reach.safe)
    }

    // MARK: - The scheduler's fill

    /// The beats one fill of the timeline passed, in order; then the hits that have died away are let go.
    mutating func pass(beats: [MetronomeTimeline.Beat], reach: Reach) {
        for beat in beats { take(beat, reach: reach) }
        let before = hits.count
        let choke = chokeFrames
        hits.removeAll { hit in
            (hit.end != .max && hit.end + choke <= reach.rendered) || hit.start + ringFrames <= reach.rendered
        }
        if hits.count != before { version += 1 }
    }

    private mutating func take(_ beat: MetronomeTimeline.Beat, reach: Reach) {
        if beat.isDownbeat {
            phrase.count(beat, afterAFill: filling)
            let goesOn = downbeat(beat, reach: reach)
            filling = goesOn && fills && phrase.isAPlaceForAFill && groove.fill(beatsPerBar: beat.beatsPerBar) != nil
            if playing { barsLeft = barsLeft.map { max(0, $0 - 1) } }
        }
        let groove = self.groove
        guard playing, barsLeft != 0, beat.withdrawal != .silent,
              let written = filling ? groove.fill(beatsPerBar: beat.beatsPerBar)
                                    : groove.hits(beatsPerBar: beat.beatsPerBar) else { return }
        let now = filling ? 0 : phrase.bar % max(1, groove.bars)
        let placed = written
            .filter { $0.bar == now && $0.beat == beat.indexInBar }
            .filter { beat.withdrawal == .full || ($0.beat == 0 && $0.place == .onBeat) }
            .map { (sample: groove.sample(of: $0.place, in: beat), sound: $0.sound) }
            .sorted { $0.sample < $1.sample }
        for hit in placed { place(hit.sound, at: hit.sample, reach: reach) }
    }

    /// The groove a downbeat brings, after `heard`: one that's waiting, or the drums coming in.
    func nextGroove(after heard: DrumGroove?) -> DrumGroove? {
        isOn && ready && !finishing ? pending ?? groove : heard
    }

    /// Come in, or take a waiting groove, at a downbeat. Returns whether the groove goes on from the bar before: only then
    /// may this bar be its fill.
    private mutating func downbeat(_ beat: MetronomeTimeline.Beat, reach: Reach) -> Bool {
        let goesOn = playing && pending == nil
        if let pending {
            groove = pending
            self.pending = nil
        }
        if isOn, ready, !finishing, beat.sample >= reach.safe { playing = true }
        return goesOn
    }

    private mutating func place(_ sound: DrumSound, at sample: Int64, reach: Reach) {
        guard sample >= reach.safe else {
            missedHits += 1
            return
        }
        if sound.piece.isHat {
            for index in hits.indices where hits[index].sound.piece.isHat && hits[index].end == .max
                && hits[index].start < sample {
                hits[index].end = sample
            }
        }
        let take = takes[sound, default: 0]
        takes[sound] = take + 1
        hits.append(Hit(sound: sound, take: take, start: sample, gain: groove.gain))
        placedHits += 1
        version += 1
    }

    /// What hasn't been heard is taken out; what is ringing is stopped from `start`.
    private mutating func stop(from start: Int64) {
        let before = hits
        hits.removeAll { $0.start >= start }
        for index in hits.indices where hits[index].end > start { hits[index].end = start }
        if hits != before { version += 1 }
    }
}
