import SwiftUI

/// The Done screen's **command revision** card (ADR 0079 §7, widened by ADR 0134) — how the offer
/// leans, the copy each lean carries, and the tempos it commits: command, and the warm-up and reach
/// either side of it (ADR 0333 D3).
///
/// Split out of `RoutineBlockDoneView.swift` when the row gained more than one lean and the host hit
/// the 400-line / 250-line-body caps CI's `--strict` lint enforces. The seam is the whole revision
/// offer: nothing else on the completion screen reads `revisionOn` / `revisionValue` or the two
/// hand-set tempos.
extension RoutineBlockDoneView {

    /// The lean the card shows, or `nil` for no row: while the card is off, the one the current rating
    /// asks for, recomputed as the player taps the mastery dots; while it's on, the one it was switched
    /// on with (ADR 0348). The rules live in `CommandOffer` (pure, tested); this only feeds it the
    /// anchors the host supplied.
    var activeStance: CommandOffer.Stance? {
        guard let anchors else { return nil }
        return CommandOffer.cardStance(mastery: mastery, anchors: anchors,
                                       held: revisionOn ? heldStance : nil)
    }

    /// The toggle's binding. Switching the card on holds the lean it opened with, so a rating tapped
    /// afterwards can't re-seed, reset or hide what the player sets on it (ADR 0348); switching it off
    /// lets go, and the card follows the rating again.
    private func revisionToggle(_ stance: CommandOffer.Stance) -> Binding<Bool> {
        Binding(get: { revisionOn }, set: { isOn in
            heldStance = isOn ? stance : nil
            revisionOn = isOn
        })
    }

    /// The range and starting value that lean implies.
    var activeBounds: CommandOffer.Bounds? {
        guard let anchors, let activeStance else { return nil }
        return CommandOffer.bounds(for: activeStance, anchors: anchors)
    }

    /// What Continue commits: `nil` when there's no card, the toggle is off, or the card changes
    /// nothing — command left where it is (which an `open` offer makes reachable), the warm-up where it
    /// was and the reach following. Deriving the direction from where the value landed is what lets a
    /// neutral offer commit either way without the copy having promised one.
    var acceptedChange: TempoChange? {
        guard revisionOn, let anchors, activeStance != nil else { return nil }
        guard let companions else {
            return CommandOffer.revision(value: revisionValue, command: anchors.command)
                .map { TempoChange(revision: $0, warmup: nil, reach: nil) }
        }
        return companions.change(command: revisionValue, warmupByHand: warmupByHand,
                                 reachByHand: reachByHand, anchors: anchors)
    }

    /// The warm-up the card shows at the chosen command, or `nil` for no row.
    var shownWarmup: Int? {
        guard let anchors else { return nil }
        return companions?.shownWarmup(atCommand: revisionValue, byHand: warmupByHand, anchors: anchors)
    }

    /// The reach the card shows at the chosen command, or `nil` for no row.
    var shownReach: Int? {
        guard let anchors else { return nil }
        return companions?.shownReach(atCommand: revisionValue, byHand: reachByHand, anchors: anchors)
    }

    /// The opt-in **command revision** row — leaning whichever way the mastery tap asks for, or
    /// neutral when it hasn't been tapped, until it's switched on (ADR 0348). Default off; flipping it
    /// on commits the move atomically with Continue, so the single primary stays the only action (no
    /// competing CTA). An offer, never a verdict (ADR 0070).
    func revisionRow(_ stance: CommandOffer.Stance, _ bounds: CommandOffer.Bounds) -> some View {
        VStack(spacing: 12) {
            Toggle(isOn: revisionToggle(stance)) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(headline(stance))
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                    Text(rationale(stance))
                        .font(.futura(.caption))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            .tint(PocketColor.practice)
            if revisionOn { tempoRows(bounds) }
        }
        .padding(12)
        .background(PocketColor.surfaceStandard, in: RoundedRectangle(cornerRadius: 12))
        .animation(.easeInOut(duration: 0.2), value: revisionOn)
        .onChange(of: revisionOn) { _, _ in haptic(.light) }
    }

    /// The row's headline — **never carrying a tempo value**.
    ///
    /// The prompt names the *move*; the number is the player's to choose, on the stepper below. A
    /// headline like "Move command to 106" states the app's proposal *as* the offer, which reads as a
    /// verdict dressed up as a question — and is flatly wrong on an unrated run, where the app has
    /// been told nothing and has no business leaning either way.
    func headline(_ stance: CommandOffer.Stance) -> String {
        switch stance {
        case .open: return "Change the command tempo"
        case .raise: return "Increase the command tempo"
        case .settle: return "Settle or reduce the command tempo"
        }
    }

    /// The supporting line. Each states a **fact about the run that just happened**, or nothing at all
    /// — never a judgement of it. No "you struggled", no suggestion to try something easier (§5).
    func rationale(_ stance: CommandOffer.Stance) -> String {
        switch stance {
        case .open: return "Up or down — wherever you actually own it."
        case .raise: return "You summited it this run."
        case .settle: return "Clean beats fast. Consolidating lower is progress, not a setback."
        }
    }

    /// The tempos shown once the revision is on: **Warm-up, Command and Reach**, in the order a run
    /// plays them, each `from → to`. The warm-up and reach follow command as it moves, by the run
    /// screens' rules, until the player steps one (ADR 0333 D3); a row is left out for a phase the run
    /// doesn't play. `StepperButton` owns its own press/hold haptics, so the clamp closures stay pure.
    ///
    /// Renders the **move**, not just its destination: `100 → 94`, the old value dimmed. A lone
    /// number is only meaningful to someone who already remembers what the drill sits at, and on a
    /// settle that is precisely the thing being reconsidered. Every side reads through `unit`, so a
    /// loop's card is `85% → 80%` and never borrows BPM's bare digits (ADR 0082).
    func tempoRows(_ bounds: CommandOffer.Bounds) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                if let from = companions?.warmup, let shownWarmup {
                    BlockDoneTempoRow(phase: .warmup, before: from, after: shownWarmup, unit: unit,
                                      lower: { stepWarmup(by: -1) }, raise: { stepWarmup(by: 1) })
                }
                if let anchors {
                    BlockDoneTempoRow(phase: .command, before: anchors.command, after: revisionValue, unit: unit,
                                      lower: { revisionValue = max(bounds.minValue, revisionValue - 1) },
                                      raise: { revisionValue = min(bounds.maxValue, revisionValue + 1) })
                }
                if let from = companions?.reach, let shownReach {
                    BlockDoneTempoRow(phase: .reach, before: from, after: shownReach, unit: unit,
                                      lower: { stepReach(by: -1) }, raise: { stepReach(by: 1) })
                }
            }
            if shownWarmup != nil || shownReach != nil {
                Text("Warm-up and reach follow command until you change them.")
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
        .transition(.slides(from: .top))
    }

    /// Step the warm-up by hand, inside the bounds the chosen command allows. Read at call time, not
    /// captured with the row: a held stepper calls this over and over between redraws.
    private func stepWarmup(by delta: Int) {
        guard let anchors, let companions, let current = shownWarmup else { return }
        let range = companions.warmupBounds(atCommand: revisionValue, anchors: anchors)
        warmupByHand = min(range.upperBound, max(range.lowerBound, current + delta))
    }

    /// Step the reach by hand, kept above the chosen command — as `stepWarmup`.
    private func stepReach(by delta: Int) {
        guard let anchors, let companions, let current = shownReach else { return }
        let range = companions.reachBounds(atCommand: revisionValue, anchors: anchors)
        reachByHand = min(range.upperBound, max(range.lowerBound, current + delta))
    }
}

/// One row of the card: the phase's name, then `− from → to +`. In large text that goes under the name: beside it, it ran off a
/// phone.
struct BlockDoneTempoRow: View {
    let phase: RampPhase
    let before: Int
    let after: Int
    let unit: TempoUnit
    let lower: () -> Void
    let raise: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {      // not a row of the grid, so it has the grid's whole width
                name
                HStack(spacing: 12) {
                    less
                    tempos.minimumScaleFactor(0.5).frame(maxWidth: .infinity)
                    more
                }
            }
        } else {
            GridRow {
                name
                less
                tempos.fixedSize().gridColumnAlignment(.center)
                more
            }
        }
    }

    private var name: some View {
        Text(phase.title)
            .font(.futura(.footnote, weight: .semibold))
            .foregroundStyle(PocketColor.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var less: some View {
        StepperButton(symbol: "minus", label: "Lower \(phase.caption)", tint: PocketColor.practice, step: lower)
    }

    private var more: some View {
        StepperButton(symbol: "plus", label: "Raise \(phase.caption)", tint: PocketColor.practice, step: raise)
    }

    private var tempos: some View {
        HStack(spacing: 6) {
            Text(unit.inline(before))
                .foregroundStyle(PocketColor.textSecondary)
            Image(systemName: "arrow.right")
                .font(.futura(.caption2))
                .foregroundStyle(PocketColor.textSecondary)
            Text(unit.inline(after))
                .foregroundStyle(PocketColor.textPrimary)
                .contentTransition(.numericText())
        }
        .font(.pocketMono(.title3))
        .lineLimit(1)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(phase.title) \(unit.signpost(after)), from \(unit.signpost(before))")
    }
}
