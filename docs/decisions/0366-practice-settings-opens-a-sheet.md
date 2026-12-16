# ADR 0366 — Practice Settings opens a sheet, with the staircase over the rows

- **Status:** Accepted 2026-12-14 (*"build the sheet first"*), and built on
  `pocket-542-practice-settings-sheet`. Tomisin asked for it that day, after the phone pass of ADR 0365:
  *"with how click and I'm guessing backing opens up a new sheet, should we do the same with practice
  settings for the ramp? That way, there's more space to view the changes to the ramp without the
  fretboard or other settings in the way?"* The mockup came first (*"go, loops too, mockup first"*).
  Having seen it, Tomisin took the four calls as recommended (*"I agree with all four"*):
  - the sheet is full height only (D2);
  - the run screen keeps its staircase (D3);
  - Done only closes the sheet (D4);
  - Command's row is the one open first (D5).
- **Date:** 2026-12-14
- **Amends:** ADR 0221 — D1's disclosure goes. Practice Settings becomes a row that opens a sheet. The
  four rows move into the sheet, under a staircase of the sheet's own, which lights the open row's
  phase (D1, D2). The run screen's staircase stops lighting a phase (D3). *As built*'s *"Command's row
  is the one open when Practice Settings expands"* now applies to the sheet's first opening (D5). The
  rows and their controls stand, as do D2 to D10 and where each edit goes. · ADR 0365 — D2's
  *"Backing becomes a fold like Practice Settings when a second row joins it"* has lost its model,
  because Practice Settings is no longer a fold. What Backing becomes with a second row is left to
  the slice that adds that row.
- **Amended by:** ADR 0371 (2026-12-15) — D3: the run screen's staircase shows while the run is
  stopped or paused. While it plays, one line under the tempo says what the ramp does next. The
  sheet's staircase and the rest of D3 stand.
- **Relates to:**
  - 0057: setup edits wait for *Save changes* or Start.
  - 0077 §3 and 0130 §4: a block preview's panel writes straight to the model.
  - 0129: a block preview draws the ramp fitted to its block.
  - 0258: a row says its value, and the rest sits behind it.
  - 0365 D3: the Click row opens Time & feel, whose edits wait the same way.
- **Schema:** none. Nothing stored changes.

## Context

ADR 0221 made Practice Settings a disclosure on the run screen, holding four rows, one per phase. While
a row is open, the staircase lights that row's phase: *"This is what ties a control to the bars it
changes."* The staircase sits under the panel. On most drills there is a card above the panel, and
since ADR 0365 there is a section below it:

- **above the panel:** the drill's own card, which is a fretboard, a strum lane or a chord progression;
- **below the panel, before the staircase:** the Backing section.

So once a row is open on a drill with a card, the staircase is below the bottom of the screen. The bars
light up where they can't be seen. To see what a change did, you scroll down to the staircase, then
back up to the row to change it again.

The Click row (0365 D3) works another way. It is a row on the screen that says its value, and it opens
a sheet for the editing. The detail sheets have worked like that since 0258.

The mockup is row 3 of the 1.7 canvas, *Practice Settings as a sheet: exercises, loops, a routine's
block* (`https://claude.ai/artifact/NosRVuD9zQaBGYXC2FY85T`). It shows five screens:

- an exercise's run screen with the row;
- the sheet with Command open;
- the sheet with Back off open;
- a loop's sheet;
- a routine's block preview.

## Decision

### D1. Practice Settings is a row that opens a sheet

The disclosure's header becomes a row, on every screen that has the panel:

- an exercise's run screen, while stopped, both in the library and in a routine;
- a loop's run screen, while stopped;
- a routine's block preview, for an exercise and for a loop.

The row shows **Practice Settings**, the summary the closed panel shows today (*76 → 90 · reach 95 ·
back to 85 BPM*), and a chevron. Tapping it opens the sheet, and the four rows leave the screen. Closed,
the row looks like today's closed panel, so a screen where nobody opens it looks as it does now.

### D2. The sheet: the staircase pinned over the four rows, at full height (Tomisin's call)

- **Title and button:** **Practice Settings**, with **Done**, as Time & feel has.
- **At the top, not scrolling:** the staircase. It draws the same ramp as the screen's staircase, with
  its length line (0221 D10). It lights the open row's phase as 0221 D1 says: that phase's bars at
  full weight, the rest dimmed, and its caption in the tint.
- **Under it, scrolling:** the four rows of 0221 D1, unchanged:
  - Warm-up, Command, Reach and Back off;
  - switches on the three optional phases;
  - one row open at a time;
  - the same controls, captions and words.
- **Full height only.** At half height, the pinned staircase would leave less room than one open row
  needs, so the row's controls would have to scroll in a small space. Time & feel is full height too.
- **Swiping down** does the same as Done.

### D3. The run screen keeps its staircase (Tomisin's call)

The staircase shows the run at a glance before Start. While the run plays, it shows where the run has
got to, and pre-lights the next plateau when a tempo change is coming (0131). If you had to open a
sheet to see the shape, the sheet would hide the screen the shape describes.

The screen's staircase no longer lights a phase, because rows only open in the sheet now. On the
screen it always looks the way it does today when the panel is closed.

### D4. Done only closes the sheet; the edits belong to the screen (Tomisin's call)

The sheet edits the same values as today's panel, and the edits go to the same place:

- **On a run screen:** the edits belong to the setup.
  - They wait for *Save changes* or Start, and leaving the screen loses them (0057). The Click row's
    edits in Time & feel work the same way (0365 D3).
  - If the setup has changed when the sheet closes, *Save changes* shows under the screen's staircase.
  - In a routine there is no *Save changes*, so Start commits the edits, as it does now.
- **On a block preview:** each edit is written to the exercise or loop and saved as it is made, as
  today's panel does (0077 §3, 0130 §4). That screen has no Start to commit on.

There is no Cancel, because today's panel has none. On a run screen, leaving discards unsaved edits. On
a block preview, you undo an edit by changing it back, as now.

### D5. Command's row opens first (Tomisin's call)

- **First opening:** when the sheet first opens on a screen, Command's row is open and its plateau is
  lit, as when the panel first expands today (0221 *As built*).
- **Opening it again:** the sheet keeps whichever row was open when it closed, as the panel does today
  when it's collapsed and expanded again.
- **The switches** work as they do now:
  - a switched-off row doesn't open;
  - switching a phase on opens its row;
  - switching off the open row closes it.

### D6. Loops use the same sheet

A loop's sheet shows tempos in % of original and holds in passes (0221 D8), and its length line counts
passes.

### D7. What doesn't change

- **The rows:** their ranges, captions and words, Reset to auto, and the switches (0221 D2).
- **The summary line**, which now sits on the row.
- **Where the edits go** (D4).
- **A block preview's fitted ramp** (0129). Command's hold still says *24 bars in this session* when
  the session has fitted the hold to its block.
- **The staircase:** how it is drawn, how it lights, and its length line.
- **While a run plays**, Practice Settings isn't drawn, as now.
- **What's free and what's Pro.**

### D8. Words

- **The row:** **Practice Settings**, with the summary as its line. VoiceOver reads it as *Practice
  settings*, with the summary as its value and the hint *Shapes each phase of the run*. That matches
  the Click row, which reads as *Click* with its summary as its value (0365 D8). Today the summary is
  read as part of the label.
- **The sheet:** **Practice Settings** and **Done**.
- **The manual:** the Practice Settings passage says to tap **Practice Settings**, where it now says the
  panel *opens onto one row per phase*. The staircase's line *While a row is open, that phase's bars
  are lit* moves to the sheet.

## Not decided here

- **Holds that step by the drill's length.** Tomisin raised this the same day. It is a separate ADR,
  because it changes a row's controls, not where the rows are.
- **What Backing becomes with a second row** (0365 D2). This is left to the slice that adds Drone,
  Groove or Chords.
- **Changing the ramp while a run plays.** The setup is edited while stopped, as now.

## Alternatives rejected

- **Keep the disclosure, and draw the staircase above it.** The drill's card would still be on top. On
  a fretboard drill, an open row and the staircase still wouldn't fit on one screen together.
- **Pin the staircase to the top of the run screen while the panel is open.** It would stay in view,
  but it would take the same room from a screen that also holds the card, Backing and the review bar.
  It would also cover the card as the screen scrolled.
- **A half-height sheet** (D2, Tomisin's call). See D2.
- **Drop the staircase from the run screen** (D3, Tomisin's call). The shape of the run would no longer
  be visible before Start without a tap.
- **Done saves, and Cancel discards** (D4, Tomisin's call). This would add a second way to save beside
  *Save changes*, which the Click row's sheet doesn't have. A block preview would also need a copy of
  the settings to throw away.
- **A sheet for each phase.** The switches need all four rows under one staircase, and so does the
  lighting, which moves from phase to phase.

## Consequences

- **`PracticeSettingsPanel` loses its disclosure.** Its header becomes the row (`PracticeSettingsRow`).
  Its rows move into a new `PracticeSettingsSheet`, under the staircase. Each host's `showSettings`
  now presents the sheet, and the screen's staircase stops taking `highlightedPhase`.
- **The sheet is built from the panel's bindings and closures.** The hosts' edit paths, clamps and
  saves don't change.
- **Two test classes change.** `ExerciseClickUITests` and the manual's shoot class
  (`ManualExerciseShots`) open the panel inline today, and are rewired to open the sheet.
- **The manual changes in three places:**
  - the Practice Settings and staircase passages in `exercises.md`;
  - the line in `reference/practice.md` that calls Practice Settings *a disclosure, collapsed by
    default*;
  - the figure `exercises/practice-settings`, which becomes the sheet. `exercises/run-setup` shows the
    closed panel, which the row looks like, so it is reshot only if it now looks different.

## Build

One slice, because the four screens share the panel.

1. `PracticeSettingsRow`, and `PracticeSettingsSheet` with the staircase pinned above the rows.
2. The four hosts, and the exercise run screen in a routine.
3. **Tests.** A UI test on an exercise's run screen: open the sheet, change Command's hold, close with
   Done, and find *Save changes* and the new length on the screen. A second UI test on a block preview:
   a change made in the sheet is stored straight away. The rows' words come from `RampSummary`, which
   is already tested.
4. **Screenshots** in light, dark and the largest text size: the row; the sheet with each row open, for
   an exercise and a loop; and the block preview. Two things to check on them:
   - at the largest text size, on the smallest phone the app supports, the pinned staircase leaves the
     rows room;
   - a tempo typed in the sheet stays clear of the keyboard.
5. The manual and its figure.

### As built

- **The host builds the panel once** and hands it to both `PracticeSettingsRow` (its summary) and
  `PracticeSettingsSheet` (its rows), so the row and the sheet can't word the run differently. The
  sheet takes the screen's own `RoutineStairs` and lights the open phase on its copy, so the two
  staircases are the same drawing.
- **The sheet's staircase is capped at the first accessibility text size.** Build step 4's check found
  it: at the largest size on the iPhone SE, its signpost, captions and two-line length line took nearly
  half the screen, and an open row had a sliver to scroll in. Capped, it takes under a third, and the
  open row's controls show whole. The rows keep every size, and so does the screen's own staircase. The
  same cap fixed the chord card in ADR 0363.
- **A typed tempo stays in view.** With the number pad up, the rows scroll the field just above it.
  The app's keyboard checkmark sits over that row's **+** while you type, as it does on other screens.
- **`ExerciseClickUITests` needed no change.** It only finds the row, by the start of its label, which
  still reads *Practice settings*. The two new tests are `PracticeSettingsSheetUITests`.
- **The figure `exercises/practice-settings` becomes a `screen`**, the sheet at full height, and its
  marker says so. It is reshot with the 1.7 figures, once every slice is built; until then the filed
  image is still the open panel.
- **On the phone**, 2026-12-14 (Tomisin, iPhone 16 Pro, a Debug build of this as merged with ADR 0367's
  two slices on top): *"I'm happy with all the other features as well"*.
