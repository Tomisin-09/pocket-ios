# ADR 0336 — One neck editor: Draw your own joins Name the notes and Write a tab

- **Status:** Accepted. Decided with Tomisin on 2026-12-03 (one editor, techniques, the guide as it is,
  the guitar neck reopened) and 2026-12-04 (D4, D5, D6 and the three slices). From his phone notes of
  2026-12-02. Built in three slices: `pocket-506-one-neck-editor`, `pocket-507-drill-bends-and-vibrato`
  and `pocket-508-guitar-neck-and-names`, each stacked on the one before.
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
- **Amended by:** ADR 0341 (A length per note, and ties, 2026-12-05) — **D2**'s bar lines are drawn where
  the notes' lengths add up, not from the meter and one subdivision. **D4**'s subdivision that keeps the
  notes becomes *All notes* beside a *Length* that sets one note at a time; it still keeps the notes.
  **D3**'s whole bars, open under *Open* below, stay, finished in twelfths of a beat. A tie joins *Rest*.
  The rest of 0336 stands.
- **Amended by:** ADR 0337 (Draw your own puts the neck first, 2026-12-04) — **D7**'s parked Watch neck
  is taken for its look: *Watch it on the neck* draws the same guitar neck, with bare empty spots, and the
  strings that move stay parked. **D8**'s order changes: the neck comes first and the preview last, still
  alone in its row, and Draw your own's row sits straight under the neck with the marks under it, **D1**'s
  one editor drawn in two pieces for it. **D2**'s ↶ ↷ become the writer's bordered buttons. The guide moves
  onto the neck's row, with its key and scale on one sheet. **D7**'s inlays are left out beside a dot. The
  rest stands.
- **Amended by:** ADR 0420 (Strings hammered apart, a quarter bend, and a slide off, 2026-12-28) — **D6**: a drill's note can also hold a
  quarter bend and a slide off, as two more optional keys, drawn on the board while the note is played. The payload stays at version 1.
  The rest stands.
- **Relates to:** 0107 (the guide, kept exactly as it is) · 0234 D3, D4 (the numbered notes either side,
  reused) · 0230 (Into it, reused without its lead-ins) · 0231 (*Take note N out*, the writer's form of
  it reused) · 0288 (bend releases and pre-bends, slice 2) · 0293 (the stutter: D8 removes Draw your
  own's half) · 0254 (Watch's own guitar neck, still parked) · 0070 (nothing here grades) · 0253 (no
  Hear in the exercise editors until real guitar audio; D6's Hear rule waits for it) · 0189 (an additive
  optional key is ordinary work, so slice 2 keeps payload version 1)
- **Schema:** none in slice 1: a drawn join goes in `FretNote.technique`, encoded since 0065 build 2.
  Slice 2 adds four optional keys to `FretNote` inside the exercise's payload blob (D6), and the payload
  stays at version 1 (see *As built*). No SwiftData change in any slice.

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
| **D6** | **Bend and Vibrato in Draw your own** (slice 2). A drill note gains a bend (½, whole or 1½ steps, with 0288's release and pre-bend) and vibrato, as optional keys on `FretNote`: an older payload decodes unchanged, and an older build ignores them and plays the fret. The run screen draws them on the step being played (the 2026-07-28 rule), with the marks Name the notes draws, and the row shows them on the chip. **When Hear returns, it plays a bent note as the pitch it lands on** (a release lands back on its fret), and **vibrato isn't heard** (Tomisin, 2026-12-04): the synth can't bend a note, and a stepped glide would sound like two. *Corrected 2026-12-04:* this decision was asked as if Draw your own had a Hear. It hasn't since ADR 0253 D1 took Hear out of the exercise editors, and 0253 D3 brings it back only with real guitar audio. Nothing in an exercise sounds today, so slice 2 builds no Hear; the rule stands for that day, and `FrettedNote.sounding` already follows it. **Not covered: a release join** between two taps (ADR 0296). Stored, it would need a new `FretTechnique` case, which an older build can't decode, failing the whole drill: an enum value an older reader doesn't know, the class of failure 0189 D4 names for SwiftData's columns. The bent note's own *Release* (`7b9r7`, 0288) covers the same playing. |
| **D7** | **A guitar neck for all three editors** (slice 3). The board, fret wires, strings that thicken towards the low E, inlays on the wood: the look from 2026-11-19's mockup that 0308 turned down for naming. **Note names become a switch** for what the dot grid did better. Name the notes, the writer and Draw your own change together, since they share the view. Watch's own neck (0254, strings that move) stays parked. |
| **D8** | **The editor is Form rows** (0293 D1). The preview, the subdivision, the row, the guide, the neck and the controls each sit in a row of their own, so a row that changes height no longer re-measures one tall cell that holds the preview, which redraws every frame. Draw your own's half of 0293's stutter goes; the chord drill editor's half stays its own branch. |

### The slices

1. **Draw your own on the shared editor** (D1 to D5, D8): the row, the + with no cap, the subdivision
   that keeps the notes, drawn joins. No stored change.
2. **Bend and Vibrato** (D6): the new `FretNote` keys, the marks on the run screen and the row. (No Hear:
   see D6's correction.)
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

- **A part-full last bar** (D3). *Closed 2026-12-05 by 0341 D7: it stays a whole bar.* Proposed: it plays as a whole bar, the missing slots silent, so the
  loop keeps beat 1 on the click. The other way is a loop exactly as long as its notes, which a generated
  run of an odd length already does, and which moves the downbeat on each pass. Slice 1 builds the
  proposal unless Tomisin chooses otherwise.
- **The Names switch's default and scope** (slice 3). Proposed: one switch shared by the three editors,
  on by default, so Name the notes reads as it does now. **Built as proposed, Tomisin to confirm**
  (2026-12-04): each is one constant, `AppSettings.neckShowsNamesDefault` and `neckNamesShared`, so either
  changes in a line. Unshared, each editor keeps its own under its voice's id.
- ~~**Whether a drill's payload version goes to 2** (slice 2).~~ Closed 2026-12-04: it stays at 1. See
  *As built*, slice 2.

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

**Slice 2** (2026-12-04, `pocket-507-drill-bends-and-vibrato`, stacked on slice 1's PR):

- **The keys.** `FretNote` gains `bend`, `release`, `preBend` and `vibrato`, all optional and encoded only
  when set, under the names `FrettedNote` writes (0288 D3), so a bent note reads the same in a drill's
  payload as in a piece's. A plain note encodes byte for byte as before. `FretNote.fretted` reads them as
  `FrettedNote`'s decoder does (`bend` first, a size outside ½ to 1½ steps as none), and
  `marked(like:)` writes them back.
- **The payload stays at version 1.** Nothing reads `FretboardDrill.version` on decode, a missing optional
  key decodes as `nil`, and an older build's synthesized decoder ignores keys it doesn't know. Per ADR 0189
  an additive optional field is ordinary work, not a schema event, so a bump would buy nothing. **The one
  cost:** an older build that saves a bent drill writes it back without the bends. That only bites on a
  downgrade, since nothing syncs a drill between devices yet.
- **The editor** offers *Bend*, *Pre-bend*, *Release* and *Vibrato* in Draw your own
  (`NeckEditorParts.drawing.bends`) and leaves out the release join (`releaseJoins`), its fifth *Into it*
  choice and the hints that name it. A rest before a note is called a rest (`NeckEditorVoice.emptyBefore`),
  where Name the notes says "isn't named yet".
- **The row** writes the marks after the fret as tab does (`b9`, `b9r`, `pb9`, `~`), chips widening to fit,
  and says them in full to VoiceOver.
- **The run screen** draws the bend's ghost, arc and arrows and the vibrato wave over the note being
  played (`BendCue`), and the static board widens to keep a bend's landing fret in view. The editor's
  drawing moved into `BendMarks`, which both use; the editor renders pixel for pixel as before (eleven
  shapes compared against a baseline taken first, and failing when the ghost's size was changed).
- **Fixed on the way:** `plottedPositions` keyed a dot by the whole `FretNote`, technique included, so a
  Legato fret hammered once and picked once drew two translucent dots on top of each other. It keys by
  string and fret now, and so do the dashed rings where the fingers just were.
- **Checked:** `FretNoteMarksTests` (a literal pre-slice-2 drill decodes unchanged and writes back key for
  key, every bend shape round-trips, one dot per fret), an archive export and restore keeping the bends,
  and new `DrillDraftTests`. Hosted-window shots of the run board on a held bend, a release with
  vibrato, vibrato alone and a pre-bend, and of the editor. Owed: a device pass, and a store written by
  an older build opened in this one.

**Slice 3** (2026-12-04, `pocket-508-guitar-neck-and-names`, stacked on slice 2's):

- **The look** (D7). `FretNeckBoard` takes a `look`: the dot grid, which *Watch it on the neck* keeps
  (0254 stays parked), or a guitar's neck, which `NeckNoteEditor` asks for, so all three editors change
  together. `NeckWood` draws it under the spots in the board's own coordinates: the board from the nut on,
  its far end rounded; a wire in the gap between each two frets, so a spot sits between its wire and the
  one before, as a fretted note does; the inlays on the wood at the frets `FretboardGrid` marks (one
  between the G and D strings, two at 12 and 24), which take the place of the inlay row under the board;
  and the strings, 1 to 2½ points, thicker towards the low one, a bass taking the thick end. Colours are
  ink at an opacity, as the surface roles are, so it reads on both canvases and in every theme.
- **What sits on the wood.** An empty spot is no dot, only its name. Two things changed from the
  2026-12-03 mockup, both seen in the first shots: a string ran through every name and read as a strike
  through it, so the board is drawn opaque and a name sits on a patch of the same wood that hides the
  string under its letters; and the strings start at the nut, so the open column, off the wood, keeps the
  grid's faint ring (an open string's *o*) rather than reading as a second column of string names beside
  the letters. A placed note or a guide's dot sits on a disc of wood, so a see-through fill doesn't show a
  string through it.
- **Names** (D7). A pill at the right of the instrument row, *Names on* or *Names off*, toggles every empty
  spot's name; a placed note always says its name, and VoiceOver says every spot's either way. The editor
  reads the setting for itself (`NeckNamesSetting`), so the three owners pass nothing new; Draw your own
  gains the instrument row, with only the pill in it. A `-uiTesting` launch clears it, as it does the
  chord picker's page.
- **Checked:** `NeckWoodTests` (string widths, a spot between its wires, the inlays' frets and places, the
  default and the shared key), five mutants caught by the tests aimed at them; a UI test that the pill
  turns names off and they stay off when the sheet opens again. Hosted-window shots of the three editors
  before and after, names on and off, dark and light. Owed: a device pass, and the editors' manual figures
  (on the reshoot list, not shot here).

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
