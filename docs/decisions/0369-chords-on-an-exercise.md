# ADR 0369 — Chords on an exercise: the drill's own, or a loop of its own

- **Status:** Accepted 2026-12-16. After the pass on the phone, Tomisin said *"I'm happy with how it's set
  up now, let's push and open a pr"*, then asked to *"mark the three ADRs as accepted"*: this one, 0371
  and 0372. The calls marked **(call)** stand as built: Follow on by default (D1), the keys by default
  (D3), the click going off under the chords (D7), and saving from the metronome carrying the chords (D8).
  Proposed 2026-12-15. Tomisin asked how chords should come to an exercise (*"lets look at the chords...
  how best do we go about this?"*), then for a mockup of the suggestions (*"Okay, let's build a mockup
  with your suggestions"*): row 6 of the 1.7 canvas. Of its screens, the loop of a drill's own in its key
  was *"fine"*. Following a drill that changes every 2 beats needed chords counted in beats, which ADR
  0372 does first. On the holds, Tomisin asked for *"the option of looping chords freely or tying it to
  the drill"*, which is D4's switch. Keep in step on by default (D4) is Tomisin's own call, made after
  seeing a run go from 40 bars to 120: *"keep it on"*.
- **Date:** 2026-12-15
- **Amends:** ADR 0368 — D1's three questions are answered here: whose chords (D1, D2), how holds step
  (D4) and what the run screen shows (D5). D3's band sheet on an exercise gains its Chords page (D3). D5's
  *the click goes off only while the drone or the drums play* counts the chords too (D7). D7's *the
  chords stay behind until their slice* ends (D8). · ADR 0367 — its *Not decided here* on backing
  chords: while the band plays a loop of the drill's own, holds step by the drill and the chords
  together, unless *Keep in step with the chords* is off (D4).
- **Amended by:** ADR 0416 (2026-12-26) — D9: after a pause the board, the strumming lane and the chord strip start again with the
  chords. They used to stand still for the count-in's length first. The drill's own notes can play beside its chords.
- **Relates to:** 0358 and 0362 (the band's chords, on the keys and the guitar) · 0372 (chords counted
  in beats) · 0371 (the line while a run plays) · 0308 D7 (a chord's colour by its degree) · 0313 (a
  triads run names its chords) · 0065 (the chord and strum-and-chords drills) · 0353 D5 (the band
  sheet) · 0364 D9 (the band in a payload)
- **Schema:** none. The chords go in the band an exercise already keeps (`Exercise.metronomeSetupPayload`,
  ADR 0368 D10), in the `chords` key a preset already uses.

## Context

ADR 0368 gave an exercise the band's drone and drums and left the chords to this ADR, because they
raise three questions the others don't: whose chords, how holds step, and what the run screen shows.

**Some drills have chords of their own:**

- a chord drill (ADR 0065): voicings, each held for a number of beats;
- Chords & Strum: the same progression under a strum pattern;
- a triads run (ADR 0313): it names the chord under the hand as the board plays it;
- an arpeggio run: one chord, the arpeggio's.

**The rest don't:** a scale, a picking run, a strum drill, a drawn drill. A scale or a drawn drill can
still mark a key (`FretboardDrill.rootPitchClass`), which the drone follows (0368 D4).

The band's chords are a loop of bars, one chord a bar or two (ADR 0372), with a key, a sound and a comp.
A drill's chords are counted in beats. A chord drill changing every 2 beats is two chords to a bar,
which 0372 made possible. One changing every beat is four, which the band still can't play.

## Decision

### D1. Whose chords

**A drill with chords of its own offers Follow the drill's chords, on by default (call).** The band
plays the drill's chords, read from the drill each time it plays and never stored. *Edit shape*
changes them, and the band changes with them.

**Every other drill has a loop of its own**: the metronome's Chords page, with Bars, *Start from* and
the bars to tap. Its loop starts as the band's first, I–V–vi–IV, or on a minor drill i–iv–i–v
(*Am–Dm–Am–Em* in A), as row 6's frame drew it. Tomisin, asked after slice 3: *"Yes please"* (12-16).

- **On a drill that marks a key**, the loop is in the drill's key, and *Edit shape* moving the drill
  moves the chords, as it moves the drone. Key says *A, the drill's* in place of its menu. Tomisin, of
  the scale's own loop in A: *"fine"*. It plays in the drill's key but is kept in the key it was last
  changed in, as the drone plays the drill's key and keeps its own (0368 D4). So opening a drill that
  has moved changes nothing to save, and a chord picked by name lands in the bar that shows it.
- **On a drill that marks none**, Key is the metronome's, and the loop keeps a key of its own.

**The drone doesn't follow the chords on an exercise.** It follows the drill (0368 D4), and *Follow the
chords' key* stays on the metronome. An exercise's band is kept with that switch off, so its drone reads
back in its own key beside chords in another. A preset's band would read it in theirs.

**Turning Follow off** gives the drill a loop of its own that starts as the chords it was following, as
the drone keeps the key it was playing when it stops following the drill (0368 D4). Nothing jumps.

### D2. Which drills can be followed

The drill's chords become the band's bars by their beats: a chord drill's changes as they are held, a
triads run's chords by the notes each plays, an arpeggio's one chord for a bar. They can be followed
when:

- **every change falls on a beat**: a triads run in triplets whose chord lasts 4 notes doesn't;
- **no bar holds more than two chords** (ADR 0372). A chord drill changing every 2 beats in 4/4 is two to
  a bar, and is followed. One changing every beat isn't;
- **the chords come round in whole bars, within 64**. A 6-beat progression in 4/4 is played twice to
  make 3 bars.

A drill that can't be followed has Follow turned off and dimmed, with a line saying why: *This drill
changes chord more than twice in a bar, and the band plays at most two.* Its chords are its own loop,
as a drill without chords has (D1).

A chord's quality comes from its voicing's notes, read as the chord namer reads them (ADR 0093). A
quality the band can't voice plays as the nearest it can: an *add9* as major, a *6/9* as a sixth.

### D3. The Chords page on an exercise

Backing's pages become **Mix · Click · Drone · Chords · Groove**, the metronome's order.

- **Following the drill**, under *Play chords*: **Follow the drill's chords**, the strip headed *4 bars,
  from the drill*, its bars not tappable, and a line saying where they come from: *Triads in G plays G –
  D – Em – C, and the band plays them with it. Change them in Edit shape and the band changes with them.
  Turn this off to give the drill chords of its own.* Bars, *Start from* and Key are hidden.
- **A loop of its own**: the metronome's page, with Key as D1 says.
- **Sound** starts on **Keys**, as on the metronome (call). On a drill where the player plays the chords,
  a line under it says why the keys suit: *Keys to start with: you're playing these chords, and a guitar
  would play your part with you.*

### D4. Holds: Keep in step with the chords (slice 2)

A loop of the drill's own has a length of its own. A 5-bar drill over 4 bars of chords starts again with
them only every 20 bars.

- **Keep in step with the chords**, in Practice Settings, on by default: Tomisin, *"keep it on"*. On, holds step by the
  bars after which the drill and the chords start together: 20 on the 5-bar drill over 4 (0367 D5, with
  the chords). Off, they step by the drill, and the chords loop on their own.
- **On a drill that doesn't come round in whole bars**, holds step by the chords while it's on.
- **Hidden** while the chords are off or follow the drill, which come round with it.
- The Hold row's caption names both: *drill ×4, chords ×5*.

### D5. The run screen: the chord now and the next (slice 3)

While a drill with the band's chords runs, a card above the tempo line (0371): the chord being heard,
large, and the next, each with its numeral in ADR 0308 D7's colours, read against the loop's key. It
counts beats to the next change, as the metronome's card does (0372 D5). Lighting the chord's notes on
the board is not decided here.

### D6. The Backing row names the chords

After the drone, in the Mix page's order: *4/4 · Am–Dm–Am–Em · Rock*, as the metronome's tile names
them (four at most). Following the drill: *4/4 · The drill's chords*. VoiceOver: *chords Am, Dm, Am, Em*,
and *the drill's chords*.

### D7. The click can go off while the chords play (call)

0368 D5 let the click go off only while the drone or the drums play, so an exercise never keeps
silence. Chords keep time too, so they count: the click can go off while any part plays.

### D8. Saving from the metronome carries the chords (call)

*Save as exercise…* and *Make exercise…* carry the chords with the rest of the band, as a loop of the
drill's own, Follow off. On a drill that marks a key, they move into it (D1), as the drone does (0368
D7, as built). This ends 0368 D7's wait.

### D9. In step with the drill

On an exercise the chords count bars from the drill's first bar, the first downbeat after the
count-in, not from the downbeat on which their sounds finished loading. Sounds that load late come in on
the bar the drill is on, so a followed drill's chords never play a bar behind it. On the metronome they
still start from their first bar whenever they come in.

### D10. How it is kept

- **In the band's `chords` key** (0364 D9, 0368 D10): on or off, the level, and the loop. The loop is
  left out while it's the one a band starts with, as now.
- **Follow** is kept beside them, and only when it's off.
- **The drone's *follow the chords*** is kept off (D1).
- **A followed drill's chords are never kept**: they are read from the drill.
- **No released build reads it**, as 0368 D10 says of the payload.

### D11. Free

Like the rest of the band.

## Slices

1. **The chords play**: the chords on an exercise's engine, Follow and the drill's loop, the Chords page
   on Backing, the row's words, the click rule, saving from the metronome.
2. **The hold switch**: Keep in step with the chords (D4).
3. **The run screen's chord card** (D5).

## Not decided here

- **Lighting the chord's notes on the board** while it plays.
- **More than two chords in a bar**, which would let a drill changing every beat be followed.
- **A drill's chords named as a progression** (*Blues in A*) on the Backing row, which needs the
  progression's name kept with the loop.
- **Chords from a drawn drill's notes**, which mark a key but name no chords.

## Consequences

- An exercise's engine is built with the chords, kept on the exercise like the drone and the drums.
- The band sheet's Chords page takes the exercise's Follow and Key.
- 0368 D7's *the chords stay behind* ends.
- The manual's exercise pages describe the Chords page on Backing, Follow, and (with slice 2) Keep in
  step.

## Alternatives rejected

- **Only the drill's chords.** Most drills have none, and a scale over chords is the practice the band
  is for.
- **Only a loop of the drill's own.** The player would copy a chord drill's chords by hand, and the copy
  would fall behind the next *Edit shape*.
- **Restarting the chords on every pass of the drill.** A 5-bar drill over 4 bars of chords would lose
  its fourth bar's chord every pass.

## As built (slice 1)

- **The drill's chords** are a `DrillHarmony` (`Pocket/Core/Models/DrillHarmony.swift`): `.none`, a
  `ChordLoop` to follow, or `.cannotFollow` with a reason (*off the beat*, *more than two in a bar*, *too
  long*) whose words the page shows. `Exercise.drillHarmony(beatsPerBar:preference:)` reads it from the
  drill: a chord drill's `ChordProgression`, Chords & Strum's sheet, a triads run's `FretboardDrill.chords`
  by their slots, an arpeggio's one chord. A voicing's chord is matched against `ChordQuality.catalog` by
  its intervals.
- **On the engine**, `MetronomeChords` is built for an exercise as for the metronome, with no `defaults`.
  `follow(drill:drillKey:)` gives it the drill's harmony and key; `playedLoop` is the drill's loop, with
  the page's sound and rhythm, while it follows, and otherwise the loop of its own moved into the drill's
  key (`ownLoop`). That loop is kept in the key it was last changed in: `change` edits it as it plays,
  so a chord picked by name lands in the bar that shows it, and opening a drill that has moved arms
  nothing.
- **The drone** never joins the chords' key on an exercise: `joinBandKey` and `setDroneKey` act on the
  metronome alone, and `BandSetup.forExercise` keeps the drone's `followsChords` off, so a band read back
  keeps the drone's own key. `BandSetup.exerciseStart` is the band a new exercise starts with.
- **In step (D9):** `ChordSchedule(inStepWithTheDrill:)` counts the drill's bars from the first downbeat
  after the count-in, and chords that load late come in on that bar.
- **The page:** `BandChordsDrillFollow` (the switch, id `chordsFollowDrill`, and its line),
  `BandChordsDrillKey` (*A, the drill's*, id `chordsDrillKey`), `BandChordsSoundLine`. The strip reads
  *N BARS, FROM THE DRILL*, with no Clear and its bars not buttons, while it follows. The pages take the
  host's tint through `bandTint` and `bandCardWash` (`BandChordControls.swift`). *Play chords*' ⓘ on an
  exercise says it comes in on bar 1, after the count-in.

## Verification (slice 1)

- **Unit tests:** `DrillHarmonyTests` (beats into bars, the three reasons, the four drills, in step),
  `ExerciseChordsEngineTests` (following and not storing, Follow off keeping the chords, a scale's loop in
  its key with nothing to save, the click under the chords), and additions to `ExerciseBandTests`,
  `ExerciseBandEngineTests`, `ExercisePlanFinaliseTests` and `MetronomeBandTests`. The full `PocketLogic`
  plan: 5,810 tests, 0 failures.
- **Mutants:** 11. Nine failed the assertion each targeted: `forExercise` keeping the drone following,
  `clickCanGoOff` without the chords, `ownLoop` not moving into the drill's key, `change` editing the
  stored loop (a picked C played as B♭), the schedule's in-step bar, two chords a bar allowed three,
  Follow written when on, a chord between beats allowed (which no test reached until
  `testAChordStartingBetweenBeatsCantBeFollowed` was written), and one UI mutant showing Follow on the
  wrong drills, which failed both new UI tests. Two survived: the host checks in `joinBandKey` and
  `setDroneKey`, because `forExercise` already turns the drone's following off. They are kept as a second
  guard.
- **UI tests:** `ExerciseBandUITests` (3, two new: a chord drill's chords followed and named on the row, a
  scale's loop of its own in A), `ExerciseClickUITests` (2), `MetronomeChordsUITests` (5) and
  `MetronomePresetUITests`: 12 of 13 passed. The 13th, `testAPresetNameStopsAtTheLimit`, failed on the
  known race of reading the name before its trim (25 characters, *…wxz*), then 2 of 3 alone (*…wx0*); the
  name cap is untouched here.
- **Screenshots** on the iPhone 17: the Chords page following Pop Changes, a scale's loop in A, the Mix
  page's four faders, and the row reading *4/4 · The drill's chords*. Not checked: the largest text sizes
  and the SE.
- **Not yet heard** on the phone.

## As built (slice 2)

- **What the holds step by is a `HeldPhrase`** (`Pocket/Core/Models/HeldPhrase.swift`): the drill's phrase
  (`Exercise.drillPhrase`, as 0367 D4 measures it) and the chords' bars while they keep in step
  (`ChordsSettings.barsInStep`), met at their least common multiple. A drill with no phrase goes by the
  chords. Where the two only meet after more than the longest hold, 1,000 bars (a 17-bar drill over 64
  bars meets after 1,088), holds go by the drill, since no hold could play them once.
- **The switch is kept with the band's chords** (`keepsInStep`, written only when off, read leniently),
  since it means something only while the band plays a loop of the drill's own. *Save changes* compares
  it with the rest of the band.
- **Who reads it.** `Exercise.phrase` is now the held phrase, read with the stored band, so the block
  preview, the planner and a routine step by it with no change of their own. The run screen keeps the
  drill's phrase as before and reads the engine's chords live (`MetronomeChords.barsInStep`), so turning
  the chords on, changing their bars or flipping the switch reaches the rows at once.
- **The switch sits under the four rows** (`KeepInStepControl`), with a line saying what the holds go by:
  *Holds last until the drill and the chords start again together, every 20 bars: the drill 4 times, the
  chords 5 times.* Off: *Holds go by the drill, every 5 bars, and the chords loop on their own.* It is
  there only on the run screen, outside a routine, while the chords play a loop of the drill's own: a
  routine's block has no Backing, so the band isn't changed there, though its holds still keep in step.
- **The caption names both** (*drill ×4, chords ×5*, or *chords ×2* on a drill with no phrase), in place
  of 0367 D8's *times through*. VoiceOver reads *20 bars, the drill 4 times, the chords 5 times*. A
  session's fit (*40 bars in this session*) still comes first.
- **Every hold is at least one meeting**, warm-up rungs, reach and back off included. On the 5-bar
  *Phrase test* drill at the holds a new drill stores, turning 4 bars of chords on takes the run from 40
  bars (≈ 1 min 50 s) to 120 (≈ 5 min 40 s). That is D4's arithmetic, and the cost of the switch being
  on to start.

## Verification (slice 2)

- **Unit tests:** `KeepInStepTests` (9): the step for each case, the captions and the line, whose chords
  count, the switch kept only when off, an exercise's stored band, a followed chord drill left alone, the
  engine's chords, and the hold row's words. With the classes around it (`DrillPhraseTests`,
  `HoldsByThePhraseTests`, `ExerciseBandTests`, `BandSetupTests`, `PlannedMinutesTests`,
  `RunWordingTests`, `ExerciseChordsEngineTests`): 87 tests, 0 failures.
- **Mutants:** 8, each failing the assertion it targeted: the step not met at the common multiple, the
  ceiling ignored, the caption naming chords off the step, the switch ignored, the switch written when
  on, followed chords counted, the hold row not naming both, and, on the screen, the engine's chords not
  read (`HoldsByThePhraseUITests`).
- **UI test:** `HoldsByThePhraseUITests.testHoldsKeepInStepWithTheChordsUntilTurnedOff` turns the chords on
  in Backing, reads the command as *20 bars, the drill 4 times, the chords 5 times* and the line, then
  turns the switch off and reads *15 bars, 3 times through*. It leaves unsaved. Its sibling still passes.
- **Screenshots** on the iPhone 17, on and off. Not checked: the largest text sizes and the SE.

## As built (slice 3)

- **The card is `RunChordCardView`** (`Pocket/Features/Practice/`), first in the run screen's live readout,
  above the tempo and 0371's line, while a run plays with the band's chords on: a loop of the drill's own
  or a followed drill's, in a routine too. What it says is `RunChordCard`, pure: the metronome card's
  counting (`ChordCard`, which now keeps the chords it names as well as their names), with each chord's
  numeral read by `ChordNumeral.read` and drawn by `ChordNumeralBadge`, which takes a larger font beside
  the large name.
- **The key the numerals are read in** is the loop's, as the Chords page names it: its tonic, minor when
  the loop starts on the tonic's minor. A loop moved into a drill's key reads in that key.
- **What it shows**, as row 6's frame drew it: *Bar 2 of 4*; the chord heard, large, with its numeral;
  *Next · in 3* and the next with its numeral. Before the chords come in (the count-in, or while their
  notes load) *Now* is a dash and Next is bar 1's, counted to its entry. No strip of bars: the frame had
  none, and the board is under it.
- **Practice's colours**, not the metronome's purple stage: the run screen's surface with a hairline, the
  name in the text colour, the colour in the badge.
- **Capped at the third accessibility size**, as the metronome's card is (0363 D9). At the largest, on
  the iPhone 17, the names stay whole, but the board starts below the fold while a run plays; the screen
  scrolls.
- **VoiceOver** reads *Bar 2 of 4, chord now Dm, iv, next Am, i, in 3 beats*, and before the chords
  come in *Chords start in 4 beats, with Am, i*. It changes every beat, so it is read when reached.
- **On a followed chord drill** the board's own line (0313) also names the chord under the hand; the card
  says the band's, with the bar and the count. Both show.
- **Found while building it:** the loop of a drill's own starts as I–V–vi–IV in the drill's key, as D1
  says, so A Minor Pentatonic plays *A–E–F♯m–D*, major chords under a minor scale. Row 6's frame, which
  Tomisin called *"fine"*, showed *Am–Dm–Am–Em*. Tomisin chose the frame's: see *The minor start*.

## Verification (slice 3)

- **Unit tests:** `RunChordCardTests` (11): a minor loop's numerals in its minor key, a major loop's, a
  seventh kept, a chord outside the key and one of another kind, a loop moved into a drill's key, a split
  bar's second chord, one chord, an empty bar, the bar kept inside the loop, and the card before the
  chords come in. With `ChordCardTests`, `HeardChordBarTests`, `ChordNumeralTests` and
  `BrandColorContrastTests`: 46 tests, 0 failures.
- **Mutants:** 4, each failing the assertion it targeted: the key always major, the bar counted from 0,
  the numeral left out of what VoiceOver reads, and, on the screen, the card shown with the chords off.
- **UI test:** `ExerciseBandUITests.testTheRunScreenSaysTheChordNowAndNext` starts A Minor Pentatonic
  with the chords off and finds no card, then with them on reads *Bar N of M, chord now …* with a numeral,
  and stopped, finds the card gone. Start saves the band with the exercise, so the test sets the chords
  off first and turns them off and saves at the end. Its first version assumed nothing was kept, and left
  the drill's chords on in the simulator's store until the next run put them back.
- **Screenshots** on the iPhone 17 at the default text size and the largest. Not checked: the SE, dark
  mode, VoiceOver on a phone, and the card against the band by ear.

## As built (the minor start)

- **A minor drill** is one that marks a root and plays the minor third above it and not the major
  (`FretboardDrill.readsAsMinor`, read by `Exercise.drillReadsAsMinor`): a minor or minor pentatonic
  scale, the blues, Dorian, a minor arpeggio. A scale with both thirds, as the altered scale, isn't.
- **Its loop of its own starts on i–iv–i–v** (`ChordLoop.startingInMinor`). Nothing new is kept: the
  exercise keeps the band's first bars as before, and the engine plays the minor start in their place
  while the exercise keeps no chords of its own (`MetronomeChords.loopIsTheStart`, set by `putOn` when
  the stored band's chords are the ones a band reads back without any). So opening or starting a minor
  drill arms nothing to save, and a drill moved to a major scale before anything was changed starts on
  I–V–vi–IV again.
- **The first change keeps what shows.** Picking a chord, turning the chords on or any other change to
  the loop of its own keeps the minor start with the change. A loop picked from *Start from*, I–V–vi–IV
  included, is kept as picked. One case can't be told apart: I–V–vi–IV picked in the drone's key with
  the chords off and nothing else changed is what a band reads back without chords, so it reads as the
  start.
- **Putting the band on again** (Start does) compares the chords as kept, not as heard, so a minor start
  in another key than the drone's isn't kept by it.

## Verification (the minor start)

- **Unit tests:** `MinorDrillStartTests` (7): which drills read as minor, a minor drill starting on
  i–iv–i–v and keeping nothing when put on twice (in E, not the drone's A), a major drill unchanged, the
  start following the drill until changed, a picked chord kept with the rest of the start, and I–V–vi–IV
  picked from *Start from* kept. `ExerciseChordsEngineTests`' scale test now uses a major scale, as it
  tests the key, not the start. With `ExerciseBandTests`, `KeepInStepTests`, `ChordLoopTests` and
  `DrillHarmonyTests`: 73 tests, 0 failures.
- **Mutants:** 5, each failing the test it targeted: the start kept after a change, a change of drill
  quality ignored, both thirds read as minor, the band put on again compared as heard, and the stored
  chords' start read the wrong way round. The fourth survived at first: in A, the drone's key, the minor
  start and the chords kept are in one key, so the test moved to E.
