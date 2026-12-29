# ADR 0422 — The scale puzzles can start from major, finish a mode, and show intervals

- **Status:** Accepted 2026-12-28, from Tomisin that day: *"I also think it would be interesting to introduce modes here"* (Finish the
  scale). *"For make the mode, i think it could be interesting to convert major scales to minor modes e.g. major scale to Phrygian for
  example. Maybe we could also provide the option to show interval names as well as note names... what are your thoughts?"* Then: *"would
  it make sense to also do the inverse i.e. make the mode from minor? I think it's more natural to think of modes from the point of view of
  a major scale so it's not necessarily a request more a thought?"* I suggested D1 to D3 and D5, without a minor start, and they said
  *"build all four ideas"*. The calls marked **mine** were made while building, for Tomisin to confirm or overturn. **They kept every one
  they were asked about, on 2026-12-29.** Built on `pocket-625-root-to-root-and-the-modes`, with ADR 0421.
- **Date:** 2026-12-28
- **Amends:** ADR 0404 — **D6**: Make the mode can start from major, where up to four notes move (D1, D2 here). Finish the scale can ask
  about the four modes, and plays over an organ (D3, D4). The notes on both necks can be marked by interval (D5).
- **Amends:** ADR 0418 — **D4**, **D7**: the organ is under a fourth thing, Finish the scale and its guide (D4 here). **D3**: the two guides
  show what's new, and a neck's labels can be changed in them (D6).
- **Amends:** ADR 0380 — **D4**: a saved exercise with a mode to finish works on *Modes* too (D3).
- **Relates to:** 0404 D1 (a round keeps to its settings, and a missed question waits while they wouldn't ask it) · 0379 D4 (*Found 1 of
  3*, and *Show the rest*) · 0070 (nothing here is a score)
- **Schema:** none. Three settings (`modeStart`, `modeLabels`, `finishLabels`) and one optional key on a missed question (`startsAs`),
  all read forgivingly.

## Context

Make the mode starts each mode from the scale it's nearest to, major or natural minor, so one note always changes. That's the quickest way
to a mode once you know both scales. It never says how the modes line up against major, the more natural way to think of them for
Tomisin: Dorian is major with a flat 3rd and 7th.

Finish the scale had major, natural minor and their pentatonics. Both puzzles write note names on the neck, and turn them into intervals
only in the answer.

## Decision

### D1 — *Start from*: Nearest scale, or Major

A choice at the top of Make the mode's settings. **Nearest scale** is what it did, and where it starts. **Major** starts every mode from the
major scale on the same root, and adds **Natural Minor** to the modes it can make: Lydian and Mixolydian change one note, Dorian two,
Natural Minor three and Phrygian four.

- **No Minor.** From natural minor, Dorian and Phrygian are what *Nearest scale* already asks. Lydian would change four notes,
  the long way round to a scale that's one note from major.
- **The modes picked stay picked** as it goes from one to the other, and all of them stays all of them (**mine**).
- **Lydian and Mixolydian are the same question from either start,** so one missed from one comes back from the other. A Dorian missed from
  major waits until the puzzle starts from major again (0404 D1).

### D2 — Where several notes move, each is found

The line says how many: *This is A Major. Tap the three notes that change.* Tap one, anywhere it is in the shape. It moves everywhere it is,
you hear it where it was and then where it goes, and *Found 1 of 3* counts it. A note that stays is struck through, and the question goes on.
The last one found answers, right if nothing was struck, and plays major and then the mode.

- **Show the rest** gives up, and counts as a miss, as in Finish the scale.
- **The neck has room for the moved notes from the start** (**mine**). One that grew as a note moved would put another fret under the finger.
- Where one note moves, the first tap answers, as before.

### D3 — Finish the scale has the four modes, off to begin with

Dorian, Phrygian, Lydian and Mixolydian, beside the four it had. **The note that makes the mode is always missing, everywhere the shape has
it**: Dorian's 6th, Phrygian's ♭2nd, Lydian's ♯4th, Mixolydian's ♭7th. With one still on the neck the answer would be there to copy, and
the rest of the shape is only major or minor. The others missing are any of the rest but the root.

- In Phrygian's most common shape on a guitar the ♭2nd is there three times, so those are always the three. *All five* shapes has more to it.
- Lydian's most common shape is where Make the mode's Lydian is, beside major's. It was three frets below it in nine keys (0421 D7).
- Saved as an exercise, it works on *Modes* as well.

### D4 — Finish the scale plays over the organ

The finished shape climbs over an organ that holds its root, in the puzzle and its guide, as Which scale? and Make the mode do (0418 D4, D7).
It was the last scale puzzle without one. The shape still plays from its lowest note to its highest: it's a shape, and a run from root to
root would leave some of it out.

### D5 — *Labels*: Note, or Interval

On both puzzles that draw a neck, in the words an exercise's Display options use. **Note** is what they did, and where they start: names, with
Make the mode's answer in intervals. **Interval** marks everything by what it is to the root: R, 2, ♭3. In Finish the scale a fret that isn't in the
scale reads as any neck here would mark it, so D♯ is a ♯4 in A Lydian and a ♭5 in A natural minor.

It's kept for each puzzle on its own (**mine**). It isn't the exercises' own setting, which also has *Off*: a neck with nothing on it can't ask
these questions.

### D6 — The guides show it

- **Make the mode's** opens on what the puzzle starts from, and has the same two pills, so either can be looked at. Its new tip puts the modes in
  order: *Mixolydian, 7th down. Dorian, and the 3rd. Natural Minor, and the 6th. Phrygian, and the 2nd.* Lydian goes the other way.
- **Finish the scale's** has all eight scales, and a tip that names each mode's own note.
- **Labels** in each, on *Interval* to start, as they were drawn.
- Two of Make the mode's tips are now one, in the same words, so there are still four (**mine**).
- Its *Why it works* said moving one note is enough to change how the others sound. From major up to four move, so it says *even one note*.

## Alternatives not taken

- **Any scale to any mode.** Two lists to choose from, and most pairs are a puzzle about counting.
- **All the notes at once, then *Check*.** The app answers on a tap everywhere else, and one wrong tap would hide which of the four was wrong.
- **A mode's missing notes left to chance.** Its own note would often be left on the neck, and the rest of the shape is only major or minor.
- **Both names on each dot.** Two words don't fit a dot 30 points wide.

## Consequences

- A round's `found` and `strays`, which Find the note and Finish the scale had, are Make the mode's too.
- `QuizSound` has one way to play notes over an organ, and the three scale puzzles use it.
- Which scale?'s row counts in words now (*Six scales*), as the other two did when all were picked.

## Verification

- `QuizFromMajorTests`: what moves for each mode, against the textbooks. In every shape and key it can ask about, on a guitar and a bass, each
  note that moves is there to be found, and moving them all makes the mode. A round of it, found, struck and given up. Its words, its row,
  what's kept, and a missed question from the build before.
- `QuizModesToFinishTests`: a mode's own note is always missing and never left on the neck. The shape plays over an organ on its own root.
  A fret's mark, in the scale and out of it.
- `QuizGuideScaleFactsTests`: both guides' new words, each against what the puzzles ask.
- `QuizScaleUITests`, `QuizGuideUITests`: set to Major and Interval on the sheet, a round is answered on the neck, and the guide opens on the
  same start.
- **Tried by Tomisin, 2026-12-29, all working:** a mode made from major, a note that doesn't change, a mode to finish, intervals on the
  neck, and the organ in both puzzles and their guides. What VoiceOver says as a note moves is for the accessibility review
  (`docs/backlog.md`).
