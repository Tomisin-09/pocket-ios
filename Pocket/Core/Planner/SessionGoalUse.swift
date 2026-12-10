import Foundation

/// **Which goals a session is built from** (ADR 0354 D4, superseding ADR 0171 D10's *Build from*).
///
/// The planner reads two lists: **today's goals**, set for this sitting, and the ranked **long-term**
/// list. ADR 0171 D10 chose between them with a three-way segment (*Both · This session ·
/// Long-term*) on the planner itself. ADR 0354 moves the choice into the Goals sheet as **one switch
/// per list**, *Use for this session*, both on unless turned off. Two switches cover every case
/// the segment did, plus the one it couldn't say: both off, which builds the quick, due-based
/// session the planner already falls back to when there are no goals at all.
///
/// **Looking at a list never changes this.** The sheet's tabs only choose which list is on screen;
/// only the switches decide what the session uses. A tab that quietly meant *use only these* would
/// change the session by browsing.
///
/// **Not persisted**, by the reasoning ADR 0171 D10 gave and `SessionConstraint` shares: which goals
/// this sitting follows is a fact about this afternoon, not a preference. A player who switched off
/// the long-term list on Sunday should not find it still off on Monday.
struct SessionGoalUse: Equatable {
    /// Whether today's goals shape the session. They are dealt first (ADR 0171 D3).
    var usesToday = true
    /// Whether the ranked long-term goals shape it. They follow, in the player's order.
    var usesLongTerm = true

    /// What Generate will actually draw on: a list counts only if it is switched on **and** has an
    /// active goal in it. A switched-on list with nothing in it contributes nothing, so the plan
    /// says so, rather than claiming a tier that would quietly do nothing.
    func plan(activeTodayCount: Int, activeLongTermCount: Int) -> SessionGoalPlan {
        SessionGoalPlan(usesShortTerm: usesToday && activeTodayCount > 0,
                        usesLongTerm: usesLongTerm && activeLongTermCount > 0)
    }
}

/// The resolved inputs to one Generate — what the planner will actually consult.
struct SessionGoalPlan: Equatable {
    var usesShortTerm: Bool
    var usesLongTerm: Bool

    /// Nothing selected has anything to contribute, so the planner builds a goal-less, due-based
    /// Quick session instead (ADR 0046 Slice 1) — the button always produces something to practise.
    var isQuickFallback: Bool { !usesShortTerm && !usesLongTerm }
}
