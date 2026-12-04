# ADR 0336 — One neck editor: Draw your own joins Name the notes and Write a tab

- **Status:** Accepted. Decided with Tomisin on 2026-12-03 (one editor, techniques, the guide as it is,
  the guitar neck reopened) and 2026-12-04 (D4, D5, D6 and the three slices). From his phone notes of
  2026-12-02. Building on `pocket-506-one-neck-editor`, slice 1 first.
- **Date:** 2026-12-04
- **Amends:** ADR 0251 — its rejected *"Name the notes' Into it control in the drill editor"* is taken
  (D5 here). **D2**'s *"never stored"* now covers only the automatic joins: a join the player draws is
  stored on the note, in the field that already holds a slide. **D1** stands, as the default a drawn join
  overrides, and so do D3 to D5. ADR 0235 — **D9**, *"one editor, two users"*: three now, with Draw your
  own's rules in a pure draft of their own beside `TabDraft` (D1 here). D3 and D4 stand for the writer.
  ADR 0065 — build 2's authoring editor (the slot strip in beat groups, the Bars stepper, re-gridding by
  beat position) gives way to the row (D2, D3) and to a subdivision that keeps the notes (D4). T4's
  evenly gridded drill stands; slice 2 adds bends and vibrato to its notes (D6). ADR 0308 — its rejected
  *"Name the notes drawn as a guitar neck"* is reopened for all three editors, with note names as a switch
  for what the dot grid did better (D7, slice 3). ADR 0227 — **D3**'s board, the draw-your-own dot grid,
  becomes that guitar neck in slice 3. The rest of D3 stands.
- **Relates to:** 0107 (the guide, kept exactly as it is) · 0234 D3, D4 (the numbered notes either side,
  reused) · 0230 (Into it, reused without its lead-ins) · 0231 (*Take note N out*, the writer's form of
  it reused) · 0288 (bend releases and pre-bends, slice 2) · 0293 (the stutter: D8 removes Draw your
  own's half) · 0254 (Watch's own guitar neck, still parked) · 0070 (nothing here grades)
- **Schema:** none in slice 1: a drawn join goes in `FretNote.technique`, encoded since 0065 build 2.
  Slice 2 adds optional keys to `FretNote` inside the exercise's payload blob (D6). No SwiftData change in
  any slice.

## Context

Three screens place notes on a neck. Name the notes and the tab writer already share one editor,
`NeckNoteEditor` (0235 D9): the neck, the three notes before and after the current one drawn numbered,
*Into it*, *Bend* and *Vibrato*. Draw your own, the hand-placed mode of the Scales, Arpeggios and run
templates, is the odd one out. `FretboardDrillEditor` has its own slot strip in beat groups, a Bars
stepper capped at 8 (`maxBars`), and a board where tapping a placed note clears it.

Tomisin's notes of 2026-12-02 came from real use. He was copying *Formation 4*, five bars of eighths,
from a tab into Draw your own set to Quarters. That is about 40 notes, and 8 bars of quarters holds 32.
The cap stopped him, and switching to Eighths afterwards would have re-gridded the notes onto their old
beats with rests between them. He asked for one editor for all three, with techniques in Draw your own.

On 2026-12-03 he agreed the editor from a mockup
(https://claude.ai/artifact/XqpL8uPYqC3T1QR5jpU6ZU), reopened the neck's look for all three, and said the
guide stays as it is: *"every note of the chosen scale or arpeggio across the neck, not a position box"*.
He also asked for the next note on the run screen and parked it the same day (backlog, *Parked*).

## Decision

| # | Decision |
|---|---|
| **D1** | **Draw your own moves onto `NeckNoteEditor`.** The same neck, the same numbered notes either side (0234 D3, D4), the same *Into it*, *Bend* and *Vibrato*. A pure `DrillDraft` holds its rules beside `TabDraft`: one open slot, a **+**; picking a note to change it; *Insert before N*; *Take note N out*. A drill note becomes a `PieceLabel` at the editor's edge and comes back as a `FretNote`. **Left out of Draw your own:** *Chords*, the ✕ mutes, *By ear*, and a lead-in inside one slot. A drill plays one note a slot, and a grace note is a note of its own at a finer subdivision. **The guide stays as it is**: every note of the chosen scale or arpeggio across the neck, roots ringed, no position box (Tomisin, 2026-12-03). |
| **D2** | **The row.** One line that keeps the current note in the middle, as the writer's strip does. Rests are chips of their own, and joins sit between chips. **Bar lines are drawn from the meter and the subdivision**, not placed by the player as a tab's are (0235 D4): a drill has a rhythm and a tab doesn't. *Rest* puts a rest in the slot and moves on. Tapping the neck on a picked note replaces it; clearing a note is *Rest* or *Take note N out*, no longer a second tap on the board. Undo and redo use the writer's history (`EditHistory`). |
| **D3** | **The + grows the run, so the cap goes.** The Bars stepper, `maxBars` and `DrillPlacement`'s grow-a-bar rule are removed. The run is as long as its notes. **It plays in whole bars** (proposed, to confirm; see *Open*): a last bar left part-full is finished with rests when it plays, so every pass starts on beat 1, as a drawn run does today. Those rests are not written into the row. Drills saved before this are whole bars already and play as they did. |
| **D4** | **Changing the subdivision keeps the notes** (Tomisin, 2026-12-04). The same notes in the same order, each with the new length; the bar lines are drawn again. Nothing is dropped. This replaces re-gridding by beat position, which put rests between the notes when going finer and dropped the off-beat notes when going coarser. |
| **D5** | **Drawn joins, with Legato's automatic ones as the default** (Tomisin, 2026-12-04). *Into it* sets how a note is reached from the note before it: a hammer-on or pull-off (the frets decide which, by 0227 D5's rule), a slide, or *Picked*. It is stored in `FretNote.technique`, which has carried `.hammerOn`, `.pullOff`, `.slide` and `.pick` since 0065 build 2 and which the run screen already draws (`LegatoCue`). A join needs the note before on the same string at another fret; otherwise *Into it* says why and offers nothing. In a Legato drill the automatic joins (0251 D1) show as the starting point, a drawn join overrides one, and *Picked* breaks one. `withLegatoJoins` already leaves a note with a technique alone, so Legato drills saved before this play as they did. |
| **D6** | **Bend and Vibrato in Draw your own** (slice 2). A drill note gains a bend (½, whole or 1½ steps, with 0288's release and pre-bend) and vibrato, as optional keys on `FretNote`: an older payload decodes unchanged, and an older build ignores them and plays the fret. The run screen draws them on the step being played (the 2026-07-28 rule), with the marks Name the notes draws, and the row shows them on the chip. **Hear plays a bent note as the pitch it lands on** (a release lands back on its fret), and **vibrato isn't heard** (Tomisin, 2026-12-04): the synth can't bend a note, and a stepped glide would sound like two. |
| **D7** | **A guitar neck for all three editors** (slice 3). The board, fret wires, strings that thicken towards the low E, inlays on the wood: the look from 2026-11-19's mockup that 0308 turned down for naming. **Note names become a switch** for what the dot grid did better. Name the notes, the writer and Draw your own change together, since they share the view. Watch's own neck (0254, strings that move) stays parked. |
| **D8** | **The editor is Form rows** (0293 D1). The preview, the subdivision, the row, the guide, the neck and the controls each sit in a row of their own, so a row that changes height no longer re-measures one tall cell that holds the preview, which redraws every frame. Draw your own's half of 0293's stutter goes; the chord drill editor's half stays its own branch. |

### The slices

1. **Draw your own on the shared editor** (D1 to D5, D8): the row, the + with no cap, the subdivision
   that keeps the notes, drawn joins. No stored change.
2. **Bend and Vibrato** (D6): the new `FretNote` keys, the marks on the run screen and the row, Hear.
3. **The guitar neck** (D7), with the Names switch, for all three editors.

Each slice is its own branch and PR, and each adds an *As built* note here.

### Rejected

- **Keeping the timing when the subdivision changes** (today's re-grid). It loses notes going coarser,
  which is the failure that started this.
- **Drawn joins only, with Legato's automatic joins removed.** Drawn Legato drills saved before this
  would lose their hammer-ons unless converted once.
- **No *Into it* in Legato.** Legato is the template a join matters most in.
- **Hear playing the fret, then the bent pitch.** It suggests the bend but sounds like two notes.
- **Look first, or everything on one branch.** The look changes all three editors at once and is the
  easiest part to judge on its own; one branch would be one very large PR.
- **Chords and double-stops in a drill.** A drill slot is one note (0065 T4); a Triads run's companions
  are generated and never stored (0313 D8).

### Open, not decided here

- **A part-full last bar** (D3). Proposed: it plays as a whole bar, the missing slots silent, so the
  loop keeps beat 1 on the click. The other way is a loop exactly as long as its notes, which a generated
  run of an odd length already does, and which moves the downbeat on each pass. Slice 1 builds the
  proposal unless Tomisin chooses otherwise.
- **The Names switch's default and scope** (slice 3). Proposed: one switch shared by the three editors,
  on by default, so Name the notes reads as it does now.
- **Whether a drill's payload version goes to 2** (slice 2). The new keys are optional either way.

## As built

**Slice 1** (2026-12-04, `pocket-506-one-neck-editor`):

- **One draft for both rows.** `TabDraft`'s slot rules moved into a generic `NoteRowDraft<Content>`;
  `TabDraft` is `NoteRowDraft<TabContent>` and Draw your own's is `DrillDraft` =
  `NoteRowDraft<DrillContent>`, so the writer's code and its 20 tests are unchanged. What only one kind
  does sits in an extension for its content: bar lines and sections for a tab, *Rest* and the
  subdivision for a drill.
- **The bridge** (`DrillDraft.swift`): `DrillContent(drill:legato:beatsPerBar:)` trims the last bar's
  padding and reads stored techniques (and, in Legato, the automatic joins) as *Into it*'s;
  `FretboardDrill.drawn(_:legato:beatsPerBar:)` writes the notes back padded to whole bars, works each
  hammer-on or pull-off out again from the frets, and in Legato stores a join the rule would make as none
  and a picked one as `.pick`. Opening a drill never changes it: only an edit writes back, and a silent
  bar at the end is kept as rests.
- **The shared editor** gained `NeckEditorParts` (Draw your own's `.drawing` leaves out Chords, the ✕s,
  lead-ins and, until slice 2, Bend and Vibrato), a `maxFret` (24 for a drill), an optional instrument
  row, and the guide (`NeckGuide`), drawn on the empty spots with the root in the run screen's amber.
  Name the notes and the writer pass none of these and draw as before.
- **A new meter keeps the notes** too: `ConfigureExerciseForm` re-pads with `rebarred(from:to:)`. The old
  re-size floored the bar count, so 8 eighths moved to 3/4 lost two notes.
- **Removed:** the slot strip, the Bars stepper, `DrillPlacement`, `FretboardDrill.resized`,
  `withBarCount`, `barCount`, `replacingNote`, `cleared` and `hasNoNotes`, with their tests.
- **Checked:** 19 `DrillDraftTests`, 5 `FretboardDrillPaddingTests`, 2 `NeckGuideTests`; three mutants
  (Legato's `.pick`, the padding trim, the subdivision) each caught. Hosted-window shots of a Scales
  drill, a Legato drill (its automatic pull-offs show as *p* between chips, with *Pull-off* lit), an empty
  drill and the guide on G natural minor. Owed: a device pass.

## Consequences

- A drawn run can be any length, and a tab copied in at the wrong subdivision is fixed by changing the
  subdivision.
- `FretboardDrillEditor` loses its slot strip, Bars stepper and board extension, and its eight call
  sites keep their arguments. `DrillPlacement`, `withBarCount` and the editor's use of `resized` go, along
  with their tests; `ConfigureExerciseForm`'s re-size on a meter change goes too, since bar lines are
  only drawn.
- The manual's Draw your own page changes in slice 1 (the row, the +, *Into it*), and its figures go on
  the reshoot list; all three editors' figures change again in slice 3.
- The chord picker's stutter (0293) is untouched; see `docs/backlog.md`.
