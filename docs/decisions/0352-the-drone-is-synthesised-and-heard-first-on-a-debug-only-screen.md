# ADR 0352 — The drone is synthesised, and heard first on a Debug-only screen

- **Status:** Accepted, 2026-12-09. Built on `pocket-525-drone-audition` that day, as step 1 of the
  metronome screen redesign. Tomisin agreed to go the synthesis route ("I'm gonna go the synthesise
  route with the drone") and to start here ("Let's start step 1"). The first pass on the phone liked
  the sound and found the drone breaking up with the screen off; D5 was rebuilt for it. The second
  pass found it steady with the screen off, and a change slow to come in after the phone had slept,
  fixed in D5's margin; the third pass heard the fix (see *On the phone*). Tomisin then chose to ship
  every sound, voicing and register, starting on Organ, Root + 5th, Middle (D9). **The audition
  screen was never merged on its own:** having heard it, Tomisin chose to carry the drone straight
  into the metronome redesign ("we don't need to open a pr and merge the drone audition debug to
  main"). The synth, schedule and renderer moved to `pocket-526-metronome-redesign`, and the screen
  goes once the metronome plays the drone. What it taught is in `docs/audio-gotchas.md`.
- **Date:** 2026-12-09
- **Relates to:** 0327 (the recordings audition, whose shape this reuses) · 0325
  (the timeline and the off-main look-ahead) · 0114 (an engine of its own, so a session can't be
  disturbed) · 0162 D8 (Settings ▸ Developer) · 0129 (the session lease) · 0047 (the tempo splice) ·
  0140 §5 (the click's headroom, which the drone's ceiling is derived from the same way) · 0077 §5
  (the `AccompanimentStyle.drone` slot this will one day fill)
- **Schema:** none. Nothing is stored.

## Context

1.7 adds a band to the metronome: a drone, drum grooves and chord loops (`docs/backlog.md`, *1.7: the
metronome becomes a band*). The plan has always been that the drone is synthesised first, and replaced
by a recording only if the synth sounds cheap. Grooves and chords wait for the producer's files; the
drone doesn't.

On 2026-12-09 Tomisin chose a redesign of the metronome screen (the canvas *Metronome redesign*,
https://claude.ai/artifact/RCLQCsue3EruuwCY4TpvVu): layout A when stopped, C when playing, the band
set up in one sheet with a Mix page. Since the drone and the Mix page need no recordings, they can be
built while the files are outstanding. One thing could still sink the drone, and no screen design
answers it: whether a synthesised drone sounds good enough on a phone. So the sound is heard first, on
a Debug-only screen, before any shipping screen is built around it, as ADR 0327 did for recordings.

Agreed rules this has to follow, from the 1.7 plan: the drone comes in on bar 1 after the count-in;
a key change waits for the downbeat; it plays on when the click withdraws; it's turned down while
recording a take; it's free. The last three belong to the metronome screen and aren't built here.

**Decided the same day, for the screen's ADR, not this one:** a metronome preset saves every band
setting, not only the tempo and the bar. That widens ADR 0346, and the screen's ADR records it.

## Decision

### D1. A Debug-only screen: Settings ▸ Developer ▸ *Hear the drone*

Everything this ADR adds is inside `#if DEBUG`: the synth, the schedule, the voice, the player and the
screen. None of it is in a release build. The screen's ADR takes `DroneSynth`, `DroneSchedule` and
`DroneVoice` out of the fence when the metronome first plays a drone.

The screen has Play and Stop, the drone's switch and level, the sound, the voicing, the register, the
twelve keys, the click's switch, a count-in and the tempo. Below them, readings (D8).

### D2. A drone is a loop made of whole cycles

`DroneSynth` builds one loop of about six seconds. The loop repeats with no seam and no crossfade,
because every sound in it makes a whole number of cycles in one loop: every harmonic of every tone,
every detuned copy and the breath. Each is counted in cycles per loop, not in hertz. Its phase at frame
`n` is `cycles × n mod frames`, which is a whole number, exact in a `Double`. So the frame after the
last is exactly the first.

- **The fifth is an exact 3:2.** The root makes an even number of cycles a loop, so the fifth's `3/2`
  of them is whole. A pure fifth never beats against its root. A tempered one (seven equal semitones)
  would waver: at A2 its second harmonic and the root's third, 329.6 and 330 Hz, beat about every
  2.7 s, which a sustained drone makes easy to hear.
- **The root is in tune.** A whole number of cycles in a whole number of frames can't land on every
  pitch, so the loop's length is chosen per key, from 4 410 lengths either side of six seconds, as the
  one that comes nearest. Every key in both registers is within a hundredth of a cent of equal
  temperament at A = 440.

Not taken:
- **A short loop with a crossfaded seam:** the repeat can be heard, and a crossfade between two
  points of a sustained tone dips in level.
- **A tempered fifth:** see above.
- **A recording:** the 1.7 plan keeps it for if the synth sounds cheap. That is what this screen
  is for finding out.

### D3. Three sounds to choose between

Each is additive synthesis: a recipe of harmonics, read from a one-cycle wavetable of 8 192 points.

| Sound | Recipe | Moves? |
| --- | --- | --- |
| **Organ** | flute stops: harmonics 1, 2, 3, 4, 6 and 8 at 1, 0.6, 0.35, 0.25, 0.1 and 0.08 | no |
| **Reed** | a shruti box: every harmonic, the odd ones stronger (even at 0.55), falling as 1/k^0.85, through a gentle low-pass at 2.2 kHz | a breath: ±10 % level, twice a loop |
| **Pad** | a soft synth pad: a sawtooth (1/k) through a low-pass at 1 kHz, in three copies at −8, 0 and +8 cents | the copies shimmer; a breath of ±5 %, once a loop |

No harmonic is written at or above 10 kHz (or 45 % of the sample rate), so nothing folds back.

**Voicings**, each adding to the one before: *Root*; *Root + 5th* (the fifth at 0.7); *+ Octave*
(the octave above the root at 0.55).

**Registers:** *Low* puts the root between C2 and B2 (the guitar's low E is E2), *Middle* between C3
and B3. This is offered because a phone's speaker barely plays a low fundamental, so the ear has to
find the pitch in the harmonics. Whether Low works on the speaker is a question only the phone can
answer.

### D4. One loudness for every loop, under the click's headroom

Every loop is brought to an RMS of 0.065 (about −24 dBFS), so changing sound, voicing or key doesn't
change the level, and the three sounds are compared fairly. Its peak may not pass what the loudest
click leaves below full scale: `1 − ClickTimbre.loudestPeakAmplitude`, 0.3 today. That way a
full-level drone and an accented click landing on the same sample still don't clip. The ceiling is
derived, not written as a number, so retuning a click can't eat the headroom without anyone noticing.

The target is set by the worst case. The pad's copies line up now and then, so its peak stands well
above its RMS. Across all 216 loops (three sounds, three voicings, twelve keys, two registers) the
highest peak against RMS is the pad's F2 with the octave, at 4.42. At 0.065 that peaks at 0.29, so no
loop is ever held down by the ceiling.

Equal RMS isn't equal loudness to the ear: the pad's energy sits lower than the reed's, where a phone
speaker is weakest. The drone level slider is there for that.

### D5. Rendered as the phone asks for it, on the click's clock

The drone is rendered on the audio thread, slice by slice, as the hardware pulls it, so it can't run
out of audio however large the phone makes its slices or however late a timer fires. Only the click is
still queued ahead.

`DroneVoice` is one `AVAudioSourceNode` on the main mixer (mono, 44.1 kHz, like the click's node). Its
render block asks `DroneRenderer` for each slice. The renderer reads the drone's **layers**: up to four
loops sounding at once, each with its fades fixed to the sample on the click's timeline. It turns the
node's own render time into the click's by an offset the driver reads off the click node once it has
rendered (its player time less its node time), so a layer lands on the click's samples whenever each
node started.

`DroneSchedule` wraps the metronome's own `MetronomeTimeline` (4/4, one tick a beat). It decides; it
doesn't render. Each fill gives the clicks inside the look-ahead, and a downbeat among them may bring in
a waiting drone. `DroneDriver` has `MetronomeScheduler`'s shape and constants (a 10 ms timer on its own
queue, filling 100 ms ahead) and, through `DroneFeed`, hands the audio thread the layers whenever they
change.

**Real-time rules.** The render path allocates nothing, frees nothing and never waits. It *tries* the
lock the driver hands over under, and if the driver holds it, renders this slice from its own copy of
the last state it took. That copy reaches the loops through raw pointers, so the driver keeps every
loop it has handed over until the audio thread has taken a later state. Under the same lock, the audio
thread hands back how far it has rendered and the largest slice it was asked for.

**Nothing changes where the audio thread has been.** Every change is given that **reach**: what has
been rendered, plus a margin of the latest slice (at least 512 frames) and 256 more, because one more
slice may be rendered from the old state if the lock was busy. The latest slice, not the play's
largest: asleep, the phone renders 85 ms at a time, and a margin that kept that size after it woke was
wider than the click's look-ahead leaves, so no downbeat could take a change (the second pass). A fade starts no earlier than the end of
the margin. A downbeat inside it can't take a change, which waits for the next downbeat. A layer is let
go only once its fade has been rendered.

**Why it changed.** It was first built the other way: rendered a look-ahead at a time, like the click,
and queued on an `AVAudioPlayerNode` (a node can't take back one queued buffer, so a looping buffer
could only change by being cut). On the simulator that never ran short. On the iPhone, with the screen
off and the sound on the speaker, it broke up: 356 gaps in a few minutes, and once the render head
707 ms past the end of what had been queued. With headphones in it didn't. Why isn't settled. The
second build measured, with the screen off, render slices of 85 ms (4 096 frames at the phone's
48 kHz, as Apple's QA1606 describes) and a longest wait between fills of 36 ms, and neither comes to
707 ms. A queued drone is only as steady as whatever feeds it; a rendered one doesn't need feeding to
keep sounding.

`DroneAuditionPlayer` owns its own engine, `ClickVoice` and `DroneVoice`, as the recordings audition
does, so it can't disturb a session in progress. Its engine stops with the drone, since a source node
renders for as long as its engine runs.

Not taken:
- **Queued a look-ahead at a time** (the first build): see *Why it changed*.
- **A looping buffer on a player node:** it can change key, fade or stop only by being cut, and
  cutting a sustained tone clicks.
- **Two nodes, faded with their volume:** a node's volume changes once per render slice, so a fade
  steps (zipper noise) and isn't on the sample.
- **A longer look-ahead for a queued drone:** a shortfall of 707 ms would need a look-ahead longer
  than that, and every change would wait as long.
- **A margin of the play's largest slice:** see *Nothing changes where the audio thread has been*.

### D6. When it sounds

| Event | What is heard |
| --- | --- |
| **Play** | with *Count in* on, a bar of click, then the drone swells in on bar 1 over 0.4 s (a raised cosine); off, it swells in on the first beat |
| **A new sound, voicing or key** | it crosses over at the next downbeat whose click isn't yet queued and which the audio thread can't have reached (D5), over 0.3 s, sine in and cosine out, so the loudness holds. Asked twice before then, only the last comes in |
| **Drone off** | it fades out over 0.12 s from the end of the reach (D5): a slice and a little past what has been rendered |
| **Drone on** | it swells in at the next downbeat |
| **Stop** | the clicks stop, the drone fades over 0.12 s, and the nodes stop 0.3 s later |
| **A tempo change** | spliced as the metronome's is (ADR 0047); later downbeats move with it |

A loop begins on the downbeat it came in on. The 0.3 s change and the 0.4 s swell are first guesses,
to be judged by ear.

### D7. The click is measured

The drone can't run dry now (D5), but the click is still queued 100 ms ahead, as the shipping
metronome's is, and a locked phone's slices are nearly that long. So the screen measures the click, to
learn whether the shipping metronome has the same problem with the screen off:

- **Render slice, largest:** the most audio the phone asked for at once, this play.
- **Fill timer, longest wait:** the longest gap between two fills, which are asked for every 10 ms.
- **Late clicks:** clicks queued only after the phone had already rendered past their sample, and by
  how much at worst. Such a click is heard late or not at all. "Rendered" is read off the drone, which
  the mixer may have pulled a slice ahead of the click or behind it, so it is good to about a slice.
- **I/O buffer:** the audio session's buffer duration now, and the largest seen this play.
- **Drone ahead of click:** how far the drone has rendered past the click's render head, at least and
  most. On the simulator it reads −12 to 12 ms, on the phone −85 to 21 ms: the mixer pulls each node in
  chunks of its own, so the two are read up to a slice apart either way. Clocks that disagreed would
  drift further apart the longer it plays.

A late fill no longer matters to the drone, so the first build's gap counter and *spare look-ahead*
are gone.

### D8. Readings

The root as played (its note, spelled the way its key is, B♭2 not A♯2; its frequency; and its cents from
equal temperament), the loop's length, and how long it took to build. The build happens off the main
thread whenever a setting changes. A build that finishes after a later one is dropped.

### D9. Every sound, voicing and register ships, for the player to choose

After the phone passes Tomisin chose all of them (2026-12-09): "I like the options provided as well
as the voicing and register... could we integrate all these options in?" The metronome's drone offers
the three sounds, the three voicings and both registers, as this screen does: eighteen tones, in each
of the twelve keys.

They cost the app nothing to carry. No loop is stored or downloaded: one is built when it's chosen
(31 to 77 ms in a Debug build, *Speed* below), and about 1 MB is held while it plays, two during a
crossover. All 216 have been checked against the click's headroom (D4). A fourth sound would be a new
recipe and a pass on the phone, not a file. What limits how many sounds there are is the screen and the ear: three fit side by
side as one choice, and each has to sound different from the others.

For the screen's ADR: the drone's page has Sound, Voicing and Register beside its key, and a preset
saves all three, since the redesign has a preset keep every band setting.

**It starts on Organ, Root + 5th, Middle** (Tomisin, 2026-12-09: "Go with Organ, Root + 5th,
Middle"). The organ is the sound Tomisin liked best. A fifth is neither major nor minor, so it sits
under either. A phone's speaker barely plays a low fundamental, so Middle is the safer first register.

Not taken:
- **The organ alone.** Tomisin liked it best, but the reed and the pad could appeal to other players,
  and keeping them costs nothing.

## Not decided here

- **The fades' lengths** (D6), if the ear says otherwise.
- **The drone following the chords' key** (agreed in the redesign; needs chords), **the Mix page's
  faders**, **turning the band down for a take**, and **the drone in an exercise's backing**. These
  belong to the screen's ADR and later ones.
- **Whether the click's 100 ms look-ahead is enough with the screen off** (D7). The second pass says
  so far that it is: slices of 85 ms, no late clicks, and the click steady by ear. The late-click
  reading is good only to about a slice, so a longer play, and the shipping metronome locked mid-run,
  would settle it. While the phone renders 85 ms at a time, a downbeat is usually inside the reach when
  its click is queued, so a drone asked for while asleep waits until it wakes; a sleeping phone can't
  be tapped, so only a count-in running into the lock meets this.

## Consequences

- The drone's sound can be judged on a phone, under the real click, before a screen is built around it.
- The drone path the metronome will use (the loop, the schedule, the renderer on the click's clock) is
  built and tested, so the screen's ADR starts from a proven drone, and from a measurement of the click
  with the screen off.
- The renderer is real-time code: it has to stay free of allocation, locking and retaining, which the
  compiler doesn't check. `DroneRenderer`'s comment says what it may do.
- A release build carries none of it until the metronome takes the drone.
- A loop is about 1 MB of samples; a crossover holds two.
- What the audition taught, for any later sound that has to keep time on the phone, is a checklist in
  `docs/audio-gotchas.md`, which `AGENTS.md` points to.

## Verification

On the iPhone 17 simulator (iOS 26.5), 2026-12-09, unless it says the phone.

**Unit tests, 34 in three classes.**
- `DroneSynthTests` (14): pitches at A = 440; every key in both registers within 0.01 cent on an even
  number of cycles; the tuner's `PitchDetector` reading A2 and E2 within 2 cents; every sound and
  voicing joining with no seam, frame for frame, and a full-length pad loop too; the fifth's energy all
  in its own bin of the loop, with less than 1/10 000 of it either side; the octave above; detuning by
  whole cycles; no harmonic at 10 kHz; each sound, and the worst case (pad, F2, + Octave), at the target
  RMS under the ceiling; the ceiling plus the loudest click making full scale; a reading of −0.004
  cents showing +0.00; the key-first spelling.
- `DroneScheduleTests` (17), run the way the phone runs it: the real `DroneFeed` and `DroneRenderer`,
  the audio thread rendering its slices ahead of a fill every 10 ms. Entry on bar 1 after a count-in
  and on the first beat without; the swell's shape; the loop starting on the downbeat; a downbeat the
  audio thread may have reached waiting a bar; once in, no break over three bars; **no break through
  0.8 s without a fill** (one way the first build could run dry); **no break through 4 096-frame slices**, with the late
  clicks counted (none in 10 ms slices) and the drone a slice ahead of the click; a change crossing at
  the next downbeat at equal power; **a change after the phone has slept (4 096-frame slices, then
  441) coming in at the next downbeat**; only the last of two changes coming in; a change asked once the
  downbeat is queued waiting a bar; a change landing on the accent after a tempo change; off fading
  from the end of the reach and on returning at the next downbeat; stop ending the clicks and fading
  the drone, and not finishing (its layer kept) until the fade has been rendered; every loop kept until
  the audio thread has moved past the state that holds it.
- `DroneVoiceRenderTests` (3): an `AVAudioEngine` in offline manual rendering, the engine running
  1 000 frames before the click's node starts. A rising line, handed to the renderer on the click's
  timeline an eighth note (11 025 frames) after a click, plays exactly that far after the click's own
  first sample, every frame at one gain, with nothing before or after. The mixer pans a mono source by
  1/√2 on that graph, click and drone alike, so the line is compared by its ratio. At 48 kHz, through
  the mixer's converter, the drone playing the click's own sound comes out 12 009 frames after the
  click, not 12 000: the drone's node is converted with 9 samples (0.2 ms) more latency. It is 12 009
  early in a play and 3 s in alike, so the two clocks don't drift, and 0.2 ms can't be heard under a
  0.4 s swell. And with no clock yet, the renderer writes silence. The test's click is queued before
  its node starts: queued while the node ran, offline, it was now and then picked up a render late
  (up to 700 frames, in 31 runs of 40 one evening and none the runs before), which failed the test
  though the drone hadn't moved. Queued first, the three tests passed 40 runs in 40.

**Speed.** The first synth, written as plain Swift loops, took about 1.2 s to build a loop in a Debug
build, too slow for a key tap to be heard at the next downbeat. Vectorised with Accelerate (the phase
still in whole numbers, so the seam stays exact), a loop builds in 31 to 77 ms. The peak-to-RMS figures
of all 216 loops came out the same to two decimals before and after, so the rewrite didn't change the
sound.

**Mutants.** Deliberate breaks, each made alone, run against its class and restored (checked against a
pristine copy by hash). Each was caught by the test meant to catch it. On the synth (the first build,
whose synth is unchanged):
- a root allowed an odd number of cycles: the tuning test. The fifth test first missed it, because it
  worked out the fifth's bin with the same integer division the synth does; it now also asserts that
  the fifth's cycles are exactly 3/2 of the root's, and catches it too;
- the peak ceiling ignored: the spike no longer stops at the ceiling.

On the rendered drone:
- off fading from what has been rendered, not the end of the reach: the off test;
- a downbeat taken whatever the reach: the reach test;
- a layer let go once its fade is merely scheduled past the reach, not rendered: the stop test;
- the loops of the state the audio thread renders from let go too: the keep test;
- a click counted late only behind the render head, not behind what has been rendered: the
  locked-slices test;
- the offset 20 samples out: the 44.1 kHz render test. The 48 kHz test's tolerance passes that one;
  it is there for drift;
- the drone's clock running 8.8% fast, as a node counting at 48 kHz against one at 44.1 kHz would:
  both render tests.

And the sleep test was written against the code the second pass found wanting, the margin from the
play's largest slice, and failed there: after the sleep the old drone played on past the downbeat.

**The screen.** Opened from Settings ▸ Developer by a throwaway UI test, not committed, which played,
changed key to D and the sound to Pad, and stopped. The readings showed *D2, 73.42 Hz, +0.00 cents*
and a loop of 5.97 s built in 43 ms. The screenshots found two defects, both fixed: *Sound* was written
twice (the section's header and the picker's title), and a root a hair flat read *−0.00 cents*. Run
again on the rendered drone: the largest slice 12 ms, the longest timer wait 12 ms, no late clicks, the
drone −12 to 12 ms ahead of the click, a 10 ms I/O buffer. That last reading's footer first said a
value below zero meant the clocks disagreed; it was a slice of jitter, and the footer was corrected.

**On the phone, first pass** (Tomisin, 2026-12-09, the queued drone). The organ is the sound Tomisin
liked best, and the reed and pad could appeal to other players. The registers are good, the voicings
well harmonised, and at full level the drone is loud enough to play against. With the screen off on
the speaker the drone stuttered, as if losing signal, a few times; with headphones it didn't. The
readings: 356 gaps, the least spare look-ahead −707 ms (C3, Middle, 100 BPM, no count-in). That is
what D5 was rebuilt for.

**On the phone, second pass** (Tomisin, 2026-12-09, the rendered drone). With the screen off the drone
no longer broke up, and the click was steady; no lag could be heard. The readings: largest slice 85 ms,
longest wait between fills 36 ms, no late clicks, the drone −85 to 21 ms ahead of the click, an I/O
buffer of 21 ms (unchanged by the lock; the slice grows, not the buffer). Awake, a change of sound,
voicing or register came in at the next downbeat. After the phone had slept, it took minutes: the
margin had kept the asleep slice (D5), and is now the latest slice.

**On the phone, third pass** (Tomisin, 2026-12-09, the latest slice as the margin). A change made
after the phone had slept no longer hung: "I've tried it a couple of times and it seems that issue is
fixed." The readings of a play the phone slept through: largest slice 85 ms, longest wait between
fills 25 ms, no late clicks, the drone −21 to 0 ms ahead of the click, an I/O buffer of 21 ms.
