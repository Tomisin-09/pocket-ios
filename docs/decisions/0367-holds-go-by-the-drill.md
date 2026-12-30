# ADR 0367 — Holds go by the drill's length, and a run can rest before it repeats

- **Status:** Accepted 2026-12-14 (*"agree with all three, build the sheet first"*). Tomisin raised both
  points that day, after agreeing to ADR 0366's calls.
  - On holds: *"if in the backing chords, there are 4 bars, then the hold should be at least 4 bars and
    multiples of 4? … if a drill like the minor formations 2a (1+2+3) lasts for 5 bars, then it makes
    sense for the hold to be 5 or 10 or 15? Or am I overcomplicating it?"*
  - On rests: *"sometimes you need a rest of 2-4 notes before starting another cycle of a note run. Is
    this something we could factor in?"*, and *"The minor formations 2a drill ends with about 2-4 rests
    I believe"*.

  Tomisin set the order (*"go, sheet ADR first then the phrase one"*): this comes after ADR 0366, whose
  sheet holds the rows this changes, and is built after it. Slice 1, the rests, is built on
  `pocket-543-holds-go-by-the-drill` (*"go, push and open the PR, then start 0367"*), and slice 2, holds by
  the drill, on the same branch (*"go build slice 2"*). Tomisin took the three calls as recommended:
  - a run offers all three rests (D1);
  - a new run goes straight on (D3);
  - holds already set are read in whole passes of the drill (D6).
- **Date:** 2026-12-14
- **Amends:** ADR 0344 — D1's *"Every hold on an exercise is a count of bars, stepped by one"* holds
  only for a drill that doesn't come round in whole bars. A drill that does steps by its own length
  (D5). Holds are still stored in bars, and 1,000 bars is still the ceiling. D2's fold and D3's stored
  defaults stand; the defaults are read in whole passes of the drill like any other hold (D6).
- **Amends:** ADR 0129 — a session still fits a block by moving the command hold, but on a drill with a
  phrase it moves it in whole phrases, within the same ½× to 2.5× (D7). Sub-decision 3 stands: the fit is
  never written back.
- **Amended by:** ADR 0369 (2026-12-15, Accepted 2026-12-16) — *Not decided here*'s backing chords: while the band
  plays a loop of the drill's own, holds step by the drill and the chords together, unless *Keep in step
  with the chords* is off (0369 D4). The rest stands.
- **Amended by:** ADR 0427 (2026-12-29) — **D2**: a scale or an arpeggio in a sequence comes home going straight on as well, its home
  note played as it ends and again as it starts. A straight one is as D2 says. The rest stands, and D6 is why some of those runs are
  longer than they were.
- **Relates to:**
  - 0141 L2: a block without a ramp is never cut mid-cycle; it ends at the end of a pass.
  - 0221: a hold per phase.
  - 0313 D4: a triad run is the one recipe that already reads the bar.
  - 0336 D3: a drawn drill is stored in whole bars.
  - 0365 and 0366: the Backing section, and the sheet the rows sit in.
- **Schema:** none. The rest choice is a new optional key in a run's recipe, inside the payload an
  exercise already has. Holds stay in bars.

## Context

**A drill wraps at its own length, counted from the run's first beat**, and the ramp changes tempo on
the bar. These only meet if the drill is a whole number of bars and every hold is a whole number of
times through it.

Holds stepped in fours until ADR 0344 made them step by one bar, so that a 5-bar phrase could be held
for its own length. But a player still has to find those lengths by counting. Left at the defaults, a
5-bar drill plays this:

| | Warm-up | Command | Reach | Back off | Run |
|---|---|---|---|---|---|
| Holds | 3 rungs of 4 bars | 16 bars | 4 bars | 4 bars | 36 bars |
| Starts at bar | 1, 5, 9 | 13 | 29 | 33 | |

The drill starts again at bars 6, 11, 16, 21, 26, 31 and 36. So every tempo change, at bars 5, 9, 13, 29
and 33, lands partway through a time through the drill, and the run stops one bar into its eighth time
through.

**Some drills are whole bars and some aren't:**

- **Drawn drills are.** Draw your own stores a drill in whole bars, finishing its last bar with rests
  (0336 D3), so every time through starts on beat 1. When the drill is opened again, the editor doesn't
  show that padding. Tomisin's *Minor formations 2a* ends with rests and lasts 5 bars, which is what a
  drawn drill looks like.
- **Generated runs mostly aren't.** A picking run, a scale, an arpeggio or a triad run goes straight from
  its last note back to its first (*"no rests, wrapping at its own natural length"*, in
  `FretboardRun.expanded`). An eight-note scale, up and back in eighths, is 14 notes, which is 7 beats.
  In 4/4 it starts on beat 1 only once every 7 bars. To come home and start each time through on beat 1, it
  needs a rest. That is Tomisin's second point.
- **Up and back drops the home note.** On the way down, each of the four recipes leaves off the note it
  started on (`ascent.dropFirst().dropLast()`), because going straight on, the next time through starts
  on that note. A run that rests ends one note short of home.

Tomisin's first example was the backing's chords, which an exercise doesn't play yet (0365). On the
metronome, the band's chords make the same point.

The mockup is row 4 of the 1.7 canvas, *Holds go by the drill, and a run can rest*
(`https://claude.ai/artifact/NosRVuD9zQaBGYXC2FY85T`).

## Decision

### D1. A run can rest before it repeats (Tomisin's call, taken as recommended)

The four run editors (picking run, scale, arpeggio, triads) each gain a **Repeats** row, under *Up and
back*. It is a menu, like Rhythm, with three values:

- **Straight on**, as now: the last note leads straight into the first.
- **On beat 1**: rests until the bar line, so every time through starts on beat 1. If the run already
  ends on a bar line, there is no rest.
- **After a bar's rest**: rests until the bar line, then rests one bar more.

The rests come in the run's rhythm: a run in eighths rests in eighths. *On beat 1* turns a run into whole
bars without changing a note. *After a bar's rest* gives a breath to a run that already ends on the bar
line, which *On beat 1* can't.

**My recommendation: all three.** Dropping *After a bar's rest* leaves a run with no way to breathe if
its notes happen to fill whole bars. A rest of any length you choose is rejected below.

The editor's preview plays the rest, so *Watch* shows the run waiting before it starts again. A triad
run through a progression is whole bars already, because its chords hold for bars (0313 D4), so its
editor doesn't show the row.

### D2. A run that rests ends on its home note

If a run rests, its way down ends on the note it started from, so it comes home before the rest. Taking
the scale from the Context:

- **Straight on:** the scale is 14 notes and wraps without the home note, as now.
- **On beat 1:** the home note is added, making 15 notes and one eighth of rest. That is 2 bars.

A run going one way, or going straight on, doesn't change.

### D3. A new run goes straight on (Tomisin's call, taken as recommended)

A new run's **Repeats** starts at *Straight on*, and a run made before this has no value stored, so it
reads as *Straight on* too. Nothing plays differently until a player picks a rest.

My recommendation is this, rather than *On beat 1* for new runs, for two reasons:

- A warm-up run is usually played round and round.
- Tomisin's word was *"sometimes"*.

### D4. A drill's phrase is how long it takes to come round, in whole bars

An exercise's **phrase** is the number of bars after which what it plays starts again together, counted
from the run's first beat. It is worked out from the drill as it is set up now, including its meter and
any rest. It is never stored.

| Drill | Phrase |
|---|---|
| A drawn drill | Its bars (always whole since 0336 D3) |
| A run, scale, arpeggio or triad run that rests (D1) | Its bars |
| One that goes straight on | Its length, if that is whole bars (16 sixteenths is 1 bar); otherwise none |
| A triad run through a progression | The progression's bars, even when it climbs the neck in three passes |
| A chord progression, or a strum pattern | Its length, if whole bars |
| Strum and chords | The bars after which the progression and the pattern come round together, if whole |
| A drill that isn't whole bars, or an exercise with no drill | None |

**The triad climb is my call, and it is the one judgement in the table.** A progression that climbs the
neck comes back to its first chord every pass, a position higher. Today's 4-bar rungs already change
tempo there when the progression is 4 bars. The whole climb would make the shortest rung three times as
long.

### D5. Holds step by the phrase

On a drill with a phrase, **Each step** and **Hold** go up and down a phrase at a time. A 5-bar drill's
holds read 5, 10, 15 bars.

- The shortest hold is one phrase. The longest is the most whole phrases that fit in 1,000 bars (0344).
- Every tempo change then lands where the drill starts again. The run also ends at the end of a time
  through, as a block without a ramp does (0141 L2).
- A drill with no phrase steps by the bar, as now (0344).
- Loops don't change, because their holds already count passes of the loop.
- Holds are still stored in bars, not phrases. If the phrase changes, the same bars are read again in
  the new phrase (D6). Holds stored as counts of phrases would change meaning whenever the phrase did,
  and a run switched back to *Straight on* would read 3 phrases as 3 bars.

### D6. Holds already set are read in whole phrases (Tomisin's call, taken as recommended)

The rows show a hold, and the ramp plays it, as the nearest whole number of phrases: a half rounds up,
and there is always at least one. The next save writes it, as 0344 D2's fold did. This applies to the
defaults as much as anything else, because a new drill stores 4-bar rungs and a 16-bar command (0344 D3).

On the 5-bar drill from the Context:

| | Warm-up | Command | Reach | Back off | Run |
|---|---|---|---|---|---|
| Holds | 3 rungs of 5 bars | 15 bars | 5 bars | 5 bars | 40 bars |
| Starts at bar | 1, 6, 11 | 16 | 31 | 36 | |

Every tempo change now lands where the drill starts again, and the run is 8 times through. At 76 → 90,
with a reach of 95 and back to 85, it runs **≈ 1 min 50 s** where it ran ≈ 1 min 40 s. The same
reading happens whenever the phrase changes: a redrawn drill, a new rhythm or meter, or a rest picked.

**My recommendation: read them in whole phrases.** The other way is to keep every hold as it is until
it's next changed, and then let − and + move to the whole phrase below or above. But then the drills
this ADR is for would keep changing tempo partway through until someone edited each hold, and a hold
would show a number the steps can't reach again.

What an update changes is small. Draw your own (0336) and holds by the bar (0344) came after 1.6.1, the
last build sent to the App Store, so no released build has a drawn drill or a hold set by the bar. Among
released drills, only those whose phrase isn't 1, 2 or 4 bars play differently: a chord progression, a
strum-and-chords drill or a hand-placed drill. A triad progression goes by its progression (D4), and
the usual 4-bar progression changes nothing.

### D7. A session fits the command hold in whole phrases

When a session fits a block (0129), the command hold is set to the nearest whole number of phrases to
what fills the block. It stays within 0129's ½× to 2.5× of the authored hold, and is at least one
phrase. So a block lands within half a phrase of its minutes, as a loop block lands within half a pass
(0221, as built for loops).

### D8. Words

- **Repeats**, in each run editor, has the values *Straight on*, *On beat 1* and *After a bar's rest*. A
  line under it says what the rest comes to:
  - *Rests for 1 note, then starts again on beat 1.*
  - *Rests for 1 note and a bar, then starts again on beat 1.*
  - *Ends on the bar line, so it starts again on beat 1 with no rest.*

  The editor's *Advanced* summary names the value when it isn't *Straight on*.
- **A hold stepping by a phrase** shows its count of times through as its caption: *once through*,
  *twice through*, *3 times through*. This replaces *how long each rung holds* and *where the reps
  count*, which come back when a drill steps by the bar. In a session, *20 bars in this session* stays.
  VoiceOver reads the value as *15 bars, 3 times through*.

### D9. How it is kept

- **The four recipes** (`FretboardRun`, `ScaleRun`, `ArpeggioRun`, `TriadRun`) each gain an optional
  key for Repeats. If it is absent, the recipe goes straight on.
  - A value this build doesn't know reads as *Straight on*.
  - No version bump is needed, because ScaleRun's layout key was added the same way (0083 S4).
- **A run that rests needs the exercise's bar** to expand. `FretboardContent.drill(instrument:
  beatsPerBar:)` passes the bar to all four recipes, where only triads take it now (0313 D4). That
  ends the rule that a run *"defines its own phrase, independent of the exercise meter"*, but only for a
  run that rests.
- **The phrase is computed, not stored.** A pure function of the exercise works it out (D4), and both
  the rows and the ramp read holds through it, so what's shown is what plays.
- **It travels with the exercise.** A backup, a shared file and a duplicate carry the payload whole.
  - An older build ignores the key and goes straight on, and would drop the key if it saved the drill.
  - There is no sync between devices, so only a file shared to an older build can hit this, as 0344
    notes for holds.

## Not decided here

- **Backing chords on an exercise** (0365's later slices). Decided by ADR 0369 D4. When they come, a hold could step by the
  drill and the chords together, or by the chords alone. Together, a 5-bar drill over 4-bar chords only
  comes round every 20 bars. Tomisin's first example was the chords.
- **The metronome's ramp over the band's chords.** It is the same idea, with no drill, for its own
  slice.
- **A longest phrase.** A 16-bar drawn piece steps by 16, so each of its rungs plays it through once. A
  player who wants a shorter warm-up can take fewer steps.

## Alternatives rejected

- **Step by however long the drill and the bar line take to meet.** A 14-note scale in eighths meets
  the bar line every 7 bars, a 15-note one every 15 and a 29-note one every 29. Steps that long are no
  use, which is why D1 exists.
- **A rest of any length.** A rest that ends partway through a bar starts the next time through off
  beat 1, and holds can't step by a drill that never comes round on the bar.
- **A switch on each hold between stepping by the bar and by the drill.** That is one more control on
  every hold, for a rung shorter than the drill, which is the tempo change partway through the drill
  that this ADR removes.
- **Rounding up instead of to the nearest phrase.** A 16-bar command on a 5-bar drill would become 20
  bars instead of 15. Rounding to the nearest moves every hold by less.

## Consequences

- **The run editors gain a row.** The scale and arpeggio editors' *Advanced* summary can name one more
  value.
- **The four recipes take the bar when they rest.** Their expansion tests grow a case per meter and
  rhythm, including a run that already ends on the bar line and the home note added on the way down.
- **`Exercise` gains a pure phrase**, tested for each drill kind in D4's table.
- **`RunShape`'s holds** are read and stepped in phrases on an exercise with one.
  `PracticeSettingsPanel`'s step becomes the phrase, while the stored unit stays the bar.
- **`SessionEstimate.fitted`** takes the phrase.
- **The manual changes in `exercises.md`:**
  - *Each step is how long every rung holds, in bars, from 1 to 1,000, and the − and + move it one bar
    at a time* becomes the phrase rule.
  - The run editors' passages gain **Repeats**.
- **Figures:** the Practice Settings figure (reshot for ADR 0366 anyway) and the run editors' Advanced,
  where a figure shows it.

## Build

This is built after ADR 0366, in two slices, each with its own phone pass.

1. **Rests:** D1 to D3, and D8's Repeats words.
   - The key on the four recipes, the bar passed in, the home note, the editor rows and the preview.
   - **Tests:** expansion across 4/4, 3/4 and 7/8 and each rhythm; the decode of a recipe with no key
     and with an unknown value; the summary line.
2. **Holds by the drill:** D4 to D7, and the hold captions.
   - The phrase, the rows' step and reading, and the fit.
   - **Tests:** the phrase for each kind of drill; reading holds in whole phrases (16 on a 5-bar drill is
     15, 4 is 5, an exact multiple stays); stepping between one phrase and the ceiling; the fit in whole
     phrases; and a UI test that steps a drawn 5-bar drill's hold from 5 to 10.

### As built (slice 1: rests)

- **One type, `RunRepeats`, holds the arithmetic** for all four recipes: the rest in slots of the run's
  rhythm, the way down (D2) and the line under the row (D8). `FretboardDrill.resting` puts the rest on
  the end of an expanded run, and the board's other lists (pass focus, Together's companions) grow with
  it. A rest keeps the last note's pass, so the focus doesn't move while nothing plays.
- **The key is `repeats`, written only when the run rests** (D9). Each recipe stores it String-backed, as
  the scale's other choices are (0036), so a run that goes straight on, as every new run does, saves the
  same keys and values it did before. A value of any kind this build can't read leaves the run going
  straight on rather than unreadable; a word from a newer build is kept as written, so that build finds it
  again.
- **Coming home (D2), for each shape:**
  - A run retraced, and every scale, arpeggio and triads run, keeps on its way down the start it
    otherwise leaves off. Two notes up are enough to come home from: *up, back to the first, rest*.
  - **A restated picking run** plays each string's pattern as written on the way down, so it ends on the
    pattern's last finger, not on the home note. It adds the home note after the last string, unless the
    pattern ends there already. A single string restated has no way down, and is unchanged.
  - **A climbing run comes home on its last pass only, to that pass's start**, and the rest gives the
    hand its time to move back down the neck. The passes before it climb on as they always have. This is
    a judgement the ADR didn't make: coming home to the very first note would add a jump down the neck
    before the rest, and coming home on every pass would change the run's inside as well as its end.
- **A triads progression never rests** (`TriadRun.playedRepeats`): it is whole bars already, and its
  editor has no row. The value is kept, so a run that goes back to the key's seven finds it again. A
  triads run's rest belongs to no chord, so the line over the board names none while the run rests.
- **The rows:**
  - In the picking run's editor, Repeats sits in **Movement**, under *Up and back* and *Coming back*.
    It isn't indented under the switch, since a run that goes one way can rest too.
  - In the scale, arpeggio and triads editors, it sits under **Advanced**, directly under *Up and back*.
  - The Advanced summary names the value, and so does Movement's, in its lower-case run of parts:
    *Up and back · on beat 1*.
- **The line has a fourth wording**, for *After a bar's rest* on a run that already ends on the bar line:
  *Rests for a bar, then starts again on beat 1.* A rest of more than one note says *3 notes*. The
  mockup's second sentence, *It ends on A, the note it started from: 2 bars*, isn't built, because D8's
  words don't have it.
- **The bar the editors read** is the exercise's: the shape sheet passes the stored meter, and the create
  form its own. On the run screen, Start writes a meter held for *Save changes* before the run plays
  (0365 D3), so the run rests to the bar it is played in. Until then the preview card above Practice
  Settings shows the stored meter's rest, as a triads progression's bars always have.
- **Tests:** `RunRepeatsTests` covers the arithmetic across 4/4, 3/4 and 7/8 and each rhythm, the
  ADR's examples, the words, the key's encoding and decoding, and the value surviving `held` and the
  exercise. `RunRepeatsExpansionTests` covers each recipe resting to the bar line in every meter and
  rhythm, coming home, bass, the climbing and restated runs, a progression not resting, straight on
  unchanged in every bar, and an exercise resting in its own bar. `RunRepeatsUITests` sets Repeats in a
  scale's editor, reads its line, and changes the rhythm, which rebuilds the run, without losing it.

### As built (slice 2: holds by the drill)

- **The phrase is worked out for each kind of drill** (`DrillPhrase.swift`), in the bar it is asked for:
  - a drawn drill in its slots, or in twelfths of a beat when its notes have lengths (0341);
  - a generated run as it expands, rest included (slice 1);
  - a triads progression by its progression's bars (D4's judgement);
  - a strum pattern in its slots, and a chord progression in beats.

  **Strum and chords** come round at the least common multiple of the groove and the progression,
  counted in the groove's slots. A sheet with no chords goes by its groove, and one with no groove by its
  chords.
- **A phrase longer than 1,000 bars is none**, since no hold could play it once. A 7-sixteenth groove over
  64 chords of 15 beats comes round after 1,680 bars, so it steps by the bar.
- **A phrase of one bar steps by the bar, as before.** Its holds would step 1, 2, 3 either way, and the
  rows keep saying what each hold is for rather than count *16 times through*.
- **Holds are read from the stored bars** (`RunShape.inPhrases(of:)`): the nearest whole number of
  phrases, a half rounding up, at least one, and at most the most whole phrases in 1,000 bars (994 on a
  7-bar drill). The shape it returns carries the phrase as its step, so − and + move a phrase at a time.
- **All four holds count their times through, not only warm-up and command.** D8 names the two captions
  this replaces. Reach's and Back off's advice (*a brief touch, so keep it short*, *finish on control*)
  gives way too, because the count is what the number doesn't say. All four come back when the drill
  steps by the bar. In a session, *20 bars in this session* still wins over the count.
- **VoiceOver** reads a hold that steps by the phrase as *15 bars, 3 times through*
  (`PhaseCountRow.spokenValue`). A count without one reads exactly as it did.
- **The run screen reads the phrase in the meter it holds** for Save changes, because Start writes that
  meter before the run plays (0365 D3). It keeps the phrase rather than working it out on every read.
  Measuring a drill means expanding it, which took from 44 µs to 0.65 ms on the simulator (a triads run
  through the key, up and back, was the slowest), and the rows, the staircase and Save read it several
  times a draw. It works it out again when the screen opens and whenever the drill, the meter or the
  instrument changes.
- **The run screen keeps the bars as they were set.** Its rows show and step the holds read in the
  phrase, and Start or Save writes them that way, so the store holds whole phrases after the first save
  (D6). Until then, a change of phrase reads the stored bars again, not bars already rounded once.
- **Reading isn't an edit.** Save changes compares the two setups with both read in the current phrase.
  So opening a drill whose holds aren't whole phrases doesn't arm it, and neither does a hold that reads
  differently only because the phrase moved, or a step there and back.
- **The block preview and the planner read the phrase in the stored meter** (`Exercise.phrase`). The
  preview stores each edit as it is made, read in whole phrases, so its first edit writes every hold as it
  plays. It works the phrase out on each read rather than keeping it, so it can't go stale when the drill
  is edited elsewhere.
- **A ramp still stored in seconds isn't read in phrases** (`Exercise.playedShape`), so a routine plays
  it as before. The run screen already plays it in bars (0344) and reads those in phrases like any other.
- **The fit moves in whole phrases** (`SessionEstimate.clampedDwell(_:authored:step:)`). The fewest is the
  first whole phrase at or over ½× the authored hold, and one at least. The most is the last at or under
  2.5×, and never fewer than the fewest. A 15-bar command on a 5-bar drill fits between 10 and 35 bars. At
  a step of one it is the old clamp exactly, so a drill with no phrase and a seconds ramp fit as before.
  Loops have their own fit, unchanged. The planner prices a block with the same fit, so the minutes a
  block shows are the minutes it plays.
- **What an update changes, checked against all 19 shipped presets** (a throwaway probe, 2026-12-14). 18
  play as they did. Their phrases are none, 1 bar or 4 bars, and the two of 4 bars (*Pop Changes* and
  *Groove — Pop Changes*) already hold whole phrases, now counted in times through and stepped by 4. The
  exception is one D6's list misses: a generated run that goes straight on and happens to be whole bars.
  **Legato** is 44 quarters, 11 bars, so its holds of 4, 16, 4 and 4 bars read as 11, 11, 11 and 11, and
  its run goes from 36 bars to 66 at the same tempos. Every hold is at least one time through, which is
  D5 and D6 as accepted. Tomisin kept it (*"keep Legato as it is"*, 2026-12-14), so no longest phrase is
  added; it stays Not decided here.
- **A seed for the UI test** (`PhraseDrillSeed`, debug builds only). Under `-uiTesting -seedPhraseDrill`
  it puts in *Phrase test*: 17 quarters up and partway down the A minor pentatonic box at the fifth fret
  and 3 beats of rest, 5 bars of 4/4, with the holds every new drill stores. Every other UI-test launch
  takes it out, so no other test finds it in the library.
- **Tests:**
  - `DrillPhraseTests` (12) covers each row of D4's table, in bars of 4, 3 and 7 beats where the bar
    matters, and the seed's switch.
  - `HoldsByThePhraseTests` (15) covers:
    - the reading and the step between one phrase and the ceiling;
    - the 5-bar drill from D6 at the defaults: plateaus of 5, 5, 5, 15, 5 and 5 bars starting at bars
      1, 6, 11, 16, 31 and 36, *≈ 1 min 50 s · 40 bars*;
    - the fold on save, and a seconds ramp untouched;
    - the fit and its clamp, and the planner telling a fit in phrases from one in bars;
    - the words.
  - `HoldsByThePhraseUITests` opens *Phrase test* and finds Save changes away. It reads the command as
    *15 bars, 3 times through* and the warm-up as *5 bars, once through*, then steps the warm-up to
    *10 bars, twice through*, which arms Save.
- **On the phone**, 2026-12-14 (Tomisin, iPhone 16 Pro, a Debug build of both slices over ADR 0366's
  sheet): *"I'm happy with all the other features as well"*.

### After the phone pass

- **Repeats has an ⓘ** (Tomisin, 2026-12-14: *"an (i) tag for the repeats row in the Advanced section"*).
  It sits beside the row's name in all four editors, wherever the row is: under *Advanced*, and under
  *Movement* for a picking run. The popover gives a line to each value, in D1's words: *How the run comes
  round*, then what *Straight on*, *On beat 1* and *After a bar's rest* each do. The text is
  `RunRepeats.info`, and it is built from the menu's own labels so the two can't drift.
  `RunRepeatsTests` checks that every value has a line, and `RunRepeatsUITests` opens the ⓘ without the
  menu opening too.
- **Faults at the largest text sizes, found in this ADR's shots, were fixed on its branch.** All of them
  are older than it.
  - The run editors' menu rows broke words in two (*Repea/ts*, *Eighth/s*), and so did the picking run's
    steppers (*Stagge/r per string*, *Of/f*).
  - The Movement and Advanced headers broke their title (*Movemen/t*) and cut their summary to a glyph,
    and the Watch and Display bar broke *Displa/y*.
  - The triads editor's Frets broke as *Fr/et/s* at the standard size too, on a 375-point phone.
  - Practice Settings cut a tempo or a hold to *…*.

  Most had one cause: a row that sets its name beside its control. At the accessibility text sizes,
  `LabeledControlRow` now puts the control under the name. The menu rows, the four picking-run
  steppers, the triads editor's Progression row, and Practice Settings' count and tempo rows all use it.
  The Frets row and the Watch and Display bar measure instead (`stacksWhenTight`): side by side while
  they fit, stacked when they don't, at any size. A disclosure header puts its summary under its title.
  `StepperValueWidth` widens the value between − and + in step with its text. The standard sizes are
  unchanged, but for Frets on a 375-point phone.
- **The ⓘ itself was cut off at those sizes.** Its popover, 260 points wide, couldn't hold Repeats' four
  lines: they ran off the top of the screen and were cut down the left. At the accessibility sizes,
  every ⓘ now opens its explanation in a sheet that scrolls, under the name of what it explains
  (`InfoExplanation`). The standard sizes keep the popover.
