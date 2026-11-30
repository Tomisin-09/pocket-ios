#if DEBUG
import Foundation

/// The audition path's beat grid (ADR 0327): the metronome's own `MetronomeTimeline`, with a recording
/// laid on it. Every tick the timeline hands out becomes, at the same sample, a click (if the click is
/// on, and the tick is a beat) and a recording (if the rhythm plays one there). Since both are read off
/// one event, a hit can only land somewhere other than its click if the file itself starts late, which
/// is the thing being listened for.
///
/// Pure, like the timeline it wraps: the driver calls `fill` from its own thread under a lock.
struct AuditionSchedule: Sendable {

    enum Hit: Equatable, Sendable {
        case click(sampleTime: Int64, level: ClickLevel)
        case sound(sampleTime: Int64, file: String)
    }

    let rhythm: AuditionRhythm
    let kit: SampleKit
    /// Whether the click sounds under the recording.
    var clickOn: Bool
    /// Play the kit once, on the first tick, and nothing after: tapping a file to hear it alone.
    let once: Bool

    private var timeline: MetronomeTimeline
    private var playhead = SampleKit.Playhead()
    /// Ticks handed out so far. The grid has a level on every tick (every beat sounds, the ticks
    /// between are subdivisions, nothing is withdrawn), so the timeline's events are its ticks in order.
    private var tick = 0

    init(sampleRate: Double, bpm: Int, rhythm: AuditionRhythm, kit: SampleKit, clickOn: Bool, once: Bool = false) {
        self.rhythm = rhythm
        self.kit = kit
        self.clickOn = clickOn && !once
        self.once = once
        let beats: [ClickLevel?] = [.accent] + Array(repeating: .beat, count: AuditionRhythm.beatsPerBar - 1)
        timeline = MetronomeTimeline(sampleRate: sampleRate, bpm: bpm,
                                     grid: ClickGrid(ticksPerBeat: rhythm.ticksPerBeat, beatLevels: beats))
    }

    var bpm: Int { timeline.bpm }

    /// Change the tempo without moving the beat being heard (the metronome's own splice, ADR 0047).
    mutating func setTempo(_ bpm: Int) { timeline.setTempo(bpm) }

    /// Every hit inside the look-ahead, in order.
    mutating func fill(renderSample: Int64, horizonFrames: Int64, leadFrames: Int64) -> [Hit] {
        var hits: [Hit] = []
        for event in timeline.fill(renderSample: renderSample, horizonFrames: horizonFrames, leadFrames: leadFrames) {
            defer { tick += 1 }
            if clickOn, event.level != .subdivision {
                hits.append(.click(sampleTime: event.sampleTime, level: event.level))
            }
            guard !once || tick == 0 else { continue }
            let level = once ? ClickLevel.beat : rhythm.level(atTick: tick)
            if let level, let file = playhead.next(in: kit, level: level) {
                hits.append(.sound(sampleTime: event.sampleTime, file: file))
            }
        }
        return hits
    }
}
#endif
