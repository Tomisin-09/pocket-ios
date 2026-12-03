# ADR 0332 — The warm-up follows command, and the reach step follows note speed

- **Status:** Accepted. Built on `pocket-501-reach-by-notes-per-second`.
- **Date:** 2026-12-03
- **Amends:** ADR 0045 — the reach was command + 6% for every exercise; D2 sizes an exercise's
  step by how fast its notes go. The warm-up floor stayed wherever the player left it when command
  moved; D1 carries it in proportion. The three anchors, the stretch's clamps and promotion stand.
- **Amends:** ADR 0134 — §6 moved the floor on a settle only when the new command had passed it.
  D1 moves it on every settle, in proportion, and keeps §6's guarantee that a settled ramp still
  warms up. §6's backoff-pin rule and §10's split between the model and the run screens stand.
- **Amended by:** ADR 0333 (2026-12-03) — *Leaves unchanged: loops* below is reversed. Loops take
  D1's warm-up rule, held at their 5-point gap, and a reach step sized by the song's beat through
  D2's curve, 6% where the song's tempo is unknown. Everything here for exercises stands.
- **Leaves unchanged:** loops. A loop's reach stays 6% in `×` units, since a song has no note rate,
  and its `rampFloor` already keeps its own gap below command.
- **Schema:** none. The reach is derived, never stored, and the floor is the existing
  `workingTempo`.

## Context

Two of the 2026-12-02 phone notes were about tempo.

**The warm-up didn't follow command.** Raising command on the run screen moved the reach and left
the warm-up where it was, unless command dropped below it (ADR 0134 §6). Raising command from 80 to
100 took the reach to 106 and left the warm-up at 68, so the climb to command grew from 12 BPM to
32. The routine block preview did the same. On a drill with no measured command it was worse: the
preview's first command nudge collapsed the warm-up from the derived 68 to 80, a gap of 1 BPM.

**The reach step was too small at slow tempos.** 6% of 40 is 2.4 BPM, clamped up to 3. Three
options were offered on 12-03:

| Command | Reach before | A: at least +5 | B: 10%, easing to 6% by 120 BPM |
|---|---|---|---|
| 40 | 43 | 45 | 44 |
| 60 | 64 | 65 | 66 |
| 80 | 85 | 85 | 87 |
| 120 and up | unchanged | unchanged | unchanged |

with a third, C: B's curve measured in **notes per second** rather than BPM. 60 BPM in sixteenths
is four notes a second, which isn't slow, and BPM alone can't tell it apart from 60 in quarters.
C was chosen, as the rule rather than a setting.

## Decision

### D1. The warm-up follows command, in proportion

When command moves, the warm-up floor moves to the same fraction of the new command: 68 under 80
becomes 85 under 100, and 60 under 70. Up and down, wherever command moves:

| Where | How |
|---|---|
| Run screen, Command's stepper and typed value | `ExerciseRunView.carryCommand(to:)` on its `@State` |
| Run screen, the Done screen's raise or settle (standalone) | the same `carryCommand(to:)` |
| Routine block preview, Command's stepper and typed value | `Exercise.promoteCommandCarryingWarmup(to:from:)` |
| Routine Done screen, raise | `Exercise.promoteCommandCarryingWarmup(to:)` |
| Routine Done screen, settle | `Exercise.settleCommand(to:)` |

The rule is `TempoStretch.followingFloorBPM`:

- **No gap to keep** (warm-up at or above the old command): the default floor below the new command,
  `warmupFloorBPM`. This is ADR 0134 §6's case, and its rule.
- **A gap that rounding would close** is held open at 1 BPM.
- **Never below 30 BPM** (the instrument's floor) and never above the new command. A command at 30
  has no warm-up rather than an inverted one.

**Edits are worked out from an anchor, not from the previous step.** Stepping command one BPM at a
time and rounding at every step moves 68 under 80 by a whole BPM per step (68 × 81/80 = 68.85,
rounded to 69). After twenty steps that is 88 under 100, a fixed gap again, not the proportional 85.
So a screen that edits command step by step holds a `WarmupAnchor`, the warm-up and command as they
stood before the first step, and works every step out from it. Setting the warm-up by hand clears
the anchor, because the player has chosen a new proportion. One-off moves (the Done screens) anchor
at the tempos as they stand.

**The anchor's working is `rampFloor`, not `workingTempo`.** On a drill with no measured command the
stored working *is* command (ADR 0129), and the run climbs from a derived floor below it. Carrying
that floor is what fixes the preview's collapse to a 1 BPM gap.

**Command no longer stops at the warm-up.** Both screens clamped command to at or above working.
The warm-up now follows command down, so command is clamped to the BPM range alone. Before, typing a
command below the warm-up was refused.

`Exercise.promoteCommand(to:)` is unchanged and does not carry the floor. The run screen's
`persist()` writes a floor its own steppers have already carried, then promotes. Carrying again
there would scale the floor twice.

### D2. The reach step follows note speed

An exercise's reach is `command × (1 + p)`, the increase clamped to +3…+15 BPM as before, where `p`
depends on how many notes a second the drill plays at command:

- one a second or slower: **10%**
- two a second or faster: **6%**, as before
- between: a straight line

In quarters that is B exactly: 10% up to 60 BPM, 6% from 120. In eighths the step eases between 30
and 60 BPM, in sixteenths between 15 and 30, so a drill with fast notes keeps the step it had.

Notes per beat come from the drill's own rhythm (`Exercise.noteRate`). A drill that states none,
a chord drill, counts one a beat, as `notesPerMinute(atBPM:)` already does.

`TempoStretch.targetBPM(forCommand:notesPerBeat:)` takes the rhythm with no default, because a
caller that forgot it would get a step sized for quarters, up to four times too big, and nothing
would fail.

## Consequences

- **The reach changes at once on every exercise without a pinned reach** whose notes go slower than
  two a second, because it is derived, never stored. A 60 BPM quarter-note drill reaches 66, not
  64. Its backoff moves down by the same amount, because the backoff mirrors the reach below
  command (ADR 0045). A pinned reach or backoff is untouched.
- **Warm-ups already saved don't move** until command next moves. The proportion each one has now is
  the one it keeps.
- **A settle that stays above the floor now lowers it.** Before, 80 under 100 settled to 90 stayed
  at 80, a gap of 10. Now it is 72, a gap of 18, the same share of command.
- `CommandOffer.settledFloor` is gone. `TempoStretch.followingFloorBPM` replaces it at both call
  sites and keeps its guarantee.
- **The reach-step setting was considered and not built.** C is the rule for everyone. A setting
  with one sensible choice would be a control without a decision behind it.
- Found while building: `ExerciseTempoSection` (the exercise sheet's Tempo section) is not used
  anywhere. It was updated to compile against the new reach and otherwise left alone.

## Verification

- `TempoStretchTests`: the step at, below, above and between the two note speeds; the chosen
  table in quarters; 60 BPM in sixteenths keeping 64; the reach above command at every tempo in
  every rhythm.
- `WarmupFollowsCommandTests`: the floor up, down and unmoved; no gap to keep; rounding never
  closing the gap; the 30 BPM floor; never above command across the range; the anchor landing
  where one move would, against a re-rounding loop that drifts to 88; the model setters, including
  an un-measured drill carrying 68, not 80.
- `CommandSettleTests`: the settle cases rewritten for the proportional floor; the ramp still warms
  up after a settle below the old floor.
- `RampFloorTests` pins the new reach at the model: an 80 BPM drill with no stated rhythm plays
  68 · 74 · 80 · **87** · **73** (was 85 and 75). `SessionEstimateTests`' priced fixture is tied
  to an eighth-note drill, where the step is still 6%, so its prices stand.
- Mutants: pricing the floor without the proportion failed 14 assertions in the two floor classes;
  setting the slow step to 6% failed 11 in the reach and ramp classes.
- Simulator, run screen (a throwaway UI test, not kept): *Alternate Picking*, Start at 76 under
  Command 90. Ten taps of Raise Command → Command 100, Start at **84** (a fixed gap would be 86),
  Reach 106. Ten taps back → Command 90, Start at **76**. The staircase redraws to match.
- Not checked: the routine block preview and both Done screens on a simulator or device; they are
  covered by the model tests only.
