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
- **Relates to:** 0121 (the note rate a command tempo is bound to: here the fastest note's, D6) · 0332 (the
  reach step sized by note speed, which reads that rate) · 0340 (its *Techniques* row stays last of the
  editing rows) · 0253 (no Hear in the editors, D8) · 0189 D4 (why a tie isn't a `FretTechnique` case)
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
2. **Write a tab** (D9): its own branch, on the lengths and ties D1–D5 built.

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

### Open, not decided here

- **0121's question for one faster note** (D6). Adding a single sixteenth to a run of eighths with a
  measured command now offers *Keep note speed*, which halves the command, or *Re-measure*. Both are honest
  under the fastest-note rate, but neither may be what a player adding one fast note expects. Built as
  0121 already asks; Tomisin to confirm.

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
- Slice 2 reuses `NoteLength`, `DrillRowRhythm` and the marks layer for the writer.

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
