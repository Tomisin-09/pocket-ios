# ADR 0421 — A scale can go root to root

- **Status:** Accepted 2026-12-28, from Tomisin that day: *"with the A natural minor scale, the upper octave starts and ends on the minor
  3rd (C) which technically makes this a C major scale. I also realised if you select both octaves, when the scale is going down notes,
  it makes it sound like a C major scale since it starts from the minor 3rd. I know it's generally played like this in practice but i
  feel like any scale whether it's a lower octave or upper octave or it's a returning pattern, should generally start from the root...
  should we provide that option i.e. starting and ending on a root, what are your suggestions?"* I suggested D1 to D3 and D5, and they
  said *"build all four ideas"*. The calls marked **mine** were made while building, for Tomisin to confirm or overturn. **They kept
  every one they were asked about, on 2026-12-29.** Built on `pocket-625-root-to-root-and-the-modes`, with ADR 0422.
- **Date:** 2026-12-28
- **Amends:** ADR 0338 — **D2**: root to root, Upper goes from root to root too, not down from the box's highest note. **D3**: the
  alternative it turned down is built. What it found against it, that most boxes hold one octave from root to root, is answered by such a
  box having no Lower or Upper to choose. *Start from the lowest root note* isn't shown for a run that starts there anyway. The rest
  stands, and so does every run saved before this. ADR 0091 — **D3**: which shape is the most common where two share the root (D7).
- **Relates to:** 0065 (the generated runs) · 0116 (a bass box runs root to root already) · 0367 (how a
  run comes round, unchanged) · 0036 (a String-backed field with a forgiving decode) · 0189 (an additive optional key keeps version 1)
- **Schema:** `ScaleRun.rootToRootRaw` and `ArpeggioRun.rootToRootRaw`, a `String` read as `RootToRoot`, and decoded as `never` when
  absent or unknown. Payload version 1.

## Context

A generated run plays a box: every note of the scale under the hand. A box's highest note is wherever the last string runs out, and it's
seldom the root. A natural minor's most common shape tops out on C. Up and back, it turns round there, so the way down is C B A G: C major,
to the ear. Its upper octave (0338) runs from C to C, which is C major altogether.

Players do practise whole boxes, to know the shape. But a scale is heard from its root, and whole octaves are how it's usually asked for.
The London College of Music's electric guitar grades say *2 octaves to be played ascending and descending*, and, at grade 6, *A natural
minor: 1 octave in 5 different fingerboard positions* (its technical requirements, read 2026-12-28).

How much of a box that keeps, over every scale, box and key the generator makes:

| | Scale boxes | Root to root leaves out |
|---|---|---|
| Two octaves from root to root | 456 of 1,140 | 6 to 15% of the box |
| One | 684 | 50 to 55% |

A scale's **most common shape** is always one of the first kind, in every scale and key.

## Decision

### D1 — *Root to root*, a switch in Advanced

Over **Octaves**, for scales in the box layout and arpeggio boxes on a guitar. On, a run goes from the shape's lowest root to its highest,
and back to it. Off, it plays the whole shape, as before. A line under it says what that comes to: *Two octaves, A up to A and back.*, or
*A up to C and back.*

- **Lower** and **Upper** are each root to root too, and meet on the root in the middle. Upper in A natural minor was C to C, and is A to A.
- **Sequences, rhythm and repeats** work on the notes that are left, as they did.
- **Bass has no switch.** Its boxes run root to root already (0116). Nor do the layouts that span the neck, which are patterns of their
  own.

### D2 — A new exercise has it on where that costs a note or two, and off where it would cost half

On in the two shapes of the five that hold two octaves from root to root, the most common one among them, and off in the other three, where
A natural minor's would be 8 of 17 notes and never reach either E string. Go from shape to shape and it follows, until the player turns it on or
off. Then it stays as they put it, in every shape.

### D3 — An exercise already made plays as it did

It has no key for this, and reads as off. Turn it on in **Edit shape**.

### D4 — A shape with one octave in it has no octaves to choose

Turned on there, **Octaves** and **Which octave** go, and the line says why: *One octave, A up to A and back. It's all this shape holds.*
This is what 0338 D3 had against an Upper that ran root to root: on those boxes it would play the same notes as Lower.

### D5 — *Start from the lowest root note* shows only where it changes something

Root to root starts there, so it isn't shown (**mine**). It isn't shown on a bass scale either, where it never did anything: a bass box
starts on its root (**mine**, found while building).

### D6 — The closed Advanced row says only what's unusual (**mine**)

*Whole shape* in a shape where a new run goes root to root, *Root to root* in one where it doesn't, and otherwise nothing.

### D7 — A scale's most common shape is the same one in every key (**mine**)

Two shapes have Lydian's root at the same fret of the low E string. One goes on up the string from it, as major's does, and one reaches
back from it. 0091 D3 didn't say which it is, so the badge went by the order they're counted in: the one that reaches back in nine keys,
and the other in F, F♯ and G. The minor arpeggio did the same, and in A had the badge at frets 2 to 5 and not on the shape at 5 to 8. It's
the one that goes on up, in every key. Of the 19 scales and 12 arpeggios only those two change, and an exercise already made keeps its
shape.

Found while adding Lydian to Finish the scale (0422 D3), where its most common shape sat three frets below the one Make the mode makes.

## Alternatives not taken

- **On everywhere.** Three of the five shapes would lose half their notes, and with them the reason to learn the shape.
- **Every shape made two octaves long,** by going past the box. That's another fingering, and the shape is what's being learned.
- **Exercises already made changed too.** They'd play something else than what was practised, without anyone asking.
- **Start and end anywhere.** Two more things to set, for a run that Draw your own already makes.

## Consequences

- `RootToRoot` holds the choice, and `BoxRun` what a scale's run and an arpeggio's share about it, pure. An older build ignores the key and
  plays the whole shape, and if it saves the run the choice is lost, as with any additive key.
- `ArpeggioRun`'s bass half moved to `ArpeggioRun+Bass.swift`, for length, as `ScaleRun`'s had.
- The built-in presets that hold a scale or an arpeggio make new exercises, so theirs go root to root too, in the shapes D2 says.

## Verification

- `RootToRootTests`: in every scale, box and key, and every arpeggio, a run starts and turns round on the root, spans whole octaves,
  leaves out no note between them and no root. A new one does it exactly where the box holds two octaves, and the most common shape always
  does. A run saved before plays the notes it always did, spelled out fret by fret.
  Each scale and arpeggio has one most common shape, whatever the key.
- `BoxOctaveTests` (0338) still holds what a whole shape's Lower and Upper are.
- `OneOctaveUITests`: a new scale and a new arpeggio open with it on and say so, a shape with one octave opens with it off, and turned on
  there it takes Octaves away. A bass arpeggio isn't asked.
- **Tried by Tomisin, 2026-12-29, all working:** A natural minor up and back, root to root and as the whole shape; its upper octave; a
  shape that holds one octave; an arpeggio; and a scale made before this, which plays as it did.
