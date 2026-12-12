import Foundation

/// *Set N% as command* (ADR 0359 D4): the song player's one tap, and the automator's last screen.
extension Loop {

    /// Write `percent` as the command through the paths the Done screen's tempo card lands by: a
    /// **raise** (and a first command) through `promoteCommandCarryingWarmup`, which carries the
    /// warm-up up in proportion (ADR 0333 D1); a **settle** through `settleCommand`, which brings it
    /// down and clears a backoff pin the new command has caught up with (ADR 0134).
    ///
    /// Returns the loop's tempos as they were, for the Undo toast, or `nil` when the command is
    /// already `percent` and nothing was written.
    @discardableResult
    func setCommand(percent: Int) -> LoopTempoSnapshot? {
        let move = LoopCommandLine.move(from: LoopProgressFormat.percent(commandTempo), to: percent)
        guard move != .none else { return nil }
        let before = LoopTempoSnapshot(self)
        let speed = Double(percent) / 100
        switch move {
        case .raise: promoteCommandCarryingWarmup(to: speed)
        case .settle: settleCommand(to: speed)
        case .none: break
        }
        return before
    }
}

/// Every loop field a command move can write, captured **before** the move so Undo puts each back
/// exactly (ADR 0359 D4): the command, the warm-up (`speed`) that follows it, the two pins a move may
/// clear, and the rating fields `moveCommand` may still set aside. Restored verbatim, not through
/// the write paths, for the reason `LoopEditSnapshot` gives: an undo has to land where things were,
/// not re-derive them.
struct LoopTempoSnapshot: Equatable {
    var commandTempo: Double?
    var speed: Double
    var targetSpeedOverride: Double?
    var backoffSpeedOverride: Double?
    var mastery: Int?
    var masteryAtSpeed: Double?
    var previousMastery: Int?

    init(_ loop: Loop) {
        commandTempo = loop.commandTempo
        speed = loop.speed
        targetSpeedOverride = loop.targetSpeedOverride
        backoffSpeedOverride = loop.backoffSpeedOverride
        mastery = loop.mastery
        masteryAtSpeed = loop.masteryAtSpeed
        previousMastery = loop.previousMastery
    }

    func restore(to loop: Loop) {
        loop.commandTempo = commandTempo
        loop.speed = speed
        loop.targetSpeedOverride = targetSpeedOverride
        loop.backoffSpeedOverride = backoffSpeedOverride
        loop.mastery = mastery
        loop.masteryAtSpeed = masteryAtSpeed
        loop.previousMastery = previousMastery
    }
}
