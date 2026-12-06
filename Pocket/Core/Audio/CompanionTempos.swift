import Foundation

/// The **warm-up and the reach** either side of command on the Done screen's revision card (ADR 0333
/// D3): what each was when the run finished, and what each becomes as the player moves command.
///
/// They **follow command** until the player touches them, by the rules the run screens follow: the
/// warm-up in proportion (ADR 0332 D1), the reach re-derived above the new command unless a pin is
/// still above it (ADR 0075). Touching one sets it by hand, and from then on it stays where it was put,
/// inside the bounds the new command allows.
///
/// Value-only and in the screen's own unit (BPM, or whole percent for a loop), so the Done screen
/// stays SwiftData-free and every rule here is unit-tested. Never a verdict (ADR 0070): the app shows
/// where the tempos would land, and the player chooses.
struct CompanionTempos: Equatable {

    /// How a reach is derived from a command, in the screen's unit.
    enum ReachRule: Equatable {
        /// An exercise, its step sized by how fast its notes go (ADR 0332 D2).
        case notesPerBeat(Int)
        /// A loop, in whole percent, its step sized by the song's beat (ADR 0333 D2).
        case songBeat(songBPM: Double?)

        /// The auto reach above `command`.
        func reach(forCommand command: Int) -> Int {
            switch self {
            case .notesPerBeat(let notes):
                return TempoStretch.targetBPM(forCommand: command, notesPerBeat: notes)
            case .songBeat(let songBPM):
                let speed = TempoStretch.loopTargetSpeed(forCommand: Double(command) / 100,
                                                         songBPM: songBPM)
                return LoopCommandRamp.percent(speed)
            }
        }
    }

    /// The floor the run climbed from, or `nil` when the run had no warm-up, which hides its row.
    let warmup: Int?
    /// The reach the drill would summit at now, pinned or derived, or `nil` when Reach is off, which
    /// hides its row.
    let reach: Int?
    /// The pinned reach, or `nil` when it's derived. A pin still above a new command survives the move;
    /// one the command has caught up to is dropped, as `promoteCommand` drops it.
    let reachPin: Int?
    let reachRule: ReachRule
    /// The least the warm-up sits below command. An exercise's may meet command, as its run screen
    /// lets it (0). A loop's plays at least `Loop.measuredWarmupGap` below command whatever is stored,
    /// so the row stops there and shows what the run will play (5).
    let warmupGap: Int

    // MARK: - Following command

    /// The warm-up at `command`, before the player touches it: unchanged while command is, else in
    /// proportion (ADR 0332 D1), never closer than the gap the model keeps.
    ///
    /// The unchanged case is its own branch, not the proportion of 1: an exercise whose warm-up meets
    /// command has no gap to scale, and the rule for that case puts a default floor under it, which
    /// would change a tempo the player hadn't asked to change.
    func followingWarmup(atCommand command: Int, anchors: CommandOffer.Anchors) -> Int? {
        guard let warmup else { return nil }
        guard command != anchors.command else { return warmup }
        let carried = WarmupAnchor(working: warmup, command: anchors.command)
            .floor(forCommand: command, lowest: anchors.floor, minGap: max(1, warmupGap))
        return clamp(carried, to: warmupBounds(atCommand: command, anchors: anchors))
    }

    /// The reach at `command`, before the player touches it: a pin still above command, else the auto
    /// reach above it.
    func followingReach(atCommand command: Int) -> Int? {
        guard reach != nil else { return nil }
        if let reachPin, reachPin > command { return reachPin }
        return reachRule.reach(forCommand: command)
    }

    // MARK: - Bounds

    /// Where the warm-up may be set at `command`: the instrument's floor up to the gap below command.
    func warmupBounds(atCommand command: Int, anchors: CommandOffer.Anchors) -> ClosedRange<Int> {
        anchors.floor...max(anchors.floor, command - warmupGap)
    }

    /// Where the reach may be set at `command`: strictly above it, up to the instrument's ceiling.
    func reachBounds(atCommand command: Int, anchors: CommandOffer.Anchors) -> ClosedRange<Int> {
        (command + 1)...max(command + 1, anchors.ceiling)
    }

    // MARK: - What the row shows

    /// The warm-up the row shows at `command`: the hand-set value kept inside the bounds the command
    /// allows now, or the following one.
    func shownWarmup(atCommand command: Int, byHand: Int?, anchors: CommandOffer.Anchors) -> Int? {
        guard warmup != nil else { return nil }
        guard let byHand else { return followingWarmup(atCommand: command, anchors: anchors) }
        return clamp(byHand, to: warmupBounds(atCommand: command, anchors: anchors))
    }

    /// The reach the row shows at `command`, the same way.
    func shownReach(atCommand command: Int, byHand: Int?, anchors: CommandOffer.Anchors) -> Int? {
        guard reach != nil else { return nil }
        guard let byHand else { return followingReach(atCommand: command) }
        return clamp(byHand, to: reachBounds(atCommand: command, anchors: anchors))
    }

    // MARK: - What Continue commits

    /// The change the card commits, or `nil` when it changes nothing: command where it was, the
    /// warm-up where it was and the reach following. A card switched on and left alone writes nothing,
    /// as the command row alone never did.
    func change(command: Int, warmupByHand: Int?, reachByHand: Int?,
                anchors: CommandOffer.Anchors) -> TempoChange? {
        let revision = CommandOffer.revision(value: command, command: anchors.command)
        let warmup = shownWarmup(atCommand: command, byHand: warmupByHand, anchors: anchors)
        let reach = shownReach(atCommand: command, byHand: reachByHand, anchors: anchors)
        // The reach is committed only when it differs from where it would follow to: a reach left to
        // follow is the model's own derivation, and writing it as a value would pin it.
        let reachSet = reach == followingReach(atCommand: command) ? nil : reach
        if revision == nil, warmup == self.warmup, reachSet == nil { return nil }
        return TempoChange(revision: revision, warmup: warmup, reach: reachSet)
    }

    private func clamp(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(range.upperBound, max(range.lowerBound, value))
    }
}

/// What the Done screen's revision card commits (ADR 0333 D3): the command move, the warm-up and the
/// reach, each landed by the host through the model's own setters.
struct TempoChange: Equatable {
    /// The command move, or `nil` when command stays where it is.
    let revision: CommandOffer.Revision?
    /// The warm-up to store, followed or set by hand, or `nil` when the run had no warm-up and its row
    /// was hidden, so the model's own carry applies.
    let warmup: Int?
    /// A reach set by hand, or `nil` when it follows command. The host stores it as a pin unless it
    /// lands on the auto reach, which clears the pin, as the run screens' reach rows do.
    let reach: Int?
}
