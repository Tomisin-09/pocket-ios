# ADR 0346 — A metronome preset is its own small thing, not an exercise

- **Status:** Accepted — Tomisin's call, 2026-12-08: *"maybe we should keep the exercises and presets
  seperate and maybe limit the character names for the preset names... but still provide an avenue to
  turn it into an exercise"*, and *"I'm happy to lose the time tracking"*. The 24-character limit,
  the row menu and *saving loads it* were filled in while building, and Tomisin accepted them and the
  layout (D5) after trying it on the phone, 2026-12-08.
- **Date:** 2026-12-08
- **Supersedes:** ADR 0345 — all of it. It made a preset a Basic drill. It was built on a branch,
  looked at on the simulator and replaced before anything was merged or shipped.
- **Amends:** ADR 0046 — a metronome keeps saved settings again, as 0043's first presets did. They
  are not exercises and never become one by themselves; §4's seam into Practice still runs one way.
- **Amends:** ADR 0256 — metronome presets are free, an exception to D11 (D6). D2 and D8 stand.
- **Amends:** ADR 0260 — D1's top-right control is no longer *Save as exercise* itself. It opens
  **Presets**, and *Save as exercise* is one of its rows (D5). D1's tempo pinned at the tap,
  command-only drills, the plan wall and a fixed accessibility label stand. D2–D4 stand.
- **Amended by:** ADR 0364 (2026-12-13) — presets save the band. D1: a preset keeps the band, the
  subdivision and the swing as well as the tempo and the bar, which settles D1's open question. D3:
  loading puts all of that on, and a running ramp still stops. D4: *Update* counts and names the band.
  D5: the footer under the saves says what a preset keeps. D2 and D6 stand.
- **Amended by:** ADR 0365 (2026-12-13) — D4's *Make exercise…* fills in the preset's subdivision and
  swing as well as its name, tempo and meter. The rest of D4 stands.
- **Amended by:** ADR 0368 (2026-12-14) — D4's *Make exercise…* fills in the preset's band too, the
  chords excepted until an exercise can play them. The rest of D4 stands.
- **Amended by:** ADR 0415 (2026-12-26) — **D6**: saving a preset and updating one need the plan, and one can be sent in a practice
  file or a link, which needs it too. Loading, renaming and deleting one are free, as are backups, and there's still no limit on
  how many.
- **Leaves unchanged:** 0242. Metronome time is logged as *Metronome*, with no unit, preset or not.
- **Schema:** one new model, `MetronomePreset`. Additive, so no migration.

## Context

0345 made a preset *be* a Basic exercise, to avoid two objects for one idea. Built, it showed what
that costs. The metronome listed every Basic exercise, whatever it was made for. Deleting a "preset"
deleted an exercise, with its routines. Exercise names have no limit, and a long one swamped the
metronome's screen. And the two aren't one idea: a preset is a setting you grab, an exercise is
something you practise and keep a history of.

## Decisions

### D1 — A preset is a name, a tempo and a bar

`MetronomePreset` holds a name, the BPM, the meter and its beat row and grouping, stored as an
exercise's meter is (0325, 0326). Nothing else: no command, ramp, rating, history or links. The
subdivision isn't part of one; whether it should be is not decided here. *(Decided by ADR 0364,
2026-12-13: a preset keeps the subdivision and the swing, and the whole band, 0364 D1–D3.)*

### D2 — Names stop at 24 characters

The field stops there as you type, so nothing is cut off afterwards. It fits the screen's chip on one
line.

### D3 — Loading sets the tempo and the meter

And nothing else. A running ramp stops, so it doesn't climb away from what was just loaded; the
automator stays armed. *(Since ADR 0364, 2026-12-13: loading puts the band, the subdivision and the
swing on too, 0364 D4. The ramp still stops.)*

### D4 — Update, and Make exercise

**Update** appears when the screen differs from the loaded preset, and says what it will write:
*Update: 90 → 98 BPM, 7/8*. The tempo is the one on screen at the tap.

**Make exercise…** copies a preset into Practice through the template picker (0261), with its name,
tempo and meter filled in, command only (0260 D1). The preset stays, and changing either afterwards
leaves the other alone. It is behind the plan, as every new drill made this way is.

### D5 — Where it lives

- The toolbar bookmark opens **Presets**, a sheet: *Save as a preset*, *Save as exercise…*, then the
  presets, newest first. Tap to load.
- Each row has a **⋯** menu (*Make exercise…*, *Rename*, *Delete*), and swipes to rename or delete.
  Delete asks first.
- A loaded preset shows under the meter: its name, ✕ to unload, and *Update* under it.
- Saving a preset also loads it.

### D6 — Free, and carried in backups

Saving, loading, updating, renaming and deleting presets are free, for good: 0263 D2's rule, keeping
is free. There is no limit on how many. The whole-library export carries them and a restore brings
them back (`PracticeArchive.metronomePresets`). They don't travel in a shared-practice file.

## Consequences

- **A preset counts against nothing.** Time spent with one loaded is metronome time, as before. No
  goal, planner or progress figure knows which preset it was.
- **A fresh install has no presets**, and existing Basic exercises don't appear as presets.
- **Subscribing changes nothing about them.** A player makes the exercises they want, one at a time.
- The manual's metronome page gains Presets, and its figures go on the reshoot list.
- The site and App Store copy list what's free. Owed when this ships.

## Alternatives considered

- **A preset is a Basic drill** (0345). Rejected for the reasons in Context.
- **Keep 0345 and shorten only the button.** It fixes the long name, not the shared delete or the
  list of every Basic exercise.
- **Log which preset a sitting used.** It would need a unit the log can't open, and Tomisin chose to
  do without it.
