# ADR 0371 — While a run plays, a line in place of the staircase

- **Status:** Accepted 2026-12-16. After the pass on the phone, Tomisin said *"I'm happy with how it's set
  up now, let's push and open a pr"*, then asked to *"mark the three ADRs as accepted"*: this one, 0369
  and 0372. Its three calls stand as built: loops get the line too (D4), *to N* names the top of the run
  (D3), and the bigger-board frame comes off the canvas. Proposed 2026-12-15. Tomisin asked for it after
  reviewing the 1.7 canvas's playing view (row 6): *"you don't really need to see the ramp, seeing the bpm
  basically does the same job! The ramp is useful as a tool to view how the exercise is going to go at
  the start but I guess when doing the exercise all you really need is the bpm you're on, what it's
  moving to next and when it's about to change."* A bigger board in the freed space was drawn beside it
  and turned down (*"we won't change to a bigger board version"*). Built on
  `pocket-548-playing-line-and-chords`. **Amended 2026-12-16, before it was accepted.** In Tomisin's pass
  on the phone, the playing screen kept the tempo small at the top, above an empty space under the board
  where the staircase had been. They had expected row 6's frame: the board first and a big tempo under it. Their
  call: *"layout change with step marks, pass it to track 1. remember though with the tempo moving below
  the board, this means the board can shift up slightly"*. D5 now puts the tempo under the board, and D7
  adds the step marks.
- **Date:** 2026-12-15
- **Amends:** ADR 0366 — **D3** (*the run screen keeps its staircase*) holds while a run is stopped or
  paused. While it plays, the line takes the staircase's place (D1). The sheet's staircase, and its
  lighting of the open row's phase, are unchanged. · ADR 0131 — **§3**: the staircase pre-light no
  longer shows, because nothing draws a staircase while the run plays. The caption carrier is now the
  line under the tempo, not the tempo's caption (D2). It is still text, so still the accessible carrier
  (§3a). The drill-surface edge, the window (§2) and the words are unchanged.
- **Amended by:** ADR 0382 (2026-12-22) — D4: on an iPad on its side a run has two panes. Paused there, the
  staircase stands beside the drill, not under the tempo (D1, D5), and the step marks stay under it (D7). The
  tempo grows with the drill's card, past 76 pt (D5). In one column, and on the iPhone, all of it stands.
- **Relates to:** 0363 D7 (the metronome's playing view: *+2 in 3 bars, to 120*, whose words this shares)
  · 0221 (the four phases and their names) · 0367 (holds in whole phrases, which the line counts down) ·
  0052 (the count-in, unchanged) · 0353 D1 (the metronome's tempo size, which the run's tempo takes, D5) ·
  0369 D5 (the run screen's chord card, which stays above the board)
- **Schema:** none. Nothing stored changes.

## Context

While an exercise plays, the run screen shows the big BPM, the drill and, under them, the whole
staircase, with the plateau being played lit. The staircase is a planning tool: it shows the run's shape
before Start, which is why ADR 0366 pinned a copy of it over the rows of the Practice Settings sheet.
While playing, reading it means looking away from the board and working out where the lit bar sits.

The metronome solved the same problem in ADR 0363 D7. Its ramp panel went, and one line under the tempo
says what the ramp does next: *+2 in 3 bars, to 120*. Tomisin, seeing the exercise drawn that way on
the 1.7 canvas, asked for the run screen to say only the tempo now, what it moves to and when.

## Decision

| # | Decision |
|---|---|
| **D1** | **No staircase while a run plays.** The exercise run screen and the loop run screen draw their staircase while stopped, as today, and while **paused**, with the plateau reached lit. While playing, the line in D2 is there instead. |
| **D2** | **One line under the tempo says what the ramp does next.** It names the phase, then the step and how far away it is: *Command · +5 in 3 bars, to 100*. On the run's last plateau, *Back off · ends in 4 bars* (or whichever phase is last). A run that is one plateau at command reads *Command · ends in 16 bars*. The count is rounded up, so *in 1 bar* holds until the step. The line is read from the ramp's own counter, the one that steps the tempo, so the words and the step agree. In the warning window, ADR 0131's warning takes the line's place, in the practice colour, as it took the caption's: *Speeding up to 95*, *Backing off to 85*, *Last bar*. The caption above (*BPM · Andante · 16ths*) keeps its words throughout. |
| **D3** | **_to N_ names the top of the run** (Tomisin's call, built as recommended): the reach, or command when Reach is off. This is what the metronome's line names, its ceiling (0363 D7), so *to N* means one thing on both screens. It is named only while the step heads toward it, so a back off says its step alone, as the metronome's does below its summit. The step itself already says the next tempo (*+5* from 90), so naming the next step again would repeat it. |
| **D4** | **Loops get the line too** (Tomisin's call, built as recommended). A loop's tempo is a percentage and its holds are passes: *Command · +5% in 2 passes, to 100%*, and *Back off · ends in 1 pass*. A loop's tempo-change warning (0131 §7, *last pass at 85%*) is still deferred, so the line runs to the step. When §7 is built, its words take the line's place as D2's do, not the staircase's. The rest of the loop's playing readout stays: *of original tempo*, *loop N* and the note card. |
| **D5** | **While a run plays, the tempo is under the board** (amended 12-16, Tomisin's call). The board comes first, at its size, moved up into the space the tempo left. Under it: the tempo at the metronome's size (76 pt, 0353 D1's), its caption, the line (D2) and the step marks (D7). The chord card (0369 D5) stays above the board, as row 6 drew it. The count-in's countdown holds the tempo's place at the same size, so nothing moves when the climb begins, and the line and the marks start on the first bar. **Paused**, the tempo stays where it is and the staircase shows under it (D1), so nothing jumps when Pause is pressed. The loop run screen, which has no board, takes the same tempo size, line and marks; its *of original tempo*, *loop N*, note card and count-in overlay stay. The drill surface's beat dots and edge and the recording status stay. *First built as "everything else stays, in today's order": the tempo small above the board, and the space the staircase left empty under it.* |
| **D6** | **The words are shared.** The step's wording (*+5 in 3 bars*, *, to 100*) is one function used by the metronome's line and the run's line, so they cannot word a step differently. What the run's line adds is the phase and *ends in*. Both are pure and unit-tested. |
| **D7** | **Step marks say how far through the run** (12-16, Tomisin's call). Under the line, a row of short marks, one per step of the run (each plateau), filled up to the step being played, in the staircase's two weights. They are read from the counter that steps the tempo, so a mark fills on the bar the line names the next phase. They share the width when a run has many: the longest run, 22 steps (seven rungs each for warm-up, reach and back off, and command), still fits the SE. A run of one step shows none. They show only while the run plays: paused, the staircase says it. VoiceOver reads *Step 3 of 8*. One layout, and no setting. |

### Rejected

- **A bigger board in the freed space.** Drawn beside the line on the canvas (12-15) with the board at
  more than twice its height and the notes named in their dots. Tomisin kept today's board.
- **Keeping the staircase while playing, smaller.** A shape still has to be read. The line says the same
  thing in words.
- **_to N_ as the next step.** The first drawing read *+5 in 3 bars, to 95* from 90. The *+5* already
  says 95.
- **The warning beside the line rather than in place of it.** Two lines would then say the same step,
  one of them changing in the last bar.
- **A Practice Settings switch to keep the staircase while playing.** Tomisin raised it on the phone pass
  (12-16), then chose the step marks: one layout, and how far through the run without a shape to read.

## Consequences

- **The run screens:** `ExerciseRunView` and `LoopRunView` show the staircase only when stopped or
  paused, and a `RunRampLine` under the tempo while playing. The exercise's caption is plain text again,
  since the warning now goes to the line. The staircase's pre-light (`warningNextPlateau`, `nextIndex`)
  has nothing left to light and goes.
- **The words:** `RampStepWords` holds the step's wording. `MetronomeStageWords.rampLine` calls it and
  says exactly what it said before. `RunRampWords` adds the phase and *ends in*, from
  `CommandRamp.phaseRanges`, the same split the staircase captions its phases by.
- **The manual:** the run screen's playing state says the line, not the staircase.
- **The canvas:** the bigger-board frame comes off row 6 (call (c), agreed when this ADR was accepted).
  This ADR records that it was turned down.

## As built (the tempo under the board and the step marks, 12-16)

- **`ExerciseRunView`'s live readout** is the chord card (when the chords play), the drill surface, then
  `liveTempo`: the tempo, its caption, `RunRampLine` and, while playing, `RunEngineStepMarks`. The count-in
  draws its countdown in the same `RunTempoFigure`, in the practice colour.
- **`RunTempoFigure`** draws a run's tempo in `TempoReadout.stopped.font`, the metronome's 76 pt, fixed as
  the metronome's is; the caption and the line under it still scale with the text size. `LoopRunView`'s
  percentage uses it too.
- **`RunStepMarks`** (`Pocket/Core/Audio/`) is pure: a count and how many are filled, from the plateau
  count and the current plateau. The engine's `runStepMarks` reads it from the training ramp and
  `currentRampPlateau`, `nil` while counting in, as `runRampWords` is. The loop reads it from
  `model.currentPlateau(in:)`. `RunStepMarksRow` draws it as capsules up to 18 pt wide, at the staircase's
  0.95 and 0.25.
- **The drill surface** is one accessibility container with the identifier *Run drill surface*, its parts
  still read one by one, so a UI test can measure the tempo against it.

## Verification (12-16)

- **Unit tests:** `RunStepMarksTests` (7): the marks fill bar by bar through a four-step run; a mark fills
  on the bar the line names the next phase; which marks are filled and what VoiceOver reads; none before
  the first bar and all past the end; none on a one-step run; the longest run is 22 steps; a loop counts
  passes. With `RunRampWordsTests` and `MetronomeTempoEntryTests`: 19 tests, 0 failures.
- **Mutants:** 4 on `RunStepMarks` (filled off by one, one step given marks, no clamp at the end, one mark
  too many filled) and 2 on the screen (the tempo back above the board, the marks kept while paused). Each
  failed the assertion it targeted.
- **UI test:** `RunPlayingLayoutUITests`, on A Minor Pentatonic and on the seeded *Verse riff* loop. While
  playing, the marks read *Step N of M* under the tempo, the exercise's tempo is under the board and no
  staircase shows. Paused, the staircase is under the tempo, the marks are gone and the tempo hasn't moved.
  Stopped, the run's tempo is gone. Beside it, `ExerciseBandUITests` (with the chord card over the board),
  `ExerciseClickUITests`, `PracticeRunUITests`, `PracticeSettingsSheetUITests` and `RunRepeatsUITests`
  passed: 10 tests.
- **Screenshots** on the iPhone 17 at the default size, playing, paused and stopped, on the exercise and
  the loop. On the **SE at the largest text size**: the board is whole at the top and the tempo under it,
  and it doesn't move on Pause. The caption and the line wrap to two rows each, so the line's second row
  and the marks sit behind Pause and stop until the screen is scrolled; paused, the staircase is below the
  fold, and its phase captions truncate as they do on the stopped screen. The loop fits whole.
- **Not checked:** dark mode, VoiceOver on a phone, and the phone pass this was built for.
