# ADR 0334 — A new exercise suggests its name from its options

- **Status:** Accepted. Built on `pocket-503-suggested-exercise-names`.
- **Date:** 2026-12-03
- **Relates to:** 0091 (a box is placed by its root's fret, not a box number, which D2 follows), 0307
  (a cleared take name brings its number back, the precedent for D4) and 0313 D9 (a door that knows
  the exercise opens the form named, which D4 leaves alone).
- **Amended by:** ADR 0427 (2026-12-29) — **D1**: a sequence is named for what it is in its scale, so the table's *A minor
  pentatonic · fret 5 · in 3rds* is *· skip one*. ADR 0428 gives an arpeggio's name its sequence too, *· groups of 3*. The
  rest stands, and an exercise already made keeps its name (D5).
- **Schema:** none. The name is a plain `String` on `Exercise`, as before; only how the form fills it
  changes.

## Context

Tomisin's 12-02 phone notes asked for the exercise name to fill itself in from the options. Today the
New exercise form's **Name** field starts empty with a fixed example as its placeholder (*e.g. A minor
pentatonic*), and **Create** stays off until something is typed. So a player who has just picked A,
minor pentatonic, the box at the 5th fret and thirds then has to type all of that again, and a typo
in the name is a second description of the drill that disagrees with the first.

Tomisin approved it on 12-03: fill the name from the options and follow them until the player types.
Four questions were then put to them, and they chose the recommended answer to each (D1–D3, D5).

## Decision

### D1. Short names: what it is, and where it sits

A part goes in only when it isn't the default. Rhythm (quarters, eighths) and up-and-back stay out,
since the run screen shows both.

| Template | Name |
|---|---|
| Scales | `A minor pentatonic · fret 5`, `… · in 3rds`, `D Dorian · 3 per string · pattern 2`, `A minor pentatonic · extended · A shape` |
| Arpeggios | `A minor 7 arpeggio · fret 5` |
| Arpeggios on Triads | the editor's own title, the strings, and the frets when the run keeps to a range (where it sits): `Triads in C major · G-B-e · frets 3–7`, which Triads opens on; `C triads · D-G-B` up the neck |
| Warm-up, Picking, Legato, Fingerstyle | `1-3-2-4 · fret 5`, then the strings if the run doesn't cross the neck low to high (`A to high e`), `climbing` and `diagonal` if the shape moves |
| Chords | `G–C–D changes`; a chord held over is named once, and five or more trail off: `G–C–D–Em… changes` |
| Chords & Strum | `G–C–D · Folk strum` with a preset groove, `G–C–D strum` with your own |
| Strumming | the preset's name (`Folk strum`, `Boom-chick`), or the strokes beat by beat: `D D D D strum`, `DU U x strum` |

Scale and arpeggio names are in sentence case like every other name in the app, but the modes keep
their capital (*D Dorian*, *E Phrygian dominant*). A voicing's note in brackets is left off a chord
(*Fmaj7 (no barre)* reads *Fmaj7*). A preset groove keeps its name when the editor has cut it to a
shorter bar, since that is how the editor drops it in.

### D2. Where a box sits is the fret the editor shows

The editor labels a box by its lowest root, *Root on low E · Fret 5*, so the name says `fret 5`; a
root on an open string says `open`; a box holding no root (a one-octave trim can drop it) says the
fret of its lowest fretted note, as the label's *From fret N* does. Not a box number: ADR 0091 took
those out of the label, and two names for one box would disagree. A test holds the name to the
label for every scale, key and position on guitar, and every scale and key on bass.

### D3. A template with nothing to read keeps an empty, required field

Basic, Rhythm, Ear training, Theory, Your own practice, and any drill drawn by hand (*Draw your own*)
have no options to name, and a suggestion like *Basic* would only repeat the template. Their field
stays as it was: empty, the example as its placeholder, and **Create** waits for a name.

### D4. The field follows the options until it's typed over

The suggestion is real text in the field, so it can be edited as well as replaced. When an option
changes, the field takes the new suggestion if it still reads the old one, or is empty; anything else
is the player's and is left alone (`SuggestedExerciseName.follow`). So:

- **Clearing the field brings the suggestion back**, as a cleared take name brings back its number
  (ADR 0307). While it's empty, the placeholder shows the suggestion and **Create** saves it.
- **Following can lead to nothing.** Switch a Scales drill to *Draw your own* and the scale's name
  goes, because it no longer describes the drill; switch back and it returns.
- **A door that names the exercise keeps its name.** *Practise as triads* (ADR 0313 D9) opens the form
  named for the progression; that name isn't the suggestion, so the options don't replace it.
- Chords and Chords & Strum start with no chord placed, so their field starts empty with the example,
  and fills in when the first chord goes in.

### D5. Only on the New exercise form

Once an exercise is saved its name is never changed for the player. *Edit shape* on a saved exercise
leaves the name as it is, even one that was never typed, because a name the player has lived with is
theirs whether or not they wrote it.

## Consequences

- `SuggestedExerciseName` (Core/Models) is pure and unit-tested: the rules above, the follow rule, and
  that every strum preset has a name. `CAGEDShape` and `BassNeckLayout` gain `rootAnchorNote`, which
  their `rootAnchor` labels now read too, so the label and the name can't pick different notes.
- The Name field gains the identifier `exercise.nameField` (`UITestHooks.exerciseNameField`). Two UI
  tests and the App Store shoot found the field by its placeholder, which now changes with the options;
  they find it by the identifier. The shoot types over the suggestion to keep its frame as it was.
- **Manual figures go stale:** `exercises/configure` (New warm-up) now shows `1-2-3-4 · fret 1` in the
  field. Reshoot with the rest, once.
- Names are not unique, as before; two exercises made the same way get the same name.
- **Not decided here:** the key finder from Name the notes (backlog), which would offer a loop's key
  and never apply it.
