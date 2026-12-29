# ADR 0368 — An exercise plays the band: Drone and Groove join Backing, Chords follow

- **Status:** Accepted 2026-12-14 (*"Let's make it 2 rows as a compromise but I agree with the other
  3"*). Tomisin asked for it that day (*"okay lets get started on exercise backing"*), the next slice of
  the 1.7 plan's item 7 once ADR 0367 merged, and made four calls. The order (D1), the drone following
  the drill (D4) and saving from the metronome (D7) went as recommended. For the rows (D2), Tomisin
  chose two, Click and Band, as a compromise between the row for each part I recommended and one row.
  On the phone the same day the two rows hid the staircase, and Tomisin moved D2 to one row (*"the
  ramp view is hidden and I'm thinking its better as one row.."*); D2, D3 and D12 say so. The rest is
  mine, to settle with screenshots.
- **Date:** 2026-12-14
- **Amended by:** ADR 0389 (2026-12-24, Proposed) — D5: drums that rest in the exercise's meter don't count as playing, so
  the click comes back.
- **Amended by:** ADR 0416 (2026-12-26) — D3: Backing has a *Notes* page and a fader for it, where the recorded guitar can play
  the drill. D5: the click can go off under them too. D12: the Mix page's line is *The click turns off while another part plays.*
- **Amended by:** ADR 0423 (2026-12-29) — D5: a click that's off still counts you in. The switch, and what's kept, are as they were.
- **Amends:** ADR 0365 — D2's open question, what Backing becomes when a second row joins it, is
  answered: one row, Backing, opening the band sheet (D2); D3's Time & feel for an exercise becomes
  that sheet's Click page (D3); and D5's *the band still stays behind* ends for the click's mix, the
  drone and the drums (D7). · ADR 0364 — D6's wait ends: *Save as exercise…*
  and *Make exercise…* carry the band, the chords excepted until their slice (D7). · ADR 0260 — D1's
  pin at the tap takes the band too (D7). · ADR 0346 — D4's *Make exercise…* fills in the band with
  the tempo and the meter (D7).
- **Amended by:** ADR 0369 (2026-12-15, Accepted 2026-12-16) — D1's three questions are answered there: whose
  chords, how holds step and what the run screen shows. D3's sheet gains its Chords page; D5's *the click
  goes off only while the drone or the drums play* counts the chords too; D7's *the chords stay behind*
  ends. An exercise's drone still follows the drill and never the chords (D4), which 0369 keeps by
  storing its band with the drone's *follow the chords* off. The rest stands.
- **Relates to:** 0077 (an exercise is edited in the library and plays as saved in a routine) · 0057
  (setup edits wait for *Save changes* or Start) · 0325 D7 (the setup payload) · 0353 (the band, its
  sheet and its settings) · 0358 D5 (the drone follows the chords' key) · 0360 and 0361 (the count-in,
  a take, the drums) · 0363 (the playing view) · 0366 (Practice Settings opens a sheet) · 0367 (holds
  go by the drill; chords on an exercise left open) · 0258 (rows that say what they hold) · 0132 (click
  withdrawal, the metronome's alone)
- **Schema:** none. The band goes in the setup payload an exercise already has
  (`Exercise.metronomeSetupPayload`, 0325 D7), in the `band` key a preset already uses (0364 D9).

## Context

The metronome plays a band: a drone, chords on keys or guitar, and drum grooves, each with its own
page in the band sheet and a fader on its Mix page (0353, 0358, 0361, 0362). The 1.7 plan gives an
exercise the same, in a **Backing** section *edited in the library and played as saved in a routine*
(`docs/backlog.md`, 1.7, item 7). ADR 0365 began it with one row, **Click**, and left *Drone, Groove
and Chords on an exercise* to slices of their own.

Most of the machinery is already there:

- **The run screen plays through the metronome's engine.** `ExerciseRunView` owns a
  `StandaloneMetronomeEngine`. Only the metronome's own engine is built with the band's three parts
  (`playsTheBand`); every other host has the click alone, at full level.
- **The exercise has a place to keep it.** The setup payload's `band` key holds a whole band, every
  part's switch, settings and level read field by field (`BandSetup`, 0364 D9). Its comment says
  exercises will use it *once that section plays it*.
- **The parts keep their settings in app settings** (0353 D7), so the metronome opens as it was left.
  An exercise can't share them: a drill must play as saved (0077), and an edit on one must not move
  the other.
- **Many drills have a key.** A scale or arpeggio run marks its root on the board, a triad run its
  key, and a drawn drill its root when it has one (`FretboardDrill.rootPitchClass`). A picking run
  marks none.

## Decision

### D1. Drone and Groove first; Chords in an ADR of their own (Tomisin's call)

This slice gives an exercise's engine the band, keeps the band on the exercise, and brings **Drone**,
**Groove** and a **Mix** to Backing. **Chords** follow in an ADR of their own, because they raise three
questions the drone and the drums don't:

- **Whose chords.** A progression from My progressions, as on the metronome, or the drill's own chords
  where it has them: a triad run over a progression, a chord drill.
- **How holds step.** A hold steps by the drill (0367). Chords have a length of their own, and a 5-bar
  drill over 4 bars of chords comes round with them only every 20 bars (0367, *Not decided here*).
- **What the run screen shows.** The chord being heard while a drill runs, as *Watch it on the neck*
  shows it, in ADR 0308 D7's colours (1.7 plan, item 7).

The drone holds a key and a groove is a bar long, so neither touches a hold or the board.

### D2. Backing: one row (Tomisin's call, after the phone)

Backing is **one row**, under Practice Settings and drawn as that row is (0366 D1): **Backing**, over a
line naming what plays. The click comes first, as 0365 D8 words it, then the drone and the drums by
what they play: *4/4 · ♫ · Swing light*, *4/4 · Drone A · Rock*. *Click off* leads while the click is
off under the drone or the drums (D5). A part that's off isn't named. The row opens the band sheet on
its Click page (D3), and the line the section had, *In a routine this plays as saved. Change it here.*,
moves into the sheet.

Three shapes were weighed:

- **A row for each part** (*Drone · A · Organ · Root + 5th*, *Groove · Rock*), which I recommended. It
  puts each part one tap from its page, and its rows reading *Off* show what an exercise can have. But
  it adds a row with every part, three with Chords, on the many drills that play none of them.
- **Two rows, Click and Band**, which Tomisin took at acceptance as the compromise, and which was built
  first (As built): Click as it was (0365 D8), opening Time & feel, and Band for everything else,
  opening the band sheet.
- **One Backing row** that opens a sheet, as Practice Settings has done since 0366, with Time & feel
  moved into the band sheet as a page.

On Tomisin's phone, the two rows, with the section's heading and rules, pushed the staircase under
Start training, as Practice Settings' four rows had before 0366 made them one. Tomisin: *"the ramp view
is hidden and I'm thinking its better as one row.."*. One row keeps the staircase on the screen and
stays one row however many parts come, and the click's time and feel stay one tap away, since the
sheet opens on them. Tomisin, with the one row on the phone: *"looks better as one row"*. Backing is
drawn only while the drill is stopped and outside a routine (0365 D2), so no shape of it changes the
screen while a drill runs.

### D3. The band sheet, on an exercise: Backing

The Backing row opens the metronome's band sheet (0353 D5) holding the exercise's click and parts,
titled **Backing** after its row and tinted for Practice as an exercise's Time & feel was (0365 D3). Its
pages are **Mix · Click · Drone · Groove**, the metronome's order, and **Chords** with its slice. It
opens on **Click**, the one part every exercise plays.

- **Mix:** a fader and a power button for the click, the drone and the drums, as on the metronome (D5).
- **Click:** the click's time and feel, the chips 0365 D3 gave an exercise: the beat row on top, then
  the meter, grouping, subdivision, pattern and swing, and no click withdrawal (0132). Not the
  metronome's Click page, which sets the click's sound: an app setting that already has two doors,
  Settings ▸ Sound & feel and the metronome's Click page.
- **Drone:** the metronome's Drone page, with *Follow the drill's key* (D4) in place of *Follow the
  chords' key*.
- **Groove:** the metronome's Groove page. Its line about the click under the drums names this sheet's
  doors: the Mix page's fader, and *Downbeat* on the Click page (0361 D6).

Under the pages' picker, the line the section had: *In a routine this plays as saved. Change it here.*
Full height, as the metronome's (0358 D8). Done closes it.

### D4. The drone follows the drill's key (Tomisin's call)

A drill with a key gives it to the drone: the root a scale or arpeggio run marks, a triad run's key, a
drawn drill's root. The Drone page's **Follow the drill's key** is on by default. While it is on, the
drone's key is read from the drill each time it plays, never stored, so an A minor pentatonic run moved
to C in *Edit shape* takes its drone to C. Turned off, the drone keeps a key of its own.

A drill that marks no root (a picking run, a strum drill, a drawn drill with no root) has no switch:
its drone keeps its own key, starting in A, as the metronome's does (0353 D6).

### D5. The click on an exercise keeps its level and its switch

Today an exercise's click plays at full level, always. With the drums under it, a player wants it
quieter, or gone: 0361 D6 left that to the Mix page's fader and the beat row's *Downbeat*, and an
exercise now has both. The exercise keeps the click's level and its switch with the rest of the band.

One rule keeps an exercise from saving silence: **the click goes off only while the drone or the drums
play.** With nothing else on, its power button is dimmed, and turning the last other part off brings the
click back. A silent run in a routine would look broken, which is why the metronome never opens with
its click off (0353 D7). Mine.

### D6. An exercise's band is its own

- **Apart from the metronome's.** Changing it changes nothing on the metronome, and the metronome's band
  reaches an exercise only by saving one from the metronome (D7). The parts on an exercise's engine
  read the exercise's setup, and write nothing to app settings.
- **Off until it's set.** A new exercise, and every exercise saved before this, has every part off and
  the click on at full, so it plays exactly as it does today.
- **Edits are the setup's**, as the click's are (0365 D3): held until *Save changes* or Start, and lost
  on leaving (0057). *Save changes* shows while they differ from what's stored.
- **Set up stopped.** Start is how to hear it, as with the click (0365, *Not decided here*).

### D7. Saving from the metronome carries the band (Tomisin's call)

*Save as exercise…* and a preset's *Make exercise…* fill in the band with the tempo, the bar, the
subdivision and the swing: the click's switch and level, and the drone's and the drums' switches,
settings and levels, as they stood at the bookmark's tap (0260 D1) or as the preset keeps them (0364
D1). This ends 0364 D6's wait.

**The chords stay behind until their slice.** An exercise can't play them yet, and chords stored now
would sit unseen on the exercise and start playing the day a later build learns them. Its drone keeps
the key it was saved in unless its drill marks one, and then follows that key, as D4 says of every
drill. (This first said a drill saved here had no key to follow, untrue since ADR 0261's template
picker: see As built. Tomisin kept it as built.)

### D8. Where it plays

Wherever the exercise's click plays it as saved (0365 D4): each run, on its own or as a routine's
block. As on the metronome:

- the drone comes in on the bar the count-in counts in to, and the drums play the count-in (0360 D1,
  0361 D3);
- a take through a speaker turns the drone down 10 dB and leaves the drums alone (0360 D2, 0361 D5);
- Pause and Stop fade the drone out and stop the drums (0352 D6, 0361 D3);
- a strum drill whose click plays its pattern plays the band under the pattern (0365 D4);
- there is no click withdrawal (0132).

**Not in the tempo preview** on an exercise's detail sheet (0071 R4), which is a few seconds of click to
hear a tempo by, and **not in a freeform block**, whose click is set on the block and has no Backing.

### D9. While a drill runs

Nothing new on the run screen while it plays. The metronome's band row, which turns a part off on a tap
(0363 D5), is not on a run in this slice.

### D10. How it is kept

- **In the setup payload's `band` key** (0325 D7, 0364 D9), as a preset keeps it. It is left out while
  it is the band a new exercise starts with, so an exercise nobody touches stores nothing new. It is
  written over what's there, so keys this build doesn't know survive.
- **The drone's follow switch** is kept beside its settings, and only when it's off.
- **Read leniently, and held where it's read** (0356 D7, 0364 D9): one field this build can't read falls
  back to its default and takes nothing else with it.
- **It travels with the exercise.** A backup, a shared-practice file and a duplicate carry the payload
  whole (0365 D6).
- **No released build reads it.** The payload came with 1.7 (0325). The last build sent to the App
  Store, 1.6.1 (build 15, `4ad25bd`), has no such field.

### D11. Free

Like the metronome's band (1.7 plan, item 8). The library's limits are unchanged.

### D12. Words

Mine, settled with screenshots.

- The row: **Backing**, with D2's line. VoiceOver reads *Backing*, with the line in words as its value:
  *Time signature 4/4, subdivision Eighths, swing Light, drone in A, Rock groove*.
- The sheet: **Backing** on an exercise, its pages **Mix**, **Click**, **Drone** and **Groove**.
- The Drone page: **Follow the drill's key**, and under Key, *From the drill* while it follows.
- The Mix page, with nothing but the click on: *The click turns off while the drone or the drums play.*

## Slices

1. **Drone and Groove**, this ADR: the parts on an exercise's engine, kept in its setup; the Backing row;
   the sheet with Mix; the drone following the drill; saving from the metronome.
2. **Chords**: an ADR of its own first, for D1's three questions.

## Not decided here

- **Chords on an exercise** (D1). Decided by ADR 0369.
- **Hearing the band from the sheet** before Start.
- **A part's switch while a drill runs**, as the metronome's band row has (D9).
- **The band in a freeform block**, and in the tempo preview (D8).
- **A drone from a chord drill's chords.** A chord drill marks no single root; Chords' slice may give
  it one.

## Consequences

- An exercise's engine is built with the band's parts. Their settings come from the exercise and go
  back to it only on *Save changes* or Start, never to the app settings the metronome's parts keep
  (0353 D7). As on the metronome, a part's sounds load only while it's on.
- The run screen's Backing becomes one row, drawn only while stopped and outside a routine, as before.
  A run and a routine's block look as they do today.
- 0364 D6's and 0365 D5's *the band stays behind* end for everything but the chords.
- The manual's exercise pages describe the Backing row and its sheet. *Save as exercise* says it carries the
  band.

## Alternatives rejected

- **A row for each part**, and **two rows, Click and Band**, which was built first (D2).
- **All three parts at once.** The chords bring their own questions (D1). The drone and the drums are
  worth having without them.
- **An exercise sharing the metronome's band.** An edit on one would move the other, and an exercise
  would no longer play as saved (0077).
- **A drone that never follows the drill.** The player would set the key twice, and a drill moved to
  another key would leave its drone behind.
- **Carrying the metronome's chords before an exercise can play them** (D7).

## As built

Built 2026-12-14 on `pocket-544-exercise-backing`.

- **The engine's host** (`StandaloneMetronomeEngine(band:)`, a `BandHost`) replaces the `playsTheBand`
  flag.
  - `.metronome` owns the drone, the chords and the groove, kept in app settings as before.
  - `.exercise`, the run screen's, owns the drone and the groove. They are built with no
    `UserDefaults`, so they start from their defaults and write nothing to app settings. The click's
    level isn't read from app settings either (D6).
  - `.none`, every other player, has the click alone. That is how the tempo previews and a freeform
    block stay without the band (D8).
- **Put on and read back** (`+ExerciseBand`). `setBand(of:)` runs beside `setClick(of:)` wherever an
  exercise is set up or started. `exerciseBand` is what *Save changes* compares and Start writes. Set up
  stopped, nothing sounds. An exercise's drone builds its loop only once it is on, so opening a drill
  with the drone off costs nothing.
- **D4.**
  - `DroneSettings.followsDrill` is on by default and stored only when off.
  - The key played is worked out each time it plays (`key(drillKey:)`, the drone's `playedKey`) and
    never stored. So moving the drill in *Edit shape* moves the drone without arming *Save changes*.
  - Turning following off keeps the key it was playing, as the metronome's drone does when it stops
    following the chords: nothing jumps, and the grid starts from what was heard.
  - `Exercise.drillKey` is the drill's `rootPitchClass`. Reading it expands the drill, so the run screen
    reads it when the drill is set up or changed, not on every draw.
- **D5, in three places.**
  - The band as kept: `BandSetup.forExercise` turns the click on unless the drone or the drums play.
  - The engine: `setClickMuted` won't mute the click on its own.
  - The parts: a change that turns the last of them off turns the click back on.

  On Mix, the click's power button is dimmed while the click can't go off, and a line under the page's
  first says why.
- **D7.** `forExercise` leaves the chords out: it resets them to the starting chords in the drone's key.
  A band's chords are written only when they differ from those, so an exercise's never reach the store.
  A preset's band still reads back exactly as before, tested with the drone following the chords and
  not.

  **One premise of D7 didn't hold.** Since ADR 0261, *Save as exercise…* and *Make exercise…* run the
  template picker, so a drill saved from the metronome can mark a key: a scale, say. Its drone follows
  that key, as D4 says of every drill. It keeps the key it was saved in only once *Follow the drill's
  key* is turned off. A Basic drill marks no key, so it keeps the saved key. Tomisin kept it as D4 has
  it on 14 December (*"keep D7 as built"*), and D7 now says so.
- **D10's merge is at the payload's top level.** Keys this build doesn't know survive beside `band`,
  but the band itself is written whole, as a preset's is. Every Start writes the setup, so
  `Exercise.setBand` writes nothing when the band is the one it read. A band a later build kept, with
  chords this build doesn't play on an exercise, isn't rewritten by a run that changed nothing. An edit
  here does write the band as this build keeps it, without them.

  **For the Chords ADR:** keep an exercise's chords where a band edit on this build can't reach them,
  or accept that such an edit drops them.
- **The sheet's pages are files of their own**, shared by both hosts: `BandMixPage`, `BandDronePage`
  and `BandGroovePage`, beside `BandChordsPage`. The host picks the pages, the title, the tint and the
  words. The Click page is the click's sound on the metronome. On an exercise it is `TimeAndFeelForm`,
  Time & feel's chips without their sheet, which the metronome's Time & feel sheet now wraps. On an
  exercise:
  - the Drone page's footer says *Comes in on bar 1, after the count-in, and holds under the drill.*
  - the Key section's line says where the key comes from: *From the drill: A. Move it to another key
    in Edit shape and the drone goes with it.*, *This drill doesn't mark a key, so the drone keeps one
    of its own.*, or *The drone keeps a key of its own.*
  - the Groove page says *Plays the count-in with the click, then under the drill.*
  - while the drone follows the drill, the key grid can't be set. The keys it can't be set to fade,
    and the key it plays stays at full strength. Faded with the rest, as first built, the played key
    was the hardest on the page to read. The cells have a button style of their own, because `.plain`
    fades a disabled button's whole label.
- **The row's words** (D2, D12), from `BackingWords.line` and `spoken`: *4/4 · ♫ · Swing light · Drone
  A · Rock*, and *Click off · 4/4 · Drone A* while the click is off. Drums on in a meter no groove is
  written in read *3/4 · Drums rest*, the meter being on the line already. VoiceOver hears *Time
  signature 4/4, subdivision None, drone in A, Rock groove*.
- **Two rows, as first built.** Click, as 0365 had it, opened Time & feel. Band, under it, read *Drone
  A · Rock* or *Drone and drums: off* and opened the sheet on Mix. On the phone the two rows, with the
  section's heading, rules and routine line, put the staircase under Start training. So Backing became
  one row (D2), and Time & feel the sheet's Click page (D3). *Drone and drums: off* went with the Band
  row: the one row names what plays, not what doesn't.
- **Where it plays (D8) needed nothing new.** A run counts in through the engine's automator, whose
  count-in the drone already waits out and the drums already play (0360 D1, 0361 D3). The run screen
  hands the engine a take's duck, as the metronome does (0360 D2).
- **At the largest text sizes**, the shots found two faults older than this, on the sheet the metronome
  and an exercise share:
  - Mix cut its lines short to keep the faders' room.
  - The part names and the Drone page's flats broke over two lines.

  Mix now scrolls at the accessibility sizes, and the names and keys shrink to fit.

  The one row's sheet brought a third, its own: the routine line sits above the page so it doesn't
  scroll away, and at the largest size it took three lines, a sixth of the sheet, on every page. Its
  text stops growing at the first accessibility size.
- **Saving from the metronome.** `MetronomePresetSheet.savedDrillPlan` fills in `NewExercisePlan.band`
  for both doors, and `finalise` writes it. Its new `carryTheMetronome(onto:)` holds everything the
  metronome carries.

## Verification

Built 2026-12-14 on `pocket-544-exercise-backing`, on Xcode 26.5 and the iPhone 17 simulator.

- **Unit tests.** `ExerciseBandTests` (12 tests), `ExerciseBandEngineTests` (9) and one more in
  `ExercisePlanFinaliseTests` cover:
  - the band kept in the payload's `band` key, with nothing stored for the starting band or for a band
    put back to it;
  - no chords on an exercise, and a preset's starting chords left out and read back the same;
  - the follow switch kept only when off, and read as on when it can't be read;
  - an exercise never kept silent;
  - a band write over the click's fields and keys this build doesn't know;
  - a later build's band left as it is by a write that changed nothing;
  - the drone's key: the drill's while it follows it;
  - the Backing row's words;
  - the engine:
    - the band put on as stored;
    - the drill's key followed without being stored, and kept when following is turned off;
    - a drill with no key;
    - the click rule, with the metronome's click still free;
    - the bare engine ignoring the band;
    - nothing written to app settings;
    - no build started while the drone is off;
  - *Save as exercise…* and *Make exercise…* carrying the band without its chords.

  `MetronomeBandTests` checks each host has the parts it plays. A first full `PocketLogic` run had one
  failure: the new later-build test compared the stored band with the edit, not with the edit as an
  exercise keeps it. The test was fixed, and its three classes then ran 32 tests with 0 failures. On the
  final code the full plan ran 5,763 tests with 0 failures.
- **Mutants.** There were 20, and each failed its own test at the assertion it targets.
  - **Unit:** 17, in four batches. No two in a batch were on one data flow or aimed at one assertion.
  - **UI:** 3, one a run.

  Every file was restored and checked byte for byte against a backup taken before the batch.

  One unit mutant sent the click's level to app settings. Through the other engine tests it left the
  simulator's metronome click level at 0.4, and it was removed by hand. The test that looks for that
  write now puts the band's settings back after itself.
- **UI tests, as first built (two rows).** `ExerciseBandUITests` works on A Minor Pentatonic:
  - The Band row opens the sheet on Mix, with no Chords or Click page.
  - With nothing else on, the click's power button is disabled, and the line says why. Turning the
    drone on there enables it.
  - The Drone page follows the drill's key, A, and says so.
  - The row then says *Drone in A*. *Save changes* keeps it, and it is there when the drill is opened
    again.

  It turns the drone back off before it ends. `ExerciseClickUITests` now also checks that a routine's
  block has no Band row. That line wasn't watched failing on its own: the Click row's line before it
  fails first when the section is drawn in a routine (0365's mutant).

  Beside them, before the band-write guard and the key grid's style, the metronome's band-sheet and run
  tests passed, 16 tests in 8 classes: Chords, Groove, Presets, Stage and Beat Row, and Practice's run
  screen. After the guard, `ExerciseBandUITests` and `ExerciseClickUITests` passed, 3 tests. After the
  key style, `ExerciseBandUITests` and `MetronomeChordsUITests` passed, 5 tests.
- **The store.** The simulator's store dates from 2026-11-24 and still holds its seeded library (Z_PK 1
  to 7). The UI tests saved three exercises older than this branch:
  - A Minor Pentatonic, Z_OPT 19 to 21;
  - Alternate Picking, 64 to 66;
  - Spider Walk, 75 to 79, started as a routine's block.

  All three still store no setup payload, and the other four are unchanged.
- **Screenshots** on the iPhone 17, light at the standard size and dark at the largest: the Mix page,
  the Drone page and the run screen's Backing section. They found the two faults at the largest size
  and the played key fading with the rest (As built). All three are fixed and reshot.

  Not yet checked on the SE at the largest size. There a library row is taller than half the screen,
  and the UI tests' scroll helper overshoots it: the row is reached, but swiped past.
- **`swiftlint --strict`** reports nothing, and `check-manual.py` passes. The generic simulator build
  succeeds with no warnings in this slice's files.
- **On Tomisin's iPhone, 14 December, by ear:** a drill with the drone and the drums, on its own and
  as a routine's block, through the count-in; a take through the speaker; Pause and Stop. Everything
  passed but the screen (*"it passes on everything but the ui"*): the two rows hid the staircase, and D2
  became one row. With the one row on the phone: *"looks better as one row"*.
- **One row**, checked again once built:
  - **Unit tests.** `ExerciseBandTests` and `ExerciseClickTests` test the row's words: the click first,
    a part that's off named neither in the line nor aloud, *Click off* first, *Drums rest*.
  - **UI tests.** `ExerciseBandUITests` opens the sheet from the Backing row. It opens on Click, with
    Mix, Drone and Groove beside it, no Chords, and the routine line under the pages. The check that
    the row names no part needs the click's words in the value too, so an empty value can't pass. That
    predicate was run on its own against a value naming each part and an empty one, and failed each.
    `ExerciseClickUITests` sets the click on the Click page, and checks a routine's block has no
    Backing row. Its first run couldn't reach *Light*: under the pages, Swing starts below the rows a
    Form draws, so the test now scrolls until the chip exists. The two unit classes and five UI classes
    (the exercise's band and click; the metronome's beat row, groove and chords) passed, the click
    class on its run after that fix.
  - **Mutants**, 7 in four batches, each caught at the assertion it targets:
    - the line naming the drone while it's off (`ExerciseBandTests:178`), and the spoken value doing so
      (`:179`);
    - the line and the spoken value without *Click off* (`:201`, `:202`);
    - the drums never resting (`:193`, in a batch of its own);
    - the sheet opening on Mix (`ExerciseBandUITests:33`, `ExerciseClickUITests:106`);
    - Backing drawn in a routine (`ExerciseClickUITests:56`).

    Each batch was restored and checked byte for byte, and none of the mutants' text is left.
  - **Screenshots** on the iPhone 17. At the standard size the staircase is whole above Start training,
    under *Backing · 4/4* on Alternate Picking and *4/4 · Drone A* on A Minor Pentatonic. Dark at the
    largest size, the routine line took three lines above the page; capped (As built), it takes two.
    There the band test and the click test passed. The routine test didn't reach its check: Home's
    Practice card, 198 points tall, was swiped past the top (its frame at y −44), the scroll helper's
    overshoot noted for the SE above. At the standard size it passes, and fails under the mutant.
  - **The full `PocketLogic` plan** on the final code ran 5,763 tests with 0 failures.
    `swiftlint --strict` reports nothing, `check-manual.py` passes, and the generic simulator build
    succeeds. Its only warnings are the App Intents metadata step's, none in this slice's files.
- **Still owed:**
  - VoiceOver on the row and the sheet.
  - The SE at the largest text size, which needs a scroll helper that can swipe back.
