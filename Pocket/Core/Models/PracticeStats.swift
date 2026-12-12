import Foundation

/// Pure, UI-free **practice stats** for the home hub — a first slice of glanceable *measures*
/// derived entirely from what's already stored (no new persistence): how many loops and exercises
/// you have, how many loops you play cleanly at full speed, and how many journal notes you've written.
///
/// Kept SwiftData/SwiftUI-free (it works over plain values, not `@Model`s) so the counting and the
/// "mastered" threshold — the kind of off-by-one that breaks silently — are unit-tested per
/// AGENTS.md. The view gathers the raw inputs from its `@Query`s and hands them here.
enum PracticeStats {

    /// One loop, as the counts need it: its **measured** command (`Loop.commandTempo`), `nil` when it
    /// has none. Not the effective `Loop.command`, which falls back to the practice speed (1.0 by
    /// default) and would count every untouched loop as mastered (ADR 0359 D12).
    struct LoopFacts: Equatable {
        var command: Double?
    }

    /// The four headline numbers the home card shows. `Equatable` so the view diffs cheaply.
    struct Summary: Equatable {
        var loops: Int
        var exercises: Int
        /// Loops whose measured command is at full speed — the "Mastered" tile (ADR 0359 D12, which
        /// replaced 0250 D10's *rated 5 at full speed*: a loop keeps no rating now).
        var fullSpeedCount: Int
        var notes: Int

        /// Nothing to show yet — a fresh library with no loops *or* exercises. The card hides on
        /// this so first launch isn't a wall of zeros.
        var isEmpty: Bool { loops == 0 && exercises == 0 }
    }

    /// Roll the raw inputs into the summary. `loops` is one entry per loop; `totalNotes` is the
    /// journal-entry count across every loop and exercise.
    static func summarize(loops: [LoopFacts],
                          exerciseCount: Int,
                          totalNotes: Int) -> Summary {
        Summary(loops: loops.count,
                exercises: exerciseCount,
                fullSpeedCount: loops.lazy.filter(isAtFullSpeed).count,
                notes: totalNotes)
    }

    /// A measured command at full speed, by the command badge's own rounding
    /// (`SongSpeed.isFullSpeed`) — the one place the threshold is decided (ADR 0359 D12).
    static func isAtFullSpeed(_ loop: LoopFacts) -> Bool {
        loop.command.map(SongSpeed.isFullSpeed) ?? false
    }
}
