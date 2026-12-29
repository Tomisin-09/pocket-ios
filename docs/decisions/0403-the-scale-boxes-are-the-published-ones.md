# ADR 0403 — The scale boxes are the published ones

- **Status:** Accepted 2026-12-25. Tomisin saw that A natural minor's B was on the D string, where players have it on the G
  ("intervals of minor 2nds are usually on the same string"), and asked for an audit of the scale notes. The corrections are
  the builder's. Tomisin tried A natural minor on their phone that evening, and said *Fine* to **D5**: exercises already saved
  take the corrections too. Built on `pocket-603-scale-boxes-as-published`, merged in #564.
- **Date:** 2026-12-25
- **Amends:** ADR 0065 — build 2's five boxes: two of them change by one note each (D1, D2), and every shape drawn from them
  changes with them. · ADR 0328 — D2 gains a rule for a raised 7th past the box's five frets (D4), D3 and D4 measure from
  where the hand sits (D3), and *Not in this slice*'s missing 4th is put in (D2). Its families, scales and arpeggios stand.
- **Relates to:** 0083 (the neck-spanning layouts, checked and unchanged) · 0085 (the modes, which borrow these boxes) · 0091
  (labels and the *Most common* box, unchanged) · 0116 (bass, which has a shape of its own, checked and unchanged) · 0338
  (which octave a one-octave box plays).
- **Schema:** none. A scale or arpeggio is stored as a recipe, and its notes are worked out when it's drawn.

## Context

Every scale and arpeggio box comes from five major-scale boxes written out by hand (`CAGEDShape.referenceNotes`), so a slip in
one of the five is a slip in everything drawn from it. Their pentatonic notes were checked against the printed ones in July
2026. The other two notes, the 4th and the 7th, had not been, and both slips were there.

The audit drew every shape the app can make: 19 scales and 12 arpeggios, in every position, layout and key, on the guitar and
the bass, 2,856 in all. Each was held to three questions. Is every note in the scale? Does it skip one? Are notes a semitone
apart on one string? Then 52 shapes were compared, note for note, with the ones on five guitar sites (named in
`PublishedShapesTests`).

| | Was | Printed |
|---|---|---|
| **Position 5, the G shape** | the 7th on the D string, a stretch up: in A natural minor, B at D 9 | on the G string, next to the note it leads to: B at G 4 |
| **Position 4, the A shape** | the top 4th left out, so a run jumped over it | on the B string, a fret above the rest |
| **Harmonic minor in position 5** | the raised 7th on the B string, at the far end | on the high e, a fret under the root |

No shape had a wrong note in it. The first two reached every seven-note scale. They matter most where they were least welcome:
position 5 is natural minor's *Most common* box, and position 4 is Mixolydian's and the dominant 7 arpeggio's, whose skipped
note was the ♭7.

## Decision

| # | Decision |
|---|---|
| **D1** | **The G shape's 7th is on the G string.** The same pitch as before, so a run sounds the same and is as long. |
| **D2** | **The A shape has its top 4th, on the B string.** A run up and back is two notes longer, one each way. ADR 0328 called it a stretch; it's the box's fifth fret, and the others span five too. |
| **D3** | **A box is placed by where the hand sits**, the lowest fret that two strings share, and not by its lowest note. The G shape now leans one note a fret behind the hand. Measured the old way, G major and E minor would have jumped from the open strings to the 11th fret. They stay, and there the leaning note is the open-position scale's own F♯, on the D string. The diminished window and melodic minor's lowered 3rd are measured from the hand too, so neither moves. |
| **D4** | **A note raised a fret stays inside the box's five frets.** Past the fifth it's the same pitch on the next string. That puts harmonic minor's 7th on the high e in position 5, as both pages print it, and keeps three bebop passing tones under the hand. |
| **D5** | **Exercises already saved take the corrections**, because they're recipes. Position 5's sound as they did, with one note fingered on the other string. Position 4's gain the note they were missing. Nothing moves along the neck, and no label or *Most common* badge changes. 1.7 is the first version on sale, so nobody who buys the app will have the old shapes saved. |
| **D6** | **The tests hold the boxes to the printed pages**, not to what the code did. ADR 0328's test allowed the missing 4th by name; it's replaced by one that lets no box skip anything. |

## Checked and left

Clear of the nut, 40 of the 52 printed shapes are now the app's note for note, where 28 were. None of the other 12 has a note the
app skips: they put one or two on another string.

- **Pentatonic, blues and diminished scales, and the major, minor, minor 7, diminished, 7♭9 and 7♯9 arpeggios** don't change.
  The blues crosses strings between its ♭5 and its 5th on purpose: all five printed boxes do, where the app does.
- **Harmonic minor in positions 1 to 3** (3 of the 12). The two pages put the raised 7th on different strings, and the app
  matches one of them in each.
- **Melodic minor** (5). The one page found splits a half step across strings in every position. The app keeps them on one string,
  which is the rule Tomisin gave.
- **The major 7 arpeggio in position 5** (1). One page has it as the app did and one as it does now. It follows the scale it's
  drawn from.
- **The dominant 7 in position 5 and the half-diminished in 4 and 5** (3). The one page found reaches a fret or two further
  back, and so has one or two notes on the next string. The app takes them from the scale's box, so a player finds the chord
  inside the scale.
- **Three notes a string** splits half steps across strings by design. **Bass** has one shape of its own (0116).

## Not chosen

- **Leaving the missing 4th and saying so in the manual**, the backlog's other option. A scale exercise that skips a note of its
  scale is wrong whatever the manual says.
- **Correcting new exercises only.** It needs a version on every recipe and both sets of boxes kept for good, so that a mistake
  can go on being drawn. It was put to Tomisin, who kept D5. If it's ever wanted, it's a field that reads as the old boxes when
  it's absent, as `startsFromLowestRoot` did.
- **Moving the arpeggio, but not its scale**, or the other way round. A player learns the arpeggio inside the scale's box.

## Consequences

- A scale exercise's caption says *from fret N* for the box's lowest note, so position 5's is one lower than it was.
- `ToneEngine`, tab and the neck read the notes the generator gives them, so nothing downstream changed.
- The puzzles that draw a scale's shape (ADR 0404) start from these.

## Verification

- `PublishedShapesTests` holds the boxes to the printed ones note for note, in every key the printed shape fits on the neck, and
  holds everything the app can draw to the two rules: nothing skipped, and a half step on one string.
- **The tests can fail.** The old boxes fail the comparison, by a test of their own. The code was also broken on purpose, twice.
  With the G shape's 7th back on the D string, 8 tests failed: the major, natural minor and harmonic minor comparisons, the half
  steps and A natural minor's B among them. With the A shape's 4th gone, the raised 7th let past the fifth fret and the hand read
  as the lowest note, all three at once, 15 failed, one named for each of the three among them.
- The unit tests (`PocketLogic`): 6,728, none failing. The four boxes that changed most were drawn by the app's own neck and
  looked at, in dark and light: A natural minor, A harmonic minor and E natural minor in position 5, A Mixolydian in 4.
- No picture has to be retaken. The manual's pictures of an exercise are of *Alternate Picking* and a warm-up, which have no neck,
  and the App Store's one with a neck is an A minor 7 arpeggio, which didn't change.
- **Played by Tomisin, 2026-12-29, and right:** harmonic minor, melodic minor and the diminished scale, each in a few positions.
