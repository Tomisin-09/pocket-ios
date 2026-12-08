# ADR 0345 — A metronome preset is a Basic drill, and it's free

- **Status:** Accepted — Tomisin's call, 2026-12-06: *"a basic tempo is just a preset metronome
  setting… why don't we bring preset settings into the metronome directly"*. D1–D5 were agreed the
  same day. The details filled in while writing this (D3's listing and recency, the subdivision,
  rename and delete) were confirmed on 2026-12-07. **Not built yet:** the build gets its own
  branch. D6's layout is a proposal until it has been looked at on the simulator.
- **Superseded by:** ADR 0346 (2026-12-08) — all of it. Built on a branch, then replaced before
  merging: a preset is its own small thing, not a Basic drill. The amendments declared below never
  took effect; what 0346 changes in those records is stated there.
- **Date:** 2026-12-06
- **Amends:** ADR 0046 — §4's seam goes both ways. A Basic drill can be loaded back into the
  metronome as a preset and updated from there (D2, D4). The metronome still owns no exercise: a
  preset is a drill, stored once, and its home is Practice. §1–§3, §5 and §6 stand.
- **Amends:** ADR 0242 — D6's *"no unit"* holds only when no preset is loaded. With one loaded, the
  sitting carries the drill's `unitUID`, and still no tempo (D3). D7's single *Metronome* row keeps
  every sitting with no preset loaded. A sitting with one loaded is listed under its drill. D1–D5 and
  D8 stand.
- **Amends:** ADR 0256 — D2 puts *"drills from anywhere: … the Metronome's Save as exercise"* on the
  plan. Saving, loading, updating, renaming and deleting a **Basic** drill as a metronome preset are
  free, for good (D5, under D8). *Save as exercise*, which runs the template picker, stays on the
  plan. D8's promise, D11 and the rest stand.
- **Amends:** ADR 0260 — D1's top-right control is no longer *Save as exercise* itself. It opens
  **Presets**, and *Save as exercise* is one of its rows (D6). D1's tempo pinned at the tap,
  command-only drills, the plan wall on the picker route and the fixed accessibility label stand.
  D2–D4 stand.
- **Leaves unchanged:** 0261 (*Save as exercise* still runs the template picker, and its drill is
  still command-only) · 0326 D7 (the beat row and grouping travel with their meter, both ways now).
- **Builds on:** 0263 D2 (*a feature that plays or keeps is free*) · 0332 D1 and 0333 D3 (a command
  move carries the warm-up) · 0250 (a rating the move strands is set aside) · 0128 (one insert path)
  · 0137 D2a (recency counts every kind).
- **Relates to:** 0043, the metronome's first presets, which 0046 retired. This brings back the
  part of them that was only ever a setting.
- **Schema:** none. A preset is an `Exercise` whose `template` is `.basic`. The sitting's row uses
  `PracticeRun.unitUID`, which already exists.

## Context

The metronome has had one door into Practice since 0046: *Save as exercise*, a bookmark in its
toolbar since 0260. It runs the template picker (0261), sits behind the plan, and never goes the
other way. Nothing saved can be loaded back into the metronome.

A **Basic** drill is a tempo on a click: a command, a meter and a beat row. With its warm-up, reach
and back-off off, which is how the metronome saves one (0260 D1), it is a metronome setting with a
name. Tomisin, 2026-12-06: *"a basic tempo is just a preset metronome setting… why don't we bring
preset settings into the metronome directly"*.

There were two ways to do it: a second store of presets beside `Exercise`, or a preset *being* a
Basic drill. A second store would mean two objects for one idea, and a path to copy one into the
other on subscribing. The rest of this ADR follows from a preset being a Basic drill.

0046 took exercises out of the metronome because they were *"buried beneath a tool"*. That doesn't
come back. Practice stays the home of every drill. The metronome lists only the Basic ones, which
are the ones that are only a setting.

## Decisions

### D1 — A preset is a Basic drill

The metronome's presets are the store's exercises whose template is `.basic`, newest first.
Saving one inserts a Basic drill through `NewExercisePlan.finalise(in:)`, the one insert path
(0128), with `commandOnly` set (0260 D1), the instrument from the profile (0116), and the tempo,
meter, beat row and grouping as they stood at the tap. Nothing new is stored.

A fresh install has no presets. None of the shipped drills (`PracticePresets`) is Basic.

### D2 — Loading sets the tempo and the meter, and nothing else

Loading a preset sets the metronome's tempo to the drill's command, and its meter, beat row and
grouping to the drill's.

- **It doesn't touch the automator.** The drill's staircase is not loaded as a ramp. The run screen,
  routines and sessions are where a drill's plan is played. Loading counts as moving the tempo by
  hand, so a running ramp stops, as it already does when the tempo is moved.
- **No Done screen, no rating, no command promotion.** The metronome plays the preset. It doesn't
  run the drill.
- **The subdivision isn't part of a preset.** Whether it should be is not decided here.

### D3 — Time with a preset loaded counts against the drill

`MetronomeView`'s `endSession()` logs `.metronome` with the loaded drill's `unitUID`. Today it
passes `nil`.

- **Sounded time only, with the 30-second floor** (0242 D2, D4), and **no tempo**: the tempo can
  still be moved by hand or by the automator, so 0242 D6's reason holds.
- **Loading another preset, or unloading one, ends the sitting** and starts a new one if the click
  is sounding. A row never belongs to two drills.
- **In *What you played*,** the row is listed under its drill, in Exercises, as a loop played on the
  song player is listed under its loop (0322). Sittings with no preset loaded stay in the one
  *Metronome* row (0242 D7).
- **The planner's recency moves.** `PracticeLog.lastPracticedByUnit` reads every kind (0137 D2a).
- **Nothing on the drill is written.** No `lastPracticed`, rating or command. The row is the whole
  record. So *Jump back in* doesn't offer the drill's run screen after a sitting at the metronome.
- **A goal doesn't claim it.** A goal claims a drill's `.exercise` runs (`UnitClaim`), the same rule
  0298 D2 applies to a loop played on the song player.

### D4 — *Update* writes the screen back to the drill

When the tempo, meter or beat row differs from the loaded drill, the metronome offers **Update**.
The button says what will change: *Update Spider Walk: 80 → 88 BPM, 7/8*.

- **The tempo goes through the Done screens' command move.** It is `Exercise.apply(_:)` with a
  raise or a settle. The warm-up follows command (0332 D1, 0333 D3), a caught-up pin is dropped, and
  a rating the move strands is set aside (0250, `moveCommand`).
- **The meter goes with its beat row and grouping** (0326 D7).
- **The tempo is pinned at the tap**, as *Save as exercise*'s is (0260 D1): during a ramp the live
  tempo is the discovery.
- **Nothing from the automator is written.** Its step, interval and ceiling aren't the drill's
  staircase, which 0046 §4 split from it.

### D5 — Basic only, and free

**Basic only.** A preset is the Basic template. Tomisin, 2026-12-06: anything more *"is just a
backdoor to an exercise, especially since there's an automator in the metronome"*. A scales or
chords drill is mostly its neck or its chords, which the metronome can't show.

**Free, for good.** 0263 D2's rule covers it: a preset keeps a setting, and keeping is free. It is
recorded here because the thing kept is a drill, and 0256 D2 put drills on the plan.

- **Free:** saving a preset, loading one, *Update*, and renaming and deleting a preset from the
  metronome's list. A player who can save one has to be able to take it back. Delete asks first, and
  says when the drill is in a routine, because it is the same drill.
- **Still the plan:** *Save as exercise* (the template picker, 0261), the Practice hub, and running
  any drill, a Basic one included.
- **No count limit.** 0256 has none, so presets count against nothing.
- **On subscribing,** every preset is already a Basic drill in Practice, with its history.
- **After a lapse** (0256 D4), Basic drills stay loadable as presets.

### D6 — Where it lives (proposed; look at it on the simulator before merging)

- **The toolbar bookmark opens Presets**, a sheet. At the top: *Save as a preset* (name only), and
  *Save as exercise…* (the template picker, behind the plan). Under them, the presets, each with its
  tempo and meter. Tap to load. Swipe to rename or delete.
- **One trailing control**, for 0260's reason: two pushed the title off centre once already.
- **A loaded preset shows on the screen**, by the meter chip: its name, ✕ to unload, and *Update*
  under it when D4 applies.
- **The accessibility label stays fixed** (0260 D1). The bookmark is labelled *Presets*.

## Consequences

- **One word, two meanings in code.** `PracticePresets` and `RoutinePresets` are the shipped content
  (0046 §6). The metronome's presets are the player's own Basic drills. Name the new types for the
  metronome (`MetronomePresetList` and so on), not `Preset…`.
- **On screen, a preset is called an exercise once you're in Practice.** The paywall and the manual
  say so: *"Your presets are already in Practice, as exercises."*
- **A drill's run count goes up with metronome sittings.** `TempoTrajectory.runCount(for:)` counts
  every row with its `unitUID`. Its tempo reading doesn't, because it reads `.exercise` rows with a
  tempo.
- **`PracticeRunKind.metronome`'s doc comment** (*"Carries no unit"*) and `PracticeBreakdown`'s
  `itemKey` change with D3.
- **`PlanAccessTests` doesn't change.** No door is added or removed. A free-path UI test should save,
  load and update a preset without meeting the wall.
- **UI tests that tap *Save as exercise* in the toolbar** go through the Presets sheet first (D6).
- **The manual's metronome page** gains Presets, and its figures go on the reshoot list.
- **The site and App Store copy** list what's free. Owed when this ships.

## Alternatives considered

- **A separate preset store.** Two objects for one idea, and a copy into Practice on subscribing.
  Rejected (Context).
- **Every template as a preset.** Tomisin: a backdoor to an exercise. The metronome can't show the
  neck or chords those drills are mostly about.
- **Loading the drill's staircase into the automator.** It would make the metronome a second run
  screen, on the free side. Rejected (D2).
- **A sitting with a preset loaded logs `.exercise`.** That kind means a run of the drill's plan,
  with a tempo you own. Rejected (D3).
- **A preset row in the body, beside the bookmark.** Two save doors in two places. D6 keeps both
  saves in one sheet.
