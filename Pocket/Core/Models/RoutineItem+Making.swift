import Foundation

/// One maker for each kind of block, so the "exactly one unit" rule is kept in one place (ADR 0066 R3).
extension RoutineItem {

    /// A block drilling/playing an **exercise** (default `focused`).
    static func item(_ exercise: Exercise, kind: RoutineItemKind = .focused,
                     order: Int = 0) -> RoutineItem {
        let routineItem = RoutineItem(kind: kind, order: order)
        routineItem.exercise = exercise
        return routineItem
    }

    /// A block drilling/playing a **loop** (default `focused`).
    static func item(_ loop: Loop, kind: RoutineItemKind = .focused,
                     order: Int = 0) -> RoutineItem {
        let routineItem = RoutineItem(kind: kind, order: order)
        routineItem.loop = loop
        return routineItem
    }

    /// An **ear-training** block on a loop (ADR 0104 Slice 2) — the same `Loop`, run ears-only.
    ///
    /// Defaults to `warmup`, which claims it is not deliberate drilling and so doesn't count against
    /// the budget (ADR 0014 R1). It no longer claims the block has no *length*: ADR 0141 gives every
    /// ramp-less block a planned length, and the two are different questions — the kind is about
    /// intent, the length is about time.
    static func earLoopItem(_ loop: Loop, kind: RoutineItemKind = .warmup,
                            order: Int = 0) -> RoutineItem {
        let routineItem = RoutineItem(kind: kind, order: order)
        routineItem.loop = loop
        routineItem.loopRunMode = .ear
        return routineItem
    }

    /// An **improvise** block on a loop (ADR 0135 Slice 2) — the same `Loop`, run as a backing track
    /// to solo over.
    ///
    /// Defaults to `play`, per ADR 0135 B6a: a jam is a run-through, not deliberate drilling, so it is
    /// surfaced and unbudgeted. B6a's *rationale* — that it has no defined length — is amended by ADR
    /// 0141; its placement stands.
    static func improviseLoopItem(_ loop: Loop, kind: RoutineItemKind = .play,
                                  order: Int = 0) -> RoutineItem {
        let routineItem = RoutineItem(kind: kind, order: order)
        routineItem.loop = loop
        routineItem.loopRunMode = .improvise
        return routineItem
    }

    /// A block running a **song** end-to-end (default `play` — a repertoire run-through).
    static func item(_ song: Song, kind: RoutineItemKind = .play,
                     order: Int = 0) -> RoutineItem {
        let routineItem = RoutineItem(kind: kind, order: order)
        routineItem.song = song
        return routineItem
    }

    /// A `rest` block — a break between blocks, referencing no unit.
    static func rest(order: Int = 0) -> RoutineItem {
        RoutineItem(kind: .rest, order: order)
    }
}
