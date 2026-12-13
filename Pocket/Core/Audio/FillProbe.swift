#if DEBUG
import Foundation

/// A Debug-only probe of the scheduler's fills (`MetronomeScheduler`), for the strum heard late the moment the
/// phone was unlocked (Tomisin's phone pass, 2026-12-13). Each fill that placed a chord's strike late is kept
/// with what it saw, and the waits between fills are timed, so a pass can tell a fill that waited from a render
/// head that jumped (`docs/audio-gotchas.md`: read the readings before naming a cause).
///
/// The first pass showed waits of 300 to 370 ms with the phone asleep and as it woke, 37 ms at most awake, and
/// a clock that never drifted. So each wait is now split: the timer idle since the last fill ended, the lock
/// waited for, and how long the click's calls and the band's feeds took.
struct FillProbe: Sendable {

    /// One fill, as it ended. Times are uptime nanoseconds: the timer fired, the lock was taken, the click's
    /// calls were done, the fill ended.
    struct Fill {
        let fired: UInt64
        let locked: UInt64
        let clicked: UInt64
        let ended: UInt64
        let render: Int64
        let slice: Int
        let sampleRate: Double
        /// The chords' late strikes so far this play, and how late the latest was, in frames.
        let lateStrikes: Int
        let lateness: Int64
        /// The click's clock less the engine's, now.
        let offset: Int64?
        /// How far the chords have rendered past the click's render head, in frames.
        let chordsAhead: Int64?
    }

    /// The phone waking or falling asleep, as the slice changed, and how long before, in milliseconds.
    struct Change: Equatable, Sendable {
        let woke: Bool
        let milliseconds: Int
    }

    /// One fill that placed a strike late, in milliseconds.
    struct Late: Equatable, Sendable {
        /// How late its latest late strike was.
        let howLate: Int
        /// The wait since the fill before it, and how much of it the timer was idle and the lock was waited for.
        let wait: Int
        let idle: Int
        let lockWait: Int
        /// How far the render head moved since the fill before it.
        let moved: Int
        let slice: Int
        /// The latest change of slice; `nil` before the phone has slept.
        let since: Change?
    }

    /// What the readout shows, in milliseconds.
    struct Readings: Equatable, Sendable {
        /// The latest four.
        var late: [Late] = []
        /// The longest wait between two fills this play.
        var longestWait = 0
        /// The longest within three seconds of the phone waking, and how long after waking it ended.
        var longestWaitWaking = 0
        var longestWaitWakingAfter = 0
        /// The longest the timer was idle between fills, a fill waited for the lock, the click's calls took and
        /// the band's feeds took.
        var longestIdle = 0
        var longestLockWait = 0
        var longestClick = 0
        var longestBand = 0
        /// The most the render head moved beyond the wait and a slice: a jump rather than a wait.
        var largestJump = 0
        /// The click's clock against the engine's since the first fill, in frames: least and most.
        var drift: ClosedRange<Int64>?
        /// How far the chords had rendered past the click's render head: least and most.
        var chordsAhead: ClosedRange<Int>?
    }

    /// The fill before: when it took the lock and ended, and the click's render head it read.
    private struct Previous {
        let locked: UInt64
        let ended: UInt64
        let render: Int64
    }

    private(set) var readings = Readings()
    private var previous: Previous?
    private var asleep = false
    private var changed: (uptime: UInt64, woke: Bool)?
    private var lateSeen = 0
    private var firstOffset: Int64?

    mutating func record(_ fill: Fill) {
        let milliseconds = { (frames: Int64) in Int((Double(frames) / fill.sampleRate * 1_000).rounded()) }
        let between = { (from: UInt64, to: UInt64) in Int((to - min(from, to)) / 1_000_000) }
        if fill.slice > 0, MetronomeScheduler.isAsleep(slice: fill.slice, sampleRate: fill.sampleRate) != asleep {
            asleep.toggle()
            changed = (fill.locked, !asleep)
        }
        let change = changed.map { Change(woke: $0.woke, milliseconds: between($0.uptime, fill.locked)) }
        let wait = previous.map { between($0.locked, fill.locked) } ?? 0
        let idle = previous.map { between($0.ended, fill.fired) } ?? 0
        let lockWait = between(fill.fired, fill.locked)
        let moved = previous.map { milliseconds(fill.render - $0.render) } ?? 0
        let slice = milliseconds(Int64(fill.slice))
        if previous != nil {
            readings.longestWait = max(readings.longestWait, wait)
            if let change, change.woke, change.milliseconds <= 3_000, wait > readings.longestWaitWaking {
                readings.longestWaitWaking = wait
                readings.longestWaitWakingAfter = change.milliseconds
            }
            readings.longestIdle = max(readings.longestIdle, idle)
            readings.largestJump = max(readings.largestJump, moved - wait - slice)
        }
        readings.longestLockWait = max(readings.longestLockWait, lockWait)
        readings.longestClick = max(readings.longestClick, between(fill.locked, fill.clicked))
        readings.longestBand = max(readings.longestBand, between(fill.clicked, fill.ended))
        if fill.lateStrikes > lateSeen {
            readings.late.append(Late(howLate: milliseconds(fill.lateness), wait: wait, idle: idle,
                                      lockWait: lockWait, moved: moved, slice: slice, since: change))
            if readings.late.count > 4 { readings.late.removeFirst() }
        }
        lateSeen = fill.lateStrikes
        if let offset = fill.offset {
            let drift = offset - (firstOffset ?? offset)
            firstOffset = firstOffset ?? offset
            readings.drift = readings.drift.map { min($0.lowerBound, drift)...max($0.upperBound, drift) }
                ?? drift...drift
        }
        if let ahead = fill.chordsAhead.map(milliseconds) {
            readings.chordsAhead = readings.chordsAhead.map { min($0.lowerBound, ahead)...max($0.upperBound, ahead) }
                ?? ahead...ahead
        }
        previous = Previous(locked: fill.locked, ended: fill.ended, render: fill.render)
    }
}
#endif
