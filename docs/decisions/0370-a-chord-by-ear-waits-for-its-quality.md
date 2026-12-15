# ADR 0370 — A chord by ear waits for its quality

- **Status:** Accepted 2026-12-15. Tomisin found it on the phone, naming a progression by ear (*"it
  automatically moves on to the next 'note' before having the chance to select the other qualities e.g.
  m7. I think here we should just let the user move on by themselves"*), and asked for it built without
  a mockup. The rule (D1, by the kind rather than the loop) and the rest are mine, from that.
- **Date:** 2026-12-15
- **Amends:** ADR 0227 — **D6**: *tapping a name saves and moves on* now holds for a note alone; a
  chord's root saves and stays on its chip. *A progression needs a second tap only when the kind
  changes* is withdrawn. The kind still stays selected, and a kind tap still never moves on.
- **Relates to:** 0234 D2 and D3 (*Next unnamed*; a chip tap plays its moment, moving on any other way
  is silent; placing a note on the neck moves on, unchanged) · 0262 D3 (*Muted* on By ear, which still
  moves on) · 0070 (nothing here judges an answer)
- **Schema:** none.

## Context

ADR 0227 D6 made By ear one tap an answer: the kind you pick stays picked, and tapping a name saves and
moves on. A solo by ear became one tap a note, and a progression one tap a chord while the quality held.
That assumed the quality is picked before the root.

A player names a chord root first, the way it's said: *D, minor seven*. On a Chords loop, which opens By
ear on *maj*, tapping D saved a D major on chord 6 and moved to chord 7, so the *m7* tapped next landed on
chord 7. Tomisin hit it on the phone naming a progression: the sheet moved on *"before having the chance
to select the other qualities"*.

## Decision

| # | Decision |
|---|---|
| **D1** | **A name moves on only for a note.** `EarKind.movesOn` is true for *Note* and false for every chord quality, the power chord (*5*) included. A note's name saves and moves on, as before. A chord's root saves and stays on its chip, so its quality can follow it, or come before it: either order lands on the same chord. |
| **D2** | **The player moves on**, by the ways the sheet already has: a tap on the next chip, which plays its moment (0234 D3), or *Next unnamed* while there's a gap. Nothing is added. |
| **D3** | **Muted still moves on.** A click with no note has no quality to wait for. A kind tap still never moves on. |
| **D4** | **Over neck work, the same rule.** A name that asks before replacing a note placed on the neck moves on, once replaced, only if it's a note's. Picking what the neck already reads keeps the neck's answer, and moves on by the same rule: a placed note does, a shape that spells the chord named doesn't. |
| **D5** | **By the kind, not the loop.** A Chords loop and a lick follow one rule. A double-stop named by ear on a lick waits for its quality too, and a single note named on a Chords loop moves on. |

### Rejected

- **Never moving on, on By ear.** A note is whole in one tap. A solo by ear would cost two taps a note
  for nothing.
- **Going by the loop type** (nothing moves on on a Chords loop, everything on a lick). A power chord
  named on a lick has the same root-first problem, and a single note on a Chords loop doesn't.
- **Moving on when a kind is tapped after the root.** A kind tap would then mean *done* only sometimes,
  and a player who picks the quality first would still be left on the chord.
- **A *Next* button by the picker.** The chips and *Next unnamed* already move on. One can be added if
  the phone says the reach is wrong.

## Consequences

- A progression by ear costs one more tap a chord: the chip tap that moves on, which also plays the next
  chord, the moment a player wants to hear before naming it.
- The rule is pure (`EarKind.movesOn`, `EarPick.name`) and unit-tested in `ByEarNamingTests`.
  `NameTheNotesUITests.testAChordByEarWaitsForItsQualityAndANoteMovesOn` names a chord root-first on
  the sheet (*maj*, *D*, then *m7* on one chip) and checks a note's name still moves on. The name and
  kind buttons gain identifiers (`ear.name.<pitch class>`, `ear.kind.<title>`) for it, as *Muted* had.
- The manual's By ear paragraph (`docs/manual/reference/practice.md`) says it.
- **Owed:** Tomisin's phone pass, naming a progression root-first on a Chords loop.
