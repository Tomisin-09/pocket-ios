# ADR 0415 — Saving a metronome preset is part of the plan

- **Status:** Accepted 2026-12-26, from Tomisin's calls that day, finishing 1.7: *"with the metronome, I'm thinking the ability to
  save presets or exercises come as part of the paid planned... Maybe even make metronome presets shareable once they're on the
  plan? I was considering making chords and grooves part of the paid plan, but I won't, let me give something back to the
  community."* Offered four ways to do it, they chose saving and sending on the plan, in 1.7. The calls marked **mine** were made
  while building, for Tomisin to confirm or overturn. Built on `pocket-618-presets-on-the-plan`.
- **Date:** 2026-12-26
- **Amends:** ADR 0346 — **D6**: saving a preset and updating one need the plan (D1 here). Loading, renaming, deleting, backups and
  no limit on how many stand.
- **Amends:** ADR 0256 — **D11**: 0346's exception for presets goes; saving one is the plan. D8's promise isn't touched, since nobody
  has been sold it yet.
- **Amends:** ADR 0263 — **D2**: a preset keeps, and saving one is behind the plan, an exception recorded as one, as the themes' is
  (D1 here). **D4**: the plan's page, Settings and Help name presets.
- **Amends:** ADR 0396 — **D4**: Home's tile opens the Metronome as it was last played, as the widget does, not at 90 (D2 here).
- **Relates to:** 0043 and 0046 (the free-play metronome), 0170 (a song's tempo carried here), 0260 (*Save as exercise*, on the plan
  since), 0312 (a wall behind a tap on an open screen), 0353 (the band, kept as it's left), 0364 (a preset keeps the band), 0405 (a
  click with no screen)
- **Schema:** none.

## Context

A preset was free when it was a tempo and a bar. On 2026-12-06 Tomisin agreed to that *"if it's just basic"*, and 0346 D6 made it
free, for good. A week later a preset kept the whole band (0364): the drone, the chords, the groove and every level. It's now a
backing track of your own, built once and come back to, which is nearer to what the plan is for than to a tool you pick up.

The band's own notes had said so from November: *"Drone, grooves and chords are free; saving settings stays the Pro limit it is
today"* (`docs/backlog.md`).

**It has to be now.** Whatever is free at the first sale stays free (0256 D8), and 1.7 is the first version on sale. Nobody has
bought Red Moon, so nothing anybody was promised changes.

## Decision

### D1 — Saving a preset needs the plan

*Save as a preset*, and *Update* under a loaded one, draw a lock while the plan is off. A tap opens the plan's page in a sheet,
titled *Presets*, as a moon theme's does. Buying from it goes on to what was tapped: the preset's name, or the update, with
everything as it stood at the tap. *Not now* changes nothing.

- **What you have is yours.** Loading a preset, renaming it, deleting it, the whole-library export and a restore ask for nothing. If
  the plan ends, every preset made on it still plays.
- **The Metronome stays free**, with its grooves, its chords and its drone, all of their settings, the ramp and takes. That's
  Tomisin's call, against an idea of their own to put grooves and chords on the plan.
- **The rows beside it say so too** (**mine**). *Save as exercise…* and *Make exercise…* have needed the plan since 0260, and only said
  so once tapped. Beside a row with a lock they looked free, so they draw theirs.

### D2 — The Metronome opens as you last played it

At the tempo, the bar, the beat row, the subdivision and the swing it last played, and stopped. For everyone, but it matters most
without the plan, where there's no preset to come back to: it always opened at 90 in 4/4, whatever you'd left it on. The widget and
the Control Center button already brought it back (0396 D4, 0405), and this is the same value. The band was already kept as you leave
it (0353 D7), so the whole Metronome is now.

A song's tempo carried here opens at that tempo, in 4/4, as it did. One that has never played opens at 90 in 4/4.

## Rejected

- **Presets free, as they were**, or free to save and paid to send. Offered. The setup you come back to is the part worth paying for.
- **Grooves, chords or the drone on the plan.** Tomisin's idea, and their own no to it.
- **A few presets free, then the plan.** It's a number to explain and to run into, and the first save is when a lock is clearest.

## Verification

- `PlanAccessTests`: the plan's doors, listed exactly.
- `PlanWallTests`: the page keeps the Metronome free by name, and the plan's page, Settings and Help all name presets. Bought, it
  closes and what was tapped is done once it has gone, so the name it asks for comes up; *Not now* does nothing, then or later.
- `LastPlayedClickTests`: it opens at what it last played, bar and feel included, with the band as it was; a song's tempo wins.
- `MetronomePresetUITests`: on the plan a preset saves, loads and updates. Without it the same preset loads, is renamed and is
  deleted, and all four ways to save meet the plan's page.
- `WidgetTapUITests`: Home's tile opens at the tempo last played.
