# ADR 0419 — A round with every answer right ends on a big tick

- **Status:** Accepted 2026-12-28, from Tomisin that day: *"if someone gets all the questions right in the puzzle, could we add like
  a big circular tick or something along those lines to mark that achievement?"* The calls marked **mine** were made while building,
  for Tomisin to confirm or overturn. **D2's was put to them on 2026-12-29 and came back unmarked, so it stands as built.** Built on
  `pocket-624-a-tick-for-a-clean-round`.
- **Date:** 2026-12-28
- **Amends:** ADR 0378 — **D5**: the end of a round with every answer right has a big tick where the missed ones would be (D1 here).
  What's kept is unchanged: the missed questions, and nothing about a round without any (D3 here).
- **Relates to:** 0378 D4 (nothing buzzes, and no sound says right or wrong) · 0094 T3 (no streaks, XP, levels or accuracy over
  time) · 0070 (nothing judges playing) · 0379 D3 (slow answers) · 0417 D5 (*Try these 4*)
- **Schema:** none.

## Context

The end of a round lists the questions missed. With none missed there was nothing to list, so the best round had the emptiest
screen: the count, *None missed this round.*, and a gap down to the buttons.

## Decision

### D1 — A ring and a tick, where the missed ones would be

- In the green a right answer already wears, on the answer's card and on the chips. It's 148 points across, in the middle of the
  page, between the count and *None missed this round.* On its side it has the half the missed questions have.
- The ring is drawn round and then the tick, in about two thirds of a second, once. Turning the screen doesn't draw it again. With
  Reduce Motion it's there at once.
- Nothing buzzes, as nothing does on an answer (0378 D4).
- The words stay as they were. VoiceOver reads the count and *None missed*, and passes over the tick, which says the same.

### D2 — Every answer right, and nothing less

- Every question that could be right was. A slow answer is right, though it comes back (0379 D3).
- A round of Fill the gaps with nothing hidden has nothing to get right, so it has no tick.
- *Try these 4* has it too, when all four are right (**mine**). It's a round like any other, and the line under it still says they come
  back.

### D3 — Nothing is kept

No count of rounds like this, no badge, nothing in the Practice log or on Home. It's a moment at the end of a round, as the count is
(0378 D5), and it's about what you know, never how you play.

## Rejected

- **A tick from some share of the answers**, nine of ten say. It would need a number to explain, and it would grade the rounds under it.
- **Confetti, a sound, or a buzz.** What plays in a round is the music, never a verdict sound, and nothing buzzes (0378 D4).
- **New words**, *Perfect!* or *Well done*. The count and *None missed* say what happened.

## Verification

- `QuizRoundProgressTests`: every answer right, slow ones and ones only heard among them; not with one missed, not with all of them only
  heard, not before the end.
- `ReadablePageTests`: the green is on the end with every answer right, and none of it with one missed.
- **Tried by Tomisin, 2026-12-29, and working:** a round of ten, all right.
