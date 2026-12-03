# ADR 0333 — Loops follow command too, and the Done screen sets the warm-up and the reach

- **Status:** Accepted. Built on `pocket-502-done-screen-warmup-and-reach`.
- **Date:** 2026-12-03
- **Amends:** ADR 0332 — its *Leaves unchanged: loops* is reversed. D1 brings loops into 0332's
  warm-up rule, and D2 gives loops a reach step sized by the song's beat, 0332 D2's curve with beats
  in place of notes. Everything 0332 decided for exercises stands.
- **Amends:** ADR 0134 — §8 said a loop needs no floor pull-down on a settle because `rampFloor`
  forces its own gap. D1 carries a loop's floor on every settle and raise, in proportion, held at
  that same gap. D3 adds the warm-up and reach rows to the revision card §5 describes; the leans,
  the copy, §2's unrated default and the rating-3 dead band stand.
- **Amends:** ADR 0079 — §7's completion-screen toggle commits command alone. D3 widens it to
  command, the warm-up and the reach, under the same single toggle, still default off and still
  committed with the one Continue.
- **Relates to:** 0059 (a loop's reach stays capped at the song's own tempo until full tempo is
  owned; the bigger step stops there too) and 0075 (a hand-set reach is the existing pin).
- **Schema:** none. The reach stays derived; a loop's floor is its existing `speed`, an exercise's
  its `workingTempo`, and a hand-set reach is the existing pin.

## Context

Tomisin asked, after 0332 shipped on the branch, for the Done screen (the feedback sheet after a run)
to let the warm-up and reach tempos change as well as command. Asked where, they chose rows inside
the existing command card, under its toggle, and loops as well as exercises.

That second answer raised a gap: 0332 had left loops alone, which Tomisin said was a mistake on their
part. A loop's warm-up stayed where it was when command moved, so raising command lengthened the
climb, and a settle shortened it until `rampFloor`'s 5-point gap stopped it. And every loop reached a
flat +6%, however slow the song: a 120 BPM song slowed to 50% is one beat a second, the case 0332
found too small a step for an exercise.

A loop has no note rate, but the song usually has a tempo (`Song.tempoBPM`: a typed or detected BPM,
or the median of a beat map). Three ways to size the step were offered: by the song's beat, keep 6%,
or by the percent alone. Tomisin chose the song's beat.

## Decision

### D1. A loop's warm-up follows command, as an exercise's does

0332 D1's rule, in whole percent: when command moves, the floor moves to the same fraction of the
new command. 80% under 90% becomes 89% under 100%, and 64% under 72%. Everywhere a loop's command
moves:

| Where | How |
|---|---|
| Loop run screen, Command's stepper and typed value | `LoopRunView.carryCommand(to:)` on its `@State`, with a `WarmupAnchor` |
| Loop run screen, the Done screen's raise or settle (standalone) | the same `carryCommand(to:)` |
| Routine block preview, Command | `Loop.promoteCommandCarryingWarmup(to:from:)`, with an anchor |
| Routine Done screen, raise and settle | `Loop.apply(_:)`, through `promoteCommandCarryingWarmup` and `settleCommand` |

**The floor keeps the loop's gap.** `Loop.rampFloor` plays a measured loop's floor at least
`measuredWarmupGap` (5 points) below command whatever `speed` holds. The carried floor is held there
too (`WarmupAnchor.floor(…minGap:)`), so what is stored is what plays. An exercise's carry keeps its
1 BPM gap unchanged.

**Command no longer stops at the warm-up** on the loop run screen or the block preview, as 0332 did
for exercises: the warm-up follows it down.

### D2. A loop's reach step goes by the song's beat

A loop's auto reach is `TempoStretch.loopTargetSpeed(forCommand:songBPM:)`: the song's beats a
second at command (`songBPM × command / 60`) through 0332 D2's curve, 10% at one a second or slower,
easing to 6% by two a second. A 120 BPM song at 50% reaches 55%; the same song at 100% reaches 106%,
as before. The `×` clamps (+0.02…+0.10) and the cap at 100% until full tempo is owned stand.

**A song whose tempo isn't known keeps 6%.** `songBPM` has no default, for 0332's reason: a caller
that forgot it would get 6% everywhere, and nothing would fail.

### D3. The Done screen's card sets the warm-up and the reach

When the revision card's toggle is on it shows three rows in the order a run plays them —
**Warm-up**, **Command**, **Reach** — each `from → to` with its own stepper, for an exercise in BPM
and a loop in percent. Under them: *Warm-up and reach follow command until you change them.*

- **They follow command until touched.** The warm-up by D1 / 0332 D1's proportion, the reach
  re-derived above the new command, or a pin that is still above it (0075). Stepping one sets it by
  hand; it then stays where it was put, kept inside what the chosen command allows.
- **Bounds.** The warm-up from the instrument's floor up to command (an exercise's run screen lets
  the two meet) or 5 points below it (a loop, D1). The reach strictly above command, up to the
  instrument's ceiling. A reach set on the auto value is no pin, as on the run screen.
- **A row is left out for a phase the run doesn't play** (Warm-up or Reach switched off).
- **Where the card appears doesn't change.** It is there when it was before: unrated, rated 1–2 or
  4–5, and never at a 3. Moving the warm-up or reach alone, command left where it is, needs a lean
  that lets command stay, which only the unrated (open) card does.
- **A card switched on and left alone writes nothing**, as the command row alone never did.

The rules are pure, in `CompanionTempos`, and the screen commits a `TempoChange` (the command move,
the warm-up shown, a reach set by hand). The routine player lands it through `Exercise.apply(_:)` /
`Loop.apply(_:)`; the standalone run screens apply the same steps to their own `@State` and
`persist()` (0057).

## Consequences

- **A loop's reach changes at once wherever the song's tempo is known and the loop plays fewer
  than two beats a second at command**, because it is derived, never stored. Its derived backoff
  moves down by the same amount, mirroring the reach. A pinned reach or backoff is untouched.
- **Loop warm-ups already saved don't move** until command next moves.
- **A loop settle now lowers its floor in proportion.** Before, 80% under 90% settled to 72% left
  the stored floor at 80% and the run climbed from 67%. Now it is 64%.
- The routine Done host's per-unit commit moved onto the models (`apply(_:)`), so the tests call
  exactly what the host calls.
- The card has three steppers where it had one. The rows are opt-in behind the toggle that was
  already there, so a player who never switches it on sees the screen as it was.
- **Not done:** the backoff (Settle at) stays derived on this card; Tomisin asked for the warm-up and
  the reach.

## Verification

- `LoopFollowsCommandTests` (16): the step at one, between and two beats a second; an unknown tempo
  matching the old 6% across the range; the cap at full tempo; the model reading its song, and the
  ramp summiting there; the floor carried up, down, held at the 5-point gap, from an un-measured
  loop, and from an anchor across saved steps; never at or above command across the range;
  `apply(_:)` landing command, warm-up and reach; a reach on the auto value as no pin.
- `CompanionTemposTests` (20): following in proportion and staying put while command does,
  including a warm-up that meets command; the loop's gap; the reach re-deriving and a pin surviving
  until caught; hand-set values clamped to the new command; hidden rows; what Continue commits in
  each case, and nothing for a card left alone; the exercise model landing what the card showed, and
  untouched rows landing exactly where the model's own carry would.
- Mutants: a loop settle that doesn't carry the floor failed 2; a loop reach that ignores the song
  failed 3; dropping the unchanged-command branch failed 1.
- Hosted-window renders of the card: an unrated drill (60/70/77, unchanged), a drill rated 4 in dark
  mode (60→66, 70→77, 77→84), and a loop rated 1 (80%→75%, 90%→84%, 96%→90% on a 120 BPM song).
- Not checked: the card on a simulator run or a device; the loop run screen and block preview on a
  simulator. They are covered by the model tests only.
