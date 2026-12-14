# ADR 0368 — An exercise plays the band: Drone and Groove join Backing, Chords follow

- **Status:** Accepted 2026-12-14 (*"Let's make it 2 rows as a compromise but I agree with the other
  3"*). Tomisin asked for it that day (*"okay lets get started on exercise backing"*), the next slice of
  the 1.7 plan's item 7 once ADR 0367 merged, and made four calls. The order (D1), the drone following
  the drill (D4) and saving from the metronome (D7) went as recommended. For the rows (D2), Tomisin
  chose two, Click and Band, as a compromise between the row for each part I recommended and one row.
  The rest is mine, to settle with screenshots.
- **Date:** 2026-12-14
- **Amends:** ADR 0365 — D2's open question, what Backing becomes when a second row joins it, is
  answered: it stays open, with a second row, Band (D2); and D5's *the band still stays behind* ends
  for the click's mix, the drone and the drums (D7). · ADR 0364 — D6's wait ends: *Save as exercise…*
  and *Make exercise…* carry the band, the chords excepted until their slice (D7). · ADR 0260 — D1's
  pin at the tap takes the band too (D7). · ADR 0346 — D4's *Make exercise…* fills in the band with
  the tempo and the meter (D7).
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

### D2. Backing: two rows, Click and Band (Tomisin's call)

Backing stays open, as 0365 D2 drew it, with two rows:

- **Click**, as it is (0365 D8): *4/4 · ♫ · Swing light*. It still opens Time & feel (0365 D3).
- **Band**, for everything else that plays. Its line names what plays, by what it plays: *Drone A ·
  Rock*, *Drone A*, *Rock*. With nothing on it says *Drone and drums: off*, so the row says what it
  holds before any of it plays. It opens the band sheet (D3).

Under the rows, as now: *In a routine this plays as saved. Change it here.*

Two other shapes were weighed:

- **A row for each part** (*Drone · A · Organ · Root + 5th*, *Groove · Rock*), which I recommended. It
  puts each part one tap from its page, and its rows reading *Off* show what an exercise can have. But
  it adds a row with every part, three with Chords, on the many drills that play none of them.
- **One Backing row** that opens a sheet, as Practice Settings has done since 0366. The click already
  has a sheet of its own, Time & feel, so one row would have meant moving Time & feel into the band
  sheet as a page.

Tomisin took two rows as the compromise: Backing stays two rows high however many parts come, and the
click keeps its own sheet. Backing is drawn only while the drill is stopped and outside a routine (0365
D2), so no shape of it changes the screen while a drill runs.

### D3. The band sheet, on an exercise

The Band row opens **The band**, the metronome's band sheet (0353 D5) holding the exercise's parts,
tinted for Practice as Time & feel is on an exercise (0365 D3). Its pages are **Mix · Drone · Groove**,
and **Chords** with its slice. It opens on Mix, which shows every part's switch and level at once.

- **Mix:** a fader and a power button for the click, the drone and the drums, as on the metronome (D5).
- **Drone:** the metronome's Drone page, with *Follow the drill's key* (D4) in place of *Follow the
  chords' key*.
- **Groove:** the metronome's Groove page. Its line about the click under the drums names this screen's
  doors: the Mix page's fader, and *Downbeat* in the Click row's Time & feel (0361 D6).
- **No Click page.** The Click row opens Time & feel, and the click's sound is an app setting that
  already has two doors: Settings ▸ Sound & feel, and the metronome's Click page.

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
would sit unseen on the exercise and start playing the day a later build learns them. An exercise saved
from the metronome has no drill to follow, so its drone keeps the key it was saved in.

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

- The rows: **Click** and **Band**, with D2's lines. VoiceOver reads a row's name, with its line as its
  value.
- The sheet: **The band**, its pages **Mix**, **Drone** and **Groove**.
- The Drone page: **Follow the drill's key**, and under Key, *From the drill* while it follows.
- The Mix page, with nothing but the click on: *The click turns off while the drone or the drums play.*

## Slices

1. **Drone and Groove**, this ADR: the parts on an exercise's engine, kept in its setup; the Band row;
   the sheet with Mix; the drone following the drill; saving from the metronome.
2. **Chords**: an ADR of its own first, for D1's three questions.

## Not decided here

- **Chords on an exercise** (D1).
- **Hearing the band from the sheet** before Start.
- **A part's switch while a drill runs**, as the metronome's band row has (D9).
- **The band in a freeform block**, and in the tempo preview (D8).
- **A drone from a chord drill's chords.** A chord drill marks no single root; Chords' slice may give
  it one.

## Consequences

- An exercise's engine is built with the band's parts. Their settings come from the exercise and go
  back to it only on *Save changes* or Start, never to the app settings the metronome's parts keep
  (0353 D7). As on the metronome, a part's sounds load only while it's on.
- The run screen grows one row, Band, drawn only while stopped and outside a routine, as Backing is. A
  run and a routine's block look as they do today.
- 0364 D6's and 0365 D5's *the band stays behind* end for everything but the chords.
- The manual's exercise pages gain the Band row and its sheet. *Save as exercise* says it carries the
  band.

## Alternatives rejected

- **A row for each part**, and **one Backing row that opens a sheet** (D2).
- **All three parts at once.** The chords bring their own questions (D1). The drone and the drums are
  worth having without them.
- **An exercise sharing the metronome's band.** An edit on one would move the other, and an exercise
  would no longer play as saved (0077).
- **A drone that never follows the drill.** The player would set the key twice, and a drill moved to
  another key would leave its drone behind.
- **Carrying the metronome's chords before an exercise can play them** (D7).

## Verification

To be filled in when it's built.
