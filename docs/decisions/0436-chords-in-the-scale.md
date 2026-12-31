# ADR 0436 — Chords in the scale

- **Status:** Accepted 2026-12-31. Tomisin: *"Do you think we could create or think of a new puzzle which helps to connect scales to chord
  shapes/triads and vice versa."* I offered a puzzle that shows the scale and asks for a chord in it, and asked whether it should go the other
  way round too: name a chord that's ringed, or fill in the scale around one. They chose *Both of those*, and approved the plan built on it. The
  calls marked **mine** are for Tomisin to confirm or overturn. Built on `pocket-634-chords-in-the-scale`.
- **Date:** 2026-12-31
- **Amends:** ADR 0378 — **D2**: sixteen puzzles. **D9**: the other fifteen are the plan. · ADR 0379 — **D7**: the other fifteen are the plan. ·
  ADR 0404 — **D6**: sixteen puzzles in four groups, and the Scales group has four, *Chords in the scale* last. · ADR 0418 — **D3**: it has a
  guide. **D5**: the other fifteen's guides are the plan with them. · ADR 0435 — **D1**: what it asks about is on the neck, so it can be timed
  too. · ADR 0380 — **D4**: saved, it works on `scale.major-minor` and `know.chord-construction` (D6).
- **Relates to:** 0403 (the scale's five shapes) · 0313 (triads on three strings) · 0422 D5 (*Labels*) · 0434 D2 and D4 (how a shape is looked
  for, and what a wrong fret does) · 0070 (nothing here listens to playing)
- **Schema:** none. The puzzles' settings gain four keys, and its questions are a new kind. Older settings read with its own defaults.

## Context

The scale puzzles ask about a scale and the triad puzzles ask about a chord, and nothing said they were the same frets. A player who knows a
major scale's shape already has six chords under it. Seeing them is what lets a line land on a note of the chord as the chords change.

## Decision

### D1 — A chord of the key, inside the key's scale

*Chords in the scale* takes a major key's scale in one of its five shapes, and one of the key's own chords in it: I, ii, iii, IV, V or vi, on
three strings next to each other. It's in the Scales group.

- **Major keys only** (**mine**). In a minor key the V comes from another scale, so *the key's chords are in its scale* stops being true just
  where it matters. The vi is the relative minor's own chord, so nothing about the shapes is lost.
- The keys are the eleven with plain names, as the other scale puzzles have them. F♯ or G♭ major needs an E♯ or a C♭. With **Most common** (D3)
  it's nine: E♭'s and E's most common shapes run past the 12th fret, where the neck ends.

### D2 — Three ways to ask, each on or off

All three are on to start, and the last one can't be turned off.

- **Find the chord.** *Find the IV, F*, *In C major, on the G, B and high E strings, one on each*. The scale shows, and the player taps the
  chord's three notes on the lit strings.
- **Name the chord.** *Which chord is ringed?* Three notes of the scale have a ring. The answers are the numbers, as in *Numbers in a key*.
- **Fill in the scale.** *Fill in C major*, *Around the IV, F, on the G, B and high E strings*. Only the chord shows, and the player puts back the
  rest of the scale on those three strings. That's five notes or six, in the frets the shape covers.

A round is shared between the ways that are on: with all three, ten questions are four of one and three of each other.

### D3 — A chord is asked only where the shape has it whole

In 73 of the 90 places a guitar has (five shapes, three sets of strings, six chords), the three notes are in the shape, once. In the other 17 the
chord lies across two shapes, so there's nothing whole to find, and it's never asked. The player picks which numbers, as in *Numbers in a key*, and
each scale's **Most common** shape or **All five**, as in *Make the mode*. Most common to start.

A bass has one set of three strings, its A, D and G, and in the most common shape its IV and vi aren't whole there. The sheet says so, under
*Shapes*, where those are among the numbers picked: *The IV and vi aren't whole in this shape on a bass, so they aren't asked. With all five
shapes, they are.* They aren't among the answers to *Which chord is ringed?* there either: one that can't be right would only be one fewer to guess
from (0404 D3).

### D4 — *Labels* has *Off*

**Note** or **Interval**, as in 0422 D5, and **Off**: the notes are plain dots until the answer names them. The key's root is a square in all three,
so there's always somewhere to count from (**mine**). *Note* to start.

### D5 — The answer is one picture and two chords

Whichever way it was asked, the answer shows the chord in place in the scale and says what it's made of: *F is F, A and C: the 4th, 6th and root of
C major.* It plays the key's I and then the chord where it is, so the chord is heard in its key.

A wrong fret is struck through and makes the question a miss, as in *Finish the scale*. After *Which chord is ringed?*, a tap on any number plays
that chord in the key, on the same strings.

**A note of the chord that isn't in its place is heard, and never struck.** The scale often has one of the chord's notes on two of the lit strings:
in 63 of the 135 questions a guitar has at *Most common*, and 27 of a bass's 36. The chord has one note on each string, and only one way to do that
(the tests hold it for every place), so one of the two is its place and the other isn't. That other one is right and gets no mark, which looks like a
tap that was lost. So the question ends *one on each*, and the guide says where to try instead.

### D6 — Its guide, the plan, and what it works on

Its guide shows all six chords of A major in one shape, so only the ring moves. Its tips are the rule, *Take every other note*, one for each way of
asking, and *A right note, but no mark?* (D5). Each is tested against every place there is (0418 D6), and the test changed two of them: *count up from
the square* runs out of strings now and then, and then it's down, and a shape can have two squares with only one of them ringed.

It's on the plan, as every puzzle but *Name the note* is. Saved as an exercise, it works on the major and minor scales and on chord construction.

## Rejected

- **Two puzzles, one from the scale and one from the chord.** It's one thing to know, and *Triads* and *Numbers in a key* already ask both ways
  from one row.
- **All seven chords.** The vii° isn't one of the numbers *Numbers in a key* asks about, or a kind of chord any other puzzle has.
- **The whole scale, all six strings, to fill in.** That's a lot of notes for one question, and the three strings are where the chord is.
- **Lighting the strings and asking the player to count.** *Labels* at *Interval* already does that, for whoever wants it.

## Consequences

- `ChordInScaleQuestion` looks for its notes itself, since the scale isn't a chord's shape: `ShapeHunt` gives it only the word for what a tap comes
  to.
- A mode's own chords (D Dorian's IV is major) would be the next thing to ask, and the question would need a scale beside its key.

## Verification

- **Every place there is, on both necks** (`QuizChordInScaleTests`): 635 on a guitar and 215 on a bass. The three notes are the chord, one on each
  lit string, and nothing else on those strings and frets is the same chord. No right note is ever struck, and every wrong one is.
- **A guess is no better than a guess** (`QuizFairAnswersTests`): on both necks, with either shapes and each set of numbers, every number offered is
  right as often as the others. Before the review, two of a bass's six never were.
- **The guide's facts** (`QuizGuideScaleChordFactsTests`), each held for every place, counting up from every square included.
- **On the round's own model** (`QuizScaleChordModelTests`): what a tap finds, strikes or only plays in each of the three ways, a tap off the lit
  strings, and what *Show the rest* leaves.
- **What it plays** (`QuizRangeTests`): every chord, and every other number heard beside it, is inside the recording.
- **Older settings, rounds and missed questions open unchanged,** and `main`'s own decoder reads settings that have the new keys.
- **Driven** (`QuizScaleChordUITests`): each way picked on its sheet and answered, on iOS 18.5 and 26.5.
- **Twenty-three faults were put in, a few at a time,** and each failed its own check.
- **Looked at** on an iPhone 17 Pro, a phone 375 points wide and an iPad Pro, in light and dark, at the largest text size, on its side, and as a
  bass.
- **Not tried:** a real device, and VoiceOver by ear.
