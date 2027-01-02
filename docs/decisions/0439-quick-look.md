# ADR 0439 — Quick look: the notes show, then go

- **Status:** Accepted 2027-01-02. Tomisin shared the *Fretboard Flash* puzzle from another guitar site, which shows a shape for a moment and
  asks about it once it's gone. They settled the pressure question first: *"Pressure isn't such a bad thing in this context, we provide the
  option the user can decide for themselves. It's a puzzle at the end of the day, this doesn't contradict our wider message of not pressuring
  to practice"*. They tried a mock-up (https://claude.ai/artifact/X4RMbGCCRSobpScJcu87pd, private) and answered its five questions: it starts
  *When I tap*; 2 s, 1 s and ½ s are the lengths; a second look means *It comes back later*; *Chord tones, Triads, Name the note, Two notes*
  have it; and it's called *Quick look*. The calls marked **mine** are for Tomisin to confirm or overturn. Built on `pocket-643-quick-look`.
- **Date:** 2027-01-02
- **Amends:** ADR 0378 — **D4**: a question's notes can leave the neck before it's answered, where the player asks for that. **D5**: a right
  answer after more than one look comes back in a later round, as a slow one does. · ADR 0435 — **D2**: where a question waits for a look, the
  clock waits with it. **D3**: each length of look is a round of its own, with its own quickest time.
- **Relates to:** 0379 D3 (slow answers) · 0424 (what waits for VoiceOver) · 0407 (the widget's question) · 0404 D1 (a round keeps to its settings)
- **Schema:** none. `QuizSettings` gains `looks`, written only where a puzzle has one on, so settings, saved rounds, backups and times from
  before this read as Off.

## Context

Working a shape out string by string and knowing it on sight are different things, and every puzzle so far lets you do the first for as long as
you like. A shape that shows for a second can only be answered by the second.

## Decision

### D1 — The player starts each look, and there's no limit on them

- The question opens with its words, a bare neck and *Show it* right under it. The answers are there to read, faint, and can't be tapped yet.
- *Show it* brings the notes up for 2 seconds, a second or half a second. Then every place they could be is filled for a quarter of a second, so
  the eye doesn't keep them, and the neck is bare again. It can be answered from the moment the notes show.
- *Show it* becomes *Look again*, in the same place. Nothing runs out but the look: the answer can take as long as it takes.
- A bare neck crosses out no strings and plays nothing when it's tapped, since either would say where the notes were (**mine**).
- Leaving Red Moon during a look gives that look back (**mine**).

### D2 — Another look costs nothing now

A right answer after more than one look counts as right, and comes back in a later round. The answer says so, and the end says how many. A wrong
one is a miss, however many looks it had.

### D3 — A timed round waits for the look

The clock, and a slow answer's four seconds, start at the first look. Each length has its own quickest time.

### D4 — Four puzzles, each with its own setting

- *Name the note*, *Two notes*, *Triads* and *Chord tones* have it last in their settings, **Off** until it's turned on. Their own setting, and not
  the round's, so it works in a mix. The puzzle's row ends with it: *1-second look*.
- It's only for questions that show notes and ask what they are. *Two notes* has it for *Which interval?*, and *Triads* for *Name it*. *Put*, *Move*
  and *Find it* are answered on the neck, so there's nothing to take away (**mine**). Their sheets say so.
- A question carried over from the widget keeps its notes up: it has been seen (**mine**).
- **With VoiceOver on, the notes stay up** and are read out, and the sheet says so. A timed round is then one with Quick look off.

### D5 — On the page

- *Show it* keeps its room during a look, so nothing moves. On a phone on its side the neck has the whole height, and it's over the answers.
- Where large text makes the page scroll, *Show it* brings the neck on screen first, so a look isn't spent on half of it.
- The waiting answers are at 70%, which keeps them readable in light and dark. With Reduce Motion the notes go without a fade.

## Rejected

- **Showing by itself as the question opens.** Anyone still reading the question misses it.
- **Another look as a miss.** It would punish the players who need longer.
- **Getting faster through a round,** and any look picked by how you're doing. That's the app deciding how hard to push.
- **A longer look.** *Look again* does it.

## Consequences

- A puzzle added later that shows notes and asks what they are can have it by joining `QuizLooks.quizzes` and `QuizSettings.look(for:)`.
- The look is timed by the round's model and not by the page, which is laid out at several heights at once and would start it more than once.

## Verification

- **The rules** (`QuizLookTests`): a look's stages, one cut short, which questions get one, what's stored and read back, a time for each length,
  and the words.
- **On the round's own model** (`QuizLookModelTests`): nothing answered or timed before the first look, a half-second look measured, leaving
  partway, a slow answer counted from the look, VoiceOver, and the widget's question.
- **At nine text sizes, on phones 375 and 320 points wide** (`LargeTextFitsTests`): both buttons whole in all four puzzles.
- **A page gone before its guitar began to open** (`QuizGuitarRestTests`): it stays closed. The large-text test above draws 144 pages and closes
  each one at once. Every one of them opened a guitar after its close had been, and kept the sound from every test that came later.
- **Driven** (`QuizLookUITests`) on iOS 18.5 and 27.3: a question answered from memory, all four puzzles, the neck on screen during a look at the
  largest text, and a phone on its side.
- **Not tried:** a real device, an iPad, and VoiceOver by ear.
