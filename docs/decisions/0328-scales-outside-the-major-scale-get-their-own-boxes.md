# ADR 0328 — Scales outside the major scale get their own boxes, in the same five positions

- **Status:** Accepted. The first half of slice 3 of 1.7's six (`docs/backlog.md`, *1.7: the metronome
  becomes a band*), built on `pocket-497-scale-generator`. The positions were agreed with Tomisin on
  2026-11-30; D3's dropped note and D4's five-fret window correct that day's note, after a check this
  slice ran (see *Context*). The second half, the nine chord types, is its own ADR.
- **Date:** 2026-11-30
- **Amends:** ADR 0085 — S3 put off the diminished scales until a generator that isn't a filtered major
  box existed; D4 is that generator. S1 (a mode borrows its parent's box from a new tonic) now holds for
  the modes of harmonic and melodic minor too (D5). S2 and S4 stand.
- **Amended by:** ADR 0403 (The scale boxes are the published ones, 2026-12-25) — D2's raised 7th stays inside the box's five
  frets, which moves it to the high e in position 5; D3's and D4's "lowest fret" is where the hand sits; the A shape's missing
  4th, below in *Not in this slice*, is in. The families, scales and arpeggios stand.
- **Relates to:** 0065 (the generated scale run; `CAGEDShape`) · 0083 (layouts; 3 notes per string) ·
  0091 (a box is labelled by where its root sits) · 0107 (the draw-your-own canvas and its guide list,
  D9) · 0116 (bass, which reads the formula and gets these for nothing) · 0123 (spelling, D7) · 0036
  (an unknown stored value falls back)
- **Schema:** none. New enum cases stored as the strings they already are (`ScaleRun.scaleRaw`,
  `ArpeggioRun.qualityRaw`). No migration.

## Context

Tomisin's 1.7 list asked for diminished, half-diminished, altered, melodic-minor and harmonic-minor
scales and arpeggios. None of them sits inside a major scale, and every scale and arpeggio until now
was a major-scale box filtered to a formula (`CAGEDShape.filteredBox`, with `relativeMajorSemitones`
naming which major). Three parent scales hold the whole list: harmonic minor, melodic minor and the
symmetric diminished scale.

The positions were agreed on 2026-11-30: the same five hand positions as every scale, so a player can
change scale without moving. That day's note came from a script over the five boxes in A that checked
each box's fret span. This slice re-ran it over all twelve keys and also checked that a run plays every
scale note between its lowest and highest, and two things changed:

- **The diminished window was four frets.** Between strings a fourth apart, a four-fret window leaves
  one semitone uncovered, so every diminished run skipped two or three scale notes. Five frets closes
  the gaps (D4).
- **Melodic minor's stray note on the low E.** The note said it stays and a run that starts on the root
  drops it. In C it would sit at fret −1. It is left out of the box instead (D3).

## Decision

### D1. A scale names its box family and how far up the family's root sits

`BoxSource` = a family plus semitones from the run's tonic up to the family's root. The families:

| Family | The box | Root |
|---|---|---|
| `major` | the CAGED major box, as before | the parent major |
| `harmonicMinor` | the relative major's box, ♭7 a fret higher | the minor tonic |
| `melodicMinor` | the major box, 3rd a fret lower (D3) | the minor tonic |
| `diminished` | five frets, filled (D4) | the run's own tonic |

A run filters its family's box to its own formula, exactly as it filtered the major box. Every scale and
arpeggio that existed before is `major` with its old `relativeMajorSemitones`, so it generates
byte-for-byte as it did (checked; see *Verification*).

### D2. Harmonic minor is the natural-minor box with the 7th raised

The relative major's box, every ♭7 moved a fret higher on its string. The root is a whole step above
the ♭7, so the raised note lands between them and the run still climbs. All five boxes stay within five
frets in every key.

### D3. Melodic minor is the major box with the 3rd lowered

The tonic's major box, every 3rd moved a fret lower. A lowered 3rd that would fall below the box's
lowest fret moves to the next string down, at the same pitch (five frets higher, four from the B to the
G). On the low E there is no string below, so that note is left out: it would be the box's lowest note,
below the lowest root, and in C at fret −1. Every box stays within five frets.

Melodic minor's positions follow the tonic's major, not the natural minor's relative major, because
that's the box it changes one note of. Labels say where the root sits (ADR 0091), so this doesn't
show as a number that means two things.

### D4. Diminished fills five frets from where the tonic's major box starts

Each position's window starts at the lowest fret of the tonic's major box in that position and is five
frets wide; every scale note inside it is in the box (three or four a string), and a pitch on both the G
and B strings keeps the B. Five frets is the span the major boxes already have. Positions 2 and 3, and 4
and 5, are the same shape three frets apart, which is the scale repeating every minor third.

### D5. Seven new scales

| Scale | Formula | Box | 3 notes per string |
|---|---|---|---|
| Harmonic Minor | 1 2 ♭3 4 5 ♭6 7 | harmonic minor | yes |
| Phrygian Dominant | 1 ♭2 3 4 5 ♭6 ♭7 | harmonic minor, from a 5th below | yes |
| Melodic Minor | 1 2 ♭3 4 5 6 7 | melodic minor | yes |
| Locrian ♮2 | 1 2 ♭3 4 ♭5 ♭6 ♭7 | melodic minor, from a minor 3rd up | yes |
| Altered | 1 ♭2 ♯2 3 ♭5 ♯5 ♭7 | melodic minor, from a semitone up | yes |
| Diminished (half–whole) | 1 ♭2 ♯2 3 ♯4 5 6 ♭7 | diminished | no |
| Diminished (whole–half) | 1 2 ♭3 4 ♭5 ♭6 6 7 | diminished | no |

The modes borrow their parent's box from a new tonic (ADR 0085 S1). The seven-note scales get the
three-per-string layout from its formula (`ScaleNeckLayout.threePerString`). The diminished scales
stay box-only, as agreed. Bass lays every one of them out from the formula with no change (ADR 0116).

### D6. Seven new arpeggios, each from one parent

| Arpeggio | Tones | Box |
|---|---|---|
| Minor-major 7 | R ♭3 5 7 | melodic minor |
| Half-diminished 7 | R ♭3 ♭5 ♭7 | major (Locrian, the minor key's ii) |
| Dominant 7♭5 | R 3 ♭5 ♭7 | melodic minor (altered) |
| Dominant 7♯5 | R 3 ♯5 ♭7 | melodic minor (altered) |
| Diminished 7 | R ♭3 ♭5 𝄫7 | diminished |
| Dominant 7♭9 | R 3 5 ♭7 ♭9 | diminished |
| Dominant 7♯9 | R 3 5 ♭7 ♯9 | diminished |

The plan listed diminished 7 and 7♭9 under both harmonic minor and the diminished scale; an arpeggio
needs one box. The diminished window is the one that holds every chord tone in all sixty boxes, and it
puts the three diminished-family arpeggios in the same place. The half-diminished takes the major box
because it is diatonic to major, which is where the existing generator already put it.

### D7. Spelled by the major whose box it borrows

A new scale or arpeggio is spelled (ADR 0123) by the key of the major box it was built from, so the
spelling follows from D1 with nothing to choose per case: harmonic minor by its relative major, melodic
minor by its tonic's major, the diminished family by the tonic's major. With only sharps or flats to
choose from, a scale with an altered note can still spell one note the other way (D harmonic minor's 7th
reads D♭ in F major's flats). The blues and bebop scales already did this.

### D8. The pickers group what they list

Nineteen scales is too many for one flat menu. The scale picker shows them in sections: *Pentatonic and
blues*, *Major and its modes*, *Harmonic and melodic minor*, *Diminished*, *Bebop*. The arpeggio picker
shows *Triads and sevenths* and *Altered and diminished*. The stored order (`allCases`) only grows at the
end; the sections are for display.

### D9. The canvas guide lists diminished once

The draw-your-own canvas's guide list (ADR 0107) carried its own two diminished scales because the
generator couldn't make them. It now lists the generator's and keeps only whole tone as its own.

### D10. An arpeggio with a minor 3rd carries a minor key

Turning a box arpeggio into a triad run carries its root and whether it's minor (`TriadRun.carryingKey`).
That read only *Minor* and *Minor 7*. It now asks whether the quality has a minor 3rd, so a minor-major
7, half-diminished or diminished 7 carries a minor key, and the altered dominants a major one.

## Not in this slice

- **The nine chord types** (ø7, °7, m(maj7), m6, 13, 7♭9, 7♯9, 7♯5, 7alt): the second half of slice 3,
  its own ADR.
- **The A-shape box's missing 4th.** Position 4's major box leaves out the parent major's 4th at the
  top (it would be a stretch), so every seven-note scale and the dominant 7 arpeggio in that position
  skip one note near the top. That is how it has shipped. The new boxes built on it inherit it: every
  harmonic- and melodic-minor scale there, and the half-diminished and 7♭5 arpeggios. A test holds them
  to that one gap and no other. Logged in the backlog; changing it changes shipped runs.
- **Whole tone, Lydian dominant and the other modes** weren't asked for.

## Consequences

- Nineteen scales and twelve arpeggios, on the guitar and the bass, from four box families.
- A new family is a new case and one function that returns its box; everything downstream (filtering,
  starting on the root, octave trim, the flagship box, labels, sequences) is shared.
- An older build reads a new scale as the minor pentatonic and a new arpeggio as minor 7 (ADR 0036),
  as it did for 0085's.

## Verification

- **The old scales and arpeggios are unchanged, byte for byte.** Before any code changed, a throwaway
  test wrote out every pre-1.7 scale and arpeggio: all twelve keys, every layout and position, one and
  two octaves, starting on the root or not, guitar and bass, with its played notes, title, spelling,
  position label and flagship box (11,904 lines). The same test, run after the change, wrote a file
  identical to it. (A first comparison read identical only because the build had failed and no new file
  was written; it was redone from a deleted file.)
- **The new boxes, all twelve keys × five positions** (`BoxFamilyTests`, 18 tests): every note in key,
  climbing, on the neck, with the root, within five frets; the diminished window skips no scale note,
  and a four-fret window would have; harmonic minor is exactly the natural minor with the ♭7 raised;
  melodic minor moves only its 3rds, never behind the nut, with A position 3 locked; the diminished
  positions repeat three frets apart; each mode is its parent's box; each new arpeggio is its parent box
  filtered; the harmonic and melodic minor boxes skip nothing their major box doesn't. The existing
  3-notes-per-string and layout tests now include the five new seven-note scales.
- **Seven mutants, each built and run alone, all caught:** the four-fret window, keeping the low-E stray,
  raising the 7th two frets, spelling harmonic minor from its tonic, a half-diminished carrying a major
  key, the altered scale borrowing from a whole step up, and the B-to-G reach at five frets. The last one
  survived the first round: in position 5 the B string's 3rd lands on the G string's own lowered 3rd, so
  the filtered box can't show the difference. A test on the unfiltered family box now catches it.
- **The whole unit suite** (`PocketLogic`, iPhone 17 simulator): 4,979 tests, 0 failures, each class
  this touches among them. `swiftlint --strict` and `check-manual.py` pass.
- **Screenshots on the iPhone 17 simulator (iOS 26.5)** of the grouped scale and arpeggio menus, A
  diminished (half–whole) in position 5 (captioned *Position 5 · from fret 2*, frets 2–6) and A dominant
  7♭9. In the Futura title, *7♭9* shows the ♭ from a fallback font with space around it, as *B♭* titles
  already do.
- **Not yet:** a device pass (play a few of the new boxes by hand and confirm they sit under the hand
  the way the numbers say), and the UI suite on the branch.
