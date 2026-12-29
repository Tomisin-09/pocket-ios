# ADR 0353 — The metronome becomes a band: a stopped screen, a playing screen, and the band sheet

- **Status:** Accepted 2026-12-09, once Tomisin had tried slice 1 on the phone. Started on
  `pocket-526-metronome-redesign` the same day, as step 2 of the metronome screen redesign, the drone
  having been heard on the phone first (ADR 0352). Tomisin chose
  the layouts on the canvas *Metronome redesign* (https://claude.ai/artifact/RCLQCsue3EruuwCY4TpvVu):
  A when stopped, C when playing ("A + C"). The four open calls below were Tomisin's the same day.
- **Date:** 2026-12-09
- **Amends:** ADR 0043 (the slider under the tempo becomes a tempo tape, D2) · ADR 0213 (the two TAP
  buttons, one of them hidden from VoiceOver, become one, D2)
- **Amended by:** ADR 0358 (2026-12-11) — chords, slice 5, come before the playing view, slice 2, which
  is built around their chord card; and long progressions are settled: a loop of up to 64 bars,
  played whole (0358 D1, D4). After a phone pass the same day, the band sheet (D5) and the Ramp sheet
  (D4) open at full height rather than half, so the screen behind is no longer in reach while one is
  up, and the Ramp's Off is a switch above By Bars / By Time (0358 D8). The rest stands.
  ADR 0360 (2026-12-12) — D6's *a ramp's count-in doesn't hold it back* is reversed: the timeline now
  marks a count-in's beats as it queues them, so the drone waits the count-in out and comes in on the
  bar it counts in to, without coming in a bar late (0360 D1). The rest of D6 stands.
  ADR 0363 (2026-12-13) — slice 2 is decided and drawn again: on stage the band row is each part's
  power button, not a mute (0363 D5); the playing view without chords, left open below, has no card,
  and the beat row grows into its place (0363 D3); and A shows while paused as well as stopped (0363
  D1). The rest stands.
  ADR 0364 (2026-12-13) — slice 3 is decided: a preset keeps the whole band, every part's switch,
  settings and level, the click's switch included, with the subdivision and the swing (0364 D1–D3).
  D7's rule that a visit always opens clicking stands. The rest stands.
  ADR 0382 (2026-12-23) — on an iPad only (its D4): the ramp's settings stand open on the screen, so it has no
  tile (D3) and no sheet (D4), and the click has a tile. The rest stands.
  ADR 0414 (2026-12-26) — D2: a marking's name is left off the ruler where it would run into the next one's, which is
  *Larghetto* at the usual text size. Its mark stays. The rest stands.
  ADR 0423 (2026-12-29) — D5: the click's power button turns off everything but a count-in, which still clicks. The rest stands.
- **Relates to:** 0352 (the drone: its synth, its schedule and its renderer, which this puts in the
  metronome) · 0325 (the timeline, which now reports downbeats as well as clicks, D5) · 0326 (the beat
  row and Time & feel, unchanged) · 0346 (presets, which save the band in slice 3) · 0287 (the take
  arm beside Start) · 0132 (click withdrawal, which the drone plays through) · 0048 (the ramp's count-in)
- **Schema:** none in slice 1; the drone's settings are app settings (D7). Slice 3 adds the band to a
  preset.

## Context

1.7 makes the metronome a band: a drone, drum grooves and chord loops under the click
(`docs/backlog.md`, *1.7: the metronome becomes a band*). Today's screen has no room for them: the
beat row, the meter, the tempo, a slider with a TAP each side, and the whole ramp panel already
fill it. On 2026-12-09 Tomisin picked a redesign: layout A while stopped (the display up, the hands
down), C while playing (a stage view where the music is the hero), and one sheet to set the band up.

The drone needs no recordings and has been heard on the phone (ADR 0352). Grooves and chords wait for
the producer's files. So the screen is built now with the parts that work, and the rest join it.

## Decision

### D1. Stopped: layout A

From the top: the beat row, which stays its own editor (ADR 0326); the Time & feel chip under it;
the tempo, large, with − and + either side of a box sized for three digits, so the buttons never move
(the number stays typable); the tempo tape (D2); **The band**, a grid of tiles (D3); and at the
bottom, in reach of a thumb, **TAP · Start · ●** (the take arm, ADR 0287). Presets stay on the
toolbar's bookmark (ADR 0346).

### D2. A tempo tape and one TAP

The slider and its two TAP buttons go. In their place:

- **A tempo tape**: a ruler of tempos under the number, dragged sideways. Each tempo is the same width,
  so a drag moves the tempo by the same amount anywhere on it, and the Italian markings sit on the
  ruler where they start. The log scale ADR 0043 gave the slider existed because a slider maps 30 to
  300 across one width; a tape scrolls, so it doesn't need one. − and + still step by one; the number
  can still be typed.
- **One TAP, beside Start.** The two existed so either thumb could reach one (ADR 0213 hid the second
  from VoiceOver). Beside Start, one is in reach of the thumb that starts the click.

Tomisin, 2026-12-09: the tape and one TAP, as the design has them.

### D3. The band: tiles for the parts that work

Each part is a tile that says its setting ("Organ · A · Root + 5th", "+2 every 4 bars, to 120") and has
its own power button; the tile opens its setting. The setting takes two lines rather than being cut
short, and breaks at a dot or a comma, never inside a part. **Only parts that work have a tile:** Ramp and Drone now,
Groove and Chords when their slices land. No tile does nothing, and none says *coming soon*
(Tomisin, 2026-12-09).

### D4. The ramp is a tile with its own sheet

Today's ramp panel (ADR 0043, 0048) moves into a sheet of its own, opened from the Ramp tile. The
tile's power button arms it; the tile says what it will do. The ramp changes the tempo, not the band,
so it isn't a page of the band sheet. (Tomisin, 2026-12-09.) The sheet's title names it, so the
panel's own *AUTOMATOR* heading goes, and **Start ramp** is pinned to the sheet's bottom edge, where a
half-height sheet still shows it.

### D5. The band sheet: half height, and the screen stays live

One sheet sets up the band, with a page per part: **Mix · Click · Drone** now, **Groove** and
**Chords** later. It opens at half height and doesn't dim the screen, so the beat row and the tempo
stay in reach above it and the click plays on while the drone is changed (Tomisin, 2026-12-09). At half
height it covers TAP and Start: Done, or a swipe down, brings them back. (The first draft of this ADR
said Start stayed in reach. It doesn't, and the screenshots showed it.)

- **Mix:** a fader and a power button for each part. The phone's volume sets the whole band.
- **Click:** its sound (the same setting as Settings ▸ Sound & feel, a second door to it). Accents,
  subdivision and swing stay in Time & feel: they change the bar, not the sound.
- **Drone:** on or off, its key, its sound, its voice (*Root*, *Root + 5th*, *+ Octave*) and its
  register (ADR 0352 D9). It keeps its own key until chords exist; then a switch, on by default, makes
  it follow the chords' key.

### D6. The drone plays in the metronome

ADR 0352's drone moves out of its Debug fence into the metronome's own engine:

- **It follows the metronome's downbeats**, whatever the meter, through a meter change, a tempo change
  and a ramp. The timeline reports each downbeat it passes, sounding or not, so a downbeat turned off
  in the beat row, or dropped by click withdrawal, still carries the drone (ADR 0132).
- **It comes in on the first downbeat** of a play, with its swell; a change of key, sound, voice or
  register crosses over at the next downbeat; off fades it out; Pause and Stop fade it out, and the
  engine stops after the fade.
- **A ramp's count-in doesn't hold it back.** *(Reversed by ADR 0360 D1: the drone now waits the
  count-in out.)* The count-in ends when its last beat has been heard,
  after the next downbeat has been queued, so a drone that waited for it would come in a bar late. The
  drone gives the key while the click counts in.
- **It starts on Organ, Root + 5th, Middle, in A, and off.** Turning it on is the player's choice.
  A is the key of the redesign's 12-bar blues.
- **It plays through the lock screen**, rendered as the phone asks for it (ADR 0352 D5).

### D7. Where the settings live

The drone's settings and each part's level are app settings, like the click's sound, so the metronome
opens as it was left. The click's mute is not kept: the metronome always opens clicking, so a muted
click never looks like a broken one. Slice 3 adds them to a preset: a preset saves the whole band (agreed in the
redesign, widening ADR 0346).

### D8. What goes

- The tempo slider and its log scale (`TempoSliderScale`), and the second TAP (D2).
- The ramp panel from the main screen (D4).
- The Debug screen *Hear the drone* (ADR 0352): its synth, schedule and renderer move here, and what it
  taught is in `docs/audio-gotchas.md`.

## Slices

1. **Stopped, the band sheet and the drone.** Layout A (D1–D4), the band sheet with Mix, Click and
   Drone (D5), and the drone in the engine (D6, D7).
2. **Playing: layout C.** The stage view: the beat row large, the tempo, the band as a row that mutes a
   part on tap, and *Mix ›*. It starts when the producer's keys files are in (Tomisin, 2026-12-09), so
   the playing view is drawn with chords to hear. Until then it stays as it is. Decided in ADR 0363
   (2026-12-13).
3. **Presets save the band** (D7). Decided in ADR 0364 (2026-12-13).
4. **Grooves**, and 5. **Chords**, when the producer's files are in. Chords bring the chord card, the
   hero of layout C, and the drone following their key.

## Not decided here

- **The playing view without chords**: what takes the chord card's place (slice 2, which now waits for
  the keys files). Settled by ADR 0363 D3: no card, and the beat row grows into its place.
- **Long progressions** (the redesign proposed no limit on chords and a 64-bar ceiling): chords' slice.

## Consequences

- The metronome's engine gains a second voice and its first real-time render path. The rules of
  `docs/audio-gotchas.md` now apply to the shipping app.
- Stopping takes 0.3 s longer to release the audio session when the drone was sounding, so its fade is
  heard.

## Verification

**Slice 1 (2026-12-09, pocket-526, on the simulator, then on the phone).**

- **The engine.** `DroneScheduleTests` drive a real `MetronomeTimeline` and `DroneFeed` through the
  cases D6 names: the first downbeat, a beat turned off in the row, click withdrawal, 3/4, a meter
  change, a tempo splice, a loop still building when play starts, off at the start, and a stop's fade
  followed by a silent restart. `MetronomeTimelineTests` pin that every downbeat is reported, sounding
  or not. Two mutants were each caught by the tests aimed at them: downbeats reported only when they
  click (by the beat-row and timeline tests), and `begin()` not resetting the renderer (by the
  stop-fade and render-margin tests). The render-margin check's own mutant was run against ADR 0352's
  schedule, before it moved here.
- **The settings.** `DroneSettingsTests`: the defaults (Organ, Root + 5th, Middle, A, off), reading
  back what was saved, an unknown value falling back alone, and the tile's words breaking only at a
  dot (its mutant, plain spaces, was caught). `MetronomeBandTests`: the tape's arithmetic and ends,
  each marking on the tape starting where the readout starts saying it, the Ramp tile's words, only
  the free-play engine having a drone, a muted click keeping its level, and a drone change being
  kept and a new loop built.
- **The suites.** PocketLogic 5,400 tests, 0 failures. The seven UI classes that open the metronome
  (16 tests) pass, with the take, keyboard and shoot walks now opening the Ramp sheet first. Lint
  `--strict` clean; `check-manual.py` passes, and its C9 caught the panel's old `AUTOMATOR` heading in
  the reference before the page was rewritten.
- **Seen, not only built.** Screenshots of the stopped screen, the band sheet's three pages at half
  and full height, the Ramp sheet, both tiles on and the screen playing. They found three defects, now
  fixed: the Ramp tile cut its words at the comma ("+5 every 4 bars, t…"), the drone's broke inside
  "Root + 5th", and the Ramp sheet kept the panel's own heading under its title with **Start ramp**
  below the fold at half height. They also showed that the half-height band sheet covers Start, which
  this ADR's first draft of D5 said it didn't.
- **On the phone (2026-12-09).** Tomisin installed the slice on an iPhone 16 Pro (iOS 26.6), tried it
  and was happy with it: the first time the drone was heard in the metronome itself rather than on the
  Debug screen. Tomisin then tried it with the phone locked, and it played on as normal, and with
  Bluetooth disconnecting, and it paused, as expected. All of it was by hand and by ear, with no
  readings taken.
