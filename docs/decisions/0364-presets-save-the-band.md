# ADR 0364 — Presets save the band: every part, the swing, and the click's switch

- **Status:** Accepted 2026-12-13 (*"happy with the adr, build it"*), and built on
  `pocket-540-presets-save-the-band`. Tomisin made the six calls below the same day, each as
  recommended (*"agree with all of them, write the adr"*), and left the smaller ones marked as mine
  (D7, D8, and a preset with no band in D4) to be settled with screenshots. It is slice 3 of ADR 0353,
  agreed on 2026-12-09 when the redesign was chosen: *a metronome preset saves all the band settings,
  not only the tempo and the bar*.
- **Date:** 2026-12-13
- **Amended by:** ADR 0389 (2026-12-24, Proposed) — D9: a groove this build doesn't know keeps its name and rests, rather
  than reading as its default. The rest of D9 stands.
- **Amends:** ADR 0346 — D1: a preset keeps the band, the subdivision and the swing as well as the
  tempo and the bar, which settles D1's open question about the subdivision. D3: loading puts all of
  it on the metronome, not only the tempo and the meter; a running ramp still stops. D4: *Update*
  counts and names the band too. D5: the footer under the saves says what a preset keeps. D2 and D6
  stand. · ADR 0353 — this is its slice 3. D7's *a preset saves the whole band* is built, and the
  click's switch goes in a preset too (D2 here), while D7's rule that a visit always opens clicking
  stands.
- **Amended by:** ADR 0415 (2026-12-26) — Consequences: presets don't stay free. Saving, updating or sending one is part of the
  plan; loading one isn't, and the band stays free on the metronome.
- **Amended by:** ADR 0365 (2026-12-13) — D6: *Save as exercise…* and *Make exercise…* now carry the
  subdivision and the swing with the tempo and the bar, since an exercise's click plays them. The band
  still stays behind, as D6 says, until an exercise has rows of its own for it.
- **Amended by:** ADR 0368 (2026-12-14) — D6's wait ends: *Save as exercise…* and *Make exercise…*
  carry the band to an exercise, which now plays it, the chords excepted until their own slice. The
  other decisions stand.
- **Relates to:** 0325 (the setup payload a preset's bar is already kept in, built to take the band,
  D9) · 0326 (subdivision and swing, in Time & feel) · 0358 (the chords' bars, the metronome's own) ·
  0361 (the grooves, and the click under them) · 0362 (keys or guitar) · 0363 (the band row's switches,
  and the bookmark on the playing view) · 0356 (stored values held to the editors' ranges where they
  are read) · 0260 (what is kept is what stood at the bookmark's tap) · 0132 (click withdrawal, not
  kept) · 0043 and 0048 (the ramp, not kept)
- **Schema:** none. The band goes into the setup payload a preset already has
  (`MetronomePreset.metronomeSetupPayload`, 0325 D7) as optional fields. No new column, no migration,
  and a backup already carries the payload whole.

## Context

ADR 0346 made a preset a name, a tempo and a bar: the meter, its beat row and its grouping. Loading
one sets those and nothing else. Since then the metronome has become a band: a drone (0353), chords on
keys (0358), grooves (0361) and the guitar (0362), each with a switch and a level, kept as app
settings so the metronome opens as it was left. A preset that keeps only the tempo and the bar leaves
the slowest part to set, a song's bars of chords, its key, its groove and its mix, to be set again by
hand every time.

On 2026-12-09, choosing the redesign, Tomisin agreed that a preset saves every band setting (0353
D7, and `docs/backlog.md`, 1.7 item 14). On 2026-12-13 the calls that agreement left open were put,
each with a recommendation, and Tomisin took all six.

Two findings made it smaller than it might have been:

- **The payload was built for it.** A preset already keeps its beat row and grouping in the one
  optional payload an exercise uses (0325 D7). That decision left room for this: later slices add
  their fields there, each optional, and a write keeps every key it doesn't know. The type's own
  comment names them: swing, the drone, a groove and chords.
- **No one has a preset yet.** Presets merged on 2026-12-08, after the last build sent to the App
  Store (1.6.1, build 15), so every preset in existence was made on a test build. 1.7 is the first
  release with presets, and in it they save the band from the start.

## Decision

### D1. A preset keeps the whole band

Every part's switch, its settings and its level, as the Mix page and the part's own page set them:

- **The drone:** on or off, its key, sound, voice and register, and whether it follows the chords'
  key.
- **The chords:** on or off, every bar (empty bars included), the key, keys or guitar, and each one's
  rhythm (the guitar keeps its own, 0362 D2).
- **The groove:** on or off, and which groove.
- **The mix:** every part's level, the click's included.

**Not kept:**

- **The click's sound.** It is the player's click everywhere in the app, and Settings sets it too.
- **Click withdrawal** (0132). It is a way of practising, not part of a song.
- **The ramp.** 0346 D1 left it out and it stays out.

### D2. And the click's switch

A preset keeps whether the click is on, so *a groove with no click* can be saved as one, and it will
be among the first things saved. 0353 D7's rule stands: the click's switch isn't kept between visits,
so the metronome always opens clicking, whatever was loaded last. Loading a preset is done on purpose,
its row says *no click* (D8), and on stage the band row shows the click off (0363 D5).

### D3. The subdivision and the swing too

0346 D1 left the subdivision out: *whether it should be is not decided here*. Both it and the swing
are now part of a preset, because the band plays to them. The chords' off-beats swing with Time & feel
(0358 D2), and Rock's *ands* swing when the click is in Eighths with a swing (0361 D2). A jazz preset
kept without them would play straight. The beat row and grouping are kept as before.

### D4. Loading puts all of it on

Loading a preset sets the tempo, the bar, the subdivision, the swing and the whole band, each part as
the preset has it.

- **Each change lands as the same change made by hand does** (0325 D3): the tempo, a level and the
  swing at once, and a meter, a subdivision, a part coming in or new chords at the next downbeat. The
  chords start from their first bar, as *Start from* does (0358 D7). So a preset loads while the click
  plays, as one does now: the bookmark is on the playing view too (0363).
- **A running ramp stops**, and the automator stays armed, as 0346 D3 has it.
- **A preset with no band in it**, one saved on a test build before this, loads as the click alone:
  the click on, every other part off, and their settings, levels and bars left as they are. It holds
  no subdivision or swing either, and loads with none and straight, as a missing beat row loads as the
  meter's own. Mine, flagged on 2026-12-13.

### D5. Loading asks before it throws chords away

Up to 64 bars typed by hand are worth a question; the tempo and the bar never were. Loading asks first
when it would replace chords that are kept nowhere else: the bars on the metronome differ from the
preset's, no preset holds them, and they are neither empty nor the starting I–V–vi–IV in their key.
Whether Chords is on makes no difference, since the bars are replaced either way.

The question: *Replace your chords?*, then *The bars on the metronome aren't in a preset.*, with
**Replace** and **Cancel**. The words are settled with screenshots.

### D6. Make exercise… copies the tempo and the bar, as before

An exercise can't play the band until the Exercises' Backing section (`docs/backlog.md`, 1.7 item
7). Until then *Make exercise…* and *Save as exercise…* copy the tempo and the bar alone (0346 D4,
0260 D1). That slice decides how the band reaches a drill.

### D7. Update says what it would change

*Update* still appears when the screen differs from the loaded preset (0346 D4), and now the band, the
subdivision and the swing count. It names each change in a word or two: the tempo and the bar as now;
the subdivision by its name, or *swing*; each part whose settings or switch changed, by name, in the
Mix page's order (click, drone, chords, groove); and *mix* for a level alone. For example: *Update:
90 → 98 BPM, drone, chords*. A preset with no band (D4) reads as the click alone, so with a part on,
*Update* offers to write the band in. Mine, settled with screenshots.

### D8. The list says what each preset plays

The line under a preset's name, *88 BPM · 7/8*, goes on to name the parts that play, in the Mix page's
order, the groove by its name, and *no click* when the click is off: *96 BPM · 4/4 · drone · chords ·
Rock*. The naming box of *Save as a preset* shows the same line for what is about to be kept, and the
footer under the saves says *A preset keeps the tempo, the bar and the band.* Mine, settled with
screenshots.

### D9. How it is kept

- **In the payload a preset already has** (0325 D7): the subdivision and the swing beside the beat
  row, and the band as one value. A backup carries the payload whole, so `PracticeArchive` doesn't
  change, and a backup restored on a build from before this keeps the band when that build writes the
  payload.
- **Each field read on its own.** One that's missing or unreadable falls back to its default and takes
  nothing else with it, as the band's app settings already do. A missing key never fails the whole
  band.
- **Held where it is read** (0356 D7): bars to the 64 a loop can have, levels to 0–1, keys to the
  twelve, and a sound, voice, rhythm or groove this build doesn't know read as its default. A restored
  backup and anything already in a store are held alike.
- **A preset saved by this build always holds its band**, so *no band* means only a preset from
  before this (D4).
- **The save keeps what stood at the bookmark's tap** (0260): the band is taken with the tempo and the
  bar when the sheet opens.

## Not decided here

- **The Exercises' Backing section:** how the band reaches a drill, and whether *Make exercise…* then
  carries it (D6).
- **Presets in a shared-practice file.** They still don't travel in one (0346 D6).
- **Two chords in a bar** (0358 D4). When beat lengths come, a preset keeps them as it keeps the bars.

## Consequences

- Loading a preset changes more than layout A shows. The tiles show each part, but A has no click
  tile: the click's switch is on the Mix page and, while playing, in the band row. The row's line (D8)
  says what will play before it is loaded.
- `MetronomePresetChange` grows from the tempo and the bar to everything a preset keeps. It stays pure,
  and its words are unit-tested.
- **Every writer of a setup payload reads it first and changes only its own fields.** A writer that
  built a fresh setup and wrote it over the stored one would now drop the band, because this build owns
  its keys. *Update* is tested for it.
- The manual's Presets paragraph says what a preset keeps, and its figure joins the metronome reshoot
  (`docs/backlog.md`, *The manual*).
- Nothing about the plan changes: presets stay free (0346 D6), and so does the band (1.7 rule 8).

## Verification

Built 2026-12-13 on `pocket-540-presets-save-the-band`, against the plan written before it. Every
class named ran, counted against its source.

- **Pure logic, unit-tested.** `BandSetupTests` (9): a band read back whole; a part missing, or not an
  object, read as its default; a field that can't be read losing only itself; levels held to 0–1 and
  keys to the twelve; a loop held to 64 bars, and one with no bars read as the starting ones; a drone
  that follows the chords read in their key; the click alone (D4); and a part's change told from a
  level's (D7). `MetronomeSetupTests` (+4): the subdivision, the swing and the band read back; none and
  straight store nothing; a feel or a band in another shape loses only itself; and an exercise's meter
  write keeps them, the writer that knows only the beat row. `ClickFeelTests` (+2): a preset's feel
  lands whole, and a row with every beat off lands as saved. `ChordLoopTests` (+4): D5's rule in each
  of its cases, the same bars in any key and any spelling. `MetronomePresetTests` (+9): save and load
  equal; a payload with no band; a swing its subdivision can't play read as straight; *Update* with no
  band to give keeping the preset's; the row's line (D8); *Update*'s words (D7); a preset with no band
  offering the parts that play; and the archive carrying the band.
- **The engine** (`MetronomePresetLoadTests`, 4): a preset loaded reads back as itself, with nothing
  for *Update* to offer; one with no band loads as the click alone and leaves the bars, each part's
  settings and the levels; a drone that follows the chords holds their key whatever the band says; and
  a running ramp stops and stays armed, its floor the preset's tempo. These load while stopped. Loading
  while playing is the UI test's, below. Building it turned up one rule to keep in the engine rather
  than trust to the payload: `apply` puts a following drone on the chords' key itself, as
  `joinBandKey` does, so the engine's own rule holds for any band it's given.
- **Mutants:** 14, in two batches: the model, then the engine with the bandless *Update*'s selector
  kept apart from the comparison it feeds. Each failed at the assertion aimed at it, with no build
  failure, and every file was restored byte for byte. Not mutated: the order of the chords and the
  drone in `apply`, which the follow rule above makes equivalent.
- **Full unit suite:** 5,671 tests, 0 failures: #521's 5,639 and the 32 above.
- **UI tests:** the nine classes that open the metronome, 21 tests, 0 failures (iPhone 17, iOS 26.5).
  `MetronomePresetUITests.testAPresetKeepsTheBand` saves with the drone and the drums on, finds both
  named in the list's line, switches them off and finds *Update: drone, groove*, then loads the preset
  while the click plays and finds both on again in the band row.
  `MetronomeChordsUITests.testLoadingAPresetAsksBeforeReplacingBarsKeptNowhereElse` saves the starting
  bars, changes one, and finds the question on loading: Cancel keeps the bars, Replace puts the
  preset's back.
- **Screenshots,** each looked at: iPhone 17, iOS 26.5, light and dark (the two new tests pass in
  both), and light at the largest accessibility text size. The list's line names what plays (*90 BPM ·
  4/4 · drone · Jazz*), as the naming box does; the footer reads *A preset keeps the tempo, the bar and
  the band.*; *Update: drone, groove* sits under the preset's chip; the question reads as D5 has it;
  and a preset loaded while the click plays has its parts on again in the band row. At the largest
  size everything wraps and nothing is cut: the row's line takes three lines and *Update: 90 → 91 BPM,
  drone* three, the question stacks its buttons, and the naming box scrolls to keep its field above
  the keyboard, as it did before its line grew. Seen there and not this slice's: the preset's chip and
  Start are cut short (*Shot 95…*, *St…*). The committed UI tests switch the parts on from their tiles,
  which at that size sit in a row the band's lazy grid hasn't drawn, so these shots came from a
  throwaway test, not committed, that set the band by launch arguments.
- **On Tomisin's iPhone, 2026-12-13, by ear: passed.** A preset saved with the band, everything changed,
  and the preset loaded back while playing. The same pass found ADR 0363's tempo cut short with no card,
  fixed alongside this (0363's Verification has it).

## Alternatives considered

- **Presets for the band alone, beside the tempo-and-bar ones.** Two lists to keep in step for one
  song. Tomisin's 2026-12-09 call was one preset for all of it.
- **A preset with no band leaves the band as it is.** What a preset sounded like would then depend on
  what was loaded before it. With no presets shipped, loading it as the click alone costs no one
  anything.
- **A new column for the band.** The payload was made for it (0325 D7), and a column needs a migration
  the payload doesn't.
- **No question before chords are replaced.** The bars are the one thing a load can throw away that
  takes minutes to type back.
