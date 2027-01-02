import SwiftUI

/// A loop in the **Loops** library, offering **exactly the modes that loop qualifies for** (ADR 0138 G4). Sibling
/// buttons rather than nested ones, each with a non-default style, so the List routes each tap
/// to its own target instead of firing the whole row.
///
/// The trainer is the row body; every other qualifying mode is a trailing button. So Ear appears
/// on anything audible and **Improv only on a flagged backing track** (ADR 0135 B8a) — the
/// asymmetry is the flag's payoff, and a row that isn't a backing track shouldn't offer an
/// affordance that leads to a bad bed.
///
/// Every listed loop qualifies for the trainer now (ADR 0347), so the inert branch is a guard
/// rather than a state a player sees: a row never offers a tap into a mode its loop can't run.
struct LoopLibraryRow: View {
    let loop: Loop
    let name: String
    let run: (LoopRunMode) -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    /// At the accessibility text sizes the buttons go under the loop, which has the whole row (ADR 0440 D7): beside *Listen* a
    /// name was broken in two, and its tempo ran to three lines.
    var body: some View {
        RowOrColumn(spacing: 12, columnSpacing: 10) {
            if LoopModeAccess.allows(.trainer, loop) {
                Button { run(.trainer) } label: { summary.contentShape(Rectangle()) }
                    .buttonStyle(.plain)
            } else {
                summary
            }
            ForEach(Self.otherModes(of: loop)) { modeButton($0) }
        }
    }

    /// The modes a row offers as a **button** — everything the loop qualifies for except the trainer,
    /// which is the row body itself.
    private static func otherModes(of loop: Loop) -> [LoopRunMode] {
        LoopModeAccess.modes(for: loop).filter { $0 != .trainer }
    }

    private func modeButton(_ mode: LoopRunMode) -> some View {
        Button { run(mode) } label: {
            Group {
                if textSize.isAccessibilitySize {
                    HStack(spacing: 8) {
                        Image(systemName: mode.symbolName)
                        Text(mode.rowLabel)
                    }
                    .font(.futura(.subheadline))
                } else {
                    VStack(spacing: 2) {
                        Image(systemName: mode.symbolName)
                            .font(.futura(.body))
                        Text(mode.rowLabel)
                            .font(.futura(.caption2))
                    }
                    .padding(.leading, 4)
                }
            }
            .foregroundStyle(PocketColor.practice)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("\(mode.label) — \(name)")
    }

    /// The row's unit summary. An unmeasured loop has no command to state, so it says so, rather than
    /// showing the speed it falls back to as `Command 100% → 106%`, which would read as a measurement.
    private var summary: some View {
        HStack {
            PracticeUnitRow(title: name,
                            context: loop.song?.title,
                            progress: loop.hasMeasuredCommand ? commandSummary : Self.unmeasuredSummary,
                            isFavorite: loop.isFavorite)
            Spacer(minLength: 0)
        }
    }

    /// `Command 85% → 91%` — the command and the reach a run of it climbs to, or the command alone
    /// when Reach is off, because that is what a run of it plays (ADR 0221 D6).
    private var commandSummary: String {
        let command = "Command \(LoopCommandRamp.percent(loop.command))%"
        guard loop.includeReach else { return command }
        return "\(command) → \(LoopCommandRamp.percent(loop.targetSpeed))%"
    }

    /// What an unmeasured loop's row says (ADR 0347). Its run opens at the loop's own speed, and Start
    /// or its Done screen gives it a command tempo.
    static let unmeasuredSummary = "No command tempo yet"
}
