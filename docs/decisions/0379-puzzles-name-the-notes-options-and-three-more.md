# ADR 0379 — Puzzles: Name the note's options, the way to a place, slow answers, and three more puzzles

- **Status:** Accepted 2026-12-19. Tomisin played slice 3 of ADR 0378 on the phone, then asked for more
  from Name the note and for other puzzles. I answered on the design canvas *Red Moon puzzles*
  (private), and Tomisin approved it: *"i'm happy with the mock ups, recommendations and new puzzles.
  Lets commit then build"*. Their words, by where each is decided:
  - D1: *"I'm also thinking we could provide a sharps/flats option, a per string option and a key
    option beyond G major (might need a picker for the last 2. or even options for you to provide a
    custom range? it's more options what would actually be the best way to present them?"*
  - D2: *"How best could you help someone identify a note without counting from the open string?"*
  - D3: *"For name the note, I think we could provide a time element? Like answering within 2 seconds
    gives you a bonus or answer after gives you half? this needs to be given more thought though."* A
    bonus is a score, which 0378 D5 and 0094 T3 keep out, so I recommended D3 instead. The canvas
    showed it, and Tomisin approved it with the rest.
  - D4 to D6: *"Are there any other reccommendations or puzzles you'd think to introduce that would be
    beneficial?"* Of the three I suggested: *"I like the other puzzles as well, let's implement them as
    well"*.
  - D7: 0378 D9's rule, which is Tomisin's (*"I only want 1 quiz, the name the note quiz, to be
    free"*). The canvas's wall read *"The other ten puzzles come with the plan"*.

  The words on screen are the canvas's, and every puzzle's name is still a working name (0378, Open).
- **Date:** 2026-12-19
- **Amended by:** ADR 0380 (2026-12-19) — **Open**: *Which skills the three serve when saved* is decided
  there (its D4), as the likely mapping below had it.
- **Amended by:** ADR 0404 (2026-12-25) — **D3**: a slow answer *comes back in a later round*, not *your next* one,
  and the first question's clock starts once it can be read. **D4**: *Ask for* has a third choice, *Both*, and on one string a tap
  counts only on the frets set, so an octave outside them just plays. The answer's way to the place opens the
  neck out to a note near the frets shown. **D5**: Which chord? asks about sus2 and sus4 too, and draws the kind before the
  chord, each as likely, so one kind's chords can come again before another's have all been asked. **D7**: the other
  thirteen puzzles are the plan. The options (D1), the ways (D2), the rest of the slow answers (D3) and what's left stand.
- **Amended by:** ADR 0417 (2026-12-27) — **Open**: *The eight earlier puzzles' choices playing after the answer* is decided for
  Hear the gap: its intervals play. The rest are still open.
- **Amended by:** ADR 0433 (2026-12-31) — **D1**: the *Notes* page changes sharps to flats and back. **D4**: *Find the note* can mix
  them, and then C♯ and D♭ are two questions.
- **Amended by:** ADR 0435 (2026-12-31) — **D3**: there's a clock on screen in a round the player has timed, so the switch no longer says there
  isn't. Slow answers come back as they did, and their times still aren't kept.
- **Amended by:** ADR 0434 (2026-12-31) — **D7**: the other fourteen puzzles are the plan. *Triads* and *Stay in position* borrow D4's taps, its
  count and its *Show the rest*.
- **Amended by:** ADR 0436 (2026-12-31) — **D7**: the other fifteen puzzles are the plan. *Chords in the scale* asks among D6's numbers.
- **Amends:** ADR 0378 — **D2**: eleven puzzles, not eight. Name the note's four settings become its
  options (D1 here), and Find the note, Which chord? and Numbers in a key join the groups (D4 to D6).
  **D4**: *No timer* now means no clock on screen. A right answer that took a while can come back, when
  the player turns that on (D3 here). **D9**: the other ten are the plan, not the other seven, and
  Name the note is still the one free puzzle (D7 here). **D12**: Find the note shows a bass's four
  strings too. **Open**: *More for Name the note* is decided here. *Every choice playing after the
  answer* is decided for the three new puzzles only. D1, D3, D5 to D8, D10 and D11 stand, and so does
  the rest of D2, D4, D9 and D12.
- **Relates to:**
  - 0094 T3 and 0378 D5: nothing builds a score. A slow answer is a question that comes back, as a
    missed one does. No time is shown, and none is kept.
  - 0258: each of the options' rows says its value.
  - 0263 D2 and D4: the three new puzzles are practice, so they are on the plan. The wall, Settings ▸
    Your plan and Help & FAQs say *the other ten*.
  - 0218 D1: Numbers in a key names chords by their numbers, never after a song.
  - 0362 D3 and D4: the band's shapes and strum, which Which chord? and Numbers in a key play.

## Context

Slice 3 gave Name the note four settings: *Naturals, frets 0–5*, *Naturals, frets 5–12*, *All twelve,
whole neck* and *Notes of G major*. After playing it, Tomisin wanted sharps and flats, a string at a
time, any key and a stretch of frets of their own, and asked how to present that many options. They
also asked three things:

- how to find a note without counting up from the open string;
- whether there could be a time element;
- which other puzzles would help.

Counting up from the nut is how most players find a note, and it is slow. Players who know the neck
find a note from a few places they know without thinking: the open strings, the 12th fret, the dots
on the low strings. From those, an octave shape or a same-note shape gets them to the rest.

## Decision

### D1 — Name the note asks from its options: notes, frets and strings

- **Three rows on the sheet**, each showing its value (0258):
  - **Notes:** *Naturals*, *All twelve*, *Only sharps and flats*, or *In a key*. *In a key* shows the
    twelve keys, with the chosen key's notes under them (*E♭ major: E♭ F G A♭ B♭ C D*).
  - **Frets:** *Open position* (0 to 5), *Up the neck* (5 to 12), *Whole neck* (0 to 12), *The dots*
    (3, 5, 7, 9, 12), or *Your own range*. Your own range is set with *From fret* and *To fret*, and
    covers three frets at least.
  - **Strings:** each string on or off, at least one. Three quick picks: *All six*, *Low E and A* and
    *Top three*. On a bass they are *All four*, *E and A* and *Top three*.
- **Four presets at the top, under *Start from*.** One tap sets the notes, frets and strings:
  - *Open position*: naturals, frets 0 to 5. A new player starts here.
  - *The dots*: all twelve, on the low E and A's dots.
  - *Root strings*: all twelve on the low E and A, the whole neck.
  - *Everything*: all twelve, the whole neck.
- **A small neck under the presets lights every place a round can ask,** captioned *24 places on the
  neck*. Sometimes none of the notes picked are on the frets picked. Then a round asks them along the
  whole of the strings picked, and the caption says so. The puzzle always has something to ask.
- **Spelling.** In a key, a note is spelled by the key, so F♯ major has E♯ and G♭ major has C♭
  (`ProgressionKey`). Otherwise a note is named as the player spells, with sharps or flats. The answer
  chips show both names for the five notes between the naturals, as they did before.
- **The row's value line reads the options:** *Naturals, frets 0 to 5*, *All twelve, on the dots, low E
  and A*, *In E♭ major, whole neck*.
- **What slice 3 kept reads the same.** Its four settings, in the list and in a kept question, read back
  as the same notes, frets and strings (`NoteRange.options`). Nothing writes the old setting now.

### D2 — The way to a place, never counted from the nut

- **The answer shows how to find the place from a landmark,** a note the player knows: an open string,
  fret 12, or a dot at 3, 5, 7 or 9. Only the strings whose dots players learn have dot landmarks: the
  low E, the A and the high E on a guitar, and the E and A on a bass.
- **From a landmark, it is at most one shape and one fret:**
  - beside a landmark, one fret up or down;
  - the octave two strings up, two frets on: low E to D, and A to G;
  - the octave from the A to the B, two frets back;
  - the same note on the D from the A (five frets back), on the G from the B (four frets on), or on
    the B from the high E (five frets on);
  - and where no shape lands on the place itself, one fret more.
- **Every place on the first twelve frets of both necks has a way,** with at most two landmarks. No
  answer says *up from* or *down from* the open string.
- **The words name a landmark by its sharp,** as the dots are learned: *G, the high E's dot at 3, the
  same note on the B string: five frets on. Then one fret up.* The neck outlines the landmark, and
  VoiceOver reads it as *on the way*. A place that is itself on a dot gets the string's dots instead: *On
  a dot. The A string's dots: C at 3, D at 5, E at 7, F♯ at 9.*
- **Name the note's answer shows the way,** and so does Find the note's on one string (D4).

### D3 — Slow answers come back, when the player turns it on

- **Name the note's sheet has *Slow answers come back*, off to start.** With it on, a right answer that
  took 4 seconds or more from the question showing still counts as right. It also comes back in the
  next round, as a missed question does. Under that answer: *It took a while, so it comes back in your
  next round.* The end adds *2 slow answers come back too.*
- **There's no clock on screen, and nothing about time is kept.** A slow question is kept as a missed
  one is (0378 D5), and it goes once it's answered right in time. The time itself is never stored.
- **Only Name the note has it,** as Tomisin asked.
- **4 seconds is the canvas's number.** It's set in one place (`QuizRoundProgress.slowSeconds`), so it's
  easy to change after trying it.
- **Rejected:**
  - A bonus for speed, or half marks for a slow answer. Both are a score, which 0378 D5 and 0094 T3
    keep out.
  - A clock or a countdown on screen. That adds pressure, and nothing on screen needs it.

### D4 — Find the note

- **Name the note in reverse:** the puzzle names a note, and the player finds it. Under *Ask for*:
  - **One string:** *Find G*, *On the D string*. The player taps a fret on that string.
  - **Every place:** *Find every G*. The player taps every place the note is, within the options.
- **It has Name the note's options** (D1), without *Slow answers come back*. Its row starts with how it
  asks: *One string, naturals, frets 0 to 5*.
- **One string:** a tap on the string answers. A wrong tap is struck through and labelled with its own
  note, and the right place plays 0.7 s after it. The answer shows the place, the way to it (D2), and
  *Every other G is circled.*
- **Every place:**
  - *Found 2 of 7* counts the places found, and a tap on a fret that isn't the note is struck through
    and stays.
  - Finding the last place answers the question. It's right only if no tap was wrong.
  - *Show the rest* gives up: the places not found show, and the question counts as missed.
  - The answer lists every place by string and fret, then the octave shape:
    *Skip a string for the octave: two frets on from the low E or A, three from the D or G.*
- **Every tap plays its note.** An every-place answer plays the places 0.3 s apart, low to high.
- **Questions:** never the same note twice running. On one string, a string and a note aren't asked
  together again until the other pairs have been asked.

### D5 — Which chord?

- **A chord plays, and the player picks its kind:** *Major*, *Minor*, *7*, *maj7* or *m7*. Each chip
  shows the kind's tones under its name (*R ♭3 5*). The chord plays as the question shows, as Hear the
  gap's interval does.
- **Settings:** *Kinds*: *Major and minor*, *Sevenths* or *All five kinds*. *How it plays*:
  *Strummed*, *Picked* or *Both* (picked, then strummed). A new player starts on *Major and minor* and
  *Both*.
- **The answer shows the chord's shape and its tones.** The shape is the guitar's for everyone, as the
  chord-tone puzzles' are. The tones sit in tiles that play the chord, then the note (0378 D4's tiles),
  over *Am: A, C and E.* After the answer, each kind's chip plays that kind on the same root: *Tap a kind
  to hear it on A.*
- **Questions:** every chord of the chosen kinds comes up once before any comes again, and never the
  same chord twice running.

### D6 — Numbers in a key

- **Two ways to ask, both in a major key:**
  - *Name the chord*: the puzzle gives a number and the player names its chord. In E major, *IV* is *A*.
  - *Name the number*: the puzzle gives a chord and the player names its number. In E major, *A* is *IV*.
- **Settings:**
  - *Numbers*: *I, IV and V*, *Add the vi*, or *All six* (the key's six chords, without the vii°, as
    in Fill the gaps).
  - *Keys*: *Common keys* (C, G, D, A, E and F) or *All twelve*.
  - *Ask for*: *Both ways*, *The chord* or *The number*.

  A new player starts on *Add the vi*, *Common keys* and *Both ways*.
- **The key spells the chords** (`ProgressionKey`): F♯ major's iii is *A♯m*, and G♭ major's is *B♭m*.
- **It plays the key's I, then the chord, 1.15 s later,** so the player hears the number in its key.
- **The answer** says *In E major, the IV is A.*, then *I, IV and V are major; ii, iii and vi are
  minor.* It shows the key's six chords as tiles, and each tile plays its chord. After the answer, each
  number's chip plays the I and then its chord.
- **Questions:** never the same key and number twice running, and a round doesn't ask the same one the
  same way again while there's another to ask.

### D7 — The three new puzzles are on the plan

Name the note is still the one free puzzle. Find the note, Which chord? and Numbers in a key are on the
plan, and are locked as the seven are (0378 D9). Where D9 says *the other seven*, it is now *the other
ten*: on the wall (*"Name the note is free for good. The other ten puzzles come with the plan, along with
drills, routines, Today's session and the loop trainer."*), in Settings ▸ Your plan, and in Help & FAQs.
The `quizzes` door covers all ten, so there's no new door.

## What stays out

- A score in any form: no bonus for speed and no half marks (D3).
- A clock, a countdown or a time on screen (D3).
- Minor keys in Numbers in a key. Its words, chords and numbers are a major key's.

## Open

- **Which skills the three serve when saved** (0378 D8), decided with slice 4. A likely mapping: Find
  the note, `know.notes`; Which chord?, `ear.relative-pitch` and `know.chord-construction`; Numbers in a
  key, `scale.major-minor`.
- **The eight earlier puzzles' choices playing after the answer** (0378, Open). The three new puzzles'
  chips play after the answer, and the eight are still open.
- **4 seconds** (D3), until someone has played with it on.

## Consequences

- **Code, pure and unit-tested in `Core/Quiz`:** `NoteOptions` (D1), `NeckRoute` (D2),
  `FindTheNoteQuestion` (D4), `WhichChordQuestion` (D5) and `NumbersQuestion` (D6). `QuizQuestion` gains
  their three cases, so a kept question can be any of them. `QuizRoundProgress` counts a slow answer,
  and `MissedQuestions.Outcome` carries it (D3).
- **On screen:** `QuizNoteOptionsForm` (the options and their Notes, Frets and Strings pages),
  `QuizFindPage`, and `QuizChordPages` (Which chord? and Numbers in a key).
- **What's stored changes shape, not place:** the list's settings JSON and a kept question's JSON. Both
  read what slice 3 wrote (D1). No model changes, so the store needs no migration.
- **The plan:** no new door. Its copy says *the other ten* (D7).
- **Docs:** the manual's `puzzles.md`, the design brief's Puzzles row, PROJECT.md,
  `docs/architecture.md` and the CHANGELOG.

## Verification

Built on `pocket-558-new-puzzles`, from slice 3's commit (`a02c0f12`), on 2026-12-19.

- **What was built.**
  - **The options (D1):** `NoteOptions` and its sheet, `QuizNoteOptionsForm`, with the presets, the
    small neck and the Notes, Frets and Strings pages. Name the note's questions are asked from the
    options, and a kept question carries them.
  - **The way (D2):** `NeckRoute`, its words in `QuizCopy`, and the landmark outlined on the neck in
    Name the note's and Find the note's answers.
  - **Slow answers (D3):** the switch, `QuizRoundProgress`'s slow count, `MissedQuestions.Outcome.wasSlow`,
    the answer's line and the end's.
  - **The puzzles (D4 to D6):** their questions in `Core/Quiz`, their pages, list rows, sheets, pictures
    and missed-question rows.
  - **The plan (D7):** the wall, Settings ▸ Your plan and Help & FAQs say *the other ten*.
- **Decided while building:**
  - **Options that ask no place still ask** (`askedPlaces`): along the whole of the strings picked, and
    the small neck's caption says so. The canvas showed *0 places* and left the round with nothing.
  - **The sharps-and-flats row lists them as the player spells them,** *D♭ E♭ G♭ A♭ B♭* with flats.
  - **At the accessibility sizes** (rendered at AX5 at the SE's width): the presets take one column; a
    row's value goes under its name rather than squeezing it into a letter a line (`QuizRowText`, used by
    every check row of the puzzles' sheets); the key's chord tiles go three to a row; and the answer
    chips may shrink further, so *G♯* fits rather than reading *…*.
  - **The small neck's dots** drew as pills: an empty label in each dot kept a line's height. A dot now
    draws its label only when it has one.
- **Unit tests:** 47 added. Seven new classes: `QuizRouteTests` (5), `QuizFindTheNoteTests` (6),
  `QuizWhichChordTests` (6), `QuizNumbersTests` (5), `QuizSlowAnswerTests` (5),
  `QuizNewPuzzlesModelTests` (6) and `QuizNewPuzzlesCopyTests` (8). `QuizNameTheNoteTests` gained 5 and
  `QuizChoicesTests` 1, and the tests that listed eight puzzles list eleven.
  - `QuizRouteTests` walks every place on both necks: each has a way with at most two landmarks, and
    what each way claims (an octave is 12 semitones up, a same note is the same pitch, a fret is one
    semitone) is checked against the notes' MIDI. The canvas's sentences are pinned word for word.
  - The whole unit-test plan ran 6,135 tests with 0 failures: slice 3's 6,088 and the 47. Its 508
    suites are slice 3's 501 and the seven new classes, diffed by name.
- **What's stored reads back.** Slice 3 wrote Name the note's setting as `noteRange` in the list and
  `range` in a kept question. Its encoders were read at `a02c0f12` and write exactly the JSON the
  tests decode, raw values included, and every old setting reads back as the same notes, frets and
  strings. No model changed. On a real store as well: the UI-test simulator's store, made on
  2026-12-15 (its file's birth time, unchanged through the runs), held 17 Name the note questions that
  slice 3's app had kept in the old shape. After this branch's app played two runs of the Puzzles UI
  tests on it, 13 of those rows were gone, and a row only goes when a round has read it, asked it and
  been answered. The ones missed again were kept in the new shape. The other 4 were still there,
  unread, waiting their turn.
- **Each new test fails when what it guards is broken.** Fifteen one-line mutants, each built and run
  against the class aimed at it, and each caught there, read from the log by name:
  - the B string's same-note shape one fret off, and the high E's dots not counted as landmarks
    (`QuizRouteTests`);
  - options with no place left with nothing to ask (`QuizNameTheNoteTests`);
  - a slow answer only past 4 seconds, not at 4; every puzzle timed; a slow answer not kept
    (`QuizSlowAnswerTests`);
  - every place counted right despite a wrong tap (`QuizNewPuzzlesModelTests`);
  - Find the note free to ask the note just asked (`QuizFindTheNoteTests`);
  - Which chord? free to ask the chord just asked, and its strum coming straight after the picked
    notes, without the pause (`QuizWhichChordTests`);
  - the sharps-and-flats row always in sharps (`QuizNewPuzzlesCopyTests`);
  - slice 3's *Notes of G major* read as C major (`QuizNameTheNoteTests`), and its range winning over
    the options in the list (`QuizChoicesTests`);
  - Find the note free (`QuizRoundTests`);
  - a number played without the key's I first (`QuizNumbersTests`).

  Every file was restored byte for byte after its mutant and the working tree's diff was the same
  before and after. The restored code then rebuilt, and the ten classes ran green: 64 tests, 0 failures.
- **UI tests:** `QuizzesUITests` has 8. The new one ticks the three new puzzles alone and answers ten
  mixed questions to the end: Find the note with a tap on the string its hint names, Which chord? and
  Numbers in a key from their chips. It checks all three were asked. `testTheSheetSetsTheRowsValue`
  now sets Name the note with the *Everything* preset. The new test's first two runs failed in the
  test, not the app: the *Numbers in a key* row sat behind the list's pinned bar, which UI tests count
  as in reach, so the tap chose *10 questions* instead. The test now swipes a row clear of the bar's
  top, the Questions pills, and checks the row's own tick changed, so a lost tap fails where it
  happens. All 8 then passed, with no retries.
- **Screenshots:** 43 renders in a hosted window, light and dark at the iPhone 17's width and AX5 at
  the SE's: the list; Name the note and each new puzzle asking and answered wrong; Name the note
  answered slow, and by a two-step way; Find the note's every place midway and shown; the four sheets,
  the Notes, Frets and Strings pages and the options with no place; and the end with its slow line. They found the faults under *Decided while building*.
- **The rest of the checklist,** on the final tree: `swiftlint --strict` found 0 violations in 1,734
  files; the Swift 6 strict-concurrency build succeeded with no new warnings; the pull request's 13
  smoke tests passed; `check-manual` passed, and its C16 failed, naming 0379 and 0378, with the back
  note taken out.
- **On the phone:** installed on Tomisin's phone on 2026-12-19 at 15:26, at their word and after every
  check above, with the plan unlocked. The app on it carries this branch's words. Not yet played.
- **Not verified here:** the whole UI suite, which is dispatched on the branch before it merges (0378
  D11); CI's older toolchain; VoiceOver on the phone; and the puzzles played by hand.
