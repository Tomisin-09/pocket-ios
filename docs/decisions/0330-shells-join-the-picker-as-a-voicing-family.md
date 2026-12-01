# ADR 0330 — Shells join the picker as a voicing family

- **Status:** Accepted. A follow-on to slice 3 of 1.7 (`docs/backlog.md`, *1.7: the metronome becomes a
  band*), built on `pocket-499-chord-shells`, which branches from the chord types' `pocket-498-chord-types`.
  Tomisin asked for shells on 2026-12-01 ("the missing piece"), and the shape of it was agreed the same day.
  The root-on-D families came the same day from a shell chart Tomisin sent.
- **Date:** 2026-12-01
- **Amends:** ADR 0084 — M3 put shells (root, 3rd, 7th) in Tier 3, behind the custom placer. D1–D3 make
  twelve of them a curated voicing family in the chord picker, kept out of the grips a progression picks
  from. Other shells and the 11ths stay with the placer (M4), and M1 and M5 stand. ADR 0227 — D4 names a
  shape on the neck through the chord namer, and three notes have always been called a triad. A
  three-note shape that spells a chord with no fifth is now called a chord (D5). The rest of D4 stands.
- **Relates to:** 0093 (`ChordNamer`, D5) · 0109 and 0313 (the triads, the voicing family this follows) ·
  0218 (the progression resolver shells stay out of, D3) · 0297 (a swap marks the chord's shape, D4) ·
  0329 (the nine chord types; its E-shape m7♭5 is already the usual m7♭5 shell) · 0164 (bass, which
  already has shells of its own)
- **Schema:** none. A placed shell is a plain `ChordVoicing` (ADR 0084 M5), as every grip's is.

## Context

Once the nine chord types were built, Tomisin asked whether shells should join them. They were the
missing piece. The Glossary defines *Shell voicing* and bass has two shells (ADR 0164), but on guitar the
only way to play one was to build it string by string in the custom placer, and the chord namer couldn't
name it there: it only knew a seventh with its 5th.

## Decision

### D1. Not new chord types: a voicing family

A shell is a seventh chord with its 5th left out: the root, and the 3rd and 7th that say which seventh it
is. A C7 shell is a C7. So there's no new `ChordGrip.Quality` and nothing new in the progression builder's
*Chord type* menu. Each shell is a grip whose quality is the seventh it voices, and it names itself as that
chord ("C7"). This is how triads came in (ADR 0109, ADR 0313): shapes of types that already exist, in their
own section of the picker.

### D2. Twelve shapes in four families

The maj7, 7 and m7, three strings each, the root lowest. At C, low string to high:

| | Root on E · 1 7 3 | Root on A · 1 3 7 | Root on D · 1 3 7 | Root on D · 1 7 3 |
|---|---|---|---|---|
| maj7 | 8-x-9-9-x-x | x-3-2-4-x-x | x-x-10-9-12-x | x-x-10-x-12-12 |
| 7 | 8-x-8-9-x-x | x-3-2-3-x-x | x-x-10-9-11-x | x-x-10-x-11-12 |
| m7 | 8-x-8-8-x-x | x-3-1-3-x-x | x-x-10-8-11-x | x-x-10-x-11-11 |

The root-on-D shapes are the ones on Tomisin's chart (*Root on String 4*, *1 3 7-Type* and *1 7 3-Type*).
Each family is named by its root string and its notes low to high, as that chart labels them. The name is
the chip's subtitle. With two families on the D string, the root string alone can't tell them apart, and
the order is what a player is learning. A shape that reaches a fret below its root climbs an octave at the
bottom of the neck, as the 9ths do (ADR 0101). The usual m7♭5 shell is already in the picker: it's ADR
0329's E-shape m7♭5 (8-x-8-8-7-x).

### D3. Kept out of the shapes a progression picks from

When a progression is placed, each chord gets the lowest-sitting curated grip of its type (ADR 0218 D4). A
shell sits lower than the barre, so if shells were curated, *Use a progression* would start inserting a
shell for every seventh instead of the full chord it inserts today. They're not in `ChordGrip.curated`, and
a test holds that a seventh in a progression still places a full chord at every root. A shell the player
saves to My chords can still stand in for its chord when *Use my chords* is on, as any saved chord can
(ADR 0218 D6).

### D4. Their own section in the picker

**Shells**, after **Triads**, the other set of small shapes, and open like it: twelve chips, one family to a
row, each row maj7 · 7 · m7. Search finds them by *shell*, by type (*dominant*), by root string (*root on
d*), by note order (*1 7 3*), or by name once a root is chosen, and not by *barre*. Spoken, a chip says it's
a shell ("Dominant 7 shell, Root on D, 1 7 3"). A swap recognises a shell and marks it at every root (ADR
0297).

### D5. The namer reads them

`ChordNamer` (ADR 0093) learns the root, 3rd and 7th of a 7, m7 and maj7. Each set reads one way only (no
other note taken as the root makes a chord of it), so no other chord's name changes. A placed shell, the
caption that reads its notes, a shell built in the custom placer and a shell placed on the neck in *Name
the notes* all read "C7".

On the neck (ADR 0227 D4), three notes were always called a triad, and a shell isn't one. A three-note
shape that spells a chord with no fifth is now called a chord: *Read from your chord on the neck: C7*. A
triad, a sus chord and three notes that spell nothing read as before. *By ear*'s list of chord names
doesn't change: it keeps one entry per name, and 7, m7 and maj7 are already in it.

## Not in this slice

- **Playing a whole progression as shells**, each chord's shell the one nearest the last, as Triads
  chooses its shapes (ADR 0313 D3). That's how shells are practised, round a ii–V–I, and it's a decision
  of its own.
- **6 and m6 shells.**

## Consequences

- The picker gains a section of twelve. Nothing stored changes, and a progression places what it did.
- A voicing family is now a known pattern: grips outside `curated`, a list for the Insert grid, a section,
  and a search text.

## Verification

- **Tests.** `ChordShellTests` (new, 12) checks each shell at C against the tab in D2. At every root it also
  checks that each shell:
  - sounds its root, 3rd and 7th on three strings, the root lowest and no 5th;
  - sounds them in the order its name says;
  - stays on the neck within three frets;
  - names itself as `ChordNamer` reads it;
  - counts as its own seventh and no other type;
  - is recognised by a swap.

  It also holds that each new note set reads one way only, and that a seventh in a progression still
  places a full chord at every root. `NeckShapeTests` gains a shell read on the neck as a chord, with an
  inversion. The whole unit plan (`PocketLogic`) passed on 2026-12-01: 5,009 tests, 0 failures.
  `swiftlint --strict` found no violations, and `check-manual.py` passed.
- **Mutants.** Eight deliberate breaks, each run against the shell, neck and picker test classes, and all
  eight caught by the tests aimed at them:
  - a shell joining `curated`;
  - two slipped frets, one of them a root-on-D shape;
  - a root-on-D family given the other's label;
  - the namer forgetting the m7 shell;
  - the neck calling a 7 shell a triad;
  - search calling shells barres;
  - a swap that can't recognise a shell.

  The sources were restored and checked by checksum.
- **Simulator screenshots** (iPhone 17, iOS 26.5). They show the section on *Any* and at C, with all four
  families' charts matching D2 and every label fitting its chip. They also show a root-on-D 1 7 3 C7
  placed in a chord drill, and the swap opening at C with that shell marked and on screen.
- **On the phone:** Tomisin checked all twelve on their iPhone 16 Pro (2026-12-01): "I'm happy with this."
