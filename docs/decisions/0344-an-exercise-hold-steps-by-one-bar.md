# ADR 0344 — An exercise's hold steps by one bar

- **Status:** Accepted — Tomisin's call, 2026-12-06: *"change the bars per step from multiples of 4
  to allow for odd numbers of bars."* Built on `pocket-518-holds-by-the-bar`.
- **Date:** 2026-12-06
- **Amends:** ADR 0078 — the dwell's step of one interval of **four bars** becomes one bar. The
  dwell, its floor and its place on the Command row stand.
- **Amends:** ADR 0221 — D3's *"Holds are in intervals: four bars on an exercise"* becomes one bar.
  One range shared by all four phases, and the defaults, stand.
- **Amends:** ADR 0270 — D1's *"250 intervals of four bars"* and *"the step stays one interval (four
  bars)"* become **1…1,000 bars, stepped by one**. The 1,000-bar ceiling and D2–D3 stand.
- **Amended by:** ADR 0367 — D1's step of one bar now applies only to a drill that doesn't come round
  in whole bars. A drill that does steps by its own length, and its holds, the stored defaults
  included, are read in whole times through it. Holds are still stored in bars, and the 1,000-bar
  ceiling, D2 and D3 stand.
- **Builds on:** 0221 D8 (a loop's reps per step folded into its holds on read, retired on save:
  the same move, made here for an exercise).
- **Schema:** none. `rampIntervalCount` already exists. It is folded into the holds on read and
  written as `1` on the first save.

## Context

An exercise's holds were counted in **intervals**, and an exercise's interval was four bars
(`StandaloneMetronomeEngine.automatorDefaultBars`). So the **Each step** and **Hold** rows on the run
screen and the block preview went 4, 8, 12 … 1,000. A phrase that runs three, five, six or seven bars
couldn't be held for its own length. Neither could a warm-up rung of one or two bars. A loop has
counted its holds one pass at a time since 0221 D8, and the metronome's own ramp takes any number of
bars. The exercise was the one place that counted in fours.

## Decisions

### D1 — An exercise's interval is one bar

Every hold on an exercise is a count of bars, stepped by one, from 1 to 1,000
(`RunShape.exerciseHoldCeiling` goes from 250 to **1,000**). It applies to all four phases, since
they share one range (0221 D3). `PracticeSettingsPanel.unitsPerInterval` defaults to `1`. The run
screen's ramp and `Exercise.ramp` both play the shape at an interval of one bar.

### D2 — Old holds are multiplied out on read and the multiplier is retired on save

This is the loop's fold (0221 D8), on `Exercise`:

- **`Exercise.runShape` multiplies the stored holds by `rampIntervalCount`.** Every exercise saved
  before this stores 4 there, so a dwell of 4 reads as 16 bars and a rung of 1 as 4. The drill plays
  what it played before and shows it in bars.
- **`Exercise.applyRunShape(_:)` writes the holds in bars and `rampIntervalCount` as `1`.** From
  then on nothing multiplies them. The run screen's Save and Start and the block preview's live edits
  all write through it, so the fold happens on the first edit wherever it's made.
- **`Exercise.ramp` passes an interval of 1** and reads the shape. Folded or not, the plateaus are
  the same length in bars.

The run screen no longer writes `rampIntervalCount = automatorDefaultBars` on Save; `applyRunShape`
writes it.

### D3 — The defaults stand

A new drill still holds each rung for 4 bars and command for 16. It's stored as it always was, as one
or four intervals of four bars, and reads in bars through D2. No declaration default changes, so
there is nothing to migrate.

## Consequences

- **A hold can be any length in bars.** The −/+ move by one. The accelerating hold-repeat
  (`StepperButton`) now takes about 45 seconds to carry a hold from 1 bar to 1,000, rather than 0270's
  eleven. Ordinary moves, 16 to 64 bars say, take a few seconds.
- **A generated session fits a block by the bar.** `SessionEstimate.fitted` stretches the dwell in
  intervals (0129), and an interval is now one bar, so a block lands nearer the minutes it was given.
- **A one-bar rung** sits beside a long command in the staircase. 0270 D3's narrowest-bar floor
  already keeps it visible.
- **The pending-tempo warning** shortens to half a one-bar plateau (0131 §2's clamp). That's the case
  its note was written for.
- **A drill whose stored interval isn't four** (only a received or hand-made archive has one: the
  restore fixtures use 2 and 8) used to play two lengths. Its run screen assumed four bars, and a
  routine's `Exercise.ramp` read the stored count. Both now read the stored count, so it plays the
  same length wherever it starts.
- **An archive written now** carries `rampIntervalCount` as 1 and the holds in bars. An older version
  plays it correctly, because its `ramp` reads the stored count, but its run screen multiplies by four
  for display and would save it at four times the length. There's no sync between devices
  (`cloudKitDatabase: .none`), so only a shared archive opened on an older version can hit this.

## Alternatives considered

- **Keep fours and add a fine step at short holds**: a step that changes size partway through the
  range makes the count jump (0270 rejected it for the same reason in the other direction).
- **Store bars in new fields and leave the old ones**: a schema change (0189's criteria) to do what
  the existing multiplier already allows, and two sources for one number.
