# ADR 0378 — Quizzes: Red Moon checks what you know, never how you play

- **Status:** Accepted 2026-12-18. Tomisin agreed to quizzes on 12-03 (interval and chord-progression ear
  training). The backlog parked them for more thought and until the app had its own recorded sounds,
  and named the rules this ADR amends. On 12-17 they asked what an education layer could look like,
  with Oolimo as the benchmark. On 12-18 they shaped the quizzes over several rounds of a mockup
  (https://claude.ai/artifact/SvXJcvdG8RCajEwRWPH7Vn, private). Their words, by where each is decided:
  - D1: *"add fretboard memorization to the quiz scope"*, and *"I don't mind the questions being the
    same for everyone"*.
  - D2:
    - Two notes: *"something like the screenshots"*, three of Oolimo's, with the root as a square and
      the other strings crossed out. Then every interval to the octave: *"lets expand it to minor 2nds,
      3rds, 6ths and 7ths, major 2nds, 6ths, and 7ths, octaves and tritones"*.
    - Hear the gap: *"with the interval identification, lets also include intervals going down"*. Asked
      whether that meant Hear the gap or notes below the root in Two notes: *"I meant hear the gap"*.
    - Triads: *"in terms of root, 1st and 2nd inversions"*.
    - Chord tones on the neck: *"i'd want to seperate it from the by ear"*.
    - Progressions: *"multiple choice questions"* too, and Fill the gaps *"with 3 left out like in the
      example, or it could be 2, 1 or even none at all"*.
  - D3: rounds of *"up to 20"*, and *"mix and match between fretboard, interval and chord progression"*.
  - D4: *"for the fretboard diagrams let's also include the fret markers"*.
  - D5: *"I agree with the what a quiz keeps aspect"*: a quiz keeps the questions missed, not the score.
  - D6: *"could we make sure the sounds are guitar based?"* The recorded guitar is the recorded sound
    the backlog waited for: *"i agree with the conditions being met re. the sounds"*.
  - D7: *"its own section in the homepage, replacing the custom toolkit feature"*.
  - D8: I recommended that a saved quiz be an exercise. Tomisin accepted it: *"yes, start the ADR"*.
  - D9: I recommended that every quiz be free. Tomisin decided otherwise: *"I only want 1 quiz, the name
    the note quiz, to be free, the others would have to be paid for"*. Asked whether a saved Name the
    note should run free as an exercise: *"It doesn't matter because exercises are in the paid plan"*.
  - What stays out: the fretboard page (*"let's drop the fretboard page, we'll just focus on the
    quizzes"*).

  Of the mockup's third pass Tomisin said *"I really like this!"*. Its fourth pass, which this ADR
  describes, carries their changes since: the intervals and going down (D2), the fret markers (D4) and
  the one free quiz (D9). The rest is mine. The list and its sheets (D3) and how an answer shows (D4)
  were in those passes, and so were the free list's locks and a stand-in for the wall (D9). The details
  of what is kept (D5), the time a round logs (D10) and the build order (D11) were not. This ADR's pull
  request proposed them, and Tomisin accepted them: *"Yeah I accept the proposals"*. Every name is a
  working name (*"we'll come back on the names"*).

  **Changed after the phone, 2026-12-19,** before slice 3 merged. Tomisin played the slice on the phone
  and came back on the name and three details: the quizzes are **Puzzles** in the app (Open), a wrong
  answer has a red ✗ (D4), a note rings shorter (D6), and the notes' tiles under an answer play (D4).
  The code keeps *quiz*, as it keeps *Pocket*. See *Changed after the phone* under Slice 3.
- **Date:** 2026-12-18
- **Amended by:** ADR 0379 (2026-12-19) — **D2**: eleven puzzles, not eight. Name the note asks from its
  options (notes, frets and strings) in place of its four settings, and Find the note, Which chord? and
  Numbers in a key join the groups. **D4**: *No timer* now means no clock on screen; a right answer that
  took a while can come back, when the player turns that on. **D9**: the other ten are the plan, not the
  other seven, and Name the note is still the one free puzzle. **D12**: Find the note shows a bass's four
  strings too. **Open**: *More for Name the note* is decided there. The rest of this ADR stands.
- **Amended by:** ADR 0380 (2026-12-19) — **D8**: the skills a saved round serves gain Find the note
  (`know.notes`), Which chord? (`ear.relative-pitch`, `know.chord-construction`) and Numbers in a key
  (`scale.major-minor`), the three puzzles 0379 added. How a saved round is named, edited, run and planned
  is decided there. The rest of D8 is built as it stands.
- **Amended by:** ADR 0404 (2026-12-25) — **D2**: fourteen puzzles in four groups; **Scales** (Which scale?, Make
  the mode and Finish the scale) comes before Progressions. The chord puzzles' kinds are a chip each, sus2 and
  sus4 among them, and Two notes asks for the same note only where its chip is on. Hear the gap offers the same
  answers whichever is right, and can ask an interval twice running. I–V–IV can be the answer in Which
  progression? **D4**: the neck shows the frets set, lights where the answer can be, and is pressed, slid along and let go; a round can go full screen.
  **D5**: a missed question waits while the settings wouldn't ask it, and comes back as they'd ask it. One got right
  later in the same round still comes back. The rest of this ADR stands.
- **Amended by:** ADR 0417 (2026-12-27) — **D3**: a tap picks one puzzle in place of the last, and rows have ticks only while
  *Mix* is on. The list remembers the one picked on its own, not every tick, and opens on it. **D5**: the end has *Try these 4*, a
  round of the questions missed, and one got right there still comes back. **D9**: buying at a puzzle's wall picks it. **Open**:
  *Every choice playing after the answer* is decided for Hear the gap, whose intervals play. The rest stands.
- **Amended by:** ADR 0418 (2026-12-27) — **What stays out**: *No supporting pages* goes. Every puzzle has a guide, tips and then the
  theory, from an ⓘ in its settings and on its answers. The fretboard page stays dropped. **D6**: Which scale? climbs over the
  metronome's organ, in the puzzle and in its guide, and since 2026-12-28 so does Make the mode. Everything else is still the recorded guitar. **D9**: Name the note's guide is
  free with it. The rest stands.
- **Amended by:** ADR 0419 (2026-12-28) — **D5**: the end of a round with every answer right has a big tick where the missed ones would
  be. Nothing more is kept. The rest stands.
- **Amended by:** ADR 0434 (2026-12-31) — **D2**: fifteen puzzles. *Triads* also asks for the shape, on the strings you pick, and can ask only
  minor chords. *Stay in position* joins the Fretboard group. **D9**: the other fourteen are the plan. **D12**: both are on a bass's A, D and
  G. The rest stands.
- **Amended by:** ADR 0435 (2026-12-31) — **D4**: a round can be timed, where the player turns it on: a clock that counts up, and only while a
  question waits. **D5**: a timed round's end says its time, and the quickest is kept. There's still no score and no history. **What stays out**:
  *timers* leaves the list. The rest stands.
- **Amended by:** ADR 0436 (2026-12-31) — **D2**: sixteen puzzles, with *Chords in the scale* in the Scales group. **D9**: the other fifteen are the
  plan.
- **Amended by:** ADR 0439 (2027-01-02) — **D4**: with *Quick look* on, a question's notes show for a moment and go before it's answered. **D5**: a
  right answer after another look comes back in a later round.
- **Amends:** ADR 0094 — **T2c**: a quiz may ask a question and show the right answer. It asks about
  what the player knows (notes, intervals, chords, progressions), never about how they play. **T3**: a
  round may end with how many answers were right, shown once and kept nowhere. Streaks, XP, levels,
  accuracy over time and leaderboards stay out. **T6**: the floor is no longer always free for
  quizzes: Name the note is free, and the other seven quizzes are the plan (D9). T1, T2a, T2b, T4 and
  T5 stand, and so does the rest of T6: a coach that explains why stays deferred, sits on top, and never
  grades.
- **Amends:** ADR 0096 — **H2** and **H3**: the app's theory and ear training now include quizzes, which
  say which answer is right. They have a door of their own beside Toolkit (D7), not a row in it, and the
  hub itself still never quizzes. The rest of H2 and H3 stands: nothing scores playing, and there are no
  streaks and no XP. H1 and H4 stand.
- **Amends:** ADR 0235 — **D6**: the tile beside Toolkit opens Quizzes. The player's choice of tool goes,
  and with it the hold menu, *Beside Toolkit* in Settings ▸ Practice, and the *Hold to change* caption.
  The stored key stays, and nothing reads it. D1 to D5 and D7 to D9 stand. Every tool the tile could
  open is still in Toolkit.
- **Amends:** ADR 0065 — **T3**: the reserved `flashcard` kind is taken up as the quiz surface, with no
  metronome, for a saved quiz (D8). Item 4 of the build order is no longer deferred. The other kinds and
  rules stand.
- **Amends:** ADR 0139 — **O7**: a saved quiz serves `know.notes`, `know.intervals` and
  `know.chord-construction`, so the planner can resolve them. `create.songwriting` still has nothing.
  **O8**: an off-guitar session may hold a quiz, which says which answer is right. Nothing listens to the
  player, and nothing is tallied. O1 to O6 stand. Its Alternatives turned away a generic trainer and
  said a theory surface would get its own ADR: this is that ADR.
- **Amends:** ADR 0279 — **D1**: once quizzes ship, *Nobody is marking you* is no longer true, so the
  line changes in the release that ships them. Its new wording is chosen then. The rest of D1 stands, and
  so do D2 onward.
- **Amends:** ADR 0263 — **D2**: a quiz round practises, so the rule puts the quizzes with the plan.
  Name the note is free as an exception, Tomisin's call, recorded as one the way D2 records the Practice
  log's; it is not a precedent either. The other seven quizzes are the plan (D9). **D4**: the quiz door
  has its own two lines on the wall, as the theme door does, and the wall's general sentence, Settings ▸
  Your plan and Help & FAQs name the quizzes. Home's Quizzes tile draws no lock. The rule stands.
- **Relates to:**
  - 0070: nothing grades the player's playing, and that is untouched. A quiz checks a tap on a
    question, never a sound the player makes: no microphone, and no recording judged.
  - 0104: its *"name that interval"* trainer was turned away for its first slice only. Its E5 plays the
    loop's own audio, not a synthesised tone. Quizzes play the recorded guitar.
  - 0171 D7, 0216 D4: goals never show *"n of m"*. A round's count isn't a goal's: it says what
    happened in that round, and nothing keeps it.
  - 0225: a count of what the player did is not an app-scored tally. That narrowing of 0094 stands.
  - 0066 R4, 0136 F6: a routine block points at one exercise, loop or song, so a quiz reaches routines
    as an exercise (D8), not as a block of its own.
  - 0071: a block ends when its material does, never "play it right to advance".
  - 0256 D3, D4 and D8: locked, not hidden; a lapsed player keeps everything; whatever is free at
    launch stays free for good (D9). 0312 D1: the theme door, whose pattern the quiz door follows.
  - 0357, 0362: the recorded guitar, and how the band voices and strums it (D6). 0114: the small engine
    of its own that the quiz guitar copies.
  - 0227 D8, 0253: the synth came out twice, and *Hear* with it. This ADR brings neither back.
  - 0181 D3, 0188, 0189: missed questions are stored facts, carried in the backup (D5).
  - 0218 D1: no song names on progressions.
  - 0197, 0211: the Home tiles. 0235 decides the tile this one replaces.
  - 0294: the pull-request smoke includes `HomeToolTileUITests`, which changes with D7's slice.
  - 0104's ear training on a loop keeps its own door in the plan (`.earTraining`).

## Context

ADR 0094 drew the line at app-scored quizzes, T2c: *"a multiple-choice identify-the-interval screen
where the app grades the tap is the bright line we do not cross"*. The worry was a test of the player,
dressed as theory. ADR 0070 already covers playing. What 0094 kept out was the app asking a question and
saying whether the answer was right.

Players learn the neck, intervals and progressions somewhere, and today Red Moon offers no place to do
it. The planner feels the gap: *Learn the fretboard* asks for `know.notes`, `know.intervals` and
`scale.major-minor`, and the first two have nothing to schedule (0139 O7). Oolimo, the benchmark, is
mostly a lookup tool. It has about 22 quizzes, all app-scored, and no path or progress tracking.

On 12-03 Tomisin agreed to quizzes, with two conditions: recorded sounds first, and an amendment to 0094
T2c and T3, not to 0070. On 12-18 they put the agreement this way: *"we could tweak the red moon
messaging in that it doesn't mark or judge their playing itself"*. The recorded guitar shipped on 12-13
(0357, 0362), and this ADR is the amendment. Questions about knowledge aren't judgements of playing,
so the app can say which answer is right without breaking 0070. The rest of 0094 T3 still applies: a
round may show what happened in it, but nothing builds a score over time.

## Decision

### D1 — What a quiz is

A quiz asks about what the player knows: a note on the neck, an interval, a chord's notes, a progression.
The answer is a tap. Then the app shows which answer is right. It never asks the player to play, never
listens, and never judges a sound they make (0070). The questions are made by the app and are the same
for everyone. Questions about the player's own music are left open (see Open).

### D2 — Eight quizzes, in three groups

| Group | Quiz | It asks | Settings |
|---|---|---|---|
| Fretboard | **Name the note** | A dot on the neck: which note? | Naturals, frets 0–5 · Naturals, frets 5–12 · All twelve, whole neck · Notes of G major |
| | **Two notes** | The root is a square; the strings not in play are crossed out; seven frets show. *Which interval?* (four choices, from the intervals picked where there are enough) · *Put its 5th on the A string* (the same note included) · *Move its 4th to the 5th* (when two picked intervals are at most four frets apart) | Intervals: any of the twelve from the minor 2nd to the octave, the tritone included, each on or off; all twelve to start. Quick picks: 3rds, 4ths and 5ths · Every interval to the octave |
| | **Triads** | Three notes on three strings: root position, 1st or 2nd inversion? | Major and minor · Major only |
| Intervals | **Hear the gap** | Two notes play: which interval? | Intervals: the same twelve, each on or off; 3rds, 5ths and the octave to start. Quick picks: 3rds, 5ths, octave · Every interval. How it plays: Up · Down · Both · Together; Both to start, so intervals going down come among the ones going up |
| | **Chord tones** | A chord shape with one note ringed: which chord tone? | Major and minor · Sevenths · All five kinds |
| | **Chord tones by ear** | The chord plays, then one of its notes: which chord tone? The neck shows with the answer | as Chord tones |
| Progressions | **Fill the gaps** | A progression plays with chords hidden: fill them in | Common progressions · I, IV and V · Add the vi · All six; hide none, 1, 2, 3 or all (none is listening only; all starts by finding home) |
| | **Which progression?** | It plays: which of four is it? | Common progressions |

### D3 — One list, and mixing

- **The Quizzes screen** is one list in three groups. Each row has:
  - a tick;
  - a small picture of the quiz;
  - its name;
  - its setting as the value line, because a row says its value (0258).
- **The arrow on a row** opens a sheet with all of that quiz's settings at once. Fill the gaps adds
  *Hide*.
- **A bar at the bottom** holds *Questions: 10 · 15 · 20* and *Start · 15 questions*, which reads
  *…, mixed* when more than one quiz is ticked.
- **Mixing:** tick several and they make one round. Each quiz gets an even share, and no two questions
  in a row come from the same quiz while another has questions left.
- **The list remembers** what was ticked, each setting and the length.

### D4 — The neck, and how an answer shows

- **Every neck shows its fret markers,** as a fingerboard does: one dot at 3, 5, 7 and 9, between the G
  and D strings, and two at 12, one between B and G and one between D and A. The small shape on an
  answer has them too.
  - A marker steps aside where a note would cover part of it, so no note wears a grey sliver. A note
    that sits clear of it leaves it be.
- **The right answer turns green.** A wrong pick stays where it is, grey and struck through, labelled
  with what it actually was: a fret tapped in Two notes shows its interval. Nothing turns red and nothing
  buzzes. What plays is the music, never a verdict sound.
  - **Changed after the phone (2026-12-19):** the answer's headline starts with a mark, a green ✓ or a
    red ✗, and a wrong answer's headline is in ink, not green. The ✗ is the one red; nothing buzzes, and
    no sound says right or wrong. Before it, a wrong answer's headline was as green as a right one's,
    with only the ✓ missing. Tomisin: *"There were times I was wrong but thought I was right"*.
- **Every answer explains itself by showing:** the notes on the neck, the shape, or the chords' names in
  the key. *Hear it* plays the answer, and *Hear yours* plays the pick.
  - **Added after the phone (2026-12-19):** under Triads' and the chord-tone quizzes' answers, each
    note's tile plays the chord, then that note, as *Hear it* plays the ringed one. Tomisin asked for *"the
    option to hear the other chord tones, by tapping the tone"* once the answer shows. A tile the shape
    leaves out stays quiet. Whether the other quizzes' choices play after the answer is open (Open).
- **Shape is the note's role, colour is its status.** The root is a square. Green is the answer, pink
  is the root or the focus, grey is the pick or where a move started.
- **No timer.** The player answers by tapping where a note goes; dragging is left open. **Since 2026-12-31** a round can be timed, where
  they turn it on (0435).

### D5 — The end of a round, and what is kept

- **The end screen** says how many were right, *12 of 20*, once. It lists the missed questions, each
  with a play button, then *These come back sooner in your next rounds* and *Red Moon keeps which
  questions you missed, not your score.*
- **What's stored** is each missed question: what it asked, enough to ask it again, and when it was
  missed. Nothing else: no count of tries, no record of right answers, no score, no history.
  - A missed question is deleted the next time it's answered right.
  - Each quiz keeps at most its 50 newest.
- **A round brings back** up to five of its quizzes' missed questions.
- **It's a new model and an additive change** (0189's ordinary work). It goes into the backup as an
  optional collection (0188). It holds facts, not a tally (0181 D3).
  - Mastery, goals, the planner and Home never read it. Only a round does.
- **The round's count** is never stored, logged or exported.

### D6 — Recorded guitar, always

- **Every sound a quiz makes is the app's recorded guitar** (0357, 0362 D6). No piano, no synth.
- **Notes stay inside the recording, E2 to E5**, which is frets 0 to 12 in standard tuning. The mockup
  played 150 questions of each quiz in each of its settings, and none went outside it. The two interval
  quizzes can take any set of intervals, so for them it played sample sets, in every way Hear the gap
  plays.
- **How each kind of question sounds:**
  - A note plays at its string and fret.
  - An interval plays its two notes, one after the other or together.
  - A chord plays the shape the question shows.
  - A progression plays each chord as the band voices it: an open shape where one fits, otherwise the
    lowest grip (0362 D3). It's strummed down, low to high, 11 ms per string (0362 D4).
  - **A note rings for a time set by its pitch, then is let go** (changed after the phone, 2026-12-19):
    2.5 s on the low E's open string down to 1.5 s at the high e's 12th fret, then 0.15 s to die away.
    The recordings ring four to six seconds, and the high notes are brought up the most, up to 9.6 dB for
    E5, their tails with them. Tomisin: *"the sustain on the single notes and chords especially on the
    higher strings is just a bit too long"*.
- **Quizzes get a guitar player of their own.** The band can't do this. It takes a root and a quality,
  not a shape, and it plays only on its transport.
  - The new player has its own small engine, as the metronome sound preview does (0114), over the
    band's voices and its bank of notes.
  - It comes first in the build order (D11): on a Debug-only screen, heard on the phone before any quiz
    screen is built on it (`docs/audio-gotchas.md`).

### D7 — The door

Home's Learn section holds Toolkit and Quizzes side by side. Quizzes takes the place of the player's own
tile (0235 D6, as amended above). Every tool that tile could open is still in Toolkit. The door's look is
decided in its slice, with a screenshot, beside the other tiles (0197).

### D8 — A saved quiz is an exercise

- **Saving:** *Save as exercise*, from the list or from a round's end, keeps the ticked quizzes, their
  settings and the length as an exercise in the library.
  - Its content is the template's payload (0065 T4), so the schema doesn't change, and backups already
    carry it.
- **Running it:** it renders the quiz surface, with no metronome, no tempo and no ramp (0065 T3's
  reserved kind).
- **In a routine** it's one block: one round, which ends after its last question, right or wrong (0071).
  More reps mean more rounds.
- **Done screen:** its rating is the player's own, as every exercise's is (0070). Missed questions never
  feed it.
- **Its skills come from its quizzes.** Goals that list those skills can use it, and the planner can
  schedule it (0139 O7, as amended above).
  - Name the note: `know.notes`.
  - Two notes: `know.intervals`.
  - Triads and Chord tones: `know.chord-construction`.
  - Hear the gap, Chord tones by ear, Fill the gaps and Which progression?: `ear.relative-pitch`, plus
    their `know.*` skill where they have one.
- **No instrument needed:** an off-guitar session can hold it (0065 T3's row serves `off-guitar`; 0139).

### D9 — One quiz is free; the other seven are the plan

- **Name the note is free, for good:** its row, its settings, its rounds and its missed questions.
- **The other seven are the plan.** A round is a run screen, so by 0263 D2's rule a quiz practises and
  belongs to the plan. Name the note is free as an exception, Tomisin's call, recorded as one the way
  0263 D2 records the Practice log's and 0312 D1 the themes'. It is not a precedent for freeing another
  practice feature.
- **Locked, not hidden** (0256 D3). A free player sees all eight. The seven draw the lock where the arrow
  was and read *Needs the plan* to VoiceOver, as `PlanLockBadge` does. Their tick and their arrow open
  the quiz's sheet, which is gated like any screen (`PlanGated`): without the plan it draws the wall in
  its place.
- **The wall** is titled with the quiz, and has the quiz door's own two lines, as the theme door has
  (0312 D1): *"The quizzes are part of the plan."* and *"Name the note is free for good. The other seven
  quizzes come with the plan, along with drills, routines, Today's session and the loop trainer."* A
  returning player reads the wall's usual lines (0256 D4). Buying there ticks the quiz that was tapped
  and closes the sheet, so the player stays where they were going (0256 D3).
  - `PlanDoor` gains one door for the seven.
- **Home's Quizzes tile draws no lock.** The list opens for everyone, with Name the note free inside
  (0263 D4: no lock where nothing is locked).
- **Without the plan, a stored tick on one of the seven is kept but never reaches a round.** It counts
  again when the plan comes back. The seven's missed questions are kept too, as everything is (0256 D4),
  and come back only in a round with the plan.
- **An exercise is an exercise.** *Save as exercise* makes one, so it sits behind *New exercise*, and a
  saved quiz runs behind *Exercise* and *Routine*, as every drill does (0263 D1). That includes a saved
  Name the note, though the same quiz is free on the list: exercises are the plan, Tomisin's call
  (Status). No new door for these.
- **The free line's words** (0263 D4): the wall's general sentence, Settings ▸ Your plan and Help & FAQs
  (*What's free, and what is the plan for?* and *What happens if I stop paying?*) name the quizzes: the
  one free, the seven on the plan. All three say the same. Their words are chosen in slice 3 (D11).
- **Free for good.** Whatever is free at launch stays free (0256 D8, as 0263 reads it). Once Name the
  note ships free it never moves behind the plan. The line may widen later, so any of the seven could
  be freed; none can go the other way.

### D10 — Time, not score

- **A round that reaches its end logs its time:** from the first question to the end screen, counting at
  most a minute per question, so a phone left on the table doesn't inflate it. It never logs the score.
- **A round left before the end logs nothing**, like any stopped run (`PracticeLogWriter`).
- **Where the time goes:**
  - Started from the list, the round is a quiz run, under *Free play*.
  - Run as a saved quiz, it's that exercise's run, so the exercise's goals can claim it (0171).

### D11 — Build order

One slice per branch. Each brings its manual pages and has the full UI suite dispatched before merge.

1. **The guitar player**, with its Debug screen, heard on the phone: notes, intervals, shapes and a
   progression.
2. **The quiz engine:** the eight quizzes' questions, answers, mixing and the missed-question rule. It's
   pure, without SwiftUI or AVFoundation, and unit-tested.
3. **The Learn door**, the Quizzes list, rounds, missed questions in the store and the backup, the
   time in the log, and the quiz door with its lines on the wall (D9). This slice also carries the copy
   that turns false and the free line's words (Consequences). The site's lines go in their own PR on
   `site`.
4. **Save as exercise:** the template, routines, goals and the planner.

### D12 — Bass: four strings, at guitar pitch

Decided on 2026-12-19, before slice 3, as Open asked. Tomisin chose this from three: hiding the neck
quizzes on bass, the guitar's neck for everyone, or this.

- **A bass player sees a bass's four strings** in Name the note, Two notes and Triads, read from the
  player's instrument (`Profile.preferredInstrument`). Triads use the A-D-G strings. Hear the gap's
  answer shape follows the neck too.
- **The notes play on the guitar's four lowest strings, at the same fret,** an octave above a bass. A
  bass's E, A, D and G are those strings an octave down, so every note stays inside the recording (D6),
  and there's no new sound.
- **Chord tones and Chord tones by ear keep the guitar's chord shapes** for everyone.
- **Rejected:**
  - Hiding the neck quizzes on bass. Name the note is the free quiz, so a free bass player would have
    none.
  - The guitar's neck for everyone.
  - The guitar slowed to half speed to sound an octave down. It sounds like a slowed guitar.

### Rejected

- **A quiz block of its own in routines.** 0066 R4: a block points at an exercise, a loop or a song.
  0136 F6: a block with no unit behind it can't be revisited, re-rated or build a history.
- **Quizzes kept out of routines for good.** The `know.*` skills would keep nothing to schedule
  (0139 O7), and Tomisin asked how quizzes would fit routines and exercises.
- **Reusing `.theory` or `.earTraining` for the template.** `.theory` brings `create.songwriting`,
  which no quiz practises, and 0065 already reserved a kind for this surface.
- **Letting the band play quiz sounds.** It takes only a root and a quality, can't play a given shape,
  and is tied to its transport.
- **The synth in `ToneEngine`.** 0253 took *Hear* out of the exercise editors with it, after 0227 D8
  had taken a synth out of Name the notes.
- **Piano for progressions.** Tomisin: guitar only.
- **A score kept across rounds, accuracy over time, a progress bar, a due count on Home.** 0094 T3: a
  quiz keeps the questions missed, not the score (D5).
- **Every quiz free**, my first recommendation, beside the free Toolkit. Tomisin chose one free quiz
  (D9).
- **A saved Name the note free as an exercise.** That would be a second exception, inside the drills
  0263 D1 keeps on the plan. Tomisin: exercises are the plan (D9).

## What stays out

- Nothing listens: no microphone, no recording, no judgement of playing (0070).
- No streaks, XP, levels, badges, leaderboards, timers or accuracy over time (0094 T3; design brief
  §3.5). **Since 2026-12-31** a round can be timed, against the player's own quickest (0435). The rest stays out.
- No song names on progressions. 0218 D1 names a progression by its numerals, *never after a song*.
  Tomisin's idea of song examples to tap and hear would need that changed first, and this ADR doesn't
  change it.
- No supporting pages. The fretboard page was mocked, then dropped (Status). **Since 2026-12-27** each puzzle has a guide (0418).
- No AI explanations (0092).

## Open

- **Names.** *Quizzes* and each quiz's name are working names. *Learn* is already the name of Home's
  section. **The whole is *Puzzles* since 2026-12-19** (Tomisin, after the phone: *"I think we should call
  it Puzzles instead of Quizzes"*); each puzzle's own name is still a working name.
- **Every choice playing after the answer.** The tiles play (D4, 2026-12-19), and Tomisin asked whether
  that could extend to the other puzzles: the interval chips, the note names, the four progressions.
- **More for Name the note** (Tomisin, 2026-12-19): sharps and flats, a string at a time, any key rather
  than G major alone, a stretch of frets of the player's own, and answering against time, which *"needs to
  be given more thought"*. A bonus for speed would be a score, which D5 and 0094 T3 keep out. **Decided
  2026-12-19 by 0379:** options for the notes, frets and strings (its D1), and slow answers that come
  back, with no clock on screen (its D3).
- **The player's own music.** The mockup's *Your progressions*, in Fill the gaps and Which progression?,
  asks about the player's own progressions. Tomisin would like to explore it, and suspects it is *"a lot
  more work than it would seem"*. It stays open until they decide.
- **Bass** was decided on 2026-12-19, before slice 3: four strings at guitar pitch (D12).
- **Drag** as a second way to answer Two notes.
- **The new wording** of the listing's line (0279 D1) and of the site's lines, decided when quizzes
  ship.

## Consequences

- **Code:**
  - `Core/Quiz`, pure, holding the questions, answers, mixing and the missed-question rule, with unit
    tests.
  - A guitar player beside the band's voices: `@Sendable` render blocks, and offline tests only.
  - A `quiz` run kind, with its `minimumSeconds(for:)`.
  - The missed-question model, in `PocketStore.models` and `PracticeArchive`.
  - The quiz door: a `PlanDoor` case, so `PlanAccessTests`, which pins `PlanDoor.allCases`, changes; its
    two lines in `PlanWallCopy`; `PlanLockBadge` on the seven rows; `PlanGated` on the quiz's sheet.
  - For slice 4, a template and a third branch in `ExerciseRunScreen`. Freeform, the only other
    template with no tempo, is special-cased 28 times in 17 files, so this is the costly part.
- **CI:**
  - About 6 to 8 new UI tests, around 5 more minutes on the full suite. It takes 95 to 115 minutes today,
    with a 180-minute limit.
  - The pull-request smoke's `HomeToolTileUITests` changes with slice 3.
  - `check-manual.py` runs on every push, so each slice brings its pages with it.
  - The guitar player's tests render offline and check which strings, which notes and when, so they
    add no real-time audio test.
- **Copy that turns false when quizzes ship.** It changes then, not before:
  - the site's story creed, *"There's no score here… The app will never tell you you're wrong"*, which
    lives on `site` (quoted in `docs/positioning.md`);
  - the App Store's *Nobody is marking you* (`docs/app-store-listing-copy.md`; 0279 D1);
  - `docs/messaging.md`'s *nothing grades you* and *the app never marks an answer wrong*;
  - the manual's `terms.md` (*no score… anywhere in the app*).

  These stay: *Does Red Moon score my playing?* (it's about playing), `toolkit.md`'s *Nothing here…
  keeps score* (quizzes aren't in the Toolkit), design brief §3.5, and the Transcribe card's *No score,
  no right answer*. The new line is *Red Moon checks what you know, never how you play.*
- **The free line's words change with slice 3** (D9): the wall's general sentence, Settings ▸ Your
  plan and Help & FAQs in the app, the manual's pages on the plan, and the site's lines on what is free,
  in their own PR on `site`.
- **Docs, slice by slice:**
  - the manual: a Quizzes page, which says which quiz is free, plus `reference/home-and-library.md`,
    `reference/settings.md` (without *Beside Toolkit*), `exercises.md`'s template table, `routines.md`
    and `sessions.md`;
  - PROJECT.md, `docs/architecture.md` and the CHANGELOG.
- **The backlog:** *Quizzes* moves from Parked to Agreed, not built, and points here.

## Verification

### Slice 1: the guitar player

Built on `pocket-555-quiz-guitar-player` on 2026-12-18 and checked on the simulator (iPhone 17, iOS
26.5). **Heard on the phone the same day**, an iPhone 16 Pro, as D6 and D11 ask before slice 2 builds
on it, and kept as it was: *"I'm happy with this!"* (Tomisin). Slice 1 was *"simply testing"*, so it
goes to `main` with slice 2, in one pull request.

- **What was built.** `GuitarPhrase` (pure) is what the player plays. `QuizGuitarScore` (pure, a
  `PlayedNotes`) is its timeline. `QuizGuitar` is the player, on an engine of its own, over the band's
  `NoteVoice`, `NotesFeed` and `GuitarBank`. `QuizGuitarDebugView` is Settings ▸ Developer ▸ *Quiz
  guitar*, in Debug builds only.
- **Decided while building, for the phone to confirm:**
  - *One after the other* lets the first note go over 25 ms as the second is picked, so it never
    sounds like the two together.
  - A new phrase stops what the last left sounding over 60 ms, as a hand landing on the strings, and
    drops what the last still had to play. One question's sound never runs on under the next one's.
  - A phrase is placed whole, a slice and a little past what the audio thread has rendered
    (`Reach.safe`). Nothing waits on a timer, so a locked phone only puts it later by up to a slice,
    85 ms.
  - **Every note alone is equally loud: −23 LUFS at its loudest 400 ms.** The medium recordings run
    from G2's −15.3 LUFS down to E5's −32.6. A strum hides the gap, but a note alone doesn't, and E5
    would come in 17 LU under G2. Each recording is brought to −23 from its measured loudness, from
    −7.7 dB for G2 to +9.6 dB for E5. This is for the quizzes only: the band still plays the
    recordings as they are. −23 is about where the band's guitar strums an open chord. Open E and G,
    D, Em, C, strummed at the band's level, hit −23.0 and −22.4.
  - Strings picked together share one note's power, 1/√n each. A chord still hits up to 1.6 LU
    harder than a note alone, because strings an octave apart add up to more than their power.
  - Only the medium pick is used. The band keeps the hard pick for accents, and a quiz has none.
  - The timings are the mockup's: 0.8 s between an interval's notes, and a chord every 1.15 s.
- **Unit tests.** They render offline only, with no real-time audio test, as the Consequences ask.
  The whole unit-test plan ran 5,976 tests with 0 failures.
  - `GuitarPhraseTests` (8) covers:
    - every spot E2 to E5;
    - a note;
    - both kinds of interval;
    - a shape, low to high, 11 ms a string;
    - seven chords of five kinds, each struck as the band strikes it;
    - a progression's lifts;
    - joining phrases.
  - `QuizGuitarScoreTests` (10), at 1 kHz, covers:
    - where a phrase lands;
    - a strum's share;
    - a string struck again;
    - a new chord letting go of what it leaves out;
    - a new phrase and a stop;
    - letting go of what the audio thread is done with;
    - the nearest recording, with the medium pick, at its level;
    - each recording's level;
    - the version.
  - `QuizGuitarRenderTests` (8) plays the real score and feed into a `NoteRenderer`. It checks:
    - where a phrase is placed, awake and locked;
    - a strum and an interval arriving on their samples;
    - a new phrase stopping the last.

    Then, from the shipped notes, it checks:
    - every spot to the 12th fret playing from a recording a semitone or less away;
    - each recording as loud as the table says;
    - every note alone;
    - every kind of phrase.
- **How loud**, measured as each phrase's loudest 400 ms with BS.1770 K-weighting, from the shipped
  notes:
  - Every note from E2 to E5 alone is within 0.2 LU of −23 and peaks between −9.4 and −12.8 dBFS.
  - The phrases range from −23.2 LUFS (the top three strings at the 12th fret) to −21.4 (G, D, Em,
    C). The loudest peak is −7.6 dBFS.
- **Each new test fails when what it guards is broken.** Seven mutants were tried. Each was caught by
  the tests aimed at it, read from the log by name:
  - a strum crossed high to low;
  - an interval's first note not letting go;
  - a new phrase not stopping the last;
  - the hard pick read for the medium;
  - a note let go a frame late;
  - E5's measured loudness 1 dB off, caught by the recording check and by the every-note check at
    E♭5 and E5;
  - a strum's share dropped, caught by the strum and phrase checks, with the progression peaking at
    −0.65 dBFS.
- **The Debug screen**, drawn in a hosted window: every section is laid out and nothing is clipped.
  The guitar reaches *Ready* on the simulator, with notes loaded in 0.21 s, 48 kHz, a 10 ms I/O
  buffer and 11.6 ms slices.

### Slice 2: the quiz engine

Built on `pocket-556-quiz-engine` on 2026-12-19, from slice 1's commit, so the two go to `main`
together. Nothing is on screen yet.

- **What was built.** `Core/Quiz`, pure and Foundation-only:
  - `Quiz`, the eight, and `QuizSettings`, each setting in D2's table;
  - a value for each kind of question: what it asks, its answers, `isRight` and its sound. Where the
    pick is itself a sound, it also has *Hear yours*: Two notes, Hear the gap and the two progression
    quizzes, as in the mockup;
  - `QuizNeck`, `QuizSound`, `QuizRound` and `MissedQuestions`;
  - `QuizQuestion`, what a missed question keeps, `Codable` as its quiz and its question.

  Beside it, `NeckSpot` became `Codable`, `GuitarPhrase.progression(roots:)` plays chords given as
  roots and qualities, as a key gives them, and the Debug screen's three phrasings are `QuizSound`'s.
- **Decided while building:**
  - **Triads** use the triad drills' shapes (0313): close voicings on G-B-e, D-G-B or A-D-G, to the
    12th fret, the three notes within three frets. The mockup also used E-A-D.
  - **Chord tones** ask about the mockup's 26 chords, each in the band's shape (0362 D3), so a chord
    looks as the band plays it. Where a shape leaves a tone out, the answer can show it faded
    (`tonesInShape`).
  - **The common progressions** are the band's seven without the 12-bar blues, whose bars are its
    form. They play in C, G, D, A or F, or in A, E or D minor, where the open shapes are.
  - **Hear the gap** puts its two notes on two strings as a hand plays them: as few frets apart as they
    can be, then nearest the nut.
  - **A round's shares count the missed questions.** The shares are set first, as even as the length
    allows, and the one-more shares go at random. A missed question comes back only inside its quiz's
    share, the longest waiting first. The mockup brought five back and then took turns, so a quiz with
    five missed could take most of a round, against D3's even share.
  - ***Which interval?*** asks only where all four answers can be played to the 12th fret, so *Hear
    yours* stays inside the recording (D6) whichever is picked.
  - **A bass is not decided** (since decided: D12). The neck's rules read its strings' open notes, so
    a bass would be another `QuizNeck`: Name the note and Two notes would take it as they take the
    guitar's. Triads and Chord tones use guitar shapes and would need bass ones. At guitar pitch, a
    bass's four strings are the guitar's bottom four an octave up.
- **Unit tests:** 10 classes, 60 tests.
  - Each quiz's rules:
    - `QuizNameTheNoteTests` (5): the ranges, no spot asked twice while one is left, and how the
      answer finds the note.
    - `QuizTwoNotesTests` (8): the three asks, *Move* only within four frets, the same note now and
      then, the four answers, taps, the seven frets and the G–B step.
    - `QuizTriadTests` (4): the shapes, each inversion and no repeats.
    - `QuizGapTests` (6): each way it plays, no interval twice running, and the notes on the neck.
    - `QuizChordToneTests` (4): every ringed note of the 26 chords is one of its answers.
    - `QuizProgressionTests` (9): keys, hiding, the chips, filling and both quizzes' four answers.
  - Mixing, in `QuizRoundTests` (8): even shares in 48 mixes of one to eight quizzes at each length,
    no quiz twice running, up to five back inside their shares, only Name the note without the plan,
    and the same round from the same seed.
  - The missed rule, in `QuizMissedTests` (7): right deletes it, missed keeps it as missed then, 50 per
    quiz, and every kind of question kept and read back as it was.
  - The phrasings, in `QuizSoundTests` (4): the three Tomisin heard, built as slice 1 built them, are
    `QuizSound`'s.
  - D6, in `QuizRangeTests` (5): 150 questions of each quiz in each setting, the interval quizzes with
    15 sample sets and Hear the gap every way it plays, and every *Hear yours* they offer. Every note
    is E2 to E5, at frets 0 to 12.
  - The whole unit-test plan ran 6,036 tests with 0 failures: slice 1's 5,976 and these 60.
- **Each new test fails when what it guards is broken.** Twelve one-line mutants were tried. Each was
  caught by the tests aimed at it, read from the log by name:
  - a round's order allowed to ask one quiz twice running. As first written it didn't compile, because
    a warning is an error here; rewritten, the mixing tests caught it;
  - the one-more shares always going to the first quizzes in the list;
  - a missed question coming back past its quiz's share;
  - the newest missed coming back first;
  - a question answered right kept, and one missed dropped;
  - 51 kept per quiz;
  - *Which interval?* offering answers that can't be played to the 12th fret, caught by the D6 sweep;
  - Name the note counting up from the open string to the 7th fret;
  - Fill the gaps hiding the first chord;
  - a right chip played as a triad rather than as written;
  - Hear the gap asking the same interval twice running;
  - Chord tones asking the chord just asked.

### Slice 3: the Learn door, the list, rounds, the log and the plan

Built on `pocket-557-quiz-learn-door` on 2026-12-19, from slice 2's commit. Bass is D12's, decided before
it started, and the engine's neck, Triads and Hear the gap's answer shape follow it here.

- **What was built.**
  - **The door (D7):** Home's tile beside Toolkit is *Quizzes*, in the Toolkit's colour and with no lock.
    The hold menu, *Hold to change* and Settings ▸ Practice ▸ *Beside Toolkit* are gone, with
    `HomeToolSection` and its tests. The stored key stays, read by nothing.
  - **The list (D3):** `QuizzesView`, `QuizRow`, `QuizSettingsSheet` and `QuizSegments`. Three groups,
    the eight rows, a sheet for each, Fill the gaps' *Hide*, and the bar: *Questions* 10 · 15 · 20 and
    *Start · 15 questions*, *…, mixed* past one tick. `QuizChoices` keeps the ticks, the settings and the
    length.
  - **Rounds (D4, D6):** `QuizRoundModel` and `QuizRoundView`, a page for each quiz, the neck, the chips,
    the chord slots, the answer card and the end. What lights up follows what the guitar is sounding
    (`QuizGuitar.heard`), not a timer.
  - **What's kept (D5):** `MissedQuizQuestion` in the store, kept by `MissedQuizKeeper`, and in the backup
    as the archive's optional `missedQuizQuestions`, restored without duplicates and listed in the
    restore's plan as *Missed quiz questions*.
  - **The log (D10):** the `quiz` run kind, *Quizzes* in the Practice log. A round that reaches its end
    logs its time, capped at a minute a question. A round left early logs nothing and keeps nothing.
  - **The plan (D9):** the `quizzes` door. The seven draw the lock and read *Needs the plan*; their
    sheets are behind `PlanGated`; the wall is titled with the quiz and, once bought, ticks it and
    closes. A stored tick on one of the seven never reaches a round without the plan. The free line names
    Name the note on the wall, in Settings ▸ Your plan and in Help & FAQs.
  - **Copy that turned false:** `terms.md` and `messaging.md` now say *Red Moon checks what you know,
    never how you play*. The listing's line is left as it is with a note: its words are Tomisin's (0279
    D1). The site's lines are owed, in a pull request of their own on `site`.
  - **Colour:** `toolkitCTA`, the Toolkit family's CTA, for Start and Next: `#D697C3` dark, `#9F4188`
    light, 8.86:1 and 4.65:1 under the background's ink.
- **Decided while building:**
  - A new player starts with **Name the note ticked** and 15 questions. With nothing ticked, Start reads
    *Tick a quiz to start* and does nothing.
  - **Which progression?'s sheet has one row,** *Common progressions*: D2 gives it no other setting.
  - **VoiceOver hears the answer as it shows,** in the headline's own words, with *Right.* before it where
    the pick was right. It says what the green check shows, and nothing says *wrong*. (After the phone,
    with the ✗, *Wrong.* comes before a wrong answer's headline, and the ✗ reads as *Wrong*.)
  - **A missed question that can't be read is kept,** in the store and the backup, rather than dropped:
    a later build may read it.
  - **A wrong fill in Fill the gaps** keeps the right chord's name under its slot, and adds the pick
    struck through under it, as *I · F*. The mockup struck the numeral alone, and a struck *I* read as
    *Ɨ* and hid the chord.
  - **Chord tones shows the shape's frets,** as Two notes and Triads do: at the nut where the shape fits,
    otherwise around it. A neck fixed at frets 0–5 left part of D major 7's and D minor 7's shapes off
    it, at times the ringed note too, and then the question couldn't be answered. Found in the
    screenshots; `testTheNeckShowsEveryNoteOfEveryShape` holds it.
  - **At the accessibility sizes the words get the room** (AX5 on the SE): a row drops its drawing and
    wraps its name; *Questions* moves to the foot of the list, so only Start stays pinned; pills that don't
    fit side by side stack; the interval chips take two columns; *Hear it* and *Hear yours* stack; the
    round's count keeps one line; and the end's buttons follow the missed questions rather than covering
    them. A word wider than its column still breaks in two (*Which progressi/on?*), as Home's tiles
    already do. That's logged in `docs/backlog.md` as one decision for the app.
  - **Not built here:** the mockup's *Play along*, which no decision asks for, and the routine footer and
    *Save as exercise*, which are slice 4's.
- **Unit tests:** seven new classes, and three with tests added: 49 tests added, and `HomeToolTests`' 5 gone
  with the hold menu.
  - `QuizCopyTests` (12): each row's value line, the quick picks, *Start*, the names of intervals,
    strings, notes and chords, each quiz's answer lines, and the end screen's words.
  - `QuizChoicesTests` (4): the ticks, every setting and the length kept and read back; a setting this
    build can't read starts where the list starts and keeps the rest.
  - `QuizRoundProgressTests` (3) and `QuizRoundModelTests` (3): a question answered once; the count from
    the answers; a finished round logs its time once, capped at a minute a question, as a `quiz` run with
    no exercise, and keeps its missed questions; a round left early logs and keeps nothing; *Another
    round* logs again.
  - `MissedQuizKeeperTests` (4): kept when missed, gone when answered right, 50 newest per quiz, and a
    row this build can't read left as it is.
  - `MissedQuizQuestionArchiveTests` (10): the export oldest first, the round trip, an archive from
    before the quizzes, a restore with no duplicates and its line in the plan, an unreadable question
    kept, and the store end to end.
  - `QuizBassTests` (8): D12 in the engine.
  - `PlanAccessTests` (+2): the wall keeps Name the note free and the free line names the quizzes.
    `BrandColorContrastTests` (+2): `toolkitCTA` and the Toolkit's text meet AA in every look.
    `QuizChordToneTests` (+1): every note of every chord's shape is on the neck.
  - The whole unit-test plan ran 6,080 tests with 0 failures: slice 2's 6,036, 49 new and 5 gone. All
    501 suites ran, diffed against slice 2's run by name.
- **Each new test fails when what it guards is broken.** Fourteen one-line mutants were
  tried. Each was caught by the tests aimed at it, read from the log by name:
  - a restore landing a question the store already has;
  - the export's order reversed;
  - the store's export emptied, and its existing keys emptied;
  - the restore's insert removed, and its line in the plan removed;
  - a round's time logged uncapped (230 s for 110);
  - a round logged against an exercise;
  - the missed questions not kept at the end;
  - *Another round* never logging its own end;
  - the wall's free line and the FAQ's changed;
  - `toolkitCTA` set to the card wash, which fails in all 16 looks;
  - Chord tones' neck fixed at frets 0–6, which loses D major 7 and D minor 7.
- **UI tests:** `QuizzesUITests` (7) covers:
  - a Name the note round, from Start to the end screen's words and back to the list;
  - Two notes answered with a tap on the neck;
  - a second tick mixing the round;
  - a sheet changing its row's value line;
  - the length remembered;
  - a locked quiz's wall titled with the quiz;
  - the tile without a lock.

  `HomeToolTileUITests` now opens the Quizzes from the tile, and `PocketLaunchUITests` hears the
  tile's spoken label. All 7, and the PR's 13 smoke tests, passed locally on the first run, with no
  retries. The whole UI suite is dispatched on the branch before the merge (D11).
- **Screenshots:** light and dark on the iPhone 17, and AX5 on an SE, a simulator made for it and deleted
  after. At AX5 the UI test's taps miss, so the pages and sheets it couldn't reach were drawn in a
  hosted window at the SE's width, at AX5 and at the standard size. The last light pass, after every
  fix, showed the standard size unmoved.
- **The store upgrades in place** (D5's new model). On a throwaway simulator, `main`'s app (93d485ca, no
  `MissedQuizQuestion` in its binary) made a real store, seeded with a library and history: 37 runs,
  5 journal entries, 4 loops, a recording and more. This branch's app was then installed over it and
  launched as a player would. Afterwards:
  - every table's row UUIDs were byte-identical;
  - the store's own UUID and the file's birth time were unchanged;
  - its earliest history transaction predated the new app's first launch;
  - `ZMISSEDQUIZQUESTION` had been added with the model's columns.

  A Name the note round played on that store then kept its 8 missed questions there and logged one
  `quiz` run beside the 37.
- **The manual:** `puzzles.md` (written as `quizzes.md`, renamed after the phone), with the home, settings,
  gestures, getting-started, terms and Practice log pages changed to match. `check-manual` passes.
- **Changed after the phone (2026-12-19).** Tomisin played this build on the phone, with the plan
  unlocked, and asked for four changes before the merge. Each is also in the decision it changes.
  - **The name.** The app says *Puzzles*: Home's tile, which keeps its question mark (a puzzle piece
    was tried, but it is already Map the song's glyph); the list's title; the wall's title and lines;
    Settings ▸ Your plan; Help & FAQs; *Tick a puzzle to start*; *Mixed, from 3 puzzles*; the Practice
    log's *Puzzles*; and the restore's *Missed puzzle questions*. The code keeps *quiz*: its types and
    files, the `quiz` run kind, the store's model and the archive's keys. Nothing stored changes.
  - **The ✗ (D4).** `QuizAnswerCard` starts each headline with a mark, and a wrong answer's headline is
    in ink. The red is `PocketColor.wrongMark`. System red is 2.36:1 on the answer card in light, so light
    is `#AD0900`, that red's hue made darker (4.97:1), and dark is system red's `#FF453A` (5.08:1). The
    mark sits on the headline's first line: at AX5 a headline wraps to three, and a centred ✗ sat beside
    the middle one.
  - **The ring (D6).** `QuizGuitarScore.ringSeconds` gives each note 2.5 s at the low E down to 1.5 s at
    E5, then 0.15 s to die away. Before, a note rang until its recording ran out or the next phrase
    stopped it. The numbers were a first try, to be judged by ear: they passed on the phone (below).
  - **The tiles (D4).** Under Triads' and both chord-tone quizzes' answers, each tile plays the chord,
    then its note (`QuizQuestion.tileSound`). A chord tone plays from the highest string that sounds it,
    and the answer's own tone from the ringed note. A tile the shape leaves out is faded, has no play
    mark and doesn't play. VoiceOver reads each tile's note and role, then *Plays the chord, then this
    note*.
  - **Tests:** 8 added, and the tests that pinned a note's end now take it from `ringSeconds`.
    `QuizGuitarScoreTests` (+3): each note's ring by pitch; a note that outlasts its recording; a strum
    thinning out from the top. `QuizChordToneTests` (+2) and `QuizTriadTests` (+2): what each tile plays,
    and that only the quizzes with tiles have tile sounds. `BrandColorContrastTests` (+1): the ✗ at 4.5:1
    and the green headline at 3:1 on the card, in every look.
  - The whole unit-test plan then ran 6,088 tests with 0 failures: the 6,080 above and these 8. The same
    501 suites ran, diffed by name against that run.
  - **Eight mutants, each caught by the tests aimed at it,** read from the log by name:
    - the high e ringing as long as the low E;
    - a let-go as quick as the hand's stop (0.06 s);
    - a tile playing the lowest string with its tone;
    - the answer's tile not playing the ringed note;
    - a tone the shape leaves out playing anyway;
    - every Triads tile playing the lowest note, and a Triads tile playing the next one;
    - the light red set to system red, which fails in all eight light looks.
  - **Screenshots,** drawn in a hosted window: Name the note, Chord tones and Triads, wrong and right, in
    light and dark; the list; the SE at the standard size and at AX5, where the headline wraps beside its
    mark and the four tiles fit; and Home's Learn row, with each glyph.
  - **UI tests:** `QuizzesUITests` (7), `HomeToolTileUITests` (1) and `PocketLaunchUITests` (3), with
    the new names: 11 tests, 0 failures, on the first run.
  - **On the phone, the same day.** This build went on the phone with the plan unlocked, and Tomisin
    checked the four changes there, the ring and the tiles by ear, and was happy with them.
