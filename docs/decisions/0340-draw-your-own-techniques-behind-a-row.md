# ADR 0340 — Draw your own folds its techniques under one row

- **Status:** Accepted. Decided with Tomisin on 2026-12-05, from the phone notes taken after using ADR
  0336–0338: *Into it*, *Bend* and *Vibrato* behind a **Techniques** button that says what's on the note,
  shut by default and open in Legato (mockup boards 1 and 2,
  https://claude.ai/artifact/JuhSp5ahjyUyRj4Vd4z3ab). The second of four builds from those notes, each on its
  own branch: rename, techniques, rhythm and ties, chords. Built on `pocket-514-techniques-button`, then
  put on `pocket-513-exercise-rename` to go out with the rename (ADR 0339), which hadn't been pushed.
- **Date:** 2026-12-05
- **Amends:** ADR 0337 — **D5**'s *"then Into it, Bend and Vibrato"* under ↶ ↷: they're still there, under
  the row and above the subdivision, but behind *Techniques* (D1 here), shut unless the drill is Legato (D3
  here). The rest of 0337 stands.
- **Amended by:** ADR 0342 (The writer folds its techniques and keeps a tab only on Done, 2026-12-06) — **D4**: the tab writer takes the
  same *Techniques* row, shut as it opens, after the phone pass of rhythm in Write a tab. Name the notes still
  draws its marks whole and open. D1–D3 stand.
- **Relates to:** 0336 D5, D6 (Draw your own's *Into it*, and its bends and vibrato, which this folds and
  doesn't change) · 0293 D1 (the rows open as rows of the form, so the preview under them isn't
  re-measured) · 0251 (Legato's worked-out joins, which are why Legato opens open) · the run editors'
  *Advanced* and *Movement*, whose header row this reuses
- **Schema:** none. Whether the row is open is the editor's own state, not the drill's or the phone's (D3).

## Context

Draw your own drew *Into it* (four ways in and a line under them), *Bend* (four sizes) and *Vibrato* under
↶ ↷ for every note, always. Most drawn runs are picked notes, a scale or a pattern traced off the guide, and
the block sat between the row you're writing and the subdivision, greyed out until a note was placed and
unused after. Tomisin's note: put them behind a button that says what's on the note, shut, except in a Legato
drill, where the joins are what the drill is for.

## Decision

| # | Decision |
|---|---|
| **D1** | **One *Techniques* row** (Tomisin, 2026-12-05). Under ↶ ↷, where the marks were: *Techniques*, a line saying what's on the note, and a chevron. Tapped, the marks open under it exactly as they were (*Into it* with its line, *Bend* with *Pre-bend* and *Release*, *Vibrato*); tapped again, they fold away. The row is `EditorDisclosureHeader`, the one Generate's *Advanced* and the picking run's *Movement* use, so the two halves of *Generate · Draw your own* fold the same way. The mockup drew a filled button; the shared header is the app's form of the same thing. The marks come and go as rows of the form, so the walking preview under them isn't re-measured (0293 D1). |
| **D2** | **The shut row says what's on the note** the marks go on, as *Into it* and *Bend* read it: the way in (*Hammer-on*, *Pull-off*, *Slide*), the bend (*½ bend*, *Whole bend*, *1½ bend*) with *Pre-bend* and *Release*, and *Vibrato*, in that order; the first two spelled out, the rest counted (*Hammer-on · Whole bend +2*). With none: ***None on this note***, or ***None on note 4*** while the + is lit after placing note 4, since the marks are still on it and "this" would read as the +. With no note to mark, the empty + or a rest: ***Place a note first***, as *Into it* says. A pre-bend or release left on a note whose bend went back to *None* isn't said: it isn't on the note. The rule is the pure `NeckTechniques`. |
| **D3** | **Shut, but open in a Legato drill** (Tomisin, 2026-12-05). The editor opens shut for every template but Legato, whose hammer-ons and pull-offs are worked out from the frets (0251) and are the point of the drill, so they're shown. Open or shut is the editor's own: it isn't stored on the drill or on the phone, and each drawing opens by its template. |
| **D4** | **Draw your own only.** Name the notes and the tab writer draw the marks whole and open, as before: in both, a bend or a slide is part of what's being named or written, not an extra. |

## Not chosen

- **The mockup's filled button** (boards 1 and 2). A second look for a disclosure, beside Generate's
  *Advanced* one segment over.
- **Remembering open or shut on the phone.** A choice about the drill in hand, not the next one, and a
  stored state would fight D3: a Legato drill opened after a shut scale would open shut.
- **Opening by itself** when the note in hand has a technique. The rows would come and go under the finger
  as notes are picked along the row; the shut line already says what's there.
- **Folding them in Name the notes and the writer too.** Not asked (D4), and there the marks are what's
  being written down.

## Consequences

- `FretboardDrillEditor` draws `EditorDisclosureHeader` (`drill.techniques`) and its `.marks` piece only
  while open; `NeckTechniques` (Core/Theory) says the line, with `NeckTechniquesTests`.
  `DrawYourOwnLayoutUITests` places a note and finds the row shut, saying *None on note 1*, with the
  subdivision straight under it; opens it and puts *Vibrato* on; shuts it and finds it saying *Vibrato*;
  and finds it open in a Legato drill.
- The manual's Draw your own paragraph says where the marks went. Its figures join the reshoot owed for
  0336–0338.
- The next build from the same notes, a length per note with ties, moves the subdivision above ↶ ↷ as
  *Length* (board 1). *Techniques* stays last of the editing rows either way.

## As built

`pocket-514-techniques-button`, shipped on `pocket-513-exercise-rename`. Hosted in the app on the iPhone 17 simulator (iOS 26.5), New scales ▸ Draw
your own with one note placed: *Techniques · None on note 1 ›* with the subdivision straight under it;
opened, *Note 1 · E1 until you place 2*, *Into it*, *Bend* and *Vibrato* as before; shut again over vibrato,
*Techniques · Vibrato*. New legato ▸ Draw your own: *Techniques · Place a note first* with the marks open
under it.

Verified: lint `--strict` clean; PocketLogic 5,167/0 with the 10 new `NeckTechniquesTests`;
`DrawYourOwnLayoutUITests` 2/2; check-manual green (C16 on the 0337 back edge). Mutants, each caught on the
assertion written for it: the open state flipped (Scales open, Legato shut) put the subdivision 205 points
under *Techniques* against 60, and lost *Into it* in Legato; *None on note 1* collapsed to *None on this note*
failed both unit tests about the note just placed, and the UI test's read of the row. Owed: a device pass,
CI's iOS 18 run, and the manual's figures with the reshoot.
