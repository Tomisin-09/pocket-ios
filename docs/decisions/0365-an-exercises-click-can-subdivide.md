# ADR 0365 — An exercise's click can subdivide: the Backing section begins, with Click

- **Status:** Accepted 2026-12-13 (*"agree with all, build it"*), and built on
  `pocket-541-subdivisions-in-exercises`. Tomisin asked for it the same day (*"let's start subdivisions
  in exercises"*), having asked during ADR 0364's build whether subdivisions could come into exercises,
  and took the three calls as recommended: a subdivision is never taken from the drill's Rhythm (D1),
  the Click row edits the whole click (D3), and saving from the metronome carries the subdivision and
  the swing (D5). The layout and the words are mine, settled with screenshots (D2, D4's strum row,
  D8). On 2026-12-14, after the phone pass, Tomisin dropped the meter chip under the staircase
  (*"the click settings means we wouldn't need this here right?"*, then *"go"*): D3.
- **Date:** 2026-12-13
- **Amends:** ADR 0121 — its first rejected alternative, *wire the subdivision up so the click actually
  subdivides*, is taken up in a narrower form: the click subdivides only when the player picks a
  subdivision for it, and never because of the drill's Rhythm (D1). Its decisions all stand.
  · ADR 0326 — D2's wait ends for the Click row: an exercise edits its own click, the subdivision and
  the swing included (D2, D3). · ADR 0364 — D6: *Save as exercise…* and *Make exercise…* carry the
  subdivision and the swing with the tempo and the bar (D5). The band still stays behind.
  · ADR 0260 — D1's pin at the tap takes the subdivision and the swing too (D5). · ADR 0346 — D4's
  *Make exercise…* fills them in with the tempo and the meter (D5). · ADR 0223 — D2's meter chip on
  an exercise's length line goes: the Click row sets the meter (D3). The metronome's chip stands.
- **Amended by:** ADR 0366 — D2's *"a fold like Practice Settings"* no longer has a model, because
  Practice Settings is now a row that opens a sheet. What Backing becomes when a second row joins it
  is left to the slice that adds that row. The rest of D2 stands.
- **Amended by:** ADR 0368 (2026-12-14) — D2's open question, what Backing becomes when a second row
  joins it, is answered with one row, **Backing**, which opens the band sheet. A second row, **Band**,
  was built first and hid the staircase on the phone. D3's Time & feel for an exercise is now that
  sheet's **Click** page, which the row opens on. D5's *the band still stays behind* ends for the
  click's mix, the drone and the drums. The rest stands.
- **Relates to:** 0077 (an exercise is edited in the library and plays as saved in a routine) · 0057
  (setup edits wait for *Save changes* or Start) · 0325 (the setup payload, built for this) · 0071 R4
  and R5 (the block preview's click; a strum drill's click plays its pattern) · 0132 (click withdrawal,
  the metronome's alone) · 0045 and 0332 (the command tempo, and the reach step sized by the drill's
  note speed) · 0353 (the band, and the mockup's Backing section)
- **Schema:** none. The subdivision and the swing go in the setup payload an exercise already has
  (`Exercise.metronomeSetupPayload`, 0325 D7), in the keys a preset already uses (0364 D9). No new
  column, no migration, and a backup already carries the payload whole.

## Context

An exercise's click sounds once a beat, and nothing on an exercise changes that. On the metronome,
Time & feel adds clicks between the beats (Eighths, Triplets, Sixteenths) and swings them (0326), and
a preset keeps both (0364). Tomisin asked whether exercises could have the same.

ADR 0121 looked at this and turned it down. It found that `Exercise.subdivision` had never reached the
click: it was the drill's rhythm under another name. It retired the field into Rhythm
(`notesPerBeat`) and bound the command tempo to that rhythm. Its first rejected alternative was to wire
the field to the click: *a behaviour change: sixteenths at a command of 120 is 480 clicks a minute, and
the ramp climbs from there. It would need its own volume/on-off control to be usable, which is a
metronome feature, not this one.*

Three things have changed since:

- **The metronome has that feature.** A subdivision is chosen in Time & feel, its clicks quieter than
  the beat, with None as its off, and swing over it (0326). The engine every exercise run already owns
  plays it. Only the metronome screen sets it.
- **The exercise has a place to keep it.** The setup payload (0325 D7) holds an exercise's beat row and
  grouping, and since 0364 it has subdivision and swing keys, which presets use. The type's own comment
  calls them *what an exercise will carry too, once its Backing section plays them*.
- **The section was planned.** The 1.7 plan gives an exercise a Backing section, *edited in the library
  and played as saved in a routine* (`docs/backlog.md`, item 7). ADR 0326 D2 held an exercise's own
  Click row for it, and with it *any subdivision or swing on an exercise's click*, calling that *a
  decision about the drill's rhythm, not the row's*. D1 below is that decision. The mockup (private,
  `https://claude.ai/artifact/NosRVuD9zQaBGYXC2FY85T`, *Exercise with a Backing section*) puts Backing
  under Practice Settings: Click (*4/4 · 2 & 4 · Swing light*), Drone, Groove and Chords, and under
  them *In a routine this plays as saved. Change it here.*

## Decision

### D1. The subdivision is the click's, not the drill's (Tomisin's call)

Rhythm says what the player plays, and the command tempo is bound to it (0121). The click's
subdivision says what the click plays between the beats. It helps the player keep their notes even, as
an accent helps them find beat 1, and it measures nothing.

- **It is never taken from Rhythm.** A drill in sixteenths clicks once a beat until the player picks a
  subdivision for its click. Every exercise starts at None and Straight, so every existing exercise
  plays exactly as it does today. This is the part of 0121's rejection that stands: the click doesn't
  change because the drill states a rhythm.
- **Changing it asks nothing.** Unlike a change of Rhythm (0121 D5), there is no question, and nothing
  about the drill moves: the command and the rhythm it is bound to, the reach step (0332 D2), notes per
  minute, the practice log and the planner all read Rhythm. Eighty in sixteenths asks the same of the
  hands whatever the click plays.
- **The words stay apart.** *Rhythm* is the drill's and *Subdivision* the click's, as on the metronome.
  They never sit side by side as two answers to one question, the *Rhythm: Eighths / Subdivision: None*
  that 0121 removed. The run's caption (*BPM · Allegro · 16ths*) still names the drill's rhythm.

### D2. The exercise gains a Backing section, with one row: Click

On the exercise's screen, while it is set up and outside a routine, **Backing** sits under Practice
Settings, where the mockup has it. It has one row for now, **Click**, whose line says the meter and
whatever differs from it, as the metronome's Time & feel control does: *4/4*, *4/4 · ♫ · Swing light*,
*7/8 · 2+2+3 · Custom*. Drone, Groove and Chords join it in their own slices.

- **Open, not folded, while Click is its only row.** A fold that hides one row costs a tap for nothing.
  Backing becomes a fold like Practice Settings when a second row joins it.
- **Under it:** *In a routine this plays as saved. Change it here.*
- **Not in a routine.** There an exercise's only setting is its tempo (0077), and the click plays as
  saved.

### D3. Click opens Time & feel, for the exercise (Tomisin's call)

The metronome's own sheet, holding what an exercise's click plays: **the beat row** at the top, to tap
(on an exercise nothing else draws the row while it is set up), then **Time signature**, **Grouping**
(5/4 and 7/8), **Subdivision**, **Pattern** and **Swing**, in the metronome's order, with its footers and
its rules: a new meter brings its own row, swing needs Eighths or Sixteenths, and Offbeats needs a
subdivision. Not **Click withdrawal**, which stays the metronome's (0132). Tinted for Practice.

This is the Click row 0326 D2 planned, which is more than the subdivision alone. Tomisin took all of
it, as recommended: the sheet is built, the payload already keeps the row and the grouping, and an
exercise saved from the metronome already arrives with a row it can't change (0326 D7). The smaller
choice, Subdivision and Swing alone, leaves an exercise's row, pattern and grouping fixed at whatever
*Save as exercise* gave it.

- **Edits are the setup's.** They are held until *Save changes* or Start and lost on leaving, like the
  tempos and the meter (0057). *Save changes* shows while they differ from what's stored.
- **The meter chip on the length line goes** (Tomisin, 2026-12-14). It was drawn only while the drill is
  stopped outside a routine, which is where the Click row is, and opened a second picker for the meter
  this sheet sets: two doors to one value on one screen, which *Alternatives* turns down for
  Subdivision and Swing. 0223 D2 put it on the line so the meter wouldn't be a tap deeper; the Click row
  keeps it one tap away and names it. The line keeps the time and the bars: *≈ 1 min 40 s · 36 bars*.
  `MeterPickerSheet`, the chip's only sheet, goes with it.

### D4. Wherever the exercise's click plays, its subdivision and swing play

Everywhere its beat row already plays (0326 D7): every run, standalone or a routine's block, count-in
included, as the metronome's count-in plays its subdivision; the preview on a routine's block (0071
R4); and a freeform block's click.

**A strum drill whose click plays its pattern** (Settings, *Strumming click follows the pattern*, on by
default, 0071 R5): the pattern is the click, its slots the subdivision and its strokes the accents, so
the subdivision, the swing and the beat row don't sound. The Click row says *Plays the strum pattern*,
and its sheet keeps the time signature, with a line saying why the rest is gone. What is stored stays,
and plays when that setting is off.

### D5. Saving from the metronome carries them (Tomisin's call)

*Save as exercise…* and a preset's *Make exercise…* fill in the subdivision and the swing with the tempo
and the bar, as they stood at the bookmark's tap (0260). Both survive a change of meter in the form,
which replaces only the row and the grouping (0326 D7). The band still stays behind: an exercise can't
play it until its own rows come (0364 D6).

### D6. How it is kept

- **In the payload an exercise already has** (0325 D7), in the `subdivision` and `swing` keys a preset
  uses (0364 D9). None and Straight are left out, so an exercise nobody touches stores nothing new. It
  is written over what's there, so keys this build doesn't know survive.
- **Read leniently.** A value this build doesn't know reads as None or Straight and takes nothing else
  with it.
- **Not in `Exercise.subdivisionRaw`.** That column is the drill's old rhythm, retired by 0121 and read
  by its backfill (`ExerciseNoteRateBackfill`). A new meaning for it would bring back the confusion 0121
  removed, and the backfill would read the click as the drill's rhythm.
- **It travels with the exercise.** A backup and a shared-practice file carry the payload whole (held as
  0356 holds it), and a duplicate copies it.
- **No released build reads it.** The payload came with 1.7 (0325). The last build sent to the App
  Store, 1.6.1 (build 15, `4ad25bd`), has no such field, so nothing in anyone's hands writes over these
  keys.

### D7. Free

Like the metronome's Time & feel and the rest of an exercise's settings. The library's limits are
unchanged.

### D8. Words

- The section: **Backing**. The row: **Click**, its line as in D2. VoiceOver reads the row as *Click*,
  with the metronome's spoken summary as its value: *Time signature 4/4, subdivision Eighths, swing
  Light*.
- Under the section: *In a routine this plays as saved. Change it here.*
- A strum drill's row: the meter and *Plays the strum pattern*, as *4/4 · Plays the strum pattern*,
  read as *Time signature 4/4, plays the strum pattern*. Its sheet's line under the time signature:
  *The click plays the strum pattern, so the pattern sets its beats. To set a subdivision and swing
  here, turn off Strumming click follows the pattern in Settings.*
- The sheet's beat row, for an exercise: headed *Beats*, with *Tap a beat to change it* under it.

## Not decided here

- **Drone, Groove and Chords on an exercise:** the rest of the Backing section, each its own slice, and
  whether *Save as exercise…* then carries the band (0364 D6).
- **Hearing the click from the sheet** before Start. Today Start is how to hear it.
- **A subdivision offered from the drill's Rhythm**, such as *Same as the drill*. D1 keeps the two
  apart; a shortcut between them is a later question.
- **Changing the click while a run plays.** The setup is edited stopped, as the meter is.
- **Click withdrawal on an exercise.** It stays the metronome's (0132).

## Consequences

- 0121's model stands whole: Rhythm, the bound command, the rhythm prompt and the retired column. What
  changes is the one alternative it rejected, taken in the form that answers its objection: off unless
  chosen, per exercise, quieter than the beat, with None as its off.
- The exercise screen grows a section, drawn only while stopped and outside a routine, so a run and a
  routine's block look as they do today.
- An exercise's beat row, pattern and grouping become editable on the exercise (D3), which ends 0326
  D2's *exercises don't edit their row yet*.
- `TimeAndFeelSheet` serves two hosts. The metronome's edits stay live; the exercise's wait for *Save
  changes* or Start (D3).
- The staircase's length line loses its meter chip, and `MeterPickerSheet` and the staircase's
  `LengthLineMeter` go with it (D3). The Click row is the one place an exercise's meter is set.
- The manual's exercise pages gain the Backing section, lose the meter on the staircase's line, and
  *Save as exercise* says what it carries.
- The run's caption, the practice log, the planner, notes per minute and the ⓘ sheet's rows don't
  change.

## Alternatives rejected

- **Take the click's subdivision from the drill's Rhythm.** 0121's rejected alternative as it stood: a
  change to every drill that states a rhythm, 480 clicks a minute at 120 in sixteenths, and a listening
  aid tied to a measurement. Still rejected, for 0121's reasons.
- **Bring back `Exercise.subdivisionRaw` for the click.** See D6.
- **A column of its own.** The payload exists so that settings like this don't each need a column and
  a migration (0325 D7).
- **Put Subdivision and Swing in the meter chip's sheet.** The smallest change, but it files the click's
  feel under *Meter*, gives the exercise a second editor for what Time & feel already edits, and leaves
  the Backing section, which Drone, Groove and Chords need, to be built later anyway.
- **The whole Backing section at once.** The drone, the chords and the grooves need the exercise's
  engine to play the band, their settings kept per exercise, and saving from the metronome to carry
  them. On the metronome each was its own slice, and each would be here.

## Verification

Built 2026-12-13 on `pocket-541-subdivisions-in-exercises`, on Xcode 26.5 and the iPhone 17 simulator.

- **Unit tests.** `ExerciseClickTests` (14 tests) and two in `ExercisePlanFinaliseTests` cover:
  - the subdivision and swing, kept beside the row;
  - keys this build doesn't know, surviving a write;
  - None and Straight, stored as nothing;
  - a swing the subdivision can't carry, not kept;
  - a whole 7/8 click and an Offbeats row, coming back as saved;
  - a received drill keeping both;
  - `subdivisionRaw` left untouched;
  - the engine taking the whole click;
  - a strum pattern winning over the subdivision and swing;
  - a routine block's preview arming the click;
  - the Click row's words;
  - *Save as exercise…* and *Make exercise…* carrying the subdivision and swing in any meter.

  A backup and a duplicate copy the payload whole, and 0325's tests compare it whole, so those cover the
  subdivision and swing too. A run and a freeform block's click call the same tested `setClick(of:)`
  from their views. No test plays them; the phone pass covers that. The full `PocketLogic` plan ran
  5,688 tests with 0 failures.
- **Mutants.** There were 16, in three batches, with no two on one data flow. Each failed its own test
  at the assertion it targets. Every file was restored and checked byte for byte against a snapshot
  taken before the run.
- **UI tests.** `ExerciseClickUITests` checks two things:
  - A subdivision and swing set from the Click row arm *Save changes*, are saved, and come back after
    leaving.
  - A routine's exercise block, stopped, shows Practice Settings and no Backing section.

  Each was watched failing on a mutant: one drew the section in a routine, the other had *Save changes*
  write only the meter. `MetronomeBeatRowUITests`, `MetronomePresetUITests` and `PracticeRunUITests`
  still pass, 8 tests in all with the new two.
- **Screenshots**, in light, dark and the largest text size:
  - the Backing section, plain and swung;
  - Time & feel for an exercise;
  - a strum drill's row (*4/4 · Plays the strum pattern*) and its sheet, with only the time signature
    and its line;
  - a running drill with Eighths, its small dots between the beats;
  - the metronome's own Time & feel, unchanged: plum, no beat row, Click withdrawal last.

  At the largest size a strum drill's whole run screen is cut off at both sides. Alternate Picking,
  with the same sections and no strum lane, isn't. This slice doesn't touch the strum preview, so the
  fault was there before it. It is left for its own fix.
- **The meter chip's removal** (2026-12-14) was checked on a fresh build. `PocketLogic` again ran
  5,688 tests with 0 failures. `ExerciseClickUITests` and `PracticeRunUITests` passed, 3 tests. The run
  screen's screenshot shows the length line as *≈ 1 min 40 s · 36 bars*, with no chip.
- **`swiftlint --strict`** reports nothing, and `check-manual.py` passes.
- **Still owed, on Tomisin's iPhone, by ear:** a drill with Eighths and Light swing, standalone and in a
  routine, through the count-in and a ramp's steps.
