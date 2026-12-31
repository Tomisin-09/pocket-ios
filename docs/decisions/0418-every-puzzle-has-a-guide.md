# ADR 0418 — Every puzzle has a guide: how to work it out, then why it works

- **Status:** Accepted 2026-12-27, from Tomisin that day, for 1.7: *"I'm thinking about introducing puzzle guides for 1.7. It could be
  accessed via an (i) tag on the top left of each puzzle type, and it could give tips on how to answer the puzzles as well as info on
  the theory behind the puzzles. For example, for hear the gap it could provide the sounds for all 12 kinds of intervals, and for two
  notes examples of how different intervals play out on the fretboard."* They asked for a mock-up before anything was built, and
  answered two rounds of one (*Puzzle guides mock-up*, private: https://claude.ai/artifact/QFBxE1REVXsWg75UUMi1U5). The first chose
  D1, D2 and D5 from two each, and changed two guides:
  - Two notes: *"It should show intervals across 3 strings. Questions with a 2 string gap come up plus I think this would help when it
    comes to 6th diads"*.
  - Name the note: *"I feel like this should have all 12 notes"*.

  The second drew all fourteen. Thirteen came back *Like this*, and one changed. Which scale?: *"I like it but I think the scales should
  be played over an organ drone (middle register) instead of a note"*. On 2026-12-28 I asked whether the puzzle itself should have the
  organ too: *"yeah the which scale puzzle should also use the organ"* (D4). The calls marked **mine** were made while building, for
  Tomisin to confirm or overturn. **They kept every one they were asked about, on 2026-12-29.** Built on
  `pocket-622-one-puzzle-unless-mixing`, after ADR 0417. **D7 was added on 2026-12-28**, after Tomisin had played it: *"I realised that
  make the mode puzzle uses a note as a reference instead of a drone in the info sheet and puzzle, could we fix this too?"* Built on
  `pocket-624-a-tick-for-a-clean-round`.
- **Date:** 2026-12-27
- **Amends:** ADR 0378 — **What stays out**: *No supporting pages* goes. The fretboard page that line was about stays dropped. A guide
  belongs to one puzzle and is reached from it. **D6**: two puzzles have a sound that isn't the recorded guitar's. Which scale? climbs
  over the metronome's organ (D4 here), and so do Make the mode's two scales (D7 here). **D9**: Name the note's guide is free with it, and the other thirteen are the plan with theirs
  (D5 here).
- **Amends:** ADR 0404 — **D6**: in Which scale? and Make the mode an organ holds the root under the scale, where the guitar plucked it
  twice (D4 and D7 here).
- **Amends:** ADR 0094 — **T6**: a page may say why something works, in prose, where it's the same words for everyone and written by us.
  What stays deferred is the coach: AI, or anything that adapts to the player. A guide does neither.
- **Amends:** ADR 0417 — **Not decided here**: the guides are decided.
- **Amended by:** ADR 0422 (2026-12-28) — **D4**, **D7**: Finish the scale and its guide have the organ too. **D3**: Make the mode's guide can
  start from major, Finish the scale's has the modes, and both can label a neck by note or interval.
- **Amended by:** ADR 0434 (2026-12-31) — **D3**: *Stay in position* has a guide, and *Triads*' has a tip for finding one. **D5**: the other
  fourteen's come with the plan.
- **Amended by:** ADR 0436 (2026-12-31) — **D3**: *Chords in the scale* has a guide. **D5**: the other fifteen's come with the plan.
- **Relates to:** 0092 (no AI here) · 0352 D5 and 0353 D5 (the metronome's drone, which D4 borrows) · 0378 D6 (the puzzles' guitar) ·
  0381 (Hear plays through it too, opened by the first tap) · 0388 (a view never makes an audio engine every time it's drawn) · 0413
  D10 (a big sheet is a page on the iPad)
- **Schema:** none. A guide keeps nothing.

## Context

A puzzle shows the right answer and why, one question at a time. It never said how to get there: what to listen for, where to count
from, what the other eleven intervals sound like next to the one you missed. The glossary has the words, not the method.

## Decision

### D1 — Tips, then something to see or hear, then why

Every guide has the same three parts, in this order:

1. **How to work it out.** Two to four ways, each with a name and a couple of sentences. *Skip a string for 6ths and wider.*
2. **Something to try.** Tap an interval, a note, a chord, a scale or a move, and it plays and shows on the neck. Its heading says what's
   there: *See every interval*, *Hear all twelve*.
3. **Why it works.** The theory, in two or three short paragraphs.

Tips come first because you open a guide to answer a question. A guide asks nothing, counts nothing and keeps nothing.

### D2 — An ⓘ in a puzzle's settings, and on its answer

- **In the settings,** at the top left. The guide is pushed over them, the sheet opens to its full height for it, and going back puts the
  sheet as it was. It doesn't pick the puzzle.
- **On an answer,** at the top right of its card. It opens over the round, and *Done* comes back to the same answer. Whatever was playing
  stops.
- **Not on a question.** Several guides would give its answer away.

### D3 — It shows and plays what the puzzle does

Its shapes, chords, scales, progressions and sounds are made by the puzzle's own code, so a guide can't teach one shape while the puzzle
asks about another. Its necks follow the player's instrument and spelling. What's drawn lights as it's *heard*, not as it's asked for.

- **A bass has its own guides** to the six puzzles that show a bass's neck. They leave out what only a guitar has: the odd step between
  G and B, and the second E string (**mine**: the page Tomisin saw was a guitar's).
- **Opened over a round,** it plays through the round's guitar. From the settings it has its own, which opens with the first tap, so a
  guide that's only read never stops the player's music.

### D4 — Which scale? climbs over an organ, in the puzzle and in its guide

The metronome's Organ, in its *Middle* register, holds the root from half a second before the first note until the last has rung. Hear
another scale on the same root and it holds on under that one.

- **The guide had it first.** Tomisin chose the organ there, and then for the puzzle, which had its root plucked twice under the scale
  (0404 D6). A question, *Hear it*, *Hear yours* and each scale's button all have it.
- **It holds the root alone** (**mine**), not the *Root + 5th* the metronome starts with. Locrian's 5th is flat, and would clash with it.
- **It sits 8 to 9 LU under the notes,** so the scale stands clear of it.
- **It's never over the scale.** The guide is always on A, and the puzzle asks on all twelve roots. The organ is on the scale's first
  note from E to B, and an octave under it from C to E♭.
- **It gives nothing away:** it lasts as long for every scale on a root.

### D5 — Name the note's guide is free

A guide goes with its puzzle: Name the note's is free, and the other thirteen are the plan.

### D6 — Every fact in a guide is held to the puzzle

Tips say things like *a 5th is two frets up* and *any of them is right*, and a player will act on them. Each one is tested against every
question its puzzle can ask, on a guitar and on a bass. A tip that's true most of the time says *usually* or isn't there.

### D7 — Make the mode has the organ too, in the puzzle and in its guide (2026-12-28)

It was the one scale puzzle still plucking its root, and a plucked root dies away under the notes it's there to be heard against.

- **One organ under both.** It comes in before the scale and holds on until the mode's last note has rung, so the root never stops
  between them and only the note that moves is different.
- **The timing is as it was:** the mode starts 3.4 s after the scale, first note to first note. The organ needs no second lead-in.
- **The guide moves its note as the mode's first note is picked.** Its two buttons, for the scale alone and the mode alone, have the organ
  as well.

## Not decided here

- **The other puzzles' choices after the answer** (0378, Open; 0417).

## Alternatives not taken

- **Only in the settings.** Offered beside both places. After an answer is when you most want to know why, and by then it can't give
  anything away.
- **All fourteen free.** Offered beside only Name the note's. Each explains a puzzle that a player without the plan can't open.
- **Sounds and shapes first,** then the tips.
- **A glossary entry for each.** The glossary says what a word means. How to hear a 6th is a page with sounds on it.
- **Fixed pictures and recordings.** They would be quicker to draw, and wrong the first time a puzzle's shapes changed.

## Consequences

- `QuizGuide` holds the words, pure, and `QuizGuideShapes` what's shown and played, from the puzzles' own types. A puzzle whose shapes or
  answers change fails `QuizGuideFactsTests` where its guide no longer tells the truth.
- `QuizGuitar` can hold one note of the metronome's drone under a phrase (`GuitarPhrase.drone`). Nothing plucks a scale's root any more, so
  `QuizSound` has one way to play a scale over its root, and Make the mode's is two of them (D7). `DroneSchedule` gains `hold` and
  `release`, for a drone with no downbeats to come in on.
- The settings sheet has a button at its top left, so the manual's picture of it needs taking again, with one of a guide.

## Verification

- `QuizGuideTests`: every puzzle has a guide on a guitar and on a bass, and a bass's says nothing of a guitar's strings. Two notes' shows
  an interval everywhere its puzzle could ask for it, and the line under the neck says how far away each place is. A scale's guide carries
  the organ, holding its root.
- `QuizGuideFactsTests`, `QuizGuideScaleFactsTests`: the facts in the tips and in *Why it works*, each against every question its puzzle
  can ask (D6). A test quotes the words it holds, so rewording a guide fails it until someone has checked the new ones. What a note, a
  chord or a move *feels* like can't be tested: those words are ours, and the mock-up asked Tomisin to correct them.
- `DroneHeldTests`, `QuizDroneRenderTests`: the organ comes in ahead of the scale, holds on from one scale to the next, and lets go with
  the last note, with a stop, or with something that has none. Measured under all seven scales on all twelve roots it's 8.0 to 9.1 LU
  below the notes, and the loudest moment is −7.5 dBFS. The tests keep measuring eighteen of the 84: the seven on A, and one on each of
  the other roots.
- `QuizScaleTests`, `QuizScaleModelTests`: the puzzle's scale climbs over an organ on its own root, for as long whichever scale it is.
  In a round the organ goes on under the answer, and the next question's is on that question's root. Make the mode's two scales are the
  ones Which scale? plays, on every root, over one organ that lasts until the mode's last note has rung (D7), and `QuizDroneRenderTests`
  hears no dip between them.
- `QuizGuidePlayerTests`: a guide that's only read never takes the sound. What's lit follows what's heard, and goes out when it ends or
  is stopped. A round's guitar is stopped and left open. Leave as the organ fades and it's heard to its end.
- `QuizRoundModelTests`: opening a guide quiets the round and puts out what was lit.
- `QuizGuideUITests`: a guide from a puzzle's settings, which doesn't pick it, and back to them at the height they were; and one from an
  answer, with the round still on that answer after *Done*.
- `ReadablePageTests`: on an iPad a guide stands in the reading column, and over a round that's been turned on its side it's as wide as
  the round.
- Each was seen failing with what it tests broken.
- The app's guides were compared with the page Tomisin approved, all 250 things there are to tap. They match, except for:
  - the organ, and the line about what's under the scale;
  - a line that called Which scale?'s odd note pink, which it isn't in every theme;
  - a line of Chord tones': the page had a shape playing some of its notes twice, and D7 and Fmaj7 don't, so it's *most shapes*;
  - one more place in Two notes': a minor 2nd from the B string is also on the G string, five frets up, and the puzzle asks for it there.
- Looked at: all fourteen in dark, in light, on a 320-point screen, on a bass and at the largest text size; every puzzle's answer with its
  ⓘ on the SE's screen, on its side and at the largest text size. On the SE each was compared with the same answer without the ⓘ: nothing
  else on the page moves. In the running app, twelve were opened from their settings and tapped, on an iPhone and on an 11-inch iPad, and
  Name the note's was opened over an answer on both, and with the phone on its side.
- **Tried by Tomisin, 2026-12-29, all working:** the guides, one opened in the middle of a round, and the organ under *Which scale?* and
  under Make the mode by ear. A guide with VoiceOver is for the accessibility review (`docs/backlog.md`).
