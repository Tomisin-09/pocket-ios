# ADR 0417 — One puzzle at a time unless Mix is on, intervals compared by ear, and the missed ones tried again

- **Status:** Accepted 2026-12-27, from Tomisin that day, finishing 1.7: *"sometimes you forget that a puzzle had been selected
  from the previous session, you select one thinking it's going to be the only one and you accidentaly end up with 2 or more
  puzzles. is it possible to trigger multi puzzle selection by tapping an icon"*. They also asked what else could be better, and
  answered a page to try the ideas on (*Puzzle guides mock-up*, private). D1 to D5 are from it, with the word *Mix* and opening on
  one puzzle chosen from two each, and *"All of it in 1.7"*. The calls marked **mine** were made while building, for Tomisin to
  confirm or overturn. **They kept every one they were asked about, on 2026-12-29.** Built on
  `pocket-622-one-puzzle-unless-mixing`.
- **Date:** 2026-12-27
- **Amends:** ADR 0378 — **D3**: a tap picks one puzzle, and rows have ticks only while *Mix* is on (D1 here). The list remembers one
  puzzle, not every tick (D2). **D5**: the end has *Try these 4*, and a question got right there isn't done with yet (D5 here).
  **D9**: buying at a puzzle's wall picks it, where it ticked it. **Open**: *Every choice playing after the answer* is decided for
  Hear the gap (D4 here).
- **Amends:** ADR 0379 — **Open**: of the eight earlier puzzles, Hear the gap's choices play after the answer (D4 here).
- **Amends:** ADR 0380 — **D3**: in *Edit puzzles*, and in *Change puzzles* on the form, a changed setting leaves the ticks as they
  are (D3 here).
- **Amended by:** ADR 0418 (2026-12-27) — **Not decided here**: the guides are decided, and built after this on the same branch.
- **Relates to:** 0094 T3 (no score: *Try these 4* counts nothing) · 0256 D3 (locked, not hidden) · 0404 (one missed and then got right
  in the same round still comes back, which D5 follows) · 0407 D4 (a round before the App Store has answered)
- **Schema:** none. The stored key `quizTicks` keeps one puzzle's name where it kept several, and reads either.

## Context

The list kept every tick (0378 D3). A ticked row can be off the screen, and only *mixed* on Start says there's more than one, so a
puzzle from last week joined the one you came for. A changed setting ticked its puzzle as well, so setting one up added it to
whatever was there.

Mixing is worth having: it's in 0378 because Tomisin asked for it. But most rounds are one puzzle, and the list was built the other
way round.

## Decision

### D1 — One puzzle, until *Mix* is on

A tap picks a puzzle in place of the one before. One is always picked, and its row is lit. *Mix*, at the top beside *Save as
exercise*, is filled while it's on. Then every row has its circle, the puzzle you had is ticked, and a tap ticks or unticks.

- **Off again, one is left:** the one picked before *Mix* went on, or if that was unticked, the first in the list still ticked.
- **The first line says which it is:** *Pick one, or turn on Mix for a few.* or *Tick a few to mix them.* Start says *mixed* as it did.
- **Only a mix can have none ticked,** and Start reads *Tick a puzzle to start*, as it did.
- **A saved round keeps its ticks,** in *Change puzzles* and *Edit puzzles* (0380). It's often a mix, and it opens showing all of it.
- **Without the plan *Mix* is there too** (**mine**), with one puzzle to tick. The rest draw their locks and open the wall.

### D2 — The list opens on one puzzle

It remembers the puzzle picked on its own, with every puzzle's settings and the length as before. It never remembers a mix: leave
Puzzles, and *Mix* is off when you're back. A mix worth keeping is an exercise (0380).

- **What an earlier build kept can be several.** The list opens on the first of them, in its own order.
- **Without the plan,** a puzzle that needs one stays remembered, and Name the note is picked until there's a plan again (**mine**).
  In the moment before the App Store has said, Start goes with the puzzle that's picked, as a round from the widget does (0407 D4).
  If the answer is that there's no plan, that round is finished and it's the last: its end has only *Done*.

### D3 — A changed setting picks its puzzle, and leaves a mix alone

A player setting a puzzle up means to play it, so with *Mix* off it's picked. With *Mix* on it changes nothing else: a mix is only
what was ticked. A saved round's puzzles follow the same rule, where a changed setting used to tick (**mine**).

### D4 — Hear the gap's intervals play after the answer

Each interval's chip has a small ▶ once the question is answered, and plays from the same first note, the same way: up, down or
together. *Hear yours* plays only the one that was picked, and a 4th beside a 5th is what tells them apart. Which chord?, Which
scale? and Numbers in a key do the same with theirs (0379, 0404).

### D5 — *Try these 4*

At a round's end, beside *Another round*: a round of only the questions you missed, each once, in a new order. For one it's *Try this
one*, and with none missed it isn't there.

- **It's a round like any other.** It logs its time, and its end lists what was missed again and offers those.
- **One got right there still comes back** (**mine**). You were shown its answer a moment ago. The end before said *These come back
  sooner in your next rounds*, and they do. With none missed this one says so: *None missed this time. They still come back in your
  next rounds.*
- **It's only where *Another round* is.** In a routine a block is one round (0380 D5).

## Not decided here

- **Puzzle guides,** an ⓘ on each puzzle with tips and the theory, which is what the page was for. **Decided the same day by 0418.**
- **The other puzzles' choices after the answer** (0378, Open): the notes' names, Two notes' intervals, Which progression?'s four.

## Alternatives not taken

- **Bring the last mix back.** Offered beside opening on one puzzle. It's the same surprise, one step further off.
- **An icon for *Mix*.** Offered beside the word. No symbol says *more than one*, and *Save as exercise* next to it is one to learn
  already.
- **iOS's own toggle for *Mix*.** On iOS 26 its fill is cut off inside the toolbar's glass and it pushes the title to the side. A
  plain button that's filled while it's on looks right there and on iOS 18.
- **A question got right in *Try these 4* is done with.** That's right for a later round, where you've had time to forget. Straight
  after the answer it says little.

## Consequences

- A player who mixed the same puzzles every time ticks them again, or saves them once as an exercise.
- The manual's pictures of the list, a puzzle's settings, a round's end and *New puzzles* were taken before this, and are on the
  reshoot list.
- `QuizChoices` holds the picking rules, pure and tested, and `QuizzesView` keeps the mix only while it's open.

## Verification

- `QuizChoicesTests`: what a tap, a changed setting and *Mix* going off each leave picked, and one puzzle read back from the several an
  earlier build kept.
- `QuizRoundTests`, `QuizCopyTests`: *Try these 5* asks each missed question once, in an order of its own, none marked as from an
  earlier round, and says how many there are.
- `QuizRoundModelTests`: it waits for the round's end and logs its time. A question got right there still comes back, and one got right in
  a later round doesn't; one missed again is kept once. Hear the gap's intervals play once it's answered and leave the answer as it was,
  and Name the note's names stay quiet.
- `QuizzesUITests`: one picked at a time; *Mix* on from the one picked, off with one left, and gone when the list is opened again; a
  changed setting picks its puzzle; without the plan, Name the note is picked where another is remembered; *Try these 9* asks nine.
- `SavePuzzlesUITests`: a mix saved as an exercise, with its ticks.
- Each was seen failing with what it tests broken. One mistake does its harm at random: rows that tick with *Mix* off pick the wrong
  puzzle half the time, so a run can miss it.
- Looked at: the list with *Mix* off, on, with none ticked and without the plan, light and dark; a round's end down to 320 points wide and
  on its side; an answered Hear the gap; the list and the end at the largest text size. On an 11-inch iPad: the list and a round's end both
  ways up, and an answered Hear the gap. Going to another place in its sidebar and back turned *Mix* off too. On iOS 18.5 only the *Mix*
  button by itself, not the whole app. And, with the App Store's answer held back for 20 s and then no plan, a round of Chord tones
  finished with only *Done* at its end. `WidgetRoundTests` holds the rule the two share.
- **Tried by Tomisin, 2026-12-29, all working:** one puzzle until *Mix* is on, the intervals compared by ear, and *Try these 4*. *Mix*
  with VoiceOver is for the accessibility review (`docs/backlog.md`).
