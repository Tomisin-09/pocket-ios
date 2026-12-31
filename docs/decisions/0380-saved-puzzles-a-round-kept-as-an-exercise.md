# ADR 0380 — Saved puzzles: a round kept as an exercise, named, edited, run and planned

- **Status:** Accepted 2026-12-19. ADR 0378 D8 decided that a saved round of puzzles is an exercise; this
  ADR is how. Tomisin asked how it would work (*"how would the save as exercise work again?"*), then for a
  mockup of its naming and editing (*"mock up the save as exercise naming and editing but lets do a lighter
  mock up build than previous mock ups"*). I answered on the design canvas *Puzzles: Save as exercise,
  naming and editing* (private). Tomisin approved it (*"i'm happy with this"*), and then the build plan
  that followed (*"go ahead with the slice 4 plan"*), whose defaults are D4's three skills, missed
  questions coming back, and about 12 seconds a question (D6). What was decided while building is listed
  under Verification, for Tomisin to confirm or overturn.
- **Date:** 2026-12-19
- **Amended by:** ADR 0404 (2026-12-25) — **D4**: the skills gain the three scale puzzles': Which scale?
  (`ear.relative-pitch`, `scale.modes`), Make the mode (`scale.modes`) and Finish the scale
  (`scale.major-minor`, `scale.pentatonic`). A saved round keeps to its own settings, its missed questions
  included. The rest stands.
- **Amended by:** ADR 0417 (2026-12-27) — **D3**: a setting changed in *Edit puzzles*, or in *Change puzzles* on the form (D2),
  leaves the ticks as they are, where it ticked its puzzle. Both still tick as many as you like. The Puzzles list itself now picks
  one at a time unless *Mix* is on. The rest stands.
- **Amended by:** ADR 0422 (2026-12-28) — **D4**: Finish the scale works on `scale.modes` too when one of the four modes is picked for it.
- **Amended by:** ADR 0434 (2026-12-31) — **D6**: a question of *Stay in position* is taken to last about 30 seconds. Every other
  puzzle's is still 12, and the rest stands.
- **Amended by:** ADR 0435 (2026-12-31) — **D1**: the round it holds can be timed, set in *New puzzles* or *Edit puzzles*, and its row and its run
  screen say so. The rest stands.
- **Amended by:** ADR 0436 (2026-12-31) — **D4**: *Chords in the scale* works on `scale.major-minor` and `know.chord-construction`.
- **Amends:** ADR 0378 — **D8**: its list of the skills a saved round serves gains Find the note, Which
  chord? and Numbers in a key, the three puzzles 0379 added (D4 here). The rest of D8 is built as it stands.
- **Amends:** ADR 0379 — **Open**: *Which skills the three serve when saved* is decided here (D4), as its
  likely mapping had it.
- **Amends:** ADR 0071 — **Auto-start**: a Puzzles block waits for its Start wherever it falls in the
  routine (D5). Every other block starts as it did.
- **Amends:** ADR 0216 — **D4**: a fifth fix, *New Puzzles exercise*, for a skill no kind of drill, loop
  or song works on but a puzzle does (D6). *Write your own practice for it* is still the fix for every
  other skill, and the fix enum has five cases, not four.
- **Amends:** ADR 0258 — **D4**: a Puzzles exercise's ⓘ has no **Feel & skills** row (D3). Every other
  exercise's has, as before.
- **Amends:** ADR 0354 — **D2**: the away switch's line reads *Built from your loops and saved puzzles*
  (D6). It is still one line.
- **Relates to:**
  - 0065 T3 and T4: the reserved `flashcard` surface, and the template's payload that holds the round, so
    no schema changes.
  - 0128: one insert path. *Create* goes through it, as every new exercise does.
  - 0334 D4: a cleared name saves the suggestion it then shows (D2).
  - 0139 O3, O7 and O8, as 0378 amends them: away sessions, and what a saved round serves.
  - 0094 T3 and 0378 D5: nothing here builds a score. A round's count is never kept.
  - 0209 D6: a shared exercise is shown before it lands, and says what came across (D5).
- **Schema:** none. The round is the template's payload (0065 T4): `Exercise.templatePayload`, which a
  backup and a shared file already carry. Both are tested (Verification).

## Context

ADR 0378 D8 said a round of puzzles can be saved as an exercise: kept in the library, run as rounds,
scheduled by the planner from the skills its puzzles serve, and held by an away-from-your-instrument
session. It left the how open: what the exercise is called, whether its puzzles can change, what its
screens show where a drill's show a tempo, and how long the planner thinks a round takes. ADR 0379 added
three puzzles and left their skills to this slice.

An exercise in Red Moon is a drill: it has a feel, a tempo plan, a ramp, a phrase to edit. A round of
puzzles has none of these. Every screen that meets one has to say something true about it instead.

## Decision

### D1 — The Puzzles template

- **A new template, *Puzzles*** (`ExerciseTemplate.quiz`, stored as `quiz`), on 0065 T3's reserved
  `flashcard` surface. It is not in New exercise's list of types: a Puzzles exercise is made from puzzles
  (D2, D6), never from a blank form.
- **Its content is the round:** the ticked puzzles, each one's settings, and the length (10, 15 or 20
  questions), as `QuizExerciseContent`, versioned and read forgivingly. A puzzle a later build added is
  dropped from the round this build reads (D3 keeps it safe). A round with no puzzle this build knows
  doesn't read at all, and the exercise shows as made in a newer version.
- **Its suggested name comes from its puzzles:** one puzzle is its own name (*Two notes*), one group's
  puzzles are named for the group (*Fretboard puzzles*), and more than one group is *Mixed puzzles*. A
  name the library already has gets the first free number (*Two notes 2*).
- **The switches that meet it answer it:** no phrase, no rhythm, no shape to edit, and never the drill
  form.

### D2 — Saving

- ***Save as exercise*** is on the Puzzles list's toolbar and under *Another round* at a round's end.
  Both open **New puzzles**, the canvas's form: the suggested name, the puzzles with their settings,
  *Change puzzles*, the length, and *Works on* from the puzzles. *Create* goes through the one insert path
  (0128), and the new exercise opens.
- **From a round's end** the round closes first and the list opens the form, since a sheet can't rise from
  a cover that is going away.
- **A cleared name saves the suggestion it then shows,** as the drill form does (0334 D4).
- **It makes an exercise, so it sits behind the plan** with New exercise (0378 D9).

### D3 — What it works on, and editing it

- ***Works on* follows the puzzles.** Setting a round writes the skills from its puzzles (D4), and only on a
  Puzzles exercise. It is shown, not chosen: *From its puzzles, so it changes when they do.*
- ***Edit puzzles*,** under its puzzles on its own screen, opens the Puzzles list on the exercise's round:
  tick or untick puzzles, change their settings, pick 10, 15 or 20. *Works on* follows the ticks as they
  change, and *Done* writes the round and *Works on* together. *Cancel* asks before throwing a change away,
  and a failed save says so and offers to try again.
- **The name doesn't follow the ticks.** The sheet says so, and renaming stays in Exercise details, where
  every exercise's name is changed.
- **Not everywhere:** a routine's block offers no *Edit puzzles*, since the block is the routine's to run.
  Neither does a round this build reads only in part (a newer version's, or one with a puzzle, setting or
  field this build doesn't know): writing it back would drop what this build can't see.
- **Exercise details have no *Feel & skills* row** for a Puzzles exercise (amending 0258 D4): there is no
  feel, and what it works on isn't chosen. Its *Progress* says how many times it was practised, without
  the sentence about a tempo trajectory.

### D4 — The skills a saved round serves

0378 D8's list stands, and the three puzzles 0379 added take the mapping its Open suggested:

- Find the note: `know.notes`.
- Which chord?: `ear.relative-pitch` and `know.chord-construction`.
- Numbers in a key: `scale.major-minor`.

A round serves every skill of every puzzle in it.

### D5 — Running it

- **On its own screen:** each round's length, its puzzles with their settings, what it works on, and
  *Start*. A round that reaches its end is a run of the exercise: logged to it, and to its routine in one,
  and the exercise counts as practised. A round left early logs nothing. Missed questions are kept as any
  round's are, and come back as 0378 D5 has it.
- **The end of a round on its own** offers *Another round* and *Done*. *Done* goes on to the exercise's
  Done screen: the player's own rating and a note, with no tempo (0378 D8).
- **In a routine, a block is one round a rep.** The round's end has one button, the block's *Done* or
  *Finish*, and the routine's Done screen follows, with no tempo card.
- **A Puzzles block waits for its Start** (amending 0071's auto-start). Auto-start keeps the player's hands
  on the instrument between blocks; a round needs no instrument, and an auto-started round would cover the
  routine's skip, back and close. A generated session that held one stuck on it before this.
- **Rows say what a round is** where a drill's say its tempo: *15 questions, mixed* in the library, a
  routine and Up next. Its block preview shows the round. A Puzzles block records no take and offers no
  revision. The routine Done screen's caption drops its tempo clause where there is no tempo.
- **Shared, it is shown as its puzzles.** *Add this exercise?* shows its puzzles (three by name, more by
  count) and *Each round*, where a drill shows its feel and tempo plan, and says *its puzzles, their
  settings and its length come across*. It lands whole.

### D6 — Planning it: away sessions, goals and the planner

- **It needs no instrument, and says so without a tick.** A Freeform exercise declares it; a Puzzles
  exercise never wants an instrument, so it always counts as away work. An away session, Quick or shaped
  by goals, can hold one beside loops (0378 D8, 0139 O8 as amended).
- **The planner prices a round by its questions,** about 12 seconds each: 10 questions are 2 minutes, 15
  are 3, 20 are 4. Not by a tempo ramp, which a round doesn't have, and a longer allotment doesn't stretch
  a round. A Puzzles block in a generated session takes **as many rounds as fill its share** instead, as
  reps (at least one), so the session's length counts them.
- **A goal's fix.** A kept skill that reaches nothing, and that no kind of drill, loop mode or song works
  on but a puzzle does, offers ***New Puzzles exercise*** (amending 0216 D4). It opens New puzzles on the
  puzzle that lists the skill earliest, ties broken by the list's order, with the Puzzles list's settings
  and length and a name clear of the library: note names open it on Name the note, intervals on Two notes.
  A skill a drill serves still offers the drill (chord construction offers Chords, scales offers Scales),
  and *Write your own practice for it* is still the fix for every other skill.
- **The words that said away sessions were built from loops** now say both. The switch's line reads
  *Built from your loops and saved puzzles* (amending 0354 D2): measured in the app's font, it is no wider
  than *Listening work built from your own loops*, so it stays on one line wherever that did. With
  nothing to build from, the notice says the session is built from loops and saved puzzles, and how to
  make either.

## What stays out

- **A Puzzles exercise from New exercise's types.** It is made from puzzles, on the Puzzles list or from a
  goal.
- **Renaming from *Edit puzzles*,** and editing a block's puzzles from inside a routine.
- **A score of any kind:** a pass mark, accuracy over time, a best round (0094 T3, 0378 D5). The rating on
  the Done screen is the player's own.

## Open

- **12 seconds a question,** until rounds have been timed. A round that reaches its end logs its time
  (0378 D10), so the number can be read from real rounds.
- **The away outline and the session's name.** With the switch on, each length still says *N blocks of
  listening work*, and the session is still *Listening Session*, when puzzles are in it.
- **The routine block's Done screen asks *How clean did that feel?*,** a question about playing, over a
  round of puzzles.

## Consequences

- **Code, pure and unit-tested:** `ExerciseTemplate.quiz`; `QuizExerciseContent` and `QuizExerciseName`
  (`Core/Quiz/QuizExercise.swift`); `Quiz.skills`; `Exercise.quizContent`, `setQuizContent` and
  `quizContentIsReadInPart`; `SessionEstimate.seconds(forRound:)` and `rounds(toFill:roundMinutes:)`;
  `PracticePlanner.puzzlesRoundMinutes`; `SkillAssociation.Fix.savePuzzles` and `preferredPuzzle`;
  `ReceivedExercise.puzzles` and `whatCrosses`; `QuizCopy+Exercise`.
- **On screen:** New puzzles (`NewPuzzlesForm`), the shared `QuizChoiceList` and `QuizLengthPicker`, the
  saved exercise's screen (`PuzzlesRunView`, `SavedPuzzlesSummary`), `EditPuzzlesSheet`, the goal fix
  (`SkillFixExercise.puzzlesSeed`), and the received preview, whose rows now stack at the accessibility
  sizes (`LabeledControlRow`).
- **Copy that changed:** the away switch's line and its empty notice (D6), and Settings ▸ Routines ▸
  *Auto-start blocks*: *…the first always waits for you, and so does a round of puzzles.* (D5).
- **Docs:** the manual's `puzzles.md`, `exercises.md`, `routines.md` and `sessions.md`, and its Practice
  and Settings references; the design brief's Puzzles row; PROJECT.md; `docs/architecture.md`; the
  CHANGELOG.

## Verification

Built on `pocket-559-save-puzzles-as-exercise` in six steps, each its own commit. Each step's unit and UI
tests ran on the iPhone 17 simulator (iOS 26.5) before it was committed, and `swiftlint --strict` and
`check-manual` passed on each.

- **Step 1, the template** (`764ab51c`): `QuizExerciseTests` (19, new) and the template, library-sort,
  phrase, choices and template-sweeping suites, 172 tests, 0 failures. Two mutants (the decoder's
  no-puzzle guard, the setter's kind guard) each failed their own test.
- **Step 2, saving** (`576707bb`): `QuizExerciseSeedTests` (4, new) and four suites beside it, 47 tests, 0
  failures. `SavePuzzlesUITests` (2, new), `QuizzesUITests` (8) and `PracticeAsTriadsUITests` (1) passed.
  Screenshots of the list, New puzzles, Change puzzles and the round's end were checked.
- **Step 3, running** (`9a951636`): tests added to five unit classes, and to `SavePuzzlesUITests` for the
  run, the Done screen and a routine's block. `TemporarySessionUITests` went red on this step: a generated
  session that held a Puzzles block stuck on it, which is why a Puzzles block waits for its Start (D5).
- **Step 4, editing** (`4490d447`): `QuizExerciseEditTests` (6, new). On the final tree, 46 unit tests and
  13 UI tests (the Puzzles list's 8, saved puzzles' 5) passed. Six mutants each failed at their own check:
  the setter's guard and the read-in-part comparison (unit); *Edit puzzles* on a routine's block, *Feel &
  skills* back, *Done* not saving, and the tempo sentence back (UI). At the largest text size the edit
  sheet's footing moves into its list, and the saved exercise's screen holds.
- **Step 5, planning** (`3df916a1`): `PuzzlesPlannerTests` (12, new), two added to
  `SkillAssociationTests`, one to `GoalSkillReachUITests`. The whole unit plan (`PocketLogic`) ran 6,188
  tests, 0 failures. Ten mutants in four batches each failed at their own assertion, the goal fix's UI
  test among them (*named e.g. Spider*: the drill form had opened). The switch's line was measured in
  Futura Medium 13 against the line it replaces (236.0 pt against 238.5) and seen on one line.
- **Step 6, the received preview** (`95c7de89`) **and these docs:** `SavedPuzzlesTravelTests` (4, new) send a saved round
  through a backup (export, encode, decode, restore: uid, round, settings and *Works on* back whole) and a
  share (previewed as its puzzles, landing whole), and pin a drill's preview as it was. Four mutants each
  failed their own line, and the whole unit plan ran 6,192 tests, 0 failures. C16 failed when 0354's
  back note was taken out, naming the missing edge. Hosted renders of *Add this exercise?* at the standard size, at AX5, and on a
  375-point phone: before the rows stacked, AX5 broke *Typ/e* and *questio/ns*; after, nothing breaks.
  `check-manual` failed on a deliberately wrong quote of the auto-start line, naming the file.
- **Decided while building,** for Tomisin to confirm or overturn: a Puzzles block waits for its Start (D5);
  *Feel & skills* and the tempo sentence go from a Puzzles exercise's details (D3); a round read in part
  can't be edited (D3); rounds fill a generated block's share, at about 12 seconds a question (D6); the
  goal fix's puzzle, and the away line's words (D6); the received preview (D5). The routine player also
  builds no block until the tune-up question is answered: its first frame built block 1 under the
  question, and an auto-starting block started there, behind it.
- **Not verified here:** the whole UI suite, which is dispatched on the branch before it merges; the phone;
  VoiceOver.
