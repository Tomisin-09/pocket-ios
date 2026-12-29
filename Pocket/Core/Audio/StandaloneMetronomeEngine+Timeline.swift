import Foundation

/// **The engine's settings, as the scheduler sees them** (ADR 0325): the grid the meter, subdivision
/// and strum pattern describe, and the two flags the click decision needs, handed to the off-main
/// `MetronomeScheduler`. Split out of `StandaloneMetronomeEngine` like `+Withdrawal` and `+Strum`:
/// the core file sits at the 400-line ceiling.
extension StandaloneMetronomeEngine {

    /// What each beat of the bar sounds as: the beat row's states, `nil` for a beat that's off.
    var beatLevels: [ClickLevel?] { feel.levels }

    /// The grid the settings describe: an armed strum pattern's slots, else the subdivision's ticks,
    /// with the bar's grouping and swing (ADR 0326).
    var clickGrid: ClickGrid {
        let strum = strumSchedule.map(\.levels) ?? []
        return ClickGrid(ticksPerBeat: currentTicksPerBeat, beatLevels: beatLevels, strumLevels: strum,
                         grouping: feel.grouping, swing: feel.swing.ratio)
    }

    /// The beats the count-in under way plays, counted from the play stretch's first. `nil` with none.
    var countInBeats: Range<Int>? {
        automatorCountingIn ? countInStartBeat..<(countInStartBeat + max(1, countInTarget)) : nil
    }

    /// Hand the scheduler the grid and flags as they stand. Idempotent, and called on every
    /// main-thread tick as well as by each setter, so a setting changed anywhere (Settings' withdrawal
    /// tier, a ramp starting, a count-in ending) reaches the click within one tick, as it did when the
    /// main thread decided each click itself.
    func syncTimeline() {
        let grid = clickGrid
        let withdrawal = activeWithdrawal
        let countingIn = automatorCountingIn
        let countInBeats = countInBeats
        let clickIsOff = clickMuted
        let playing = transport == .playing
        scheduler.withTimeline { timeline in
            timeline.setGrid(grid, playing: playing)
            timeline.withdrawal = withdrawal
            timeline.countingIn = countingIn
            timeline.countInBeats = countInBeats
            timeline.clickIsOff = clickIsOff
        }
    }

    /// The level the scheduler would give `tickIndex` right now, or `nil` for silence: the decision
    /// itself is `MetronomeTimeline.level(forTick:ticksPerBeat:)`. Like the scheduler's call, it
    /// captures the withdrawal cycle's origin on the first eligible tick. Kept on the engine so the
    /// precedence tests read the decision through the same settings a run uses.
    func scheduledLevel(forTick tickIndex: Int, ticksPerBeat: Int) -> ClickLevel? {
        syncTimeline()
        return scheduler.withTimeline { $0.level(forTick: tickIndex, ticksPerBeat: ticksPerBeat) }
    }
}
