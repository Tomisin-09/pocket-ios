import Foundation

/// A loop's tempo moves (ADR 0333): the reach sized by the song's beat, the warm-up that follows
/// command, the settle, and the two setters the Done screen's card lands through. Split out of
/// `Loop.swift` to keep it under the 400-line cap. The loop mirror of `Exercise+Tempo.swift`, in `×`
/// of original on the model and whole percent wherever a screen edits it.
extension Loop {

    /// **The one door a command moves by** (ADR 0250): `promoteCommand`, `settleCommand` and the loop
    /// editor all write `commandTempo` through it. It used to set aside a rating the move left behind;
    /// since ADR 0359 a loop keeps no rating of its own (D5), so the write is all there is. Kept as a
    /// door, so a rule that has to ride every command move has one place to go.
    func moveCommand(to speed: Double?) {
        commandTempo = speed
    }

    /// The auto reach above `speed` (×), its step sized by how many of the song's beats a second the
    /// loop plays at that speed (ADR 0333 D2). A song whose tempo isn't known keeps 6%. A run screen
    /// holding an unsaved command asks with that command, so the reach it shows is the one a save
    /// would derive.
    func autoReach(forCommand speed: Double) -> Double {
        TempoStretch.loopTargetSpeed(forCommand: speed, songBPM: songBPM)
    }

    /// The song's tempo, which sizes the reach step, or `nil` when it isn't known.
    var songBPM: Double? { song?.tempoBPM }

    /// `measuredWarmupGap` in whole percent: the least a measured loop's floor sits below command,
    /// whatever `speed` says, because `rampFloor` holds it there.
    static let measuredWarmupGapPercent = LoopCommandRamp.percent(measuredWarmupGap)

    /// The tempos a warm-up that follows command is worked out from (ADR 0333 D1, ADR 0332 D1's rule):
    /// the floor the ramp actually climbs from and command, in whole percent.
    var warmupAnchor: WarmupAnchor {
        WarmupAnchor(working: LoopCommandRamp.percent(rampFloor),
                     command: LoopCommandRamp.percent(command))
    }

    /// The warm-up floor, in whole percent, once command moves to `percent`: in proportion to `anchor`
    /// (or the tempos as they stand), and at least `measuredWarmupGapPercent` below, where
    /// `rampFloor` would play it anyway.
    func followingFloorPercent(forCommand percent: Int, from anchor: WarmupAnchor? = nil) -> Int {
        (anchor ?? warmupAnchor).floor(forCommand: percent, lowest: TempoMath.percentRange.lowerBound,
                                       minGap: Self.measuredWarmupGapPercent)
    }

    /// **Move command and carry the warm-up with it, in proportion** (ADR 0333 D1): `promoteCommand`,
    /// then `speed` at the same fraction of the new command as the floor was of the old. The loop
    /// mirror of `Exercise.promoteCommandCarryingWarmup`, with the same anchor rule: a screen stepping
    /// command holds the anchor its edits began from, and `nil` anchors at the tempos as they stand.
    func promoteCommandCarryingWarmup(to speed: Double, from anchor: WarmupAnchor? = nil) {
        let floor = followingFloorPercent(forCommand: LoopCommandRamp.percent(speed), from: anchor)
        promoteCommand(to: speed)
        self.speed = Double(floor) / 100
    }

    /// **Settle** command down to a speed the player owns cleanly (ADR 0134) — the mirror of
    /// `promoteCommand`.
    ///
    /// 1. **The warm-up comes down with it, in proportion** (ADR 0333 D1). Before, a loop's floor
    ///    stayed where it was and `rampFloor` forced a gap only once command came down within
    ///    `measuredWarmupGap` of it, so the climb shrank on every settle.
    /// 2. **A caught-up backoff pin is cleared.** `CommandRamp.plateaus` appends the tail only while
    ///    `backoff < command`, so a pin at or above the settled command deletes it outright.
    ///
    /// No rhythm to re-bind, unlike `Exercise.settleCommand`: `commandNotesPerBeat` is exercise-only
    /// (ADR 0121), because a loop's tempo is a percent of a recording whose rhythm is whatever the
    /// recording plays. A pinned *reach* is left alone — still above command, so the invariant holds.
    func settleCommand(to speed: Double) {
        let floor = followingFloorPercent(forCommand: LoopCommandRamp.percent(speed))
        moveCommand(to: speed)
        self.speed = Double(floor) / 100
        backoffSpeedOverride = CommandOffer.survivingBackoffPin(backoffSpeedOverride, command: speed)
    }

    /// **Land the Done screen's tempo card** (ADR 0333 D3), in whole percent: command first, carrying
    /// the warm-up, then the card's warm-up and a reach set by hand. The loop mirror of
    /// `Exercise.apply(_:)`.
    func apply(_ change: TempoChange) {
        switch change.revision {
        case .raise(let percent): promoteCommandCarryingWarmup(to: Double(percent) / 100)
        case .settle(let percent): settleCommand(to: Double(percent) / 100)
        case .none: break
        }
        if let warmup = change.warmup { setWarmup(percent: warmup) }
        if let reach = change.reach { setReach(percent: reach) }
    }

    /// Set the warm-up floor by hand, in whole percent (ADR 0333 D3). On an un-measured loop `command`
    /// *is* `speed`, so command is pinned where it reads first, or writing the floor would drag it
    /// down too — the block preview's rule.
    func setWarmup(percent: Int) {
        if !hasMeasuredCommand { promoteCommand(to: command) }
        speed = Double(percent) / 100
    }

    /// Set the reach by hand, in whole percent (ADR 0333 D3): a pin, kept above command, or no pin when
    /// it lands on the auto reach, as the run screen's reach row does. Compared in percent, so a
    /// rounding hair can't leave a phantom pin.
    func setReach(percent: Int) {
        let value = max(LoopCommandRamp.percent(command) + 1, percent)
        targetSpeedOverride = value == LoopCommandRamp.percent(derivedTargetSpeed) ? nil : Double(value) / 100
    }

    /// The Done screen's warm-up and reach for this loop (ADR 0333 D3), in whole percent. A row hides
    /// for a phase the run doesn't play.
    var doneCompanions: CompanionTempos {
        CompanionTempos(warmup: includeWarmup ? LoopCommandRamp.percent(rampFloor) : nil,
                        reach: includeReach ? LoopCommandRamp.percent(targetSpeed) : nil,
                        reachPin: targetSpeedOverride.map(LoopCommandRamp.percent),
                        reachRule: .songBeat(songBPM: songBPM),
                        warmupGap: Self.measuredWarmupGapPercent)
    }
}
