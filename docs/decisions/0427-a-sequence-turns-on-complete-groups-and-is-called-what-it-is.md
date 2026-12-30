# ADR 0427 — A sequence turns on complete groups, and is called what it is

- **Status:** Accepted 2026-12-29, from Tomisin that day: *"I've spotted an issue when it comes to sequences and it's most glaring when
  you use the A minor pentatonic as a case study. When the sequence is in 3rds, it's actually does it in groups of 4ths and sometimes 5ths
  and when it's in 4ths, they are in groups of 5ths or more … Maybe it needs a better name? However for all sequences apart from straight,
  I've noticed that when it reaches the end of the scale and the pattern can't go beyond the last note, that note just repeats itself until
  the sequence is reversed. How can we resolve this?"* They chose how it turns (D1), the names (D2) and that exercises already made turn
  the new way too (D5). D3 and D4 are two of four ideas I offered, and they took all four; ADR 0428 is the others. The calls marked **mine**
  were made while building, for Tomisin to confirm or overturn. Built on `pocket-628-sequences-turn-cleanly`, with ADR 0428.
- **Date:** 2026-12-29
- **Amends:** ADR 0108 — a pattern stops at its last complete group (D1), and two of the five have a second name (D2). ADR 0334 — **D1**: its
  *A minor pentatonic · fret 5 · in 3rds* is *· skip one* now. ADR 0367 — **D2**: a run in a sequence comes home whether it rests or not.
  ADR 0414 — **D2**: one pass of a run in a sequence has no home note to add, and practised, it plays that note twice as it goes round.
- **Relates to:** 0341 D4 (a tie holds a note on) · 0313 (a board that plays chords) · 0381 and 0416 (the guitar picks each slot) · 0367 D4 to
  D6 (holds go by the drill's length) · 0123 (a note is spelled by its key)
- **Schema:** none. The same values are kept.

## Context

**The top wobbled.** A pattern went on through the groups the top of the scale cut short. Groups of three over five notes went *1 2 3,
2 3 4, 3 4 5, 4 5, 5*, and came down the same way backwards. So round the turn it was *3 4 5 4 5 5 5 4 5 4 3*: the top note five times in
seven, before the run got away from it.

**Two of the names weren't true.** *In 3rds* plays each note and then the one two above it, and *In 4ths* the one three above. In a scale of
seven notes those are 3rds and 4ths. A pentatonic leaves two of the seven out, so there they're mostly 4ths and 5ths. In semitones:

| | Two notes up | Three notes up |
|---|---|---|
| Major, minor and the modes | 3 or 4 | 5, and once 6 |
| Harmonic and melodic minor, and their modes | 3 or 4 | 4, 5 or 6 |
| The two diminished | 3 | 4 or 5 |
| The two pentatonics | 5, and once 4 | 7, and once 8 |
| Blues | 2 to 5 | 4 to 8 |
| The two bebop | 2 to 4 | 3 to 5 |

A 3rd is 3 or 4 semitones, and a 4th is 5.

## Decision

### D1 — Complete groups, and both ends twice

A sequence goes up in complete groups and stops at the last one, which ends on the top note. It comes back through all of them, backwards. In
3rds over five notes: *1 3, 2 4, 3 5*, then *5 3, 4 2, 3 1*, and round again.

So the top note is played twice where it turns, and the lowest twice where one pass meets the next. Left out at either end, the groups would
slip against the click: in pairs, every second pass would begin on the *and*.

- **One way** is the way up.
- **A run that rests** (0367) is home before the rest, as it was. Going straight on, it's home too now.
- **Straight** isn't a sequence, and is as it was: up and back with no note twice.

### D2 — A jump is called a 3rd only where it is one

| | Two notes up | Three notes up |
|---|---|---|
| Scales of seven notes | **In 3rds** | **In 4ths** |
| The two diminished | **In 3rds** | **Skip two** |
| The pentatonics, blues and bebop | **Skip one** | **Skip two** |

The menu, the closed **Advanced** row, VoiceOver and a new exercise's name all go by it. **Groups of 3** and **Groups of 4** say what they do,
so they're the same everywhere.

### D3 — The line under Sequence says its notes

*A D, C E, D G and so on, up and back.* It's the run's own first three groups, spelled by its key, so it's right in every scale, shape and
octave. When three are all there are, or there are fewer, nothing goes on. Straight has no line.

### D4 — A note picked twice in a row shows on the board

The board lights a place on the neck, so the same note twice looked like one long one. Now its dot nearly fades out on the second pick and
comes back, in about a tenth of a second. That's at both ends of a sequence, and in a drill you've drawn, wherever a note comes twice.

- **A tie doesn't**, since it's one note held on (0341 D4).
- **Nor does a board that plays chords**, where a place can stay lit from one chord into the next (**mine**).
- **It fades, and doesn't shrink**, so it's as good with Reduce Motion on, where Hear and Watch still walk the board (**mine**).

### D5 — An exercise already made turns the new way, and keeps its name

Its notes are worked out from its settings each time it's played, so there's nothing to convert. One called *A minor pentatonic · fret 5 · in
3rds* is still called that (0334 D5).

## What it does to a run's length

A pass that comes all the way home is more often a whole number of bars, and a drill that is has its holds read in complete passes (0367 D6).
So some runs are longer, mostly in quarters, which is where a new exercise starts. Take a run of 36 bars in 4/4: three steps of 4 to warm
up, 16 at command, 4 at reach and 4 to back off. With G major at fret 2 and A minor pentatonic at fret 5, it becomes:

| | Quarters | Eighths | Triplets | Sixteenths |
|---|---|---|---|---|
| G major, *In 3rds* | 78 | 36 | 36 | 36 |
| G major, *Groups of 4* | 144 | 72 | 56 | 48 |
| A minor pentatonic, *Skip one* | 63 | 36 | 30 | 36 |
| A minor pentatonic, *Groups of 4* | 96 | 56 | 36 | 36 |

144 bars is seven and a half minutes at 76 BPM. Tomisin was shown this, and chose complete passes over a tempo that changes partway through
one.

## Alternatives not taken

- **The top note once.** It's one note fewer to hear, and the groups come away from the click (D1).
- **Going on past the shape** to finish the last groups. The shape is what's being learned.
- **One name everywhere, *Skip one* in major too.** *In 3rds* is what players call it, and there it's true.
- **Leaving exercises already made as they were.** Two turns in one app, and the old one was the fault.

## Consequences

- `SequencePattern` makes the groups, and says what each pattern is called over a scale. `SequencedRun` holds what a scale's run and an
  arpeggio's share: the cycle, the names and the line. Pure, both of them.
- `FretboardDrill.picksAgain(at:after:)` is the board's rule, and `PickedAgainDip` the dip, drawn over the lit dot alone.
- An older build plays the old turn from the same exercise.

## Verification

- `ScaleSequenceTests`: each pattern written out, and the lengths it fits. `SequencedRunTests`: over every shape of every scale and arpeggio
  in A, on both instruments, a sequence misses no note, comes back exactly as it went up, and plays nothing twice in a row but its two ends;
  Straight plays as it did; each name is held to the semitones between the notes played.
- `PickedAgainTests`: the dot dips where the recorded guitar picks the note it's still on, and nowhere else.
- `SequenceUITests`: the row, its line, and a choice kept through the editors' other settings.
- Filmed on the run screen, sixteenths at 42 BPM: the top note's dot fades on its second pick and is back a tenth of a second later, and so
  does the lowest note's where one pass meets the next. The first note of the run doesn't. In the editor it's the same, and in **Watch** with
  Reduce Motion on.
- **Owed:** Tomisin's ears on A minor pentatonic in *Skip one* and *Groups of 4*, G major *In 3rds*, and an exercise made before this.
