import Foundation

/// Pure, UI-free **stretch** math: the *reach* tempo derived from a command tempo
/// (ADR 0045). The target sits a proportional step above the tempo the player
/// already owns — a flat increment is wrong because perceived difficulty tracks
/// *relative* change (a +10 BPM reach is a 14% leap at 70 BPM but 5% at 200), so
/// the stretch is proportional, with absolute clamps to stop it being trivial at
/// the low end or brutal at the top.
///
/// **Unit-generic on purpose.** The core `target(forCommand:…)` works on any unit
/// because the clamps are caller-supplied in the command's *own* unit: exercises
/// pass absolute BPM (`targetBPM`), and the planned loop progression (ADR 0046)
/// passes a fraction of original tempo (`×`) with `×`-unit clamps — reusing this
/// math unchanged rather than forking it.
///
/// **An exercise's step depends on how fast its notes go** (ADR 0332 D2), not on BPM alone: 60 BPM
/// in quarters is one note a second and 60 in sixteenths is four, and only the first is slow. So an
/// exercise's reach is 10% above command while its notes go at one a second or slower, easing to
/// the standard 6% by two a second. A loop counts the song's **beats** instead (ADR 0333 D2), since
/// a recording has no note rate of its own, and keeps 6% when the song's tempo isn't known.
///
/// **And the warm-up follows command** (ADR 0332 D1, loops by ADR 0333 D1): when command moves, the
/// warm-up floor moves in proportion, so the climb to command stays the same share of it.
///
/// Kept free of SwiftUI/AVFoundation so the clamping/rounding boundaries (the kind
/// of tempo math that breaks silently) are exhaustively unit-tested per AGENTS.md.
enum TempoStretch {

    /// Default proportional reach above the command tempo (6%): every loop's, and an exercise's once
    /// its notes go at `settledNotesPerSecond` or faster.
    static let defaultProportion = 0.06

    /// An exercise's reach while its notes go at `slowNotesPerSecond` or slower (ADR 0332 D2). At a
    /// note a second a 6% step is a few BPM, too small a stretch to feel.
    static let slowReachProportion = 0.10

    /// The note speeds the exercise step eases between (ADR 0332 D2): the whole slow step at or
    /// below one note a second, the standard 6% from two a second up, and a straight line between.
    /// In quarters that is 60 and 120 BPM; in sixteenths, 15 and 30.
    static let slowNotesPerSecond = 1.0
    static let settledNotesPerSecond = 2.0

    /// Absolute BPM clamps on the exercise stretch: never less than +3 BPM (so the
    /// reach is real at slow tempos) and never more than +15 BPM (so it stays
    /// attainable at fast ones).
    static let bpmMinIncrease = 3.0
    static let bpmMaxIncrease = 15.0

    /// `×`-unit clamps on the **loop** stretch (ADR 0046, Phase B): a loop's tempo is a
    /// fraction of original, so the same proportional reach is clamped in `×` units —
    /// never less than +0.02× (so the reach is real on a heavily slowed loop) and never
    /// more than +0.10× (so it stays attainable near full tempo). The loop analogue of
    /// `bpmMinIncrease`/`bpmMaxIncrease`, feeding the unit-generic `target(forCommand:…)`.
    static let speedMinIncrease = 0.02
    static let speedMaxIncrease = 0.10

    /// The fraction of original tempo that **is** the song's real speed — a loop's ultimate
    /// target (100%, ADR 0059). While the player hasn't yet owned full tempo, the auto-reach is a
    /// *milestone* on the way to it, capped here so it never overshoots the song before they've
    /// reached it; once command reaches 100%, overspeed unlocks and the reach climbs past. Purely
    /// a loop concept (exercises are absolute BPM with no such ceiling), so it lives only in
    /// `targetSpeed`, not the unit-generic `target(forCommand:…)`.
    static let songTempoSpeed = 1.0

    /// Downward warm-up proportion and clamps, mirroring the upward stretch — used to
    /// suggest a working floor below a command tempo (ADR 0045).
    static let warmupProportion = 0.15
    static let warmupMinDrop = 5.0
    static let warmupMaxDrop = 20.0

    /// The reach above `command`: `command × (1 + proportion)`, with the *increase*
    /// (not the result) clamped to `minIncrease...maxIncrease` in the command's own
    /// unit. Returns the precise value; callers round per unit. `command ≤ 0` is
    /// returned unchanged (no meaningful reach above a non-positive tempo).
    static func target(forCommand command: Double,
                       proportion: Double = defaultProportion,
                       minIncrease: Double,
                       maxIncrease: Double) -> Double {
        guard command > 0 else { return command }
        let increase = (command * proportion).clamped(to: minIncrease...maxIncrease)
        return command + increase
    }

    /// The reach proportion for an exercise whose notes go at `notesPerSecond` (ADR 0332 D2):
    /// `slowReachProportion` at or below `slowNotesPerSecond`, `defaultProportion` at or above
    /// `settledNotesPerSecond`, and a straight line between.
    static func reachProportion(notesPerSecond: Double) -> Double {
        let span = settledNotesPerSecond - slowNotesPerSecond
        let progress = ((notesPerSecond - slowNotesPerSecond) / span).clamped(to: 0...1)
        return slowReachProportion + (defaultProportion - slowReachProportion) * progress
    }

    /// Exercise convenience: the absolute-BPM target a whole-number command climbs toward, its
    /// proportion set by how fast the notes go at command (ADR 0332 D2), the increase clamped to
    /// `+3…+15` BPM, rounded to whole BPM.
    ///
    /// `notesPerBeat` has no default on purpose: a caller that forgot the rhythm would get a step
    /// sized for quarters, wrong by up to four times, and nothing would fail.
    static func targetBPM(forCommand command: Int, notesPerBeat: Int) -> Int {
        let notesPerSecond = Double(max(0, command) * max(1, notesPerBeat)) / 60
        let reach = target(forCommand: Double(command),
                           proportion: reachProportion(notesPerSecond: notesPerSecond),
                           minIncrease: bpmMinIncrease, maxIncrease: bpmMaxIncrease)
        return Int(reach.rounded())
    }

    /// A loop's reach above `command` (×), its step sized by the **song's beats a second** at that
    /// speed (ADR 0333 D2): `songBPM × command / 60` through the same curve an exercise's notes take
    /// (ADR 0332 D2), so a 120 BPM song at 50% is one beat a second and reaches +10%. A song whose
    /// tempo isn't known keeps the standard 6%.
    ///
    /// `songBPM` has no default on purpose, as `targetBPM`'s rhythm has none: a caller that forgot it
    /// would get 6% everywhere and nothing would fail.
    static func loopTargetSpeed(forCommand command: Double, songBPM: Double?) -> Double {
        targetSpeed(forCommand: command, proportion: loopReachProportion(songBPM: songBPM, command: command))
    }

    /// The reach proportion for a loop of a `songBPM` song played at `command` (×): the beats a second
    /// it plays, through `reachProportion`, or `defaultProportion` when the tempo is unknown.
    static func loopReachProportion(songBPM: Double?, command: Double) -> Double {
        guard let songBPM, songBPM > 0, command > 0 else { return defaultProportion }
        return reachProportion(notesPerSecond: songBPM * command / 60)
    }

    /// Loop convenience (ADR 0046/0059, Phase B): the `×`-of-original target a measured loop
    /// climbs toward — proportional and clamped to `+0.02…+0.10×`, then **capped at 100% (the
    /// song's real tempo) until the player owns full tempo** so the reach reads as a milestone on
    /// the way there rather than overshooting the record. Once `command` reaches 100%, that ceiling
    /// lifts and the reach climbs past into overspeed (ADR 0059). Returns the precise `×`; callers
    /// round to whatever precision they display. `command ≤ 0` is returned unchanged.
    static func targetSpeed(forCommand command: Double,
                            proportion: Double = defaultProportion) -> Double {
        let reach = target(forCommand: command, proportion: proportion,
                           minIncrease: speedMinIncrease, maxIncrease: speedMaxIncrease)
        // Below full tempo, the ultimate target *is* the song (100%): keep the reach a milestone
        // toward it, never past it. At/above 100% the player has broken the barrier — overspeed
        // unlocks, so the proportional reach is returned uncapped.
        guard command < songTempoSpeed else { return reach }
        return min(reach, songTempoSpeed)
    }

    /// A sensible **warm-up floor** below `command` (ADR 0045): a proportional drop,
    /// clamped `5…20` BPM, mirroring the upward stretch. Used as the default working
    /// tempo the first time Training Mode is opened for an exercise with no measured
    /// command yet (so working starts below command rather than equal to it). Pure /
    /// unit-generic — not clamped to a device BPM range here; the caller clamps to its
    /// own range. `command ≤ 0` is returned unchanged.
    static func warmupFloorBPM(forCommand command: Int) -> Int {
        guard command > 0 else { return command }
        let drop = (Double(command) * warmupProportion).clamped(to: warmupMinDrop...warmupMaxDrop)
        return command - Int(drop.rounded())
    }

    /// The **backoff** tempo for the end-of-session tail (ADR 0045): drop *below*
    /// command by the same distance the target sits above it, so the session ends
    /// reinforcing clean control rather than the sloppy edge. Floored at `floor`
    /// (the working tempo) so it never undershoots the warm-up.
    static func backoffBPM(command: Int, target: Int, floor: Int) -> Int {
        max(floor, command - (target - command))
    }

    /// The warm-up floor once command moves from `oldCommand` to `newCommand` (ADR 0332 D1): the
    /// same fraction of command it was before, so 68 under 80 becomes 85 under 100 and 60 under 70.
    ///
    /// - With **no gap to keep** (`working` at or above the old command), it takes the default floor
    ///   below the new command, `warmupFloorBPM`. A ramp needs `command > working` to warm up at all,
    ///   and this is the rule a settle already followed for that case (ADR 0134 §6).
    /// - A gap that rounding would close is held open at `minGap`, so a warm-up never vanishes by
    ///   arithmetic: 1 BPM for an exercise, and 5 points for a loop, whose model plays its floor at
    ///   least that far below command anyway (`Loop.measuredWarmupGap`, ADR 0333 D1).
    /// - Never below `lowest` (the instrument's floor) and never above `newCommand`, so a command
    ///   at the very bottom of the range gets no warm-up rather than an inverted one.
    static func followingFloorBPM(working: Int, from oldCommand: Int, to newCommand: Int,
                                  lowest: Int, minGap: Int = 1) -> Int {
        let floor: Int
        if oldCommand > 0, working < oldCommand {
            let scaled = (Double(working) * Double(newCommand) / Double(oldCommand)).rounded()
            floor = min(newCommand - max(1, minGap), Int(scaled))
        } else {
            floor = warmupFloorBPM(forCommand: newCommand)
        }
        return min(newCommand, max(lowest, floor))
    }
}

/// Where a run of command edits began (ADR 0332 D1): the warm-up and command as they stood before
/// the first step.
///
/// The warm-up is always worked out from here, never from the previous step. Stepping command one
/// BPM at a time and re-rounding at every step would move a floor of 68 under 80 by a whole BPM per
/// step (68 × 81/80 = 68.85, rounded to 69), which is a fixed gap again: 88 under 100 instead of 85.
/// A screen that edits command step by step holds one of these until the player touches the warm-up
/// itself; a one-off move uses the tempos as they are.
struct WarmupAnchor: Equatable {
    let working: Int
    let command: Int

    /// The warm-up floor for `newCommand`, in proportion to this anchor, at least `minGap` below it
    /// (`TempoStretch.followingFloorBPM`).
    func floor(forCommand newCommand: Int, lowest: Int, minGap: Int = 1) -> Int {
        TempoStretch.followingFloorBPM(working: working, from: command, to: newCommand, lowest: lowest,
                                       minGap: minGap)
    }
}
