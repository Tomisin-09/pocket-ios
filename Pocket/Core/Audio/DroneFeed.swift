import AVFoundation
import Foundation

/// What the metronome's scheduler does for the drone at each fill and each change (ADR 0352 D5,
/// ADR 0353 D6), apart from its thread and the click node, so a test can run it against a
/// `DroneRenderer` slice by slice.
///
/// It hands the audio thread the schedule's layers whenever they change, and keeps every loop the audio
/// thread may still be reading.
struct DroneFeed {

    /// A change keeps a margin from what the audio thread has rendered: its latest slice, never less
    /// than `smallestSlice`, and a little more. The audio thread only *tries* the lock, so it can
    /// render one more slice from the layers as they were (`DroneRenderer`).
    ///
    /// The latest slice, not the largest: a phone asleep renders 85 ms at a time, and a margin that
    /// kept that size after it woke was wider than the click's look-ahead, so no downbeat could take a
    /// change (ADR 0352, the device pass of 2026-12-09).
    static let smallestSlice = 512
    static let marginPadding: Int64 = 256

    private(set) var schedule: DroneSchedule?
    /// Every state handed to the audio thread, with the loops it points into, kept until the audio
    /// thread has moved past it, so no loop is freed while it may still be read.
    private var handedOver: [(version: Int, loops: [DroneLoop])] = []
    private var publishedScheduleVersion: Int?

    /// States still kept for the audio thread.
    var keptStates: Int { handedOver.count }

    /// A new play stretch: silence, and no clock until the first fill brings one.
    mutating func begin(_ schedule: DroneSchedule, renderer: DroneRenderer) {
        self.schedule = schedule
        publishedScheduleVersion = nil
        renderer.withShared { Self.reset(&$0) }
    }

    /// The scheduler has stopped. The audio thread goes on rendering what it was last handed, so a fade
    /// already handed over plays out; the next `begin` silences whatever is left.
    mutating func end() {
        schedule = nil
    }

    mutating func update(renderer: DroneRenderer, render: Int64,
                         _ body: (inout DroneSchedule, DroneSchedule.Reach) -> Void) {
        guard var current = schedule else { return }
        renderer.withShared { shared in
            body(&current, Self.reach(shared, render: render))
            publish(current, into: &shared)
        }
        schedule = current
    }

    /// One fill: the downbeats the timeline passed, and the drone's layers handed over as they now stand.
    mutating func fill(renderer: DroneRenderer, render: Int64, offset: Int64?,
                       downbeats: [MetronomeTimeline.Beat]) {
        guard var current = schedule else { return }
        renderer.withShared { shared in
            if shared.offset == nil { shared.offset = offset }
            current.pass(downbeats: downbeats, reach: Self.reach(shared, render: render))
            publish(current, into: &shared)
            prune(below: shared.renderedVersion)
        }
        schedule = current
    }

    /// The drone of a phrase that's just been placed at `start` (ADR 0418 D4): `loop` under it for `seconds`, or whatever
    /// was held let go where the phrase has none. The puzzles' guitar has no downbeats and no scheduler, so each phrase
    /// does its own fill.
    mutating func hold(_ loop: DroneLoop?, from start: Int64, for seconds: Double, renderer: DroneRenderer) {
        fill(renderer: renderer, render: 0, offset: 0, downbeats: [])
        update(renderer: renderer, render: 0) { drone, reach in
            let from = max(start, reach.safe)
            guard let loop else { return drone.release(from: from) }
            drone.hold(loop, from: from, until: max(from, start + Int64((seconds * drone.sampleRate).rounded())))
        }
    }

    static func reach(_ shared: DroneRenderer.Shared, render: Int64) -> DroneSchedule.Reach {
        let slice = Int64(max(shared.latestSlice, smallestSlice))
        return DroneSchedule.Reach(rendered: shared.renderedThrough ?? render, margin: slice + marginPadding)
    }

    /// Add this to an engine sample to get the click node's: the click node's own time at its last
    /// render, less the engine's. `nil` until the node has rendered.
    static func offset(of click: ClickVoice.Handle) -> Int64? {
        guard let nodeTime = click.player.lastRenderTime, nodeTime.isSampleTimeValid,
              let playerTime = click.player.playerTime(forNodeTime: nodeTime) else { return nil }
        return playerTime.sampleTime - nodeTime.sampleTime
    }

    /// Hand the audio thread the schedule's layers, if they've changed since last time.
    private mutating func publish(_ schedule: DroneSchedule, into shared: inout DroneRenderer.Shared) {
        guard schedule.version != publishedScheduleVersion else { return }
        publishedScheduleVersion = schedule.version
        shared.setVoices(schedule.layers.compactMap(Self.voice))
        shared.version += 1
        handedOver.append((shared.version, schedule.layers.map(\.loop)))
    }

    /// Silence: no layers and no clock, as a new state the audio thread will move on to.
    private static func reset(_ shared: inout DroneRenderer.Shared) {
        shared.setVoices([])
        shared.offset = nil
        shared.renderedThrough = nil
        shared.latestSlice = 0
        shared.version += 1
    }

    /// Let go of the loops of every state older than the one the audio thread renders from.
    private mutating func prune(below version: Int) {
        handedOver.removeAll { $0.version < version }
    }

    static func voice(_ layer: DroneSchedule.Layer) -> DroneRenderer.Voice? {
        guard let samples = layer.loop.storage.samples.baseAddress, layer.loop.frames > 0 else { return nil }
        return DroneRenderer.Voice(samples: samples, frames: Int64(layer.loop.frames), fades: layer.fades)
    }
}
