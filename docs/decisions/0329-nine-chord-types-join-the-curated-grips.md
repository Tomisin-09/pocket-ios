# ADR 0329 — Nine chord types join the curated grips

- **Status:** Accepted. The second half of slice 3 of 1.7's six (`docs/backlog.md`, *1.7: the metronome
  becomes a band*), built on `pocket-498-chord-types`, which branches from ADR 0328's
  `pocket-497-scale-generator`. The list and the 7alt voicing were agreed with Tomisin on 2026-11-30;
  the names and where they appear in the picker on 2026-12-01.
- **Date:** 2026-12-01
- **Amends:** ADR 0084 — M3 kept Tier 3 (shells, extensions, altered dominants) out of the curated
  grips and behind the custom placer. D1–D3 curate nine of them. The rest of Tier 3 (the 11ths, other
  shells and voicings) stays with the placer, and M1 (generated, never a stored table) and M5 stand.
  ADR 0218 — D4's fit rule sets a chord's defining tones aside before it reads the third and seventh,
  so a 7♯9's ♯9 isn't taken for a minor third (D5). D5's rule, every quality the builder offers frets at
  every root on both necks, holds for the nine. The rest stands.
- **Amended by:** ADR 0335 (The chord picker is pages, 2026-12-03) — **D8**: *Jazz & altered* is the
  last of the picker's pages rather than a section that starts collapsed. D8's grouped builder menu
  stands.
- **Relates to:** 0093 (`ChordNamer`, D2) · 0101 (the 9ths' octave bump, which several grips use) ·
  0103 and 0122 (the Insert grid's sections, D8) · 0164 (bass shapes, D6) · 0308 (`ChordNumeral`, D4) ·
  0313 (diminished and augmented came in the same way; its overwrite guard, D9) · 0328 (the arpeggios
  of the same names, and grouped menus) · 0227 (*By ear*'s chord names, D11)
- **Schema:** none. New `ChordGrip.Quality` cases stored as the words they are inside a saved
  progression's steps blob (`SavedProgression.stepsData`). No migration.

## Context

Tomisin's 1.7 list asked for nine chord types: ø7, °7, m(maj7), m6, 13, 7♭9, 7♯9, 7♯5 and 7alt. A chord
in Red Moon is a movable grip (`ChordGrip`) slid to a root, and a progression's step names one of the
grips' qualities, so a type only exists once it has a grip that frets at every root. ADR 0084 M3 left
these to the custom placer because they multiply; nine chosen ones don't.

The backlog's list said what each type needs: grips that pass the property test's oracle, a numeral, a
minor-family flag, a display name. Building it turned up three more places that read a chord's quality:
what counts as the chord in a progression (`ProgressionResolver.fits`), the triad it plays as in Triads,
and the bass shape that states it.

## Decision

### D1. Nine new qualities, stored as new words

`ChordGrip.Quality` gains `min7flat5`, `dim7`, `minMaj7`, `min6`, `dom13`, `dom7flat9`, `dom7sharp9`,
`dom7sharp5` and `dom7alt`, added after every existing case, so no stored word moves.

### D2. Named as the app already names those notes

*Decided by Tomisin, 2026-12-01.* `ChordNamer` (ADR 0093) already called three of these notes Cm7♭5,
Cdim7 and CmMaj7. The grips use those names, not the backlog's ø7, °7 and m(maj7), so a placed shape and
the caption that reads its notes always agree. The full set: **Cm7♭5, Cdim7, CmMaj7, Cm6, C13, C7♭9,
C7♯9, C7♯5, C7alt.** The namer learns the 13th and the altered dominants, each with and without the 5th a
guitar drops, so it names every new grip the way the grip names itself.

The menus say *Half-diminished 7*, *Diminished 7*, *Minor-major 7*, *Minor 6*, *Dominant 13*, *Dominant
7♭9*, *Dominant 7♯9* and *Dominant 7♯5*, the first five as the arpeggio menu already does (ADR 0328), and
*Altered 7 (♯5 ♯9)*, which says which notes are altered, as agreed.

### D3. Sixteen shapes, each the one a chart prints

On the A string for all nine, on the low E for seven. At C, low string to high:

| Type | A-shape | E-shape |
|---|---|---|
| m7♭5 | x-3-4-3-4-x | 8-x-8-8-7-x |
| dim7 | x-3-4-2-4-x | 8-x-7-8-7-x |
| mMaj7 | x-3-5-4-4-3 | 8-x-9-8-8-x |
| m6 | x-3-x-2-4-3 | 8-x-7-8-8-x |
| 13 | x-3-x-3-5-5 | 8-x-8-9-10-x |
| 7♭9 | x-3-2-3-2-3 | 8-x-8-9-8-9 |
| 7♯9 | x-3-2-3-4-x | none |
| 7♯5 | x-3-x-3-5-4 | 8-x-8-9-9-x |
| 7alt | x-3-2-3-4-4 | none |

7♯9 and 7alt are A-shape only, as sus2 is: on the low E they put the ♯9 on the high e three frets past
the rest of the hand. 7alt is 7♯5♯9 (R 3 ♭7 ♯9 ♯5), as decided on 2026-11-30: every note is in the
altered scale, and the ♯5 keeps it apart from 7♯9. The ♭9 and ♭5 versions can come later as their own
types. The 13th leaves out its 5th and 9th, as a guitar 13 does. Several shapes reach a fret below the
root, so at a low root they climb an octave, as the 9ths do (ADR 0101).

### D4. Numbered as a song's chord badge numbers them

A progression writes them as `ChordNumeral` (ADR 0308) already does: **viiø7, vii°7, imaj7, ii6, V13,
V7♭9, V7♯9, V7♯5, V7alt**. The four with a minor third are minor family, so their numerals are lower
case. A test holds the progression's numeral and the badge's together for every quality on every root.

### D5. What counts as the chord

`ProgressionResolver.fits` (ADR 0218 D4) reads a chord as its third, its seventh, the tones that define
it, and the tones it may add. For the nine:

| Type | Third | Seventh | Must sound | May add |
|---|---|---|---|---|
| m7♭5 | ♭3 | ♭7 | ♭5 | nothing |
| dim7 | ♭3 | none | ♭5, 𝄫7 | nothing |
| mMaj7 | ♭3 | 7 | | 5, 9, 6 |
| m6 | ♭3 | none | 6 | 5, 9 |
| 13 | 3 | ♭7 | 13 | 5, 9 |
| 7♭9 | 3 | ♭7 | ♭9 | 5 |
| 7♯9 | 3 | ♭7 | ♯9 | 5 |
| 7♯5 | 3 | ♭7 | ♯5 | nothing |
| 7alt | 3 | ♭7 | ♯9, ♯5 | nothing |

A chord with an altered fifth takes no perfect one, as diminished and augmented already don't (ADR 0313).
A 7♭9 or 7♯9 takes no other 9th or 6th, which would make it another chord. A ♯9 is a minor third's
pitch, so `fits` sets a chord's defining tones aside before it reads the third. No existing quality has
a defining tone that's a third or seventh, so no existing chord reads differently.

Each new shape counts as its own type and no other of the nine, and no older shape counts as one of
them. The other way, the existing colour rule (a 6th may colour a chord) still lets a C13 stand in for a
C7, and a Cm6 for a Cm.

### D6. On bass, the tenth or the seventh shell

The guitar shapes stand down on bass (ADR 0164). The four with a minor third play the minor tenth; the
13th and the altered dominants play the ♭7-and-tenth shell, as a 7 or 9 does.

### D7. In Triads, the triad under it

A progression played as triads (ADR 0313 D5) plays each chord's triad. The half-diminished and dim7 play
their diminished triad; the 7♯5 and 7alt their augmented one; the mMaj7 and m6 their minor triad; the
13, 7♭9 and 7♯9 their major triad.

### D8. Their own section in the picker, and a grouped builder menu

*Decided by Tomisin, 2026-12-01.* The chord picker's Insert grid gives the sixteen shapes their own
section, **Jazz & altered**, after the sus, 6th, 9th, dim and aug section, and like that one it starts
collapsed (unless the chord being swapped is in it). Search still finds them.

The progression builder's **Chord type** menu goes from fourteen types to twenty-three, too many for one
list, as nineteen scales were (ADR 0328 D8). It shows them in four sections: *Triads and power chord*,
*Sevenths*, *Sixths and extensions*, *Altered dominants*. The stored order only grows at the end.

### D9. An older build reads them as major

A progression saved with one of these and opened in an older build reads that chord as major and keeps
its place and length (ADR 0218 D2), as diminished and augmented did. ADR 0313's guard already stops an
older editor writing over content it can't read. The app doesn't sync, so this needs an archive restored
into an older build.

### D10. Open and muted strings are drawn to the chart's scale

*Found on device by Tomisin, 2026-12-01.* A chord chart's ○ and × above the nut were text, at one size
whatever the chart's. On the picker's chips, where the strings are about 8 pt apart, an open-position
shape's marks ran into each other (EmMaj7 at E, x-0-1-0-0-x, ○ × ○ ○ crowded together). They're now
drawn as a ring and a cross sized to the string spacing, as the dots already are, and capped near the
old glyph's size, so a large chart (the run screen, My Chords) looks much as it did. `ChordDiagramView`
draws every chord chart in the app, so every chart gets this.

### D11. By ear names them too

*Kept by Tomisin, 2026-12-01.* *By ear* in Name the notes (ADR 0227 D6) offers a button for each name in
`ChordNamer`'s list, once per name, so the names D2 adds reached it as well. Its *Four or more* row gains
13, 7♭9, 7♯9, 7♯5 and 7alt; m7♭5, dim7 and mMaj7 were already there. Nobody planned this: it was found
after the slice was pushed, and kept, because these are chords a player can hear in a song. The row
already scrolls sideways, so it has room for five more.

## Not in this slice

- **The ♭9 and ♭5 versions of 7alt**, and an E-shape 7♯9 or 7alt: their own types if asked for.
- **Shells (root, 3rd, 7th)**: built next, in ADR 0330, *agreed with Tomisin 2026-12-01*. Not
  new types, because a C7 shell is a C7. They're the maj7, 7 and m7 voiced on three strings from each root
  string, in their own picker section, as triads are (ADR 0313), and kept out of the grips a progression
  picks from, so *Use a progression* inserts what it does today. Playing a whole progression as shells
  (each one nearest the last) is a later decision. The E-shape m7♭5 here is already the usual m7♭5 shell.
- **The 11ths**: still the custom placer's (ADR 0084 M4).
- **Typing ♭ or ♯ in the picker's search.** A chord's name has them; the search finds a new shape by
  *dominant*, *diminished* or *altered*, or by its name once a root is chosen.

## Consequences

- Twenty-three chord types in a progression and in the picker, every one fretted at every root on both
  necks.
- Adding a type now means a case, a grip, and the four switches the compiler asks for (`fits`'s tables,
  the numeral, the triad, the bass shape). The tests then hold it to the chart, the namer and the badge.
- `ChordGrip.swift` reached its line limit. Tier 3's grips live in `ChordGrip+Tier3.swift`.

## Verification

- **Tests.** `ChordTierThreeTests` (new, 16) holds each shape at C to the chart's tab in D3, written from
  the chart rather than the offsets. It also checks that each grip fits its own type and no other of the nine,
  that no older grip fits a new type, and that the namer and the badge's numeral agree with every grip
  at every root. The whole unit plan (`PocketLogic`) passed on 2026-12-01: 4,996 tests, 0 failures.
  `swiftlint --strict` found no violations, and `check-manual.py` passed.
- **Mutants.** Sixteen deliberate breaks, each run against the chord test classes, and all sixteen caught.
  Among them: 7alt sounding a plain 5th, `fits` reading a ♯9 as a minor third, the half-diminished numeral
  losing its ø, the builder menu dropping 7alt, the half-diminished playing a major tenth on bass, and an
  offset slipping in a grip. The sources were restored and checked by checksum after each run.
- **On the phone**, by Tomisin, 2026-12-01: the picker's new section at root E. That pass found the crowded
  ○ and × marks (D10). After the fix, a simulator screenshot at E showed them small and apart, and Tomisin
  confirmed it on the phone.
- **Not checked here:** the full UI suite on this branch (a PR runs the smoke set), and D9's older-build
  reading against a real older build. A test holds the decoding side: a quality word this build doesn't
  know reads as major.
