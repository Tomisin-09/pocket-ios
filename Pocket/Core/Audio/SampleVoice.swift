#if DEBUG
import AVFoundation

/// A voice that plays **recorded one-shots on the click's clock** (ADR 0327): the first piece of 1.7's
/// grooves and chords, built early so the recording session's test batch can be heard in the app.
///
/// It is a pool of `AVAudioPlayerNode`s rather than one, because a node plays its buffers one after
/// another: a guitar note still ringing would hold back the next hit. Each hit takes a node that has
/// finished, so hits overlap the way a drummer's do. Every node is wired straight to the main mixer,
/// like `ClickVoice`, at the same mono 44.1 kHz.
///
/// **On the click's clock.** The metronome's beat grid is in the click node's sample timeline. A hit
/// is handed over at a sample on *that* timeline and converted, through the engine's node time, to the
/// pool node's own, so it lands on the exact sample its click does, whenever each node was started.
/// That conversion, not starting the nodes together, is what a groove switched on mid-play will need.
@MainActor
final class SampleVoice {

    /// Sixteen nodes hold sixteen hits at once: a three-second note retriggered every eighth note keeps
    /// eight ringing at 80 BPM. Past that the oldest ring is cut.
    static let defaultVoices = 16

    private let players: [AVAudioPlayerNode]
    let sampleRate: Double

    init(voices: Int = defaultVoices, sampleRate: Double = 44_100) {
        players = (0..<max(1, voices)).map { _ in AVAudioPlayerNode() }
        self.sampleRate = sampleRate
    }

    /// The format every node is connected in, and every buffer must be in.
    var format: AVAudioFormat? { AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) }

    func attach(to engine: AVAudioEngine) {
        for player in players {
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
        }
    }

    /// Start every node rendering. Call after the engine is running, and again after `stopAll`. On one that isn't, nothing.
    func start() {
        for player in players where !player.isPlaying && player.engine?.isRunning == true { player.play() }
    }

    /// Cut everything queued or ringing.
    func stopAll() {
        for player in players { player.stop() }
    }

    /// The level the recordings play at, against the click's fixed one.
    var volume: Float = 1 {
        didSet { for player in players { player.volume = volume } }
    }

    /// What the driver's thread schedules through, for one play: the nodes, the buffers by file, and
    /// the click whose timeline hits are given in. Made fresh at each start, since a stop resets both
    /// timelines.
    func pool(buffers: [String: AVAudioPCMBuffer], clock: ClickVoice.Handle) -> Pool {
        Pool(players: players, buffers: buffers, clock: clock, sampleRate: sampleRate)
    }

    /// The pool as the driver's thread sees it (ADR 0327).
    ///
    /// `@unchecked Sendable` for the reasons `ClickVoice.Handle` is: the nodes and buffers aren't marked
    /// `Sendable`, the buffers are never written after they're handed over, and `AVAudioPlayerNode`'s
    /// scheduling and time conversions may be called from any thread. `busyUntil` is touched only by
    /// `schedule`, which the driver calls from its one queue under its lock.
    final class Pool: @unchecked Sendable {
        private let players: [AVAudioPlayerNode]
        private let buffers: [String: AVAudioPCMBuffer]
        private let clock: ClickVoice.Handle
        private let sampleRate: Double
        /// When each node's last hit ends, on the click's timeline.
        private var busyUntil: [Int64]

        fileprivate init(players: [AVAudioPlayerNode], buffers: [String: AVAudioPCMBuffer],
                         clock: ClickVoice.Handle, sampleRate: Double) {
            self.players = players
            self.buffers = buffers
            self.clock = clock
            self.sampleRate = sampleRate
            busyUntil = Array(repeating: .min, count: players.count)
        }

        /// The click's render position: where "now" is for a hit.
        func renderSampleTime() -> AVAudioFramePosition? { clock.renderSampleTime() }

        /// Play `file` at `sampleTime` on the click's timeline. Returns `false` when it couldn't be
        /// placed: an unknown file, or a node that hasn't rendered yet.
        @discardableResult
        func schedule(_ file: String, atClockSample sampleTime: AVAudioFramePosition) -> Bool {
            guard let buffer = buffers[file] else { return false }
            let (index, steals) = node(freeAt: sampleTime)
            let player = players[index]
            let clockTime = AVAudioTime(sampleTime: sampleTime, atRate: clock.sampleRate)
            guard let nodeTime = clock.player.nodeTime(forPlayerTime: clockTime),
                  let playerTime = player.playerTime(forNodeTime: nodeTime) else { return false }
            // A steal cuts the oldest ring: `.interrupts` drops what that node holds.
            player.scheduleBuffer(buffer, at: AVAudioTime(sampleTime: playerTime.sampleTime, atRate: sampleRate),
                                  options: steals ? .interrupts : [], completionHandler: nil)
            let length = Double(buffer.frameLength) * clock.sampleRate / sampleRate
            busyUntil[index] = sampleTime + AVAudioFramePosition(length.rounded(.up))
            return true
        }

        /// A node whose last hit ends by `sampleTime`, or else the one that has rung longest.
        private func node(freeAt sampleTime: AVAudioFramePosition) -> (index: Int, steals: Bool) {
            if let free = busyUntil.firstIndex(where: { $0 <= sampleTime }) { return (free, false) }
            let oldest = busyUntil.indices.min { busyUntil[$0] < busyUntil[$1] } ?? 0
            return (oldest, true)
        }
    }

    /// Wrap mono samples at `sampleRate` in a buffer the pool can play. Callable off the main actor:
    /// the loader uses it to resample.
    nonisolated static func buffer(from samples: [Float], sampleRate: Double) -> AVAudioPCMBuffer? {
        guard !samples.isEmpty,
              let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { source in
            if let base = source.baseAddress { channel.update(from: base, count: samples.count) }
        }
        return buffer
    }
}
#endif
