# ADR 0429 — Another scale, root or layout opens on its most common shape

- **Status:** Accepted 2026-12-30, from Tomisin that day: *"when changing the scale, root or layout, could we make sure the default position
  is the most common?"* D2 is **mine**, for Tomisin to confirm or overturn. Built on `pocket-628-sequences-turn-cleanly`, with ADRs 0427
  and 0428.
- **Date:** 2026-12-30
- **Amends:** ADR 0091 — **D3**: the most common box was where a *new* exercise opened, and nothing more. A change of scale or root goes to
  it now, and a change of layout to that layout's own.
- **Relates to:** 0083 (the diagonals, and three notes per string) · 0116 (a bass has one box) · 0421 D7 (the most common box is the same
  one in every key)
- **Schema:** none.

## Context

An exercise keeps its shape as a number, and changing its scale, root or layout kept the number. The same number is another shape in
another scale. A minor pentatonic's most common box is its fifth, at fret 5. A major's fifth starts at fret 1, and its most common is its
first, at fret 4. From one scale's most common box, 258 of the 342 changes to another landed somewhere else. Between arpeggios it was 58 of
132.

Layouts were further out. From that same box, **Extended** opened on the lesser known of its two diagonals, up at fret 10, and coming back
to **Box** gave the second box, at fret 9. A natural minor's **3 Notes / String** opened on Pattern 5, at fret 12.

## Decision

### D1 — A change goes to the most common shape

Choose another scale, root or layout, and the run goes to the most common shape of that, as a new exercise does.

- **Box**: the one with the **Most common** badge (0091 D3).
- **3 Notes / String**: Pattern 1, the one that starts on the root.
- **Extended**: the diagonal that slides on the A and G strings, the better known of the two.

The last two have no badge, as before (0091 D5). It goes there from any shape, one you'd stepped to yourself as well. The others are where
they were, a tap or two away. Choosing what you already have moves nothing, and nor does anything under **Advanced**.

### D2 — So does an arpeggio (**mine**)

Its chord and its root do the same. It's the same row in the same place, and its number went astray the same way.

## Alternative not taken

- **Staying on a shape you'd stepped to, when only the root changes.** That's one shape taken through the keys, which is worth practising.
  But the root was one of the three asked for, and an exercise can't tell a shape you chose from one left by the last change.

## Consequences

- `ScaleRun.onItsMostCommonShape` and `ArpeggioRun.onItsMostCommonShape` are the rule, and pure. Only the editors use it, on a change, so an
  exercise that's opened, restored from a backup or shared stays on its shape.
- A bass has one box and no **Position** to choose, so nothing changes there.
- A new exercise's suggested name follows the shape, as it does any change (0334).

## Verification

- `MostCommonShapeTests`: every scale in each of its layouts, and every arpeggio, from every shape and in all twelve keys. Each lands on its
  most common shape, and nothing else about the run changes.
- `MostCommonShapeUITests`: step away from the badge, then change the scale, the root or the layout, or an arpeggio's chord or root, and it
  comes back. With the old rule put back in the editors, every one of those steps fails.
- The counts and frets in *Context* are the app's own code, asked with the old rule.
- **Owed:** Tomisin's eyes on it.
