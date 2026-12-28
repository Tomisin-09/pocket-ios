# ADR 0338 — One octave can be the box's upper

- **Status:** Accepted. Tomisin asked on 2026-12-04, while trying Draw your own on the phone: *"for the
  generate tab, we have the option of choosing how many octaves you can select (1/2). But if you select 1,
  it always starts at the lower octave by default could we change this?"* From three options (*Choose Lower
  or Upper*, *Upper by default*, *Follow the starting note*), Tomisin chose **Choose Lower or Upper**, as
  worded: a Lower | Upper switch beside Octaves when it is 1, Upper the box's top octave measured down
  from its highest note, Lower the default so saved drills don't change, Scales and Arpeggios, guitar and
  bass, an optional key on the run. The calls this ADR added while building it are marked *proposed
  here*. Built on `pocket-510-upper-octave-triad-preview`.
- **Date:** 2026-12-04
- **Amended by:** ADR 0421 (2026-12-28) — **D2**, **D3**: a run can go root to root, Upper with it, which D3 turned down. A box that holds
  one octave from root to root then has no Lower or Upper to choose. A run over the whole shape still plays as D2 says, and so does every
  run saved before.
- **Relates to:** 0065 (build 2: the generated scale and arpeggio runs, and Octaves, 1 or 2) · 0083 S4
  (only the box layout has octaves) · 0116 (bass: a scale's two-octave box, and an arpeggio's box that
  ignores Octaves) · 0091 (the position label names the box, unchanged here, D4) · 0334 (the suggested
  name, unchanged here, D4) · 0036 (a String-backed field with a tolerant decode) · 0189 (an additive
  optional key keeps payload version 1)
- **Schema:** `ScaleRun.oneOctaveRaw` and `ArpeggioRun.oneOctaveRaw`, a `String` read as `BoxOctave`, and
  decoded as `lower` when absent or unknown. Payload version 1.

## Context

Generate's **Advanced** has **Octaves**, 1 or 2. Two plays the whole box. One has always played the box's
**lower** octave: the notes within twelve semitones of the run's first note, which is the box's lowest
root when *Start from the lowest root note* is on (the default for a run made since 2026-07-28), or its
lowest note when it's off. The top of the box had no way in short of drawing it by hand.

## Decision

### D1. *Which octave*, under Octaves, only at one

A segmented **Lower | Upper** row, **Which octave**, sits under Octaves while it reads 1. **Lower** is
what a new run opens on and what every saved run decodes to. The choice is kept while Octaves reads 2, so
going back to 1 finds it. The Advanced summary says *Upper octave* in place of *1 octave*.

*Proposed here, the row's name.* The mockup Tomisin chose from called it *Octave*. Directly under
*Octaves* that reads like a typo, so it's *Which octave*.

### D2. Upper is the box's top octave, measured down from its highest note

*Decided by Tomisin.* Upper keeps every note of the box within twelve semitones of its highest note. On
the 5th-fret A minor pentatonic, the box everyone learns, that is C to C on the G, B and high e strings:
G 5, G 7, B 5, B 8, e 5, e 8. **Lower is unchanged.** Both come from one rule, `BoxOctave.trimmed`, which
the guitar and bass boxes share, each measuring pitch on its own strings.

### D3. Upper doesn't take *Start from the lowest root note*

*Proposed here.* Upper is measured from the top of the box, so where the box starts plays no part in it.
Under Upper the toggle is hidden, and its setting waits for Lower.

The alternative was an Upper that runs root to root when the toggle is on: down an octave from the
box's **highest root** rather than its highest note. It fails on a box that holds only two roots, and
most do: 684 of the 1,140 scale boxes the generator makes (every scale, position and key), three of A
minor pentatonic's five among them. In 672 of those the highest root less an octave is the lowest root,
so Upper would play exactly what Lower plays. Measured from the highest note, Upper is always the top of
the box. The price is that it can start and end on a
note that isn't the root, C to C in A minor: the top octave as the hand finds it.

### D4. The labels name the box, not the octave

*Proposed here.* The position label (*Root on low E · Fret 5*), the *from fret N* caption and the
suggested exercise name (ADR 0334, *A minor pentatonic · fret 5*) say which box this is, and Upper picks
which octave of it plays, so they don't change with it. Followed through, Upper would rename the 5th-fret
box *fret 7*, which reads as a different box. Like *1 octave*, Upper adds nothing to the name.

### D5. Where it applies

- **Guitar scales in the box layout** and **guitar arpeggios.** The extended and 3-per-string layouts have
  no Octaves (0083 S4), so they have no Which octave either.
- **Bass scales.** A bass box is two octaves root to root (0116), so its Upper is the top octave, root to
  root, and starts on the root Lower ends on.
- **Not bass arpeggios.** They play their two-octave box whatever Octaves says (0116), so Which octave
  doesn't show there, and a choice stored on one changes nothing.

### D6. Stored as an optional key

*Decided by Tomisin: an optional key on the run.* `oneOctaveRaw` sits beside `octaves` on both runs,
String-backed (0036) and decoded as `lower` when absent or unknown, so every run saved before this plays
as it did. The payload stays at version 1 (0189). An older build ignores the key and plays the lower
octave, and if it saves the run, the choice is lost, as with any additive key.

## Consequences

- **Pure logic, unit-tested** (`BoxOctaveTests`, 13). Upper is the top of the box, with no gaps, at most an
  octave, and ending on its highest note, for every scale, position and three keys, and for every
  arpeggio quality and position. The famous box's upper octave is spelled out note for note. Lower is what
  one octave always played. Two octaves and the neck-spanning layouts ignore the choice. Upper ignores
  the root start. The labels and the suggested name stay put. A sequence and up-and-back stay within the
  upper octave. A bass scale's upper octave is root to root, and a bass arpeggio is unchanged. Old blobs
  decode to Lower, the choice round-trips, and an unknown value plays Lower. Three mutants were caught:
  an off-by-one in the upper trim, the root start under Upper, and bass ignoring the choice.
- **`OneOctaveUITests`** holds the wiring: Which octave appears at one and goes at two, Lower is selected
  first, and Upper takes the root start away while *Up and back* stays.
- `ScaleRun.swift` was at the file-length limit, so its bass half moved to `ScaleRun+Bass.swift`.
- **The Octaves row on a bass arpeggio does nothing**, and did before this: its box is always two octaves.
  Not changed here; it's in the backlog.
- **The A-shape box's missing top 4th** (backlog, from 0328) sits near the top of the box, so a
  seven-note scale's Upper in position 4 plays that gap too. Upper doesn't add or hide it.
- **Owed:** a phone pass. No manual figure shows Generate's Advanced rows, so no reshoot is owed.

## Alternatives considered

- **Upper by default.** No new control, but every saved one-octave drill would change what it plays.
- **Follow the starting note.** One octave from wherever the run starts. It moves the octave only as far
  as the box's lowest root, which is still the bottom of the box.
- **Upper, root to root.** See D3: on most two-root boxes it plays the lower octave.
