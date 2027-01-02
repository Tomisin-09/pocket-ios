# ADR 0435 — Time a round, against your own quickest

- **Status:** Accepted 2026-12-31. Tomisin: *"I really want to explore how we could add a timed element to the fretbord puzzles? I know I've
  brought it up before but I feel like if there's any place in the app to add a gamified element its here. we could make timing optional.
  They'll only be competing with themselves though."* I offered four ways and they picked *Time a round*: your usual 10, 15 or 20 questions
  with a small clock counting up, which stops while you read an answer, and 5 seconds for a miss. They approved the plan built on it. The calls
  marked **mine** are for Tomisin to confirm or overturn. Built on `pocket-633-time-a-round`.
- **Date:** 2026-12-31
- **Amends:** ADR 0094 — **T3**: a round of puzzles may be timed, and the quickest it's been is kept to be beaten by the same player at the same
  round. Streaks, XP, levels, accuracy over time and leaderboards stay out. · ADR 0378 — **D4**: *No timer* is now *no timer unless you turn it
  on*, and then it counts up. **D5**: a timed round's end says its time under the count, and the quickest is kept beside the missed questions.
  Still no score, no count of tries and no history. **What stays out**: *timers* leaves that list. The rest of it stays. · ADR 0379 — **D3**: the
  slow answers' line no longer says there's no clock on screen, since a timed round has one. Slow answers are as they were. · ADR 0380 —
  **D1**: a saved round can be timed, and its content says so.
- **Amended by:** ADR 0436 (2026-12-31) — **D1**: *Chords in the scale* can be timed as well. · ADR 0439 (2027-01-02) — **D2**: a question with a
  Quick look starts the clock at its first look, not as it shows. **D3**: each length of look has its own quickest time.
- **Relates to:** 0070 (nothing here listens to playing, or judges it: the time is how long an answer took) · 0181 D3, 0188 and 0189 (a stored
  fact, in the backup, on a new model) · 0417 D5 (*Try these 4*) · 0407 (a round from the widget)
- **Schema:** one new model, `QuizBestTime`. Additive, so there's no migration (0189). `QuizExerciseContent` gains `timed`, written only while it's on.

## Context

0378 ruled out a timer, and 0379 answered Tomisin's first idea, a bonus for answering within two seconds, with slow answers that come back: a
bonus is a score, and a score kept is what 0094 T3 is there to stop. What it stops is the app measuring the player. A time isn't that by itself.
It becomes that when it's charted, averaged, compared with somebody else's, or held up when it gets worse.

Knowing the neck is also the one thing in the app where being quicker is the point. A player who has to think for four seconds to find an E♭ knows
where it is and can't use it yet. So this is the place for it, and nowhere that a player plays.

## Decision

### D1 — A button after the length, off until it's turned on

- A stopwatch follows *Questions* 10 · 15 · 20. It stays lit while it's on, the list remembers it, and Start reads *Start · 15 questions, timed*.
- **Only the puzzles answered on the neck, or about what's on it, can be timed:** the Fretboard group, *Chord tones*, *Make the mode* and *Finish
  the scale*. In the puzzles by ear the time would mostly be the sound's, and *Numbers in a key* is worked out rather than found (**mine**). With
  one of those ticked the button is greyed out, and comes back as it was left. Left on, the line over Start says which puzzles can't be timed.
- **It has no lock of its own** (**mine**). *Name the note* is free, so it can be timed for free.
- *New puzzles* and *Edit puzzles* have it too, so a saved round can be timed, in the library and in a routine. A round from the widget isn't, and
  neither is *Try these 4*: it's a different round every time, so there's nothing for it to be quicker than. If the plan ends during a mix, *Another
  round* has only its free puzzle left, and isn't timed: its time would pass for the mix's, and never be beaten.

### D2 — The clock counts up, and only while a question waits

- It starts as the round opens, with its first question there to read, and stops at each answer until the next question shows. It doesn't wait for
  the guitar, which can take a moment to open. Reading an answer is where the learning is, so it's never what costs time. *Next* is still a tap,
  since by then the clock has stopped.
- It stops while Red Moon isn't in front, so a phone call costs nothing.
- **A miss adds 5 seconds, once,** however many wrong taps it took, and *Show the rest* is a miss. Without it, guessing would be the quickest way
  through. It's the same everywhere (**mine**). Where there are only three answers, as in naming an inversion, a slow player could still gain by
  guessing, and the end says how many were right.
- **It says the time, and nothing else.** Whole seconds, beside *8 / 15*, in ink. No countdown, no sound, no colour change, nothing that hurries.

### D3 — Your quickest, for the same round

- A time can only be beaten by the same round: the same puzzles, each set to ask the same things, the same number of questions, and the same neck.
  Change one and there's a new time to beat. Settings that don't change what's asked don't count: another puzzle's, a key picked and then left for
  *Naturals*, *Slow answers come back*.
- **Over Start** is *Quickest so far 1:12*, or before there's one, *Each miss adds 5 seconds.*
- **The end** has the time under the count, *Quickest so far* beside it when it is, or the one to beat when it isn't, and how much of it was for
  misses. A slower time gets no other word.
- Times are whole seconds, as the clock shows them, and the same again isn't quicker.
- A round saved as an exercise and the same round on the list share one time.

### D4 — What's kept is one time a round

- `QuizBestTime` holds the round, its seconds and when it was set. A quicker time takes the last one's place, so there's no history to chart and
  nothing to fall behind.
- Only the puzzles read it. Home, goals, mastery, the planner and the Practice log don't, and the log's time for a round is what it was (0378 D10).
- It's in the backup. A restore adds the backup's times to the library's, and whichever is quicker counts, so restoring never makes a round
  slower.
- A round with anything in it this build doesn't know, from a later one, is left as it is and counts for nothing here. A list reads round a setting
  it doesn't know. A time can't, since what's left would pass for one of this build's rounds.

## What stays out

Streaks, levels, points, leaderboards, sharing a time, a chart or an average of your times, a reminder about one, and anything that says a time was
slow. Nothing about playing is timed or compared (0070).

## Rejected

- **One minute,** as many as you can before it runs out. It's the most like a game, and a countdown brings the pressure this app keeps out. A whole
  progression doesn't fit it well either.
- **Both.** Two bests a puzzle, and a second way to start a round.
- **No clock on screen,** only a time at the end. The calmest, and the least like what they asked for.
- **A quickest time for each question.** It would be a ranking of what you know, note by note. *Slow answers come back* does the useful half.

## Consequences

- The app has its first number to beat. This ADR is the line round it: a time is for a round of puzzles, the player asks for it, it's theirs alone,
  and only the best of it is kept. Anything past that needs a new decision, as 0094 asked of this one.
- A setting added to a puzzle that can be timed has to be added to `QuizSettings.asPlayed`, or two different rounds would share a time. A test
  fails until it's there, or is listed as one that's never timed. One added to `NoteOptions` counts from the start, and a test fails until it's
  listed either way.
- A setting that's taken out, or a length no longer offered, leaves the times of the rounds that had it unread.

## Verification

- **The clock** (`QuizClockTests`), with every moment passed in: it runs while a question waits and stops at the answer, a miss adds five seconds
  once, and its seconds turn when the screen's do.
- **What makes it the same round** (`QuizTimedRoundTests`): each setting changes its own puzzle's round and no other's, and one that's neither
  part of a round nor listed as never timed fails the test. A round with a puzzle, a setting, a value, a length or a neck from a later build isn't
  read as one of this build's.
- **On the round's own model** (`QuizTimedRoundModelTests`): away from the app costs nothing, before the guitar has opened as well as after, several
  wrong taps are one miss, a round left early keeps no time, and *Try these 4* isn't timed.
- **Kept and backed up** (`QuizBestTimeTests`): only a quicker time is kept, a backup from before this still opens, and a restore never makes a
  round slower.
- **Driven** (`QuizTimedUITests`): ten questions from the stopwatch to the end and back to the list, a puzzle by ear greying it out, and a round
  saved as an exercise.
- **Updated over `main`'s build** on a simulator, with two saved rounds, nine missed questions and a logged round in its store. It's the same store
  afterwards, by the time it was made, every row is there under its own id with nothing changed, and a round timed there is kept beside them.
- **Thirty-seven faults were put in, a few at a time,** and each failed its own check.
- **Looked at** on an iPhone 17 Pro, a phone 375 points wide and an iPad Pro, in light and dark, at the largest text size, and a round on its
  side.
- **Not tried:** a real device, and VoiceOver by ear.
