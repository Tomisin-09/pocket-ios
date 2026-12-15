# ADR 0371 — While a run plays, a line in place of the staircase

- **Status:** Proposed 2026-12-15. Tomisin asked for it after reviewing the 1.7 canvas's playing view
  (row 6): *"you don't really need to see the ramp, seeing the bpm basically does the same job! The ramp
  is useful as a tool to view how the exercise is going to go at the start but I guess when doing the
  exercise all you really need is the bpm you're on, what it's moving to next and when it's about to
  change."* A bigger board in the freed space was drawn beside it and turned down (*"we won't change to a
  bigger board version"*). Built on `pocket-548-playing-line-and-chords`. **Three calls are Tomisin's,
  built as recommended until answered:** whether loops get the line too (D4), what *to N* names (D3), and
  taking the bigger-board frame off the canvas.
- **Date:** 2026-12-15
- **Amends:** ADR 0366 — **D3** (*the run screen keeps its staircase*) holds while a run is stopped or
  paused. While it plays, the line takes the staircase's place (D1). The sheet's staircase, and its
  lighting of the open row's phase, are unchanged. · ADR 0131 — **§3**: the staircase pre-light no
  longer shows, because nothing draws a staircase while the run plays. The caption carrier is now the
  line under the tempo, not the tempo's caption (D2). It is still text, so still the accessible carrier
  (§3a). The drill-surface edge, the window (§2) and the words are unchanged.
- **Relates to:** 0363 D7 (the metronome's playing view: *+2 in 3 bars, to 120*, whose words this shares)
  · 0221 (the four phases and their names) · 0367 (holds in whole phrases, which the line counts down) ·
  0052 (the count-in, unchanged)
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
| **D5** | **Everything else on the playing screen stays.** The board keeps its size. The big tempo, its caption, the drill surface with its beat dots and edge, and the recording status stay where they are, in today's order. The count-in keeps its big countdown on an exercise and its overlay on a loop. The line starts on the first bar. |
| **D6** | **The words are shared.** The step's wording (*+5 in 3 bars*, *, to 100*) is one function used by the metronome's line and the run's line, so they cannot word a step differently. What the run's line adds is the phase and *ends in*. Both are pure and unit-tested. |

### Rejected

- **A bigger board in the freed space.** Drawn beside the line on the canvas (12-15) with the board at
  more than twice its height and the notes named in their dots. Tomisin kept today's board.
- **Keeping the staircase while playing, smaller.** A shape still has to be read. The line says the same
  thing in words.
- **_to N_ as the next step.** The first drawing read *+5 in 3 bars, to 95* from 90. The *+5* already
  says 95.
- **The warning beside the line rather than in place of it.** Two lines would then say the same step,
  one of them changing in the last bar.

## Consequences

- **The run screens:** `ExerciseRunView` and `LoopRunView` show the staircase only when stopped or
  paused, and a `RunRampLine` under the tempo while playing. The exercise's caption is plain text again,
  since the warning now goes to the line. The staircase's pre-light (`warningNextPlateau`, `nextIndex`)
  has nothing left to light and goes.
- **The words:** `RampStepWords` holds the step's wording. `MetronomeStageWords.rampLine` calls it and
  says exactly what it said before. `RunRampWords` adds the phase and *ends in*, from
  `CommandRamp.phaseRanges`, the same split the staircase captions its phases by.
- **The manual:** the run screen's playing state says the line, not the staircase.
- **The canvas:** the bigger-board frame comes off row 6 if Tomisin agrees (call (c)). This ADR records
  that it was turned down.
