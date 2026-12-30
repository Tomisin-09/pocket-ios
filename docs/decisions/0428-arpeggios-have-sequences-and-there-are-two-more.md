# ADR 0428 — Arpeggios have sequences, and there are two more of them

- **Status:** Accepted 2026-12-29. Asked while settling ADR 0427 whether I'd improve anything else about sequences, I offered four things,
  and Tomisin took them all: *"we'll implement them all, there's no rush"*. These are the last two. Built on
  `pocket-628-sequences-turn-cleanly`, with ADR 0427.
- **Date:** 2026-12-29
- **Amends:** ADR 0108 — two things it left for later, arpeggios and more patterns, are here.
- **Relates to:** 0116 (a bass arpeggio's two octaves) · 0334 D1 (a new exercise's name) · 0036 (a String-backed field with a forgiving
  decode) · 0189 (an additive optional key keeps version 1) · 0338 and 0421 (one octave, and root to root)
- **Schema:** `ArpeggioRun.sequenceRaw`, kept under `sequence`: a `String` read as `SequencePattern`, absent when it's straight. Two more
  values of `SequencePattern`, `sixths` and `triads`. Payload version 1.

## Context

0108 gave scales five orders to play their notes in, and named what it was leaving out. An arpeggio is a run over a box as a scale is, and
playing one in groups of three is how its inversions are learned: *A C E, C E G, E G A*. Of the patterns it left out, two are in every method
book: a scale in 6ths, and the chord on each of its notes.

## Decision

### D1 — An arpeggio has **Sequence** too

In **Advanced**, where a scale has it, on a guitar and on a bass: **Skip one**, **Skip two**, **Groups of 3** and **Groups of 4**. No
arpeggio is 3rds or 4ths all the way up, so they're never called that (0427 D2). It turns as a scale does, says its notes the same way, and
is in a new exercise's name: *A minor 7 arpeggio · fret 5 · groups of 3*.

An arpeggio already made has none, and plays as it did.

### D2 — **In 6ths**, and **In triads**

- **In 6ths** is each note and the 6th above it: *G E, A F♯, B G*. For scales of seven notes, where every one of them is a 6th, minor or major.
- **In triads** is the three-note chord on each note: *G B D, A C E, B D F♯*. For scales of seven notes and the two diminished, where every
  other note is a 3rd, so what's built on each is a triad.

### D3 — A run is offered what it can play, and what's chosen is kept

A sequence has to reach every note of the run, in two groups or more. 6ths over a single octave would leave out the two notes in the
middle, so they need two octaves. A major triad's one octave is four notes, enough for *Skip one* and *Groups of 3*.

It goes by the notes the run has, and not the octaves asked for. **Root to root** in a shape that holds a single octave is one octave, so it
has no 6ths. Two of the triads' shapes, a major's second and a minor's first, are only five notes, so they have no *Skip two*.

Change the scale, the shape or the octaves to where the sequence chosen doesn't fit, and the run goes straight and the menu says
**Straight**. The choice is kept with the exercise, and plays again when it fits.

## Alternatives not taken

- **Offering them all, and going straight where one doesn't fit.** A menu that says *In 6ths* over a run that isn't.
- **Dropping a choice that doesn't fit.** Trying one octave, or a pentatonic, would lose it.
- **6ths in a pentatonic.** The note five above is an octave.
- **Starting from the top, or groups of a size you choose.** Still 0108's to come back to, if they're asked for.

## Consequences

- An older build plays an arpeggio's sequence and the two new ones straight. Asked, `main`'s own code drops an arpeggio's when it saves, as
  with any additive key, and keeps a scale's until its shape is edited there.
- `SequencePattern.choices(over:count:)` and `played(over:count:)` are the rule, and everything asks them: the menu, the run, the name and
  the line.

## Verification

- `SequencedRunTests`: what each kind of run is offered; a choice kept while it can't be played; an arpeggio with no key plays and is kept as
  it was; one this build doesn't know plays straight and loses nothing else.
- `DrillContentFuzzTests`: an arpeggio's sequence is among the content no editor makes.
- `SequenceUITests`: an arpeggio's sequence outlives a change of rhythm, *Skip one* reads *In 3rds* once the scale is Major, and 6ths come back
  with the second octave.
- **Owed:** Tomisin's ears on G major *In 6ths* and *In triads*, and an A minor 7 arpeggio in *Groups of 3*.
