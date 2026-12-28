import Foundation

/// When the drone sounds, on the metronome's clock (ADR 0352, 0353 D6): the drone's **layers**, each a
/// loop with its fades fixed to the sample, brought in on the downbeats the metronome's own
/// `MetronomeTimeline` passes. The timeline reports every downbeat, sounding or not, so the drone keeps
/// to the bar through any meter, a beat turned off and click withdrawal.
///
/// **The schedule decides; the audio thread plays.** The drone isn't queued ahead the way the click
/// is. `DroneRenderer` renders it on the audio thread, from the layers as last handed over, whenever
/// the hardware asks, so it can't run dry however large the phone makes its render slices or however
/// late a timer fires (the device pass of 2026-12-09, D5). This schedule only says what the layers
/// are: it runs on the scheduler's thread, given each fill's downbeats.
///
/// **Nothing changes where the audio thread has already been.** Every fill and every change is given
/// the audio thread's `Reach`: how far it has rendered, and a margin of one render slice. A fade starts
/// no earlier than that, and a downbeat inside it can't take a change, which waits for the next.
///
/// **When it sounds** (the 1.7 rules, `docs/backlog.md`; ADR 0353 D6):
/// - it comes in on the first downbeat it's given, with a swell, but not on a count-in's (ADR 0360 D1):
///   a count-in is the click's, and the drone comes in on the bar it counts in to;
/// - a new key, voicing or sound crosses over at the next downbeat;
/// - turned off, it fades out at once, and turned back on, it comes in at the next downbeat;
/// - stopping fades it out rather than cutting it.
///
/// Pure: the scheduler calls it from its own thread under its lock.
struct DroneSchedule: Sendable {

    /// The swell the drone comes in on.
    static let entrySeconds = 0.4
    /// A change of key, voicing or sound.
    static let crossfadeSeconds = 0.3
    /// Turned off, or stopped.
    static let exitSeconds = 0.12
    /// Let go at the end of what it was held under (ADR 0418 D4).
    static let letGoSeconds = 0.6

    /// How a fade's gain moves from 0 to 1.
    enum Curve: Sendable {
        /// A raised cosine: smooth at both ends, for a drone coming in or going out alone.
        case swell
        /// Sine in, cosine out: two different drones crossing keep the same loudness.
        case equalPower

        func rising(_ fraction: Double) -> Double {
            switch self {
            case .swell: (1 - cos(.pi * fraction)) / 2
            case .equalPower: sin(.pi / 2 * fraction)
            }
        }
    }

    /// Where a layer's loop starts and how it fades, on the click's timeline. Plain numbers, so the audio
    /// thread can copy them without retaining anything.
    struct Fades: Equatable, Sendable {
        /// The sample at which the loop's first frame plays.
        var anchor: Int64
        var inStart: Int64
        var inFrames: Int64
        var inCurve: Curve
        /// `Int64.max` until the layer is told to go.
        var outStart: Int64 = .max
        var outFrames: Int64 = 1
        var outCurve: Curve = .swell

        var end: Int64 { outStart == .max ? .max : outStart + outFrames }

        func gain(at sample: Int64) -> Double {
            guard sample >= inStart, sample < end else { return 0 }
            var gain = 1.0
            if sample < inStart + inFrames {
                gain = inCurve.rising(Double(sample - inStart) / Double(inFrames))
            }
            if sample >= outStart {
                gain *= outCurve.rising(1 - Double(sample - outStart) / Double(outFrames))
            }
            return gain
        }
    }

    /// One drone loop sounding, with its fades.
    struct Layer: Sendable {
        let loop: DroneLoop
        var fades: Fades
    }

    /// How far the audio thread has got: every sample before `rendered` has been played, and nothing
    /// may change before `safe`, a render slice later, since one more slice may be rendered from the
    /// layers as they were before the change reaches the audio thread.
    struct Reach: Equatable, Sendable {
        let rendered: Int64
        let margin: Int64
        var safe: Int64 { rendered + margin }
    }

    let sampleRate: Double
    private(set) var droneOn: Bool
    /// The drone asked for last: what comes in at the next downbeat when one is waiting. `nil` until the
    /// first loop is built; a drone turned on before then comes in at the first downbeat after it is.
    private(set) var latest: DroneLoop?
    private var waiting: Bool
    private var finishing = false
    private(set) var layers: [Layer] = []
    /// Moves on whenever `layers` changes, so the scheduler knows to hand the audio thread a new set.
    private(set) var version = 0

    init(sampleRate: Double, loop: DroneLoop?, droneOn: Bool = true) {
        self.sampleRate = sampleRate
        self.droneOn = droneOn
        latest = loop
        waiting = droneOn
    }

    /// Stopped, and the last fade has been played.
    var finished: Bool { finishing && layers.isEmpty }

    // MARK: - Changes

    /// A new key, voicing or sound: it comes in at the next downbeat. Asked again before then, only the
    /// last one comes in.
    mutating func change(to loop: DroneLoop) {
        latest = loop
        if droneOn, !finishing { waiting = true }
    }

    /// Off fades the drone out from the first sample the audio thread hasn't reached. On brings it in
    /// at the next downbeat.
    mutating func setDroneOn(_ sounding: Bool, reach: Reach) {
        guard sounding != droneOn, !finishing else { return }
        droneOn = sounding
        waiting = sounding
        if !sounding { fadeOut(from: reach.safe) }
    }

    /// Stop or pause: the drone fades out, and nothing more comes in.
    mutating func finish(reach: Reach) {
        finishing = true
        waiting = false
        fadeOut(from: reach.safe)
    }

    private mutating func fadeOut(from start: Int64) {
        let frames = frames(Self.exitSeconds)
        var changed = false
        for index in layers.indices where layers[index].fades.outStart > start {
            layers[index].fades.outStart = start
            layers[index].fades.outFrames = frames
            layers[index].fades.outCurve = .swell
            changed = true
        }
        let before = layers.count
        layers.removeAll { $0.fades.inStart >= start }        // due to come in, but not yet heard
        if changed || layers.count != before { version += 1 }
    }

    // MARK: - Held under a phrase (ADR 0418 D4)

    /// Sounds `loop` from `start` until `end`, and then it fades: a scale over its root. There are no downbeats
    /// here. The same loop still sounding goes on, and only its end moves, so the drone holds while one scale after
    /// another is heard over it. Neither sample may be one the audio thread can have reached (`Reach.safe`).
    mutating func hold(_ loop: DroneLoop, from start: Int64, until end: Int64) {
        version += 1
        let fade = frames(Self.letGoSeconds)
        if let held = layers.firstIndex(where: { $0.loop.storage === loop.storage && $0.fades.outStart > start }) {
            layers[held].fades.outStart = max(start, end)
            layers[held].fades.outFrames = fade
            return
        }
        fadeOut(from: start)
        layers.append(Layer(loop: loop, fades: Fades(anchor: start, inStart: start, inFrames: frames(Self.entrySeconds),
                                                     inCurve: .swell, outStart: max(start, end), outFrames: fade)))
    }

    /// Lets go of what's held: a stop, or a phrase that has no drone.
    mutating func release(from start: Int64) { fadeOut(from: start) }

    // MARK: - The scheduler's fill

    /// The downbeats one fill of the timeline passed. The first the audio thread can't have reached
    /// brings in a waiting drone, unless nothing is sounding and it is a count-in's: a change to a drone
    /// already sounding crosses over as usual. A layer whose fade has been played is let go.
    mutating func pass(downbeats: [MetronomeTimeline.Beat], reach: Reach) {
        for downbeat in downbeats where waiting && !finishing && downbeat.sample >= reach.safe {
            guard let latest else { break }
            if downbeat.countsIn, !isSounding { continue }
            bringIn(latest, at: downbeat.sample)
        }
        let before = layers.count
        layers.removeAll { $0.fades.end <= reach.rendered }
        if layers.count != before { version += 1 }
    }

    /// A layer is sounding with no fade-out set: a change crosses over from it.
    private var isSounding: Bool { layers.contains { $0.fades.outStart == .max } }

    private mutating func bringIn(_ loop: DroneLoop, at downbeat: Int64) {
        waiting = false
        version += 1
        guard isSounding else {
            layers.append(Layer(loop: loop, fades: Fades(anchor: downbeat, inStart: downbeat,
                                                         inFrames: frames(Self.entrySeconds), inCurve: .swell)))
            return
        }
        let frames = frames(Self.crossfadeSeconds)
        for index in layers.indices where layers[index].fades.outStart == .max {
            layers[index].fades.outStart = downbeat
            layers[index].fades.outFrames = frames
            layers[index].fades.outCurve = .equalPower
        }
        layers.append(Layer(loop: loop, fades: Fades(anchor: downbeat, inStart: downbeat, inFrames: frames,
                                                     inCurve: .equalPower)))
    }

    private func frames(_ seconds: Double) -> Int64 {
        max(1, Int64((seconds * sampleRate).rounded()))
    }
}
