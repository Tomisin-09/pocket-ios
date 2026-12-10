import AVFoundation
import os

/// The drone's voice (ADR 0352 D5): an `AVAudioSourceNode` on the main mixer at mono 44.1 kHz, as
/// `ClickVoice`'s node is, whose render block asks `DroneRenderer` for each slice as the hardware
/// pulls it.
///
/// It was first a player node fed a look-ahead at a time, like the click. On a phone with its screen
/// off and sound on the speaker, that drone ran dry hundreds of times in a few minutes (the device pass
/// of 2026-12-09), so it is now rendered where the audio is asked for, and can't run dry.
@MainActor
final class DroneVoice {

    let renderer = DroneRenderer()
    let sampleRate: Double
    private let node: AVAudioSourceNode

    init(sampleRate: Double = 44_100) {
        self.sampleRate = sampleRate
        node = Self.makeNode(renderer: renderer, sampleRate: sampleRate)
    }

    var format: AVAudioFormat? { AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) }

    func attach(to engine: AVAudioEngine) {
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
    }

    /// The drone's level in the mix (ADR 0353 D5).
    var volume: Float = 1 {
        didSet { node.volume = volume }
    }

    /// Made outside the main actor, and `@Sendable`, because the audio thread calls the block: a
    /// closure written in a main-actor method would take its isolation and trap there
    /// (`docs/` memory: *AVAudio callbacks must be `@Sendable`*).
    nonisolated private static func makeNode(renderer: DroneRenderer, sampleRate: Double) -> AVAudioSourceNode {
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
        let block: AVAudioSourceNodeRenderBlock = { @Sendable isSilence, timestamp, frameCount, bufferList in
            let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
            guard let first = buffers.first, let data = first.mData?.assumingMemoryBound(to: Float.self) else {
                return noErr
            }
            let silent = renderer.render(nodeSample: Int64(timestamp.pointee.mSampleTime),
                                         count: Int(frameCount), into: data)
            if silent { isSilence.pointee = true }
            return noErr
        }
        if let format { return AVAudioSourceNode(format: format, renderBlock: block) }
        return AVAudioSourceNode(renderBlock: block)
    }
}

/// Renders the drone on the audio thread (ADR 0352 D5), from what the scheduler last handed over.
///
/// **Real-time safe.** The render path allocates nothing, frees nothing, retains nothing and never
/// waits: it *tries* the lock, and if the scheduler happens to hold it, renders this slice from its own
/// copy of the last state it took. That copy holds the loops through raw pointers; the scheduler keeps
/// each loop alive until the audio thread has moved on to a later state (`renderedVersion`).
///
/// **On the click's clock.** The node renders on the engine's sample timeline. The scheduler hands over
/// the offset from it to the click node's timeline, so a layer's fades, given on the click's timeline,
/// land on the click's samples.
final class DroneRenderer: @unchecked Sendable {

    /// One layer as the audio thread reads it.
    struct Voice: @unchecked Sendable {
        let samples: UnsafePointer<Float>
        let frames: Int64
        let fades: DroneSchedule.Fades

        func value(at sample: Int64) -> Double {
            let gain = fades.gain(at: sample)
            guard gain > 0 else { return 0 }
            let index = Int(((sample - fades.anchor) % frames + frames) % frames)
            return gain * Double(samples[index])
        }
    }

    /// The most layers at once: a crossover holds two, and a third can be fading out.
    static let maxVoices = 4

    /// Four fixed places for layers, not an array: the audio thread copies them without allocating.
    struct Slots: @unchecked Sendable {
        var first: Voice?
        var second: Voice?
        var third: Voice?
        var fourth: Voice?
    }

    /// What the scheduler hands the audio thread, and what the audio thread hands back, under one lock.
    struct Shared: @unchecked Sendable {
        var voices = Slots()
        /// Add to an engine sample to get the click's; `nil` until the click has rendered.
        var offset: Int64?
        var version = 0
        /// Written by the audio thread: the click sample after the last slice rendered.
        var renderedThrough: Int64?
        /// Written by the audio thread: the version of the state it renders from.
        var renderedVersion = 0
        /// Written by the audio thread: the frames asked for in the latest slice, for the margin.
        var latestSlice = 0

        mutating func setVoices(_ list: [Voice]) {
            let slots = list.prefix(DroneRenderer.maxVoices).map(Optional.some)
                + Array(repeating: nil, count: max(0, DroneRenderer.maxVoices - list.count))
            voices = Slots(first: slots[0], second: slots[1], third: slots[2], fourth: slots[3])
        }
    }

    private let lock = OSAllocatedUnfairLock(uncheckedState: Shared())
    /// The audio thread's own copy of the state, touched by nothing else.
    private let current: UnsafeMutablePointer<Shared>

    init() {
        current = .allocate(capacity: 1)
        current.initialize(to: Shared())
    }

    deinit {
        current.deinitialize(count: 1)
        current.deallocate()
    }

    /// Scheduler side: read and change the shared state.
    func withShared<Result>(_ body: (inout Shared) -> Result) -> Result {
        lock.withLockUnchecked(body)
    }

    /// Audio thread: fill `count` frames starting at `nodeSample` on the engine's timeline. Returns
    /// whether the slice is silent.
    func render(nodeSample: Int64, count: Int, into output: UnsafeMutablePointer<Float>) -> Bool {
        let state = current
        _ = lock.withLockIfAvailableUnchecked { shared in
            shared.latestSlice = count
            if let offset = shared.offset { shared.renderedThrough = nodeSample + offset + Int64(count) }
            shared.renderedVersion = shared.version
            state.pointee = shared
        }
        let voices = state.pointee.voices
        guard let offset = state.pointee.offset else {
            output.update(repeating: 0, count: count)
            return true
        }
        let start = nodeSample + offset
        output.update(repeating: 0, count: count)
        // One call a slot, not a loop over an array: an array here would allocate on the audio thread.
        let heardFirst = Self.add(voices.first, from: start, count: count, into: output)
        let heardSecond = Self.add(voices.second, from: start, count: count, into: output)
        let heardThird = Self.add(voices.third, from: start, count: count, into: output)
        let heardFourth = Self.add(voices.fourth, from: start, count: count, into: output)
        return !(heardFirst || heardSecond || heardThird || heardFourth)
    }

    /// Add one layer's slice into `output`. Returns whether it sounds in the slice at all.
    private static func add(_ voice: Voice?, from start: Int64, count: Int,
                            into output: UnsafeMutablePointer<Float>) -> Bool {
        guard let voice, voice.fades.inStart < start + Int64(count), voice.fades.end > start else { return false }
        for index in 0..<count {
            output[index] += Float(voice.value(at: start + Int64(index)))
        }
        return true
    }
}
