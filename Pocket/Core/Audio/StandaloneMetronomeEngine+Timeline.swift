import Foundation

/// **The engine's settings, as the scheduler sees them** (ADR 0325): the grid the meter, subdivision
/// and strum pattern describe, and the two flags the click decision needs, handed to the off-main
/// `MetronomeScheduler`. Split out of `StandaloneMetronomeEngine` like `+Withdrawal` and `+Strum`:
/// the core file sits at the 400-line ceiling.
extension StandaloneMetronomeEngine {

    /// What each beat of the bar sounds as: the beat row's states, `nil` for a beat that's off.
    var beatLevels: [ClickLevel?] { beatStates.map(\.clickLevel) }

    /// The grid the settings describe: an armed strum pattern's slots, else the subdivision's ticks.
    var clickGrid: ClickGrid {
        if let schedule = strumSchedule, !schedule.levels.isEmpty {
            return ClickGrid(ticksPerBeat: currentTicksPerBeat, beatLevels: beatLevels,
                             strumLevels: schedule.levels)
        }
        return ClickGrid(ticksPerBeat: currentTicksPerBeat, beatLevels: beatLevels)
    }

    /// Hand the scheduler the grid and flags as they stand. Idempotent, and called on every
    /// main-thread tick as well as by each setter, so a setting changed anywhere (Settings' withdrawal
    /// tier, a ramp starting, a count-in ending) reaches the click within one tick, as it did when the
    /// main thread decided each click itself.
    func syncTimeline() {
        let grid = clickGrid
        let withdrawal = activeWithdrawal
        let countingIn = automatorCountingIn
        let playing = transport == .playing
        scheduler.withTimeline { timeline in
            timeline.setGrid(grid, playing: playing)
            timeline.withdrawal = withdrawal
            timeline.countingIn = countingIn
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
