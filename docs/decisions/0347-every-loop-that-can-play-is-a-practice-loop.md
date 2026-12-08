# ADR 0347 — Every loop that can play is a practice loop

- **Status:** Accepted — Tomisin, 2026-12-08: *"I want loops to show up in practice, even if there
  isn't a command tempo set."* Built on `pocket-521-loops-in-practice-and-done-card`.
- **Date:** 2026-12-08
- **Amends:** ADR 0138 — G2's trainer precondition was `commandTempo != nil`; it is now that the
  loop's audio resolves, the same as ear training's (D1). G4's default listing becomes every loop that
  can play, and its *Show all loops* filter goes (D3). G1, G3 and the ear and improvise preconditions
  stand.
- **Amends:** ADR 0046 — Phase B put a loop in Practice once it was measured (*"a measured loop joins
  exercises"*). Every loop that can play is there now, measured or not.
- **Schema:** none.

## Context

ADR 0138 left one gate in place: the trainer, and with it the Loops library's default listing, needed
a command tempo. It gave two reasons. The ramp is built around the command tempo, so without one there
was nothing to build a staircase around. And the library is the practice library, so admitting every
loop a player had drawn would drown it.

The first reason stopped being true before this ADR. `Loop.command` falls back to the loop's own
`speed` when no command tempo is set, and `Loop.rampFloor` gives an unmeasured loop a warm-up 15 points
below that, which `LoopRunView` seeds from. The planner already relies on it: Today's session takes
every loop of a target song, and every loop that states a skill, and runs them as trainer blocks
without reading the gate. Those blocks run, and Start writes the command the run screen shows
(`persist()` → `promoteCommand`), so the first run measures the loop.

The second reason had a cost that fell on the player. A loop drawn on a song did not appear in Practice
until its command tempo was set on the waveform. *Show all loops* listed it, but with no trainer to tap,
only ear training. Tomisin drew loops, went to practise them, and they were not there. ADR 0138's own
device count was 46 loops against 38 measured, a small difference.

## Decisions

### D1 — The trainer needs audio, not a command tempo

`LoopModeAccess.allows(.trainer, …)` reads `audioResolves`, the fact ear training already reads.
`Facts.hasCommandTempo` is removed: nothing reads it, and a fact no rule reads is one a later rule
could start reading by accident.

### D2 — An unmeasured loop runs from its own speed

Its run screen opens with command at the loop's `speed` (100% for most loops), the warm-up 15 points
below and the reach derived as usual. The setup is the player's to change before Start, and Start writes
what is on screen, as it does for every run. The Done screen can move the command after the first run
(ADR 0134, 0348).

### D3 — The Loops library lists every loop that can play

The default listing is the trainer's gate, which now admits every loop whose audio plays. *Show all
loops* goes: the only loops it could still add are ones on an Apple Music song, which qualify for no
mode. (A loop goes when its song does, so a loop with no song doesn't last.) `LibraryOptionsMenu` loses
its widening filter, which had no other user.

An unmeasured row says **No command tempo yet** rather than showing its fallback as `Command 100% →
106%`, which would read as a measurement. The empty state names the one case left: *Loops on an Apple
Music song can't be played here.*

### D4 — Everything that reads the gate follows

The Practice hub's Loops shelf and its count, the add-to-routine sheet's Loops bucket, a loop's *Add to
routine…*, the song map's piece sheet, the Journal's owner captions and Home's *Jump back in*. The
loop edit sheet's **Practice now** read the command tempo directly (ADR 0082 called it *"the same gate
that surfaces a loop into Practice → Loops"*); it reads `LoopModeAccess` now, so it shows on every
loop that can play. An
unmeasured loop now opens in the trainer by the existing precedence. A note or take written in ear
training still opens ear training (ADR 0228, 0265).

### D5 — A measured loop with no playable audio loses the trainer

The old gate read only the tempo, so a measured loop on an Apple Music song offered a ramp over audio
that can't play. Now it offers nothing, and its Journal caption is plain text.

## Consequences

- **The library is longer.** Every loop that can play is listed, grouped by song in collapsible
  sections. On ADR 0138's device count that is 8 more rows in 46.
- **The add sheet's Loops and Active listening counts match.** ADR 0138 G3 said their divergence was
  the point. With both modes needing only audio, they are two lists of the same loops, kept because
  each adds a different block. Improvise is still the smaller list.
- **Pressing Start measures a loop.** That was already true of every routine block the planner
  scheduled. It is now true from the library as well.
- **Manual:** the Practice reference's Loops shelf and Loops section change, and its
  `reference/loops-library` figure, which showed only measured loops, needs reshooting.

## Alternatives considered

- **Turn *Show all loops* on by default and keep unmeasured rows ear-only.** Rejected: the loops would
  show up, but they still couldn't be practised, which is what was asked for.
- **Keep the gate and ask for a command tempo before the first run.** Rejected: an extra step before
  every first run, when the run screen already shows a command to adjust before Start.
- **A separate section for unmeasured loops.** Rejected: two lists for one kind of thing, when the row
  already says it has no command tempo.
