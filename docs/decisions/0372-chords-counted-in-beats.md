# ADR 0372 — Chords counted in beats: two chords in a bar

- **Status:** Accepted 2026-12-16. After the pass on the phone, Tomisin said *"I'm happy with how it's set
  up now, let's push and open a pr"*, then asked to *"mark the three ADRs as accepted"*: this one, 0369
  and 0371. Its three calls stand as built: My progressions stay in bars (D6), a split in a meter whose
  bars don't halve starts halfway, rounded up (D2), and the picker splits a bar (D3). Proposed 2026-12-15.
  Tomisin asked for it on the 1.7 canvas (row 6, screen 3), on how the band follows a chord drill that
  changes every two beats: *"if we added the ability to add multiple chords in a bar/make a chord less
  than a bar could that be a way of dealing with it?"* It comes before ADR 0369, which needs it to follow
  such a drill. Tomisin settled the timing on 12-15: *"1.7 can wait until track 1 merges"*. Built on
  `pocket-548-playing-line-and-chords`.
- **Date:** 2026-12-15
- **Amends:** ADR 0358 — **D4** (*one chord a bar now*): a bar holds one chord or two (D1). D4's other
  parts stand: a chord held longer fills the bars after it, the same chord again keeps its voicing, and
  strikes are placed in beats from the start of the loop. Its three costs are answered here: where each
  rhythm strikes in a split bar (D4), the meters whose bars don't halve (D2), and a second chord in the
  picker (D3).
- **Amended by:** ADR 0431 (2026-12-30) — **D4**: a rhythm that takes its chord apart (a bass and then the chord, or a note at a
  time) begins again on the second chord's beat, so it comes in on its own bass. The comps, the strums and the player's own
  bar play on through a change as D4 says.
- **Relates to:** 0362 (the guitar's comps and strums, D4 here) · 0363 D2 (the playing view's chord
  card, D5 here) · 0364 D5 (a preset's bars compared, D7 here) · 0218 (My progressions and *Start from*,
  D6 here) · 0369 (chords on an exercise, which follows a two-beat drill through this)
- **Schema:** none in SwiftData. The band's chords, kept as an app setting and in a preset's band
  (`ChordLoop`, Codable), change shape: a bar is a chord and an optional second chord from a beat. The
  old shape, one chord a bar, still reads (D8). `ChordLoop` did not ship in 1.6.1.

## Context

ADR 0358 D4 gave the band one chord a bar, as the easier of two options Tomisin offered, and set out what
two would cost: every rhythm saying where it strikes in half a bar, a rule for meters whose bars don't
halve, and a second chord in the picker. It placed strikes in beats from the start of the loop so that
the change would touch the page and the bars, not the engine.

A chord drill that changes every two beats (canvas row 6, screen 3) needs two chords in a bar for the band
to follow it, and songs need it too: a turnaround, *G · D | G*, or a passing chord on beat 3.

## Decision

| # | Decision |
|---|---|
| **D1** | **A bar holds one chord or two.** Its chord plays from beat 1. A bar can be split once: a second chord plays from a later beat to the end of the bar. Either can be *No chord*, which rests. Bars stay the unit the strip counts, *Bars* sets and the loop goes round in. |
| **D2** | **The second chord can start on any beat after the first. A split starts halfway, rounded up** (Tomisin's call, built as recommended): beat 3 in 4/4, beat 3 in 3/4 (two beats and one), beat 4 in 5/4 (three and two), beat 4 in 6/8, beat 5 in 7/8, beat 2 in 2/4. A split is kept by its beat, so a meter changed to a shorter bar keeps it. If the bar no longer reaches that beat, the second chord doesn't play there until the meter reaches it again. |
| **D3** | **The picker splits a bar** (Tomisin's call, built as recommended). Under the bar's name, **Split this bar** splits it at D2's beat, the second chord starting as a copy of the first. A split bar's picker has two chips at the top, *Beats 1–2 · G* and *Beats 3–4 · C*, choosing which chord the roots and types change. Under them, a stepper sets the beat the second starts on, and **Join** makes the bar one chord again, the first. The strip shows a split bar as *G \| C*, and VoiceOver reads *Bar 3, G, then C from beat 3*. |
| **D4** | **Every change is struck, whatever the comp.** On the second chord's beat the keys strike it, or the guitar plays its down-strum, unless the comp already strikes there. The comp's later strikes in the bar play the second chord. A strum keeps its pattern, and its strokes from the split on play the second chord. A second chord of *No chord* damps what's sounding at its beat. Push still anticipates the next bar's first chord on the *and* of 4. |
| **D5** | **The playing view counts by beats.** On the metronome's chord card, *Now* changes at the second chord and *Next* counts the beats to the next change, which can be the second chord of this bar. The card's strip shows a split bar as *G \| C*, still filling beat by beat. |
| **D6** | **My progressions stay in bars** (Tomisin's call, built as recommended). `ProgressionStep.bars` shipped in 1.6.1, and changing it would mean reading every saved progression in two shapes. *Start from* fills whole bars, as before. A split is made on the band's strip. The backlog's line saying *Write a progression* moves to beats is corrected. |
| **D7** | **A preset compares splits too** (0364 D5): two loops hold the same bars when each bar's chords and its split's beat match, as written or moved to another key. |
| **D8** | **The old shape still reads.** A bar saved as one chord, or as no chord, reads as that bar unsplit, so chords kept on a phone since ADR 0358, and presets with a band (0364), carry over. Only the new shape is written. |

### Rejected

- **Any number of chords a bar.** A chord on every beat is a picker no one could use from a phone held
  on a music stand. Two covers the two-beat drill and the passing chord, and a third can be added later
  in the same format.
- **Beat lengths in My progressions now** (the backlog's plan). It changes a shipped format for a
  feature the band's strip already gives.
- **A half-bar split only.** It has no answer for 3/4, 5/4 or 7/8, which ADR 0358 D4 named.

## Consequences

- **Model:** `ChordLoop.bars` becomes `[LoopBar]` (a chord, and an optional `LoopSplit` of a beat and a
  chord). `LoopBar.chord(atBeat:)` is the one place a beat's chord is read. *Clear* empties every bar and
  joins it, *Bars* copies the last bar split or not, *Key* moves both chords, and the tile names every
  chord in order, a held chord once.
- **Engine:** `ChordSchedule` reads the chord for each beat rather than each bar, and strikes on a change
  (D4). The Push anticipation reads the next bar's first chord.
- **Screens:** the Chords page's strip and picker (D3), and the playing view's chord card (D5).
- **Manual:** the Chords page in the metronome's chapter and its reference.
- **Backlog:** item 6's *Write a progression* line is corrected (D6), and *two chords in a bar* comes off
  its *not built yet*.
