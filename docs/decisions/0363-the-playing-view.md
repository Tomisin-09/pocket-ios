# ADR 0363 — The playing view: the chord you hear, the beat, and the band's switches

- **Status:** Accepted 2026-12-13 (*"happy with the adr, build it"*), and built on
  `pocket-539-playing-view`. Tomisin made the seven calls below the same day, each as recommended
  (*"agree with all of them, redraw the frames"*), and was happy with the frames drawn from them
  (*"happy with the frames, write the ADR"*): the row *Playing, agreed 2026-12-13* on the canvas
  *Metronome redesign, from scratch* (https://claude.ai/artifact/RCLQCsue3EruuwCY4TpvVu), whose four
  frames are *Playing · chords on*, *Playing · Chords off, a ramp running*, *Playing · a 36-bar loop
  with breaks* and *Paused · back to A*. They replace the 2026-12-09 frame *A + C · Playing a 12-bar
  blues*.
- **Date:** 2026-12-13
- **Amends:** ADR 0353 — this is its slice 2. The band row is each part's power button, not a mute
  (D5 here); its open question, the playing view without chords, is settled (D3); and its layout A
  now shows while paused as well as stopped (D1). · ADR 0358 — D8's *while playing, the screen is
  unchanged* ends: the playing view shows the chord card (D2 here). · ADR 0361 — its open question,
  the drums in the playing view, is settled: the Groove is a switch in the band row, with no lanes
  (D5 here).
- **Amended by:** ADR 0382 (2026-12-23) — on an iPad only (its D4): one screen, stopped and playing alike. The
  chord card is up whenever Chords is on, Start and Pause move nothing, and the band's tiles stand in place of
  D5's row of switches. On a phone all of this stands.
- **Relates to:** 0326 (the beat row, still its editor while playing) · 0287 (the take arm, still
  offered only while stopped) · 0325 (the heard position the card reads, D8) · 0362 (the guitar, and
  the look-ahead the card must not show) · 0360 (the chords and the drone wait out a count-in) · 0043
  and 0048 (the ramp and its count-in) · 0132 (click withdrawal's word under the tempo) · 0346
  (presets, on the toolbar in both layouts)
- **Schema:** none.

## Context

ADR 0353 split the metronome in two: layout A while stopped, and C while playing, a stage view where
the music leads. C waited for chords, because it is built around the chord card, and ADR 0358 brought
chords ahead of it for that reason. Chords (0358), grooves (0361) and the guitar (0362) are now in the
app, and while the click plays the screen is still A: the beat row, the tempo, the tape and the
tiles, with Pause and Stop.

The first frame of C, drawn on 2026-12-09, comes before what was built since: one chord a bar (0358
D4), empty bars, loops of up to 64 bars (0358 D1), the guitar, the ramp moved into a sheet of its own
(0353 D4) and the sheets at full height (0358 D8). On 2026-12-13 Tomisin made the calls it left
open, and the frames were drawn again from them.

## Decision

### D1. Playing is the stage view; stopped and paused are A

- **Start**, from the screen or the Ramp sheet, opens the stage view.
- **Pause goes back to A**, with Resume and Stop beside TAP. Pausing is how a player reaches the
  setup: Time & feel, the tempo tape, the tiles. **Resume** brings the stage view back. The title says
  *Paused* under it.
- **Stop** returns to A, as today.
- Resume begins a new play, as the engine does today: the chords come in again from bar 1.
- The toolbar is the same in both: back, the title and Presets (0346).

### D2. The chord card

With Chords on, the card leads the screen.

- **Now** is the chord of the bar being heard, large. A name too long for the room beside Next
  shrinks to fit rather than being cut short: Cmaj7 takes 56 pt where A7 takes 72.
- **Next** is the next chord that differs from this one, with the beats until it: *Next · in 8* at the
  start of D7's two bars in the blues. A held chord is counted through, so the number is the time to
  the change. A loop that never changes chord shows Next with no count.
- **The strip** shows the line of four bars being played, as a lead sheet sets them out, one chord a
  bar. The bar being heard is outlined and fills beat by beat, and the bars before it in the line are
  filled. The strip turns to the next line on that line's first downbeat.
- **The line** is named under the strip: *Line 2 of 3*, with a dot for each line up to eight lines.
  Past eight lines (a loop of more than 32 bars) the words stand alone. A loop of four bars or fewer
  has no line.
- **An empty bar is a dash**, in the strip, as Now, and as Next, which counts down to it like any
  chord. VoiceOver says *no chord*.
- **The title line** says the loop's bar while the chords play: *Bar 5 of 12 · 4/4*.
- **Before the chords come in**, Now is a dash and Next counts down to bar 1's chord. That is while a
  ramp counts in, which the chords wait out (0360 D1); after Chords is turned on mid-play, when they
  come in at the next downbeat from bar 1; and while their notes load.
- **VoiceOver** reads the card as one element: *Chord now D7, next A7 in 8 beats, line 2 of 3*.
- The strip is the one thing that moves while playing (`docs/backlog.md`, *1.7*, rule 6).

### D3. With Chords off, no card

There is one playing view. With Chords off it has no card, and the beat row and the tempo grow into
its place, as the frames draw them: the beats in 80 pt cells rather than 64, the tempo at 88 pt rather
than 72. The title line counts bars from the start of the play: *Bar 7 · 4/4*.

Turning Chords on brings the card in, and turning it off takes it away. Nothing at the bottom of the
screen moves when it does (D5).

The alternative was to stay on A while Chords is off, which makes two playing screens, one for each
setting. Tomisin chose one (2026-12-13).

### D4. The beat row stays its editor

While playing the beat row is larger, and it is still ADR 0326's editor: a tap changes a beat, and
VoiceOver adjusts one. The tempo's − and +, typing the tempo and TAP all stay. Time & feel, the tempo
tape, the tiles and a loaded preset's controls are on A only, and Pause reaches them.

### D5. The band row: each part's switch

- **Under the tempo:** *The band*, *Tap to turn on or off*, and *Mix ›*, which opens the band sheet on
  its Mix page (0353 D5), at full height (0358 D8).
- **A button for each part**, in the Mix page's order: Click, Drone, Chords, Groove. Each is that
  part's power button, the same switch as its tile's on A and its button on Mix, so one setting shows
  in three places. An off part's button is dashed, with its name struck through.
- **What is turned off while playing is still off when the click stops.** The click's mute is still
  not kept (0353 D7).
- **A change is heard as it is from the tile or Mix.** Chords turned on come in at the next downbeat,
  from bar 1.
- **The Chords button** shows the keys or the guitar, as its tile does (0362).
- **The Groove is a switch and no more.** Its lanes are not drawn (`docs/backlog.md`, *1.7*, rule 5).
- **The band row and the buttons under it are pinned to the bottom of the screen**, so the card coming
  or going never moves a button out from under a finger.

The alternative was a mute that lasts only for the play. That gives every part two kinds of off, and
a part can be on in its tile but silent on stage. Tomisin chose the switch (2026-12-13).

### D6. The buttons while playing

TAP, Stop and Pause, as today. There is no take arm while playing or paused: a take is armed only while
stopped (ADR 0287 D2). A rolling take's red dot and timer sit above the buttons, as now.

### D7. The ramp says what it does next

While a ramp runs, the line under the tempo says what it does next. This was the ramp panel's job
before 0353 D4 moved the panel into a sheet.

- **While it counts in:** *Counting in · 3*, counting down to its first bar. The title line says
  *Counting in · 4/4*, then counts bars from that first bar.
- **Then the next step:** *+2 in 3 bars, to 120*. By time it reads *+2 in 12 sec, to 120*; with no
  limit, *+2 in 3 bars*.
- **Once it has climbed:** *Reached 120*, and the click plays on at it.
- **The words read the ramp's own counter**, the one that steps the tempo, so the words and the step
  agree.
- **A tempo warning, or click withdrawal's word (0132 §7a), still comes first**, as each comes ahead of
  *BPM · Andante* today.

### D8. The card shows the chord you hear

The engine plans the chords ahead of the sound. It plans 100 ms ahead with the phone awake, and up to
768 ms with it asleep and for 3 s after it wakes (0358 D7, 0362 D8). A card that read the plan would
change chord early, by up to three quarters of a second as the phone wakes. So the card reads the bar
being heard:

- **The chords' schedule notes each downbeat it plays:** the frame the downbeat falls on, and its bar
  in the loop.
- **The screen reads the last downbeat at or before the heard position.** That position is the render
  head less the output latency, the same reading that lights the beat row's dot (0325).
- **The latency is the output's as it is now.** It is read at Start, again on Resume, and on every
  change of output: headphones in or out, a car, a take's category. Read only at Start, headphones put
  in mid-play left the card and the dot ahead of the sound, and a resume on the speaker after they came
  out left them behind, until the next Start. The phone pass found this (Verification).
- **The beats until the change** come from the heard beat and the bar's length in beats, so a meter
  changed mid-loop counts in its own beats.
- **The card is a view of its own**, so its updates redraw only the card, as `BeatIndicator` does for
  the dots.

This is pure logic, unit-tested through the cases that move the loop: the first downbeat, the loop
going round, an edit heard from the next downbeat, *Start from* beginning again at bar 1, Chords off
and on, a pause and a resume, a count-in, a meter change, a tempo splice. One more test pins that the
card follows the heard position and not the plan, with 768 ms planned ahead.

### D9. Fit and contrast

- **The card's names shrink to fit** and are never cut short. On a small phone or at a large text
  size, the stage view scrolls above the pinned band row and buttons, as A's controls scroll above its
  buttons.
- **The card is the metronome's own colour, with light words on it.** Its words pass 4.5 : 1 in every
  theme and appearance. This is the check the backlog owes the band's colours (*Contrast*, under *Owed
  when it's built*).

## Not decided here

- **Two chords in a bar**, on the card and in the strip. They come with beat lengths (0358 D4 and its
  *Not decided here*).
- **The Groove in a meter it has no groove for.** On A its tile says *None in 3/4 yet*; on stage its
  button only shows on or off.
- **Presets save the band**, 0353's slice 3. Decided in ADR 0364 (2026-12-13).

## Consequences

- The scheduler keeps a short list of the downbeats the chords have played, a few seconds' worth, and
  the engine publishes the heard bar of the loop, only when it changes.
- The metronome screen gains a second layout. A is unchanged, and the stage view goes in files of its
  own beside A's, as the transport and the band did.
- The band row's buttons are named for their parts and carry a switch's role, as the tiles' power
  buttons do. So a UI test finds `app.switches["Drone"]` in both layouts. Tests that touch the tiles,
  the tape or Time & feel while the click plays must pause first.
- The manual's metronome page gains the playing view, and its figures are reshot after this slice
  (`docs/backlog.md`, *The manual*).

## Verification

**Built 2026-12-13 on `pocket-539-playing-view`, on the simulator, and checked on the phone the same
day (the last two items).**

- **The heard bar (D8).** `HeardChordBarTests` drive a real `MetronomeTimeline` and `ChordSchedule`,
  filled every 10 ms as the scheduler fills them, through the cases D8 names: the first downbeat and
  the loop going round, an edit heard from the next downbeat, *Start from*, Chords off and on, a
  resume, a count-in, a meter change and a tempo splice. The test D8 asks for by name fills 768 ms
  ahead and finds the card still in the bar being heard. Another reads the render head less a
  Bluetooth headset's 250 ms of latency through `MetronomeScheduler.Hearing`, which the build took out
  from under the scheduler's lock so that it could be tested; and one pins that the 16 downbeats kept
  still hold the bar heard, at the fastest bars and the longest look-ahead.
- **The words (D2, D3, D7).** `ChordCardTests`: Next and its count through held chords, empty bars, a
  loop of one chord and the loop going round; the strip filling; the line and its dots at 4, 5, 32,
  33 and 36 bars; the card before the chords come in. `MetronomeStageTests`: the title's bar from the
  play's start and from a count-in's end, the loop's bar, *Reached* kept until the tempo moves, and
  the ramp's words, up and down, by bars, by time and with no limit.
- **Contrast (D9).** `BrandColorContrastTests.testTheChordCardsWordsMeetAA` holds the names on the
  card, on a bar and on a bar played, and the labels, to 4.5 : 1 in all eight moons, light and dark.
  The frames' washes failed it (3.46 : 1 light, 4.32 dark), so the strip's are 10 % and 12 %; and white
  on the plum in dark mode is 3.83 : 1, so the card there is the plum's circle wash.
- **Twelve mutants, each caught by the assertion aimed at it,** in two batches with no two on one data
  flow: the card reading the last downbeat noted rather than the one heard; the render head read
  without the latency; four downbeats kept; `Heard.bar` without its segment's first bar; a held chord
  not counted through; dots past eight lines; the bar heard filling a beat late; no new bar 1 after a
  count-in; *Reached* forgotten at once; the ramp's count rounded down; the frames' washes; the plum
  card in dark mode.
- **The suites.** PocketLogic 5,639 tests, none failing, on the final code, with the phone pass's fix
  below. The run before that fix had 5,637 and one failure, `SampleVoiceRenderTests`' known flake (a
  hit heard early, in a click-and-sample render this slice doesn't touch): run alone five times it
  failed once, the same way. The nine UI classes that open the metronome (19 tests, `MetronomeStageUITests` among them) pass
  on iOS 26.5, and `MetronomeStageUITests` passes in dark mode and on iOS 18.5 (iPhone 16e) too, and
  again after the two fixes below. Lint `--strict` clean; `check-manual.py` passes, with the manual's
  *metronome/playing* figure listed as not yet shot.
- **Seen, not only built.** Screenshots in Blood Moon of the stage with chords and without, paused,
  and with a ramp counting in and climbing, light and dark, on iOS 26.5 and 18.5, and on an iPhone SE
  at the third and fifth accessibility text sizes. Every count on them agrees with the frame it is in
  (*Next · in 10* on beat 3 of the blues' bar 2; *Counting in · 2* under the tempo beside *Next · in 2*
  on the card). They found two defects, now fixed. At the third size the band row cut *Chords* and
  *Groove* to *Cho…* and *Gro…*: the switches' names now shrink instead. At the fifth, Next's label grew
  so wide that Now was cut to half a letter: the card now stops growing past the third size. The
  stage's own UI tests run at the default size, as CI does; on the SE at those sizes they can't reach
  A's tiles (a tile below the fold isn't drawn, and a swipe from the screen's middle lands on the
  tempo tape), so those shots came from a throwaway test that turns Chords on from the band row.
- **Not settled here.** Not built with CI's Xcode 16.4. In dark mode the beats not sounding are drawn
  at 30 %, as the frames drew them, which is faint on black (about 1.3 : 1): Tomisin's call. At the
  fifth size on the SE the stage scrolls, as D9 says it will, and its first screen shows the beat row
  half under the band row; scrolled, the row is whole. At that size **Pause** reads *P…*, as it did
  while playing before this slice.
- **On Tomisin's iPhone, 2026-12-13, by eye and ear: passed.** At 60, with a chord a bar, the card
  changes on the downbeat the chord is heard. Locked for a few bars and unlocked, it shows the chord
  being heard at once. Through Bluetooth headphones connected before Start, it keeps to what they play.
- **The phone pass found the latency read only at Start.** Headphones connected mid-play left the card
  and the dot ahead of the sound until the next Start. Taken out, they paused the click (0323 D4), and a
  resume on the speaker left both behind. Fixed as D8 now says: `readOutputDelay()` runs at Start, on
  Resume, and from `AudioInterruptionObserver`'s new `onRouteChange` on every route change. Two tests in
  `InterruptionPausesTheTransportTests` plant a latency no session gives and find it replaced, after a
  route change and on Resume. Two mutants, one taking out each new read, each failed its own test.
  Rechecked on the phone the same day: passed. With headphones connected mid-play, the card and the dot
  moved onto the sound at once; with them taken out and the click resumed on the speaker, both kept to
  it.
- **Seen on the phone later the same day: with Chords off, a three-digit tempo read *1…*.** The 88-pt
  digits take 163 pt, and their box was 160. It is 176 now. The three tempos' sizes and boxes are one
  type, `TempoReadout`, and `MetronomeTempoEntryTests.testEveryTempoBoxHoldsTheWidestTempo` measures each
  box against its font, as the field does: it failed on 160, and on no other box. Rechecked on the
  phone the same day: passed.
