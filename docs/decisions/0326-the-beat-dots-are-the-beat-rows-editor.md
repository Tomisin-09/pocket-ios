# ADR 0326 — The beat dots are the beat row's editor, and a pattern, a grouping and swing fill it

- **Status:** Accepted. Slice 2 of 1.7's six (`docs/backlog.md`, *1.7: the metronome becomes a band*),
  built on `pocket-495-beat-row`. D2's scope and D4's answer were agreed with Tomisin on 2026-11-30;
  the beat row, patterns, grouping, swing and the rename come from the plan's decided list and the
  mockup. The device pass on Tomisin's iPhone passed on 2026-11-30 (see *Verification*).
- **Date:** 2026-11-30
- **Amends:** ADR 0132 — a bar thinned to its downbeat plays the row's own downbeat, not always an
  accent, so withdrawal never adds a click the player turned off (D5). §7's rule that a dot lights only
  for a click that sounded now also covers an off beat and the ticks between beats. The cycle, the
  tiers, §4's host opt-in and §8 stand.
- **Amends:** ADR 0260 — D1's pin at the tap now carries the beat row and grouping along with the tempo
  and meter (D7). The bookmark, command-only, the plan wall and the fixed label stand.
- **Amended by:** ADR 0365 (2026-12-13) — D2's wait ends for the Click row. An exercise's Backing
  section has a **Click** row that opens Time & feel for the exercise (its beat row, meter, grouping,
  subdivision, pattern and swing, but not click withdrawal), and the exercise plays all of it. The
  metronome's half of D2 stands.
- **Relates to:** 0325 (slice 1: where the row is stored, and the downbeat rule D3 follows; its four
  *Not in this slice* items are answered here) · 0043 (the standalone metronome) · 0070 (nothing here
  grades) · 0121 (an exercise's click has no subdivision, which is why swing stays on the metronome) ·
  0213 (VoiceOver: one adjustable element per beat) · 0077 §5 (the exercise's Backing section, slice 4)
- **Schema:** additive. One optional key, `grouping`, inside the `MetronomeSetup` payload ADR 0325
  added. No column and no migration. An exercise whose grouping is its meter's own stores nothing.

## Context

Slice 1 gave each beat of the bar a stored state (accent, beat, ghost or off) and nothing that edited
it. The plan's item 3 and the mockup (private, `https://claude.ai/artifact/NosRVuD9zQaBGYXC2FY85T`,
the *Beat row spec* and *Time & feel* artboards) describe the editor: the dots themselves, a pattern
that fills them, a grouping for the odd meters, swing, and the meter sheet renamed *Time & feel*.

Two questions were Tomisin's, asked and answered on 2026-11-30: whether an exercise edits its row in
this slice (no, D2), and whether an off beat's subdivision ticks still sound (yes, D4).

## Decision

### D1. The dots are the editor

A tap on a beat cycles it **Accent → Beat → Ghost → Off**. The shape carries the state, never colour
alone: an accent is a 22 pt dot, a beat 16 pt, a ghost 9 pt, and an off beat a 16 pt dashed ring in
`textSecondary`. Each beat is a 44 pt target. *Tap a beat to change it* sits under the row.

Stopped, every dot is at full strength, so the ghost is as legible as it will ever be. Playing, the
beat sounding now is full strength with a 5 pt halo and grows slightly; the rest sit at 45 %. Under
Reduce Motion nothing grows and nothing eases.

VoiceOver reads each beat as *Beat 2 of 4* with its state as the value, and a swipe up or down steps
the state either way. The visible caption is hidden from VoiceOver because each beat's hint says it.

A run's count-in (`ExerciseTemplatePreview`) uses the same dots, display only, in the practice colour,
in narrower cells and still hidden from VoiceOver as before.

### D2. The metronome only, in this slice (agreed 2026-11-30)

The row, patterns, grouping, swing and *Time & feel* are the metronome's. An exercise gets its row
from *Save as exercise* (D7) and keeps it through a meter save (ADR 0325 D8), and its previews and runs
play it. An exercise's own **Click** row, which the mockup puts in its Backing section beside Drone,
Groove and Chords, comes with that section in slice 4. So does any subdivision or swing on an exercise's
click: today it has none (ADR 0121), and adding one is a decision about the drill's rhythm, not the
row's.

### D3. *Time & feel*

The meter sheet is renamed *Time & feel* (`TimeAndFeelSheet`). Its options are chips, four to a row
(two at the accessibility sizes), in six sections: **Time signature** (the chosen meter's context in
the header, *Odd meter*), **Grouping** (5/4 and 7/8 only), **Subdivision**, **Pattern** (*Custom* in the
header when the row matches none), **Swing** and **Click withdrawal**. Click withdrawal keeps the
explanation ADR 0132 needs beside the control, under the chosen tier's own line.

The control under the dots is labelled with the meter and whatever differs from it: *4/4*,
*7/8 · 2+2+3*, *4/4 · Custom · ♫ · Swing light*. Its VoiceOver label starts *Time and feel.*

When each change lands, extending ADR 0325 D3's table:

| Change | Playing |
|---|---|
| A tap, a pattern | the next beat not yet queued (a tap applies at once, agreed 2026-11-30) |
| Swing | the next tick not yet queued; a swung tick already queued plays where it was queued |
| A grouping | the next downbeat (agreed 2026-11-30). It is part of the bar's shape (`ClickGrid.hasSameShape`), so it waits the way a meter does, and the row it refills waits with it. |

### D4. An off beat silences only itself (agreed 2026-11-30)

The ticks between beats follow the **Subdivision** setting, not the row. *Off* takes away the beat's
own click and nothing else. This is what makes the **Offbeats** pattern possible: every beat off, the
subdivision's ticks sounding. It is also why Offbeats needs a subdivision, and why taking the
subdivision away from a row with every beat off puts the row back to All rather than leaving a
metronome that makes no sound.

The small dots between the beats now light when their tick sounds (`Heard.tickInBeat`, read with
swing, so a swung tick lights when it is heard). Without that, Offbeats would click with nothing on
screen moving.

### D5. Withdrawal only takes clicks away (amends ADR 0132)

A bar thinned to its downbeat used to sound an accent on beat 1 *whatever the meter would have said*.
With an editable row that would add a click: under 2 & 4, the downbeat the player turned off would
come back every withdrawn bar. It now plays the row's own downbeat: off stays silent, a ghost stays
soft, and an accent or beat sounds as before. A grid with no row (none exists today) still sounds an
accent. The dots follow: a beat that's off never lights, withdrawn or not.

### D6. Patterns, grouping and swing

- **A pattern fills the row; it is not stored.** All accents the first beat of each group and plays
  the rest as beats, so a meter's own row *is* All under its own grouping. 2 & 4 is offered in 4/4
  only; Downbeat accents beat 1 and turns the rest off; Offbeats turns every beat off (D4). A row that
  matches no available pattern reads *Custom*. Storing the pattern beside the row would give two
  values that could disagree.
- **Grouping.** 5/4 offers 3+2 (its own) and 2+3; 7/8 offers 4+3 (its own, kept as the default by
  Tomisin on 2026-11-30), 2+2+3, 3+2+2 and 2+3+2. Every other meter's grouping is read off its accents
  (6/8 is 3+3, 12/8 is 3+3+3+3) and only spaces the dots. Groups sit 8 pt apart. Picking a grouping
  refills the row with the pattern it showed, or All when it was *Custom*: choosing where the groups
  fall is choosing where the accents go.
- **Swing:** Straight, Light, Medium or Hard, at 50 : 50, 55 : 45, 60 : 40 and 67 : 33 (Hard is
  exactly two thirds, a triplet feel). It delays the second tick of each pair (the "&" of Eighths, the
  second and fourth of Sixteenths) by `(ratio − 0.5) × 2` of a tick, and never moves a beat. It needs
  Eighths or Sixteenths, and goes back to Straight when the subdivision changes to one without pairs. A
  strum preview's slots are never swung.
- **A new meter** brings its own row and grouping (ADR 0325 D5). The subdivision and swing stay.

### D7. Where a row goes

`Exercise.setMeter(_:beats:grouping:)` stores the grouping beside the row, left out when it is the
meter's own, and `beatGrouping` reads it back only when it still divides the meter's bar (a build that
knows nothing of the setup can change `beatsPerBar` under it, ADR 0325 D7). A grouping stored in a
shape this build can't read loses the grouping, not the row.

*Save as exercise* pins the row and grouping at the tap with the tempo and meter (`PendingDrill`), and
`NewExercisePlan.finalise(in:)`, the one insert path, writes them when the plan carries them. If the
meter is changed in the create sheet, the drill starts from that meter's own row. A plan from
Practice's `+` carries none, so it stores exactly what it did before.

The exercise run, the freeform run, and all three previews (command tempo, strum, routine block) load
the bar with one call, `StandaloneMetronomeEngine.setBar(_:beats:grouping:)`. The archive, a duplicate
and a received drill already carry the whole payload untyped (ADR 0325 D8), so `grouping` travels with
no change there.

### D8. One value holds the bar, and its rules are pure

The engine's meter, row and subdivision become one `ClickFeel` value, joined by grouping and swing, and
every rule above lives in its methods: tested without audio. The engine writes it only through
`changeFeel(_:)`, which syncs the scheduler and decides when the change lands. The setters the screens
call (`setTimeSignature`, `cycleBeat`, `applyPattern`, `setGrouping`, `setSwing`, `setBar`) are one-line
edits in the `+Feel` split.

### D9. A row wider than the screen rolls

The plan's *single rolling lane* is read as: the row stays one row, and when it doesn't fit (12/8
always; 6/8 or 7/8 with a subdivision) it scrolls sideways, keeps the beat sounding centred while it
plays, and fades at both edges so a dot past the margin reads as more lane rather than one cut in half.
`ViewThatFits` chooses, so a row that fits never scrolls.

## Not in this slice

- **An exercise's Click row**, and subdivision or swing on an exercise's click (D2): slice 4.
- **The ghost's level** stays 0.4 of a beat (ADR 0325 D6): heard against the subdivision tick on the
  phone on 2026-11-30 and kept.
- **Contrast** of the four states, the halo and the 45 % rest in all sixteen theme looks: owed, as the
  backlog says. The screenshots here are Blood Moon dark.
- **The manual's metronome figures** show the old dots and sheet. The prose is updated; the reshoot
  waits until every slice is built.
- **The automator folding to one line** belongs with the Backing card, not here.
- **Tapping a subdivision tick on its own.** The ticks follow the subdivision (D4); editing them one by
  one is not in 1.7.
- **The song player's click** (ADR 0026) is untouched.

## Consequences

- The dots were inert; now a tap changes a beat. Every filled dot is in the tint, its size saying what
  it is, where before only accents were coloured and the rest were grey.
- An exercise saved from the metronome plays the row it was saved with, including in a routine.
- Click withdrawal on a pattern with an off downbeat (2 & 4, Offbeats) is quieter than before: its
  downbeat-only bars are silent. That is the rule (D5), and it is a change a player can hear.
- `StandaloneMetronomeEngine.swift` drops from 369 to 364 lines.
- `MetronomeSettingsSheet` is now `TimeAndFeelSheet`. The shoot harness looks for *Time and feel.* and
  the sheet's new title.

## Verification

- `ClickFeelTests` (21): the tap cycle and its reverse, each pattern's row, every meter's own row is
  All, Custom after a tap, 2 & 4 only in 4/4, Offbeats needs a subdivision and falls back to All without
  one, each meter's groupings and its own first, a grouping accents each group's first beat, keeps the
  pattern or turns Custom into All, a grouping that doesn't fit is ignored, a new meter keeps
  subdivision and swing, a loaded bar keeps its row, swing needs Eighths or Sixteenths, the agreed
  ratios, and the chip's summary.
- `MetronomeTimelineTests` (+6): hard-swung eighths land 16 000 frames after the beat at 120 BPM, swung
  sixteenths move every second tick, triplets and strums don't swing, a swung tick lights when it
  sounds, a grouping change waits for the downbeat, and a withdrawn bar keeps the row's downbeat.
- `MetronomeSetupTests` (+4) and `ExercisePlanFinaliseTests` (+1): a grouping stored only when it
  isn't the meter's own, kept by a meter save and dropped by a new meter, ignored when it no longer
  fits, lost alone when it can't be read; *Save as exercise*'s plan writes the row and grouping and a
  plain plan writes nothing.
- `MetronomeBeatRowUITests` (2): a tap cycles a beat and the chip reads Custom; Downbeat fills the row;
  7/8's 4+3 is selected and 2+2+3 moves the accents.
- Screenshots on the simulator (iPhone 17, Blood Moon dark): the stopped and edited 4/4 row, Offbeats
  with Eighths playing, 7/8 in 2+2+3 stopped and playing, 12/8 rolling, 4/4 with Sixteenths, the sheet's
  two halves, and the display-only dots in the practice colour. Two defects found and fixed: the
  grouping chips' dots ran into 2+2+3's chip edge, and the rolling lane was cut off hard at the margin.
- **On Tomisin's iPhone, 2026-11-30**, all passed: a tap heard on the next beat; the ghost's level
  against the subdivision tick (kept at 0.4); 2 & 4 and Offbeats with Eighths, the dots between the
  beats lighting; Light, Medium and Hard swing with Eighths and with Sixteenths; 7/8 regrouped to
  2+2+3 while playing, landing on the downbeat; 2 & 4 under Deep withdrawal, its downbeat-only bars
  silent; 12/8 rolling; VoiceOver on a beat; and *Save as exercise* from an edited row, its
  command-tempo preview playing the row. Tomisin: *"a very valuable feature even without what's to
  come next."*
