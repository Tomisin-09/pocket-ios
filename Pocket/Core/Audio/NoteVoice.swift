import Accelerate
import AVFoundation
import os

/// A voice that plays recordings (ADR 0358 D7, 0361): the keys' and the drums'. An `AVAudioSourceNode`
/// on the main mixer at mono, like the drone's (`DroneVoice`), whose render block asks `NoteRenderer`
/// for each slice as the hardware pulls it. A chord rings across many slices, is cut short by the next
/// strike and plays its notes faster or slower; a cymbal rings for seconds under the hits after it. So
/// they are rendered where the phone asks for audio, and can't run dry with the screen off.
@MainActor
final class NoteVoice {

    let renderer: NoteRenderer
    let sampleRate: Double
    private let node: AVAudioSourceNode

    /// `dampSeconds`: how long a note takes to die away once it is stopped.
    init(sampleRate: Double = 44_100, dampSeconds: Double) {
        self.sampleRate = sampleRate
        renderer = NoteRenderer(sampleRate: sampleRate, dampSeconds: dampSeconds)
        node = Self.makeNode(renderer: renderer, sampleRate: sampleRate)
    }

    var format: AVAudioFormat? { AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) }

    func attach(to engine: AVAudioEngine) {
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
    }

    /// The part's level in the mix (ADR 0358 D8).
    var volume: Float = 1 {
        didSet { node.volume = volume }
    }

    /// `nonisolated` and `@Sendable`, as the drone's is: the audio thread calls the block.
    nonisolated private static func makeNode(renderer: NoteRenderer, sampleRate: Double) -> AVAudioSourceNode {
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

/// Renders recorded notes on the audio thread (ADR 0358 D7): the keys' chords and the drums' hits
/// (ADR 0361), from the notes the scheduler last handed over. A note is a recording read from its
/// start, at a rate, with a gain, until it runs out or is stopped, then damped over `dampFrames`.
///
/// **Real-time safe**, as `DroneRenderer` is: it only *tries* the lock, keeps its own copy of the last
/// state, reads notes and samples through raw pointers, and works in buffers made once, up front. Each
/// note is read with Accelerate's interpolation (`vDSP_vlint`) rather than a sample-by-sample loop,
/// which a Debug build, the one tested on the phone, runs about twenty times slower.
final class NoteRenderer: @unchecked Sendable {

    /// One note as the audio thread reads it, on the click's timeline.
    struct Note: @unchecked Sendable {
        let samples: UnsafePointer<Float>
        let frames: Int
        /// Recorded frames per output frame: faster for a note above the recording.
        let rate: Double
        let start: Int64
        /// Where its damping begins, `Int64.max` until it is stopped.
        let end: Int64
        let gain: Float
    }

    /// A set of notes handed over together. The scheduler keeps each one until the audio thread has
    /// moved on to a later set; only then is its memory freed.
    final class Notes: @unchecked Sendable {
        let pointer: UnsafeMutablePointer<Note>
        let count: Int

        init(_ list: [Note]) {
            count = list.count
            pointer = .allocate(capacity: max(1, list.count))
            list.withUnsafeBufferPointer { buffer in
                if let base = buffer.baseAddress { pointer.initialize(from: base, count: list.count) }
            }
        }

        deinit {
            pointer.deinitialize(count: count)
            pointer.deallocate()
        }
    }

    /// What the scheduler hands the audio thread, and what the audio thread hands back, under one lock.
    struct Shared: @unchecked Sendable {
        var notes: UnsafePointer<Note>?
        var count = 0
        /// Add to an engine sample to get the click's; `nil` until the click has rendered.
        var offset: Int64?
        var version = 0
        /// Written by the audio thread: the click sample after the last slice rendered.
        var renderedThrough: Int64?
        /// Written by the audio thread: the version of the state it renders from.
        var renderedVersion = 0
        /// Written by the audio thread: the frames asked for in the latest slice, for the margin.
        var latestSlice = 0
    }

    /// The most frames read at once; longer stretches go in turns.
    static let chunk = 1024

    let dampFrames: Int64
    private let lock = OSAllocatedUnfairLock(uncheckedState: Shared())
    /// The audio thread's own copy of the state, and its working buffers, touched by nothing else.
    private let current: UnsafeMutablePointer<Shared>
    private let positions: UnsafeMutablePointer<Float>
    private let scratch: UnsafeMutablePointer<Float>

    init(sampleRate: Double, dampSeconds: Double) {
        dampFrames = max(1, Int64((dampSeconds * sampleRate).rounded()))
        current = .allocate(capacity: 1)
        current.initialize(to: Shared())
        positions = .allocate(capacity: Self.chunk)
        scratch = .allocate(capacity: Self.chunk)
    }

    deinit {
        current.deinitialize(count: 1)
        current.deallocate()
        positions.deallocate()
        scratch.deallocate()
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
        output.update(repeating: 0, count: count)
        guard let offset = state.pointee.offset, let notes = state.pointee.notes else { return true }
        let start = nodeSample + offset
        var heard = false
        for index in 0..<state.pointee.count {
            heard = add(notes[index], from: start, count: count, into: output) || heard
        }
        return !heard
    }

    /// Add one note's part of the slice into `output`: steady up to its damping, then fading to nothing
    /// over `dampFrames`. Returns whether it sounds in the slice at all.
    private func add(_ note: Note, from sliceStart: Int64, count: Int,
                     into output: UnsafeMutablePointer<Float>) -> Bool {
        guard note.frames > 2, note.rate > 0 else { return false }
        // The last output frame whose read stays inside the recording, with a frame to spare for the
        // interpolation's neighbour.
        let runsOut = note.start + Int64((Double(note.frames - 2) / note.rate).rounded(.down))
        let dies = note.end == .max ? Int64.max : note.end + dampFrames
        let stop = min(sliceStart + Int64(count), dies, runsOut)
        let from = max(sliceStart, note.start)
        guard from < stop else { return false }
        let steadyUntil = min(stop, note.end)
        if from < steadyUntil {
            play(note, Span(from: from, to: steadyUntil, gain: note.gain, step: 0),
                 into: output + Int(from - sliceStart))
        }
        let dampFrom = max(from, note.end)
        if dampFrom < stop {
            let step = -note.gain / Float(dampFrames)
            let gain = note.gain + step * Float(dampFrom - note.end)
            play(note, Span(from: dampFrom, to: stop, gain: gain, step: step),
                 into: output + Int(dampFrom - sliceStart))
        }
        return true
    }

    /// Output frames `from..<to` of a note, with the gain at `from` and its change a frame.
    private struct Span {
        let from: Int64
        let to: Int64
        let gain: Float
        let step: Float
    }

    /// Read the recording for a span of output frames, scaled by its gain, and add it into `output`,
    /// which starts at the span's first frame. Positions are measured from a whole recorded frame near
    /// each turn's start, so single precision keeps them exact to well under a thousandth of a frame.
    private func play(_ note: Note, _ span: Span, into output: UnsafeMutablePointer<Float>) {
        var sample = span.from
        var level = span.gain
        var slope = span.step
        var rate = Float(note.rate)
        while sample < span.to {
            let length = Int(min(Int64(Self.chunk), span.to - sample))
            let position = Double(sample - note.start) * note.rate
            let base = Int(position)
            var fraction = Float(position - Double(base))
            vDSP_vramp(&fraction, &rate, positions, 1, vDSP_Length(length))
            vDSP_vlint(note.samples + base, positions, 1, scratch, 1, vDSP_Length(length),
                       vDSP_Length(note.frames - base))
            vDSP_vrampmuladd(scratch, 1, &level, &slope, output + Int(sample - span.from), 1, vDSP_Length(length))
            sample += Int64(length)
        }
    }
}
