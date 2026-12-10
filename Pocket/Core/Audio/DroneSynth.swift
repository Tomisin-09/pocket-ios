import Accelerate
import Foundation

/// What a drone sounds like (ADR 0352): three candidates, to be chosen between by ear on a phone before
/// the metronome's band is built. Each is additive synthesis, a recipe of harmonics, so the drone ships
/// with no recordings and costs nothing to download.
enum DroneSound: String, CaseIterable, Identifiable, Sendable {
    /// Flute stops: a few low harmonics and nothing moving. The plainest of the three.
    case organ
    /// A harmonium or shruti box: many harmonics, odd ones stronger, with a slow breath.
    case reed
    /// A warm synth pad: a soft-filtered sawtooth in three slightly detuned copies, so it shimmers.
    case pad

    var id: String { rawValue }

    var label: String {
        switch self {
        case .organ: "Organ"
        case .reed: "Reed"
        case .pad: "Pad"
        }
    }

    var blurb: String {
        switch self {
        case .organ: "Flute stops, steady."
        case .reed: "A shruti box, breathing."
        case .pad: "A soft synth pad, shimmering."
        }
    }

    /// How loud harmonic `harmonic` (1 is the fundamental) is, sounding at `frequency` Hz.
    func amplitude(harmonic: Int, frequency: Double) -> Double {
        let order = Double(harmonic)
        switch self {
        case .organ:
            return Self.organStops[harmonic] ?? 0
        case .reed:
            let oddness = harmonic % 2 == 1 ? 1.0 : 0.55
            return oddness / pow(order, 0.85) * Self.lowPass(frequency, corner: 2_200)
        case .pad:
            return 1 / order * Self.lowPass(frequency, corner: 1_000)
        }
    }

    /// The copies each tone is played in, detuned in cents, with their gain. More than one shimmers:
    /// each pair beats slowly, a whole number of times a loop, so the loop still joins.
    var copies: [(cents: Double, gain: Double)] {
        switch self {
        case .organ, .reed: [(0, 1)]
        case .pad: [(-8, 0.7), (0, 1), (8, 0.7)]
        }
    }

    /// A slow swell in level, as a bellows breathes: its depth, and how many times a loop it comes.
    var breath: (depth: Double, perLoop: Int)? {
        switch self {
        case .organ: nil
        case .reed: (0.1, 2)
        case .pad: (0.05, 1)
        }
    }

    private static let organStops: [Int: Double] = [1: 1, 2: 0.6, 3: 0.35, 4: 0.25, 6: 0.1, 8: 0.08]

    /// A second-order low-pass's gain at `frequency`: 1 well below `corner`, falling 12 dB an octave
    /// above it.
    private static func lowPass(_ frequency: Double, corner: Double) -> Double {
        1 / (1 + pow(frequency / corner, 4)).squareRoot()
    }
}

/// Which notes the drone holds (ADR 0352). Each adds to the one before.
enum DroneVoicing: String, CaseIterable, Identifiable, Sendable {
    case root
    case rootFifth
    case rootFifthOctave

    var id: String { rawValue }

    var label: String {
        switch self {
        case .root: "Root"
        case .rootFifth: "Root + 5th"
        case .rootFifthOctave: "+ Octave"
        }
    }

    /// Each tone as a ratio to the root, with its gain. The fifth is a pure 3:2, so it never beats
    /// against the root, and the octave is the one above.
    var tones: [DroneTone] {
        let root = DroneTone(numerator: 1, denominator: 1, gain: 1)
        let fifth = DroneTone(numerator: 3, denominator: 2, gain: 0.7)
        let octave = DroneTone(numerator: 2, denominator: 1, gain: 0.55)
        switch self {
        case .root: return [root]
        case .rootFifth: return [root, fifth]
        case .rootFifthOctave: return [root, fifth, octave]
        }
    }
}

/// One note of a voicing: a ratio to the root, and how loud it is against the root.
struct DroneTone: Equatable, Sendable {
    let numerator: Int
    let denominator: Int
    let gain: Double
}

/// The octave the drone's root sits in (ADR 0352). Asked by ear, because a phone's speaker barely
/// plays the low one's fundamental and the ear has to find the pitch in the harmonics.
enum DroneRegister: String, CaseIterable, Identifiable, Sendable {
    /// C2 to B2: the guitar's low E is E2.
    case low
    /// C3 to B3.
    case middle

    var id: String { rawValue }

    var label: String {
        switch self {
        case .low: "Low"
        case .middle: "Middle"
        }
    }

    var octave: Int { self == .low ? 2 : 3 }
}

/// One drone, ready to loop: its samples repeat without a seam (ADR 0352).
struct DroneLoop: Equatable, Sendable {
    /// The samples, in memory of their own, so the audio thread can read them through a pointer.
    let storage: DroneSamples
    let sampleRate: Double
    /// Whole cycles of the root in one pass of the loop. Always even, so the fifth's are whole too.
    let rootCycles: Int
    /// The equal-tempered pitch asked for, at A = 440.
    let targetFrequency: Double

    init(samples: [Float], sampleRate: Double, rootCycles: Int, targetFrequency: Double) {
        storage = DroneSamples(samples)
        self.sampleRate = sampleRate
        self.rootCycles = rootCycles
        self.targetFrequency = targetFrequency
    }

    /// A copy of the samples, for reading and measuring. The audio thread reads `storage` instead.
    var samples: [Float] { Array(storage.samples) }
    var frames: Int { storage.samples.count }
    var seconds: Double { Double(frames) / sampleRate }
    /// The root's pitch as played: whole cycles in a whole loop.
    var rootFrequency: Double { Double(rootCycles) * sampleRate / Double(max(1, frames)) }
    /// How far the root is from the pitch asked for.
    var cents: Double { 1_200 * log2(rootFrequency / targetFrequency) }

    static func == (lhs: DroneLoop, rhs: DroneLoop) -> Bool {
        lhs.rootCycles == rhs.rootCycles && lhs.sampleRate == rhs.sampleRate
            && lhs.targetFrequency == rhs.targetFrequency
            && (lhs.storage === rhs.storage || lhs.storage.samples.elementsEqual(rhs.storage.samples))
    }
}

/// A loop's samples in memory of their own (ADR 0352 D5). The audio thread reads them through a raw
/// pointer, so it retains and frees nothing; the scheduler keeps a loop alive for as long as the audio
/// thread may still be reading it. Never written after it's made.
final class DroneSamples: @unchecked Sendable {
    let samples: UnsafeBufferPointer<Float>

    init(_ values: [Float]) {
        let memory = UnsafeMutableBufferPointer<Float>.allocate(capacity: values.count)
        _ = memory.initialize(from: values)
        samples = UnsafeBufferPointer(memory)
    }

    deinit { samples.deallocate() }
}

/// Builds a drone's loop (ADR 0352). Pure: settings in, samples out, no AVFoundation.
///
/// **Why the loop joins.** Every sound in a loop is made of whole cycles: every harmonic of every tone,
/// every detuned copy, the breath. Each is counted in cycles per loop rather than in hertz, and its
/// phase at frame `n` is `cycles × n mod frames`, worked out in integers. So frame `frames` is exactly
/// frame 0 again, and the loop repeats with no seam and no crossfade.
///
/// **Why the fifth is pure.** The root makes an even number of cycles a loop, so the fifth's
/// `3/2` of them is a whole number: an exact 3:2, which never beats against the root.
///
/// **Why the root is in tune.** A whole number of cycles in a whole number of frames can't hit every
/// pitch. So the loop's length is picked, per pitch, from a window of lengths around six seconds, as
/// the one whose cycles land nearest the pitch asked for: within a hundredth of a cent for every key.
enum DroneSynth {

    /// The loop's nominal length. Long enough that the breath and the pad's shimmer don't sound like
    /// a repeat.
    static let nominalSeconds = 6.0
    /// Lengths tried either side of the nominal one, in frames.
    static let searchWindow = 4_410
    /// Harmonics stop below this, and below 45 % of the sample rate, so nothing folds back.
    static let highestPartial = 10_000.0
    /// The loudness every loop is brought to, so changing sound or voicing doesn't change the level.
    /// Low enough that the pad, whose three copies line up now and then (a peak up to 4.4 times its
    /// RMS, F in the low register with the octave), stays under the ceiling too, so every sound,
    /// voicing and key is heard at one loudness.
    static let targetRMS = 0.065
    /// And the peak it may not pass: what the loudest click leaves below full scale, so a full-level
    /// drone and a click landing on the same sample still don't clip. Derived, as the in-song mix's
    /// headroom is (ADR 0140 §5), so retuning a click can't eat it silently.
    static var peakCeiling: Double { 1 - ClickTimbre.loudestPeakAmplitude }
    /// Points in one cycle's wavetable.
    static let tableSize = 8_192

    /// The equal-tempered frequency of `pitchClass` (0 is C) in `octave`, at A = 440.
    static func frequency(pitchClass: Int, octave: Int) -> Double {
        let midi = 12 * (octave + 1) + ((pitchClass % 12) + 12) % 12
        return 440 * pow(2, Double(midi - 69) / 12)
    }

    /// The loop length, and the root's whole (even) cycles in it, that come nearest `frequency`.
    static func fit(frequency: Double, sampleRate: Double) -> (frames: Int, rootCycles: Int) {
        let nominal = Int((nominalSeconds * sampleRate).rounded())
        var best = (frames: nominal, rootCycles: 2, error: Double.infinity)
        for frames in (nominal - searchWindow)...(nominal + searchWindow) {
            let cycles = 2 * Int((frequency * Double(frames) / sampleRate / 2).rounded())
            guard cycles > 0 else { continue }
            let error = abs(Double(cycles) * sampleRate / Double(frames) - frequency)
            if error < best.error { best = (frames, cycles, error) }
        }
        return (best.frames, best.rootCycles)
    }

    /// The drone for these settings, one loop long.
    static func loop(pitchClass: Int, register: DroneRegister, voicing: DroneVoicing, sound: DroneSound,
                     sampleRate: Double = 44_100) -> DroneLoop {
        let target = frequency(pitchClass: pitchClass, octave: register.octave)
        let (frames, rootCycles) = fit(frequency: target, sampleRate: sampleRate)
        var samples = render(Recipe(sound: sound, voicing: voicing, rootCycles: rootCycles, loopFrames: frames,
                                    sampleRate: sampleRate))
        normalise(&samples)
        return DroneLoop(samples: samples, sampleRate: sampleRate, rootCycles: rootCycles,
                         targetFrequency: target)
    }

    /// What a loop is made from: the sound, the voicing, and the root's whole cycles in a loop so long.
    struct Recipe: Sendable {
        let sound: DroneSound
        let voicing: DroneVoicing
        let rootCycles: Int
        let loopFrames: Int
        let sampleRate: Double
    }

    /// The drone's samples, unscaled, for `count` frames (one loop if not given). Asking for more than
    /// one loop shows the seam: frame `loopFrames + i` is frame `i`, exactly.
    ///
    /// Vectorised (Accelerate), because a loop is six seconds of up to nine copies and a Debug build
    /// doesn't optimise loops written out in Swift: the first version took over a second a key.
    static func render(_ recipe: Recipe, count: Int? = nil) -> [Float] {
        let (sound, voicing, rootCycles) = (recipe.sound, recipe.voicing, recipe.rootCycles)
        let (loopFrames, sampleRate) = (recipe.loopFrames, recipe.sampleRate)
        let count = count ?? loopFrames
        var output = [Double](repeating: 0, count: count)
        let toTable = Double(tableSize) / Double(loopFrames)
        for tone in voicing.tones {
            let toneCycles = rootCycles * tone.numerator / tone.denominator
            let toneFrequency = Double(toneCycles) * sampleRate / Double(loopFrames)
            let table = wavetable(sound: sound, frequency: toneFrequency, sampleRate: sampleRate)
            for copy in sound.copies {
                let cycles = detuned(toneCycles, cents: copy.cents)
                let positions = vDSP.multiply(toTable, wholePhases(cycles: cycles, loopFrames: loopFrames,
                                                                   count: count))
                let voice = vDSP.linearInterpolate(elementsOf: table, using: positions)
                output = vDSP.add(multiplication: (voice, tone.gain * copy.gain), output)
            }
        }
        if let breath = sound.breath {
            let angles = vDSP.multiply(2 * .pi / Double(loopFrames),
                                       wholePhases(cycles: breath.perLoop, loopFrames: loopFrames, count: count))
            let swell = vDSP.add(1, vDSP.multiply(breath.depth, vForce.sin(angles)))
            output = vDSP.multiply(output, swell)
        }
        return vDSP.doubleToFloat(output)
    }

    /// `cycles × n mod loopFrames` for every frame `n`: the phase in whole frames of the loop. Whole
    /// numbers well inside a `Double`'s exact range, so a frame one loop later has exactly the same
    /// phase, and so exactly the same sample.
    static func wholePhases(cycles: Int, loopFrames: Int, count: Int) -> [Double] {
        let counted = vDSP.ramp(withInitialValue: 0, increment: Double(cycles), count: count)
        let divisors = [Double](repeating: Double(loopFrames), count: count)
        return vForce.truncatingRemainder(dividends: counted, divisors: divisors)
    }

    /// `cycles` moved by `cents`, kept whole, and at least one cycle away when it moves at all.
    static func detuned(_ cycles: Int, cents: Double) -> Int {
        guard cents != 0 else { return cycles }
        let moved = Int((Double(cycles) * pow(2, cents / 1_200)).rounded())
        if moved == cycles { return cycles + (cents > 0 ? 1 : -1) }
        return moved
    }

    /// One cycle of a tone at `frequency`, its harmonics weighted by the sound's recipe, plus a guard
    /// point equal to the first so interpolation never has to wrap.
    static func wavetable(sound: DroneSound, frequency: Double, sampleRate: Double) -> [Double] {
        let limit = min(highestPartial, 0.45 * sampleRate)
        let angles = vDSP.ramp(withInitialValue: 0, increment: 2 * .pi / Double(tableSize), count: tableSize)
        var table = [Double](repeating: 0, count: tableSize)
        var harmonic = 1
        while Double(harmonic) * frequency < limit, harmonic < tableSize / 4 {
            let amplitude = sound.amplitude(harmonic: harmonic, frequency: Double(harmonic) * frequency)
            if amplitude > 0 {
                let partial = vForce.sin(vDSP.multiply(Double(harmonic), angles))
                table = vDSP.add(multiplication: (partial, amplitude), table)
            }
            harmonic += 1
        }
        return table + [table[0]]
    }

    /// Bring a loop to the target loudness, unless that would take its peak past the ceiling.
    static func normalise(_ samples: inout [Float]) {
        guard !samples.isEmpty else { return }
        let rms = Double(vDSP.rootMeanSquare(samples))
        let peak = Double(vDSP.maximumMagnitude(samples))
        guard rms > 0, peak > 0 else { return }
        samples = vDSP.multiply(Float(min(targetRMS / rms, peakCeiling / peak)), samples)
    }
}
