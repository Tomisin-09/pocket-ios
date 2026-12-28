# ADR 0341 — A length per note, and ties, in Draw your own and Write a tab

- **Status:** Accepted. Decided with Tomisin on 2026-12-05, from the phone notes taken after using ADR
  0336–0338: a pivot exercise (*2b 3+2+1*) whose last bar is ♩ ♪♪ ♪♪ ♩ with a tie couldn't be drawn,
  because every note of a drawn run was one length. Tomisin chose ties in the first pass, and rhythm in Write
  a tab optional per tab (mockup boards 1, 4 and 5, https://claude.ai/artifact/JuhSp5ahjyUyRj4Vd4z3ab). The
  third of four builds from those notes: rename (0339), techniques (0340), rhythm and ties, chords. Two
  slices: Draw your own on `pocket-515-rhythm-and-ties`, then Write a tab on a branch of its own.
- **Date:** 2026-12-05
- **Amends:** ADR 0065 — build 2's **grid narrowing**: a drawn drill is no longer always an even grid. It
  can carry a length per slot (D5 here), from which every note's beat is worked out; an even run stays the
  grid, stored as before, and arbitrary beats per note stay deferred. T4's versioned value blob stands, at
  version 1. ADR 0336 — **D2**'s bar lines *"drawn from the meter and the subdivision"* are drawn where the
  lengths add up (D2 here). **D4**'s new subdivision that keeps the notes becomes *All notes* beside
  *Length* (D1 here), still keeping the notes. **D3**'s whole bars, built as proposed and open since, stand
  and are finished in twelfths of a beat (D7 here). The rest of 0336 stands. ADR 0337 — **D5**'s order:
  *Length*, where the subdivision was, moves from under the marks to between the row and ↶ ↷ (D1 here). The
  rest of D5 stands.
- **Amends:** ADR 0235 — **D1**'s *order only, no durations* now holds for a tab on *None*; a tab with a
  time signature has a length per note (D9 here). **D4**: with a time signature the bar lines come from the
  lengths and *\| Bar line* gives way to *Rest* and *Tie*; the bars placed by hand are kept and come back
  with *None*. A section still starts at a note, and with a time signature that can be partway through a
  bar. **D5**: a tab with a time signature is drawn spaced by length, with stems, beams and ties under the
  strings; a bar too long for a row has the row to itself, squeezed, rather than breaking at the edge.
  D5's rows by section, whole bars and captions stand, and so does all of D4 for a tab on *None*.
- **Amends:** ADR 0236 — **D9**: a tab with a time signature has lengths, so its PDF draws it spaced by
  length with its rhythm under the strings. Its plain text stays in order and evenly spaced, takes its bar
  lines from the lengths, and says it can't show how long each note lasts. MusicXML, Guitar Pro and MIDI
  stay out (not decided here); a tab on *None* exports as before.
- **Amended by:** ADR 0420 (Strings hammered apart, a quarter bend, and a slide off, 2026-12-28) — **D4**, **D9**: a note that slid off
  has nothing left to hold on, so *Tie* isn't offered on the note after it. The rest stands.
- **Relates to:** 0121 (the note rate a command tempo is bound to: here the fastest note's, D6) · 0332 (the
  reach step sized by note speed, which reads that rate) · 0340 (its *Techniques* row stays last of the
  editing rows) · 0253 (no Hear in the editors, D8) · 0189 D4 (why a tie isn't a `FretTechnique` case) ·
  0225 D10 (*order only* stands for a piece and a song's tab: D9 is for a written tab)
- **Schema:** two optional keys in the `templatePayload` blob, no store change. `FretboardDrill.lengths`, an
  array of twelfths of a beat, one per slot, written only when the run is uneven; `FretNote.tied`, `true` or
  absent. The payload's `version` stays 1, as it did for 0336's bends.

## Context

Draw your own stored a drill as 0065 T4 narrowed it: an evenly gridded list of notes and rests with one
`notesPerBeat`. Every note was the same length, so the only way to write ♩ ♪♪ was eighths with a rest after
the quarter, which is a different thing to play, and a tie couldn't be written at all. Tomisin's example
came from a real tab: the last bar of a pivot exercise, with a held note tied over the beat.

Write a tab has the opposite gap. It has no rhythm, only the notes in order and the bar lines the player
places, and its *The tab so far* spaces every note evenly. Tomisin: rhythm there "would be cool", as long as
a tab can still be written without one.

## Decision

| # | Decision |
|---|---|
| **D1** | **A length per note** (board 1). The Subdivision picker becomes ***Length***: ♩ *Quarter*, ♪ *Eighth*, 3 *Triplet*, ♬ *16th*. It sets the **picked** note's length, or a rest's, and the length it shows **sticks** for every note placed after it at the +, so a run of eighths stays eighths without a tap per note. With the + lit it sets the next note only. ***All notes*** gives every note and rest the length shown, keeping the notes, which is 0336 D4's whole-run change moved beside the control it belongs to. Nothing is longer than a beat: a longer note is a note and a tie (D4). *Length* sits between the row and ↶ ↷, under the notes it changes, with a caption saying what it acts on (*of note 4, and the next you place*). The + chip shows the length the next note gets. |
| **D2** | **Bar lines where the lengths add up.** A bar line is drawn before the first slot that starts in a new bar. A note that runs over a bar line isn't split: the line falls after it. The header says how short the last bar is when it isn't full: *2 bars · 6 notes · ½ beat short*. |
| **D3** | **The rhythm under the chips** (board 1), just enough to read it: a stem under each note; one beam joining the notes shorter than a beat that fall in the same beat, a second between two sixteenths; a flag on such a note with no partner; a 3 under the middle of a beat's triplets; and under a rest, its length in beats (*½*). A rest breaks a beam. Not an engraver: no rest glyphs, no note heads, no splitting at the beat. The rule is the pure `DrillRowRhythm`. |
| **D4** | **Tie** (Tomisin, 2026-12-05: in the first pass), beside *Rest*. On a picked note it ties it to the note before, when that is a note on the **same string and fret**, and a second tap unties it; it's off anywhere else. At the + it **holds the note before on**: a copy of it, tied, at the length in hand. A tied note is held, not struck: the chip writes it as tab does, `(7)`, under an arc from the note it's held from, and says *tied to note 3*. A tie can't meet *Into it*, since a join needs another fret (`NeckJoin`'s `.sameFret`). A tie goes when the note before it moves, is taken out, or has a note put in front of it, as a join does. A tied note can carry a bend or vibrato: a held note bent or shaken. On the run board the dot stays lit with no trail into it, as a note played twice already does, and the board's spoken summary says *held*. |
| **D5** | **Stored as two optional keys, and an even run as before.** `FretboardDrill.lengths`: one length a slot, rests included, in **twelfths of a beat** (the unit that holds a triplet and a sixteenth as whole numbers), written **only when the run is uneven**, so every drill from before this and every even drawing encode byte for byte as they did. It's a list beside `notes` rather than a key on `FretNote` because a rest is `nil` there and has a length too. `FretNote.tied`, `true` or absent. **Not a `FretTechnique` case**: an older build couldn't decode it and would lose the whole drill (0336 D6, 0189 D4). An older build ignores both keys, so it plays a mixed run evenly at its fastest note and picks a tied note again. A list that doesn't fit the notes (wrong count, a length under a twelfth) is ignored and the run plays evenly. |
| **D6** | **The tempo is counted in the fastest note** (0121's note rate). `notesPerBeat` becomes the rate of the run's fastest **note**; rests don't count, so a rest written to finish a bar can't move it. The line under *Length* says so: *Tempo is counted in eighths, the fastest note in the run.* Moving the fastest note is a rhythm change, so a drill with a measured command asks 0121's question on Save, as a new subdivision did: *Keep note speed* (the fastest notes stay at the speed measured) or *Re-measure*. |
| **D7** | **Whole bars, finished in twelfths** (0336 D3, open until now: it stays). A part-full last bar is finished with rests when the drill is stored, so every pass starts on beat 1: first whatever finishes the beat it stopped in, then a quarter rest a beat. The first can be any length (a sixteenth and a triplet in one beat leave a twelfth), which is why those rests are never shown: reading the drill back trims them (`DrillContent.keptSlots`), and opening a drill never changes it. A silent bar written on purpose stays. |
| **D8** | **What Hear does with a tie:** nothing today. Nothing in the exercise editors sounds (0253 D1). When Hear returns, a tied note isn't struck again: it lengthens the note it's held from. |
| **D9** | **Rhythm in Write a tab, optional per tab** (Tomisin, 2026-12-05; board 5, slice 2). A ***Rhythm*** row under the tab's title opens a sheet: ***None***, today's tab, with the bar lines the player places, or one of `TimeSignature.presets`, with *The first note falls on* (a stepper in eighths, for a pickup). With a time signature the bar lines come from the lengths, so *\| Bar line* gives way to *Rest* and *Tie*; *Length* works as in D1; the header says *bar 4, beat 4*; *The tab so far* and the reading view (board 4) space notes by length, with D3's stems, beams and ties under the tab staff, and wrap by whole bars. Hand-placed bars are kept while rhythm is on and come back with *None*. Notes written before rhythm was on start as eighths. A tie stays drawn with *None* (it still means "don't pick it again"). **No key**: a key only matters for a staff of note heads, which the app doesn't draw. The PDF can draw the rhythm; plain-text tab can't, and stays as it is. A change of meter partway through a tab isn't in this pass: such a tab stays on *None*. Stored as optional fields on `WrittenTabPayload`, which an older build ignores. |

### The slices

1. **Draw your own** (D1–D8): `pocket-515-rhythm-and-ties`, stacked on `pocket-513-exercise-rename` (#501).
2. **Write a tab** (D9): `pocket-516-tab-rhythm`, stacked on slice 1 (#502), on the lengths and ties D1–D5
   built.

### Not chosen

- **Dotted lengths.** The tab Tomisin was copying writes a held note as two tied notes; a dotted quarter
  would have him convert them into one himself. A tie writes what the tab says.
- **Half and whole notes on the control.** Four lengths fit one segmented row, and a longer note is a tie,
  as above.
- **A beat stored per note** (0065 T4's original `{string, fret, beat}`). Positions are worked out from the
  lengths, so a note can't overlap the next or leave a gap that isn't a rest.
- **The length as a key on `FretNote`.** A rest is `nil` in `notes` and has a length too.
- **A grid of the fastest note with "held" slots.** An older build would play the lengths right but strike
  every held slot, and a triplet with a sixteenth needs twelve slots a beat.
- **`notesPerBeat` left as the player's choice.** It would no longer say what the run plays, and 0332's
  reach step reads it as the note speed.
- **Splitting a note at a bar line or a beat.** Correct for an engraver, but a drill's row is for writing,
  and the tie that a split needs would be one the player didn't write.
- **Length and Tie in Name the notes.** Its notes are taps on a recording, each at its moment in the
  song: the timing is the audio's, not a length set by hand. Not asked; not decided here.

### Settled after the build

- **0121's question for one faster note** (D6): **kept as it is** (Tomisin, 2026-12-06, after the phone
  pass). Adding a single sixteenth to a run of eighths with a measured command offers *Keep note speed*,
  which halves the command, or *Re-measure*, as any change of the note rate does.

## Consequences

- `FretboardDrill` gains `lengths` and `FretNote` gains `tied`; `activeNoteIndex`, `lengthInBeats`,
  `beatOffset`, `paddedToWholeBars` and `rebarred` read the lengths when a run is uneven and keep the grid
  arithmetic when it isn't (`FretboardDrill+Lengths`, with `NoteLength`). `DrillContent` keeps `lengths`
  and `ties` beside `labels`, through every insert and removal; `DrillDraft+Rhythm` holds *Length*, *All
  notes* and *Tie*. The run board and the preview walk the lengths through `activeNoteIndex` and need no
  change of their own.
- `FretboardDrillEditor` draws *Length* (`FretboardDrillEditor+Length`), *Tie* (`drill.tie`) and the rhythm
  marks (`DrillRowRhythmMarks`, over the strip from each chip's bounds). The Subdivision picker is gone from
  Draw your own; Generate's *Rhythm* rows are unchanged.
- `DrillLengthsTests` covers the stored shape, the walk, whole bars, the draft's lengths and ties, and the
  row's rule. `DrawYourOwnLayoutUITests` finds *Length* between the row and ↶, the preview straight under a
  shut *Techniques*, and writes ♩ ♪ ♪ (♪) ♬ ♬ with a tie and reads it back from the row.
- The manual's Draw your own paragraph says *Length*, *All notes* and *Tie*. Its figures join the reshoot
  owed for 0336–0340.
- Slice 2 reuses `NoteLength`, `DrillRowRhythm` and the marks layer for the writer. The draft's *Length*,
  *All notes*, *Rest* and *Tie* move from `DrillDraft` onto any `RhythmicRowContent`
  (`NoteRowDraft+Rhythm`), which `DrillContent` and `TabContent` both are; `NoteLengthControl` is the one
  *Length* row both editors draw. `TabMeter` is a tab's time signature and pickup, counted in twelfths;
  `DrillRowRhythm` takes a pickup and the x/8 beat groups from it. `TabContent` keeps `lengths`, `ties` and
  `meter` beside its labels, bars and sections, and `WrittenTabPayload` stores them as optional keys,
  written only when a note isn't an eighth, a note is tied, or a meter is set.
- The writer gains the *Rhythm* row and `TabRhythmSheet`, *Length* under the strip, *Rest* and *Tie* in
  place of *\| Bar line*, the header's *bar 4, beat 4* and a tally (`TabWriterView+Rhythm`). The strip draws
  the marks layer over its chips. `PieceStaff.staff` lays a tab with a time signature out by length, as
  lines, beams, ties and text: `TabStaffView` draws them in the reading view and *The tab so far*, and
  `TabPDF` draws the same marks on the page. `TabDocument` carries the staff for the PDF and its plain
  text says what it can't show.
- `TabRhythmTests` covers the meter's arithmetic, the content's lengths and ties through every edit, the
  payload read both ways, the staff's spacing, wrapping, ties and rests, and the export.
  `MyTabsUITests+Rhythm` picks 4/4, writes ♩ ♪ (♪) and a rest, and reads the tab back in the list and the
  reading view.
- The manual's My tabs passage says *Rhythm*, *Length*, *Rest* and *Tie*; its figures join the reshoot.

## As built

**Slice 1**, `pocket-515-rhythm-and-ties` (branched from `pocket-513-exercise-rename`, moved onto main at
92aca2b once #501 merged). Hosted in
the app on the iPhone 17 simulator (iOS 26.5), New scales ▸ Draw your own: ♩ on E3, ♪ on A5 and A7, *Tie*
at the +, then ♬ on A5 and A7. The row reads a stem on the quarter, the two eighths beamed, the held `(7)`
beamed with the two sixteenths under a second beam, the tie's arc over 3 → 4, and *1 bar · 6 notes · 1 beat
short*; the + shows ♬; *Tempo is counted in sixteenths, the fastest note in the run.* Note 4 picked, *Tie*
lit; *All notes* at ♩: six quarters, a bar line after note 4, the tie kept, *2 bars · 6 notes · 2 beats
short*, *Tempo is counted in quarters*.

Verified: lint `--strict` clean; PocketLogic 5,200/0 with the 27 new `DrillLengthsTests`;
`DrawYourOwnLayoutUITests` 3/3, its new `testALengthPerNoteAndATie` included; check-manual green (C16 on
the back edges in 0065, 0336 and 0337). Mutants, each caught on the assertion written for it: the walk
reading the even grid whatever the lengths failed the walk's four steps; rests counted in the rate
failed *a sixteenth rest moved the rate*; a tie allowed onto another fret on the same string failed both
tie tests. Device pass by Tomisin on 2026-12-06, on the phone build of this branch: *"I love it! I feel
like it fits perfect!"* Not verified: an older build opening a drill with lengths (it should ignore both
keys, as it does 0336's bends); CI's iOS 18 run; the manual's figures, which join the reshoot.

**Slice 2**, `pocket-516-tab-rhythm` (stacked on slice 1, #502). Driven on the iPhone 17 simulator (iOS
26.5), Toolkit ▸ My tabs ▸ +: *Rhythm* reads *None*; the sheet lists *None* and the seven meters, and 4/4
brings *The first note falls on · Beat 1*. Back in the writer, *| Bar line* gives way to *Rest* and *Tie*,
and *Length* sits under the strip. ♩ G2, ♪ G4, *Tie*, *Rest* gives the chips *G2*, *G4*, *(G4)* under an
arc and a rest, a stem on the quarter, the two eighths beamed, *½* under the rest, the header *Note 5, new ·
bar 1, the and of 3* and the tally *1 bar · 3 notes, 1 rest · 1½ beats short*. The list row says *3 notes,
1 rest · 4/4*; the reading view draws the bar spaced by length with the 1½ beats left open. A busier tab,
hosted in a throwaway test (a pickup, a triplet, sixteenths, two ties, a rest, a *Chorus*),
drew the pickup as a short bar, whole bars to a row and the section on a new one, the same on screen and
in the PDF. That pass found a tied *(5)* sat a character late, centred as three characters from where
the note falls; every note is now centred where it falls, and a bar opening on a wide cell gets the
room for it, as a tie across a bar line needs (`testATiedNoteSitsWhereItFallsAndOpensABarClearOfItsLine`).

Verified: lint `--strict` clean; the strict-concurrency build clean; PocketLogic 5,224/0 with the 24
`TabRhythmTests`; `MyTabsUITests` 3/3 with the new `testATimeSignatureGivesATabLengthsAndTies`, and slice 1's `DrawYourOwnLayoutUITests` 3/3 on the shared *Length* control (`testWritingATabAddsItToMyTabs` failed once locally on eleven tabs earlier runs had left on the simulator, its row count stopping at the screen's ten, and passed with them gone); check-manual green, C16 on the new edges in 0235 and 0236 (taking
0236's out failed C16 on it). Mutants, each caught on the assertion written for it: a tied cell centred
from its left edge, and no extra lead before it, failed the tied-note test; the staff ignoring the
lengths failed *a quarter takes twice an eighth's room*; hand-placed bars shown with a meter on failed
the bar-line test; the payload dropping the meter failed the round trip; a tie allowed onto another fret
failed *a tie holds the same places only*. Not verified: the device pass (owed); an older build reading
a tab with rhythm (it should ignore the three keys and show a rest as an unnamed note); CI's iOS 18 run;
the figures, which join the reshoot.
