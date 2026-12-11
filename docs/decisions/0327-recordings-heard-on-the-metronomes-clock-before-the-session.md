# ADR 0327 — Recordings are heard on the metronome's clock before the session, on a Debug-only screen

- **Status:** Accepted. Built on `pocket-496-sample-audition`, ahead of 1.7's slice 3, as agreed with
  Tomisin on 2026-11-30 ("let's build the audition path"). It is the first piece of slice 5 (grooves),
  built early so the recording session's test batch can be heard in the app. The device pass is done,
  on Tomisin's iPhone the same day (see *Verification*).
- **Date:** 2026-11-30
- **Relates to:** 0325 (the timeline and the off-main scheduler this reuses the shape of) · 0114 (the
  timbre preview's own small engine, the pattern followed here) · 0162 D8 (Settings ▸ Developer, where
  Debug-only tools live) · 0129 (the session lease) · 0070 (nothing here grades playing) · 0115 (the
  tuner's `PitchDetector`, reused for a note's pitch)
- **Amended by:** ADR 0357 (2026-12-11) — the recordings come from five CC0 sample libraries, chosen
  by ear and cut by `scripts/cut-sounds.py`, instead of the recording session; only the four muted
  strums are still to record. `SampleName` reads a second kick, `kick_jazz`. The audition path, its
  measures and the brief's other names stand.
- **Schema:** none. Nothing is stored except copies of the picked files in Caches.

## Context

1.7's grooves and chord loops are built from recordings (`docs/backlog.md`, *1.7: the metronome becomes
a band*, *Recordings*): 50 drum hits and 46 guitar notes, perhaps keys and a drone. The recording brief
asks for a five-file test batch first (`kick_m_1`, `snare_m_1`, `hat_closed_m_1`, `g3_m` and `e4_h`),
heard in the app on a phone before the rest is recorded, so a problem with the mic, the levels, the
trimming or the tuning costs five files and not an afternoon.

Nothing in the app could play a recorded file on the metronome's clock. The click is synthesised
(ADR 0114); `ToneEngine` is a sampler on an engine of its own with no sample-time scheduling. And the
backlog left two questions that only a measurement answers: whether a drum hit converted to AAC still
lands on the beat (the encoder adds about 50 ms of silence at the start of its stream), and how long
held notes ring before they could be trimmed.

On 2026-11-30 Tomisin pointed out that nothing can be recorded before the end of the week. So the tool
has to be built and proven before any recording exists. That turned out to be the better order: a real
recording can't test a measurement, because nobody knows its right answer. A stand-in built to a number
can.

## Decision

### D1. A Debug-only screen: Settings ▸ Developer ▸ *Audition recordings*

Everything this ADR adds is inside `#if DEBUG`, the voice, the loader and the name parser included, so
none of it is in a release build. The screen sits behind the Developer row (ADR 0162 D8), which a
screenshot shoot hides. Slice 5 takes `SampleVoice`, `SampleFileLoader` and `SampleName` out of the
fence when a shipping path first plays a sample.

### D2. Files arrive through Files, and are copied in

The test batch is AirDropped to the phone, where it lands in Files ▸ Downloads (Red Moon claims no
audio document types, so AirDrop can't route a WAV into song import), and *Add recordings…* picks any
number of files (`.fileImporter`, `[.audio]`). Each is copied into `Caches/SampleAudition` and read from
the copy, never in place: a security-scoped file read lazily can fail on a device only, the trap song
import hit. The copies survive a relaunch on the day; *Remove all* clears them, and the system may.

### D3. A sample voice is a pool of player nodes on the click's clock

`SampleVoice` is 16 `AVAudioPlayerNode`s wired straight to the main mixer at mono 44.1 kHz, as
`ClickVoice` is. One node plays its buffers one after another, so a ringing note would hold back the
next hit; a pool lets hits overlap the way a drummer's do.

**A hit is given at a sample on the click node's timeline** and converted, through the engine's node
time, to its pool node's own (`nodeTime(forPlayerTime:)`, then `playerTime(forNodeTime:)`). It lands on
the exact sample its click does, however each node was started. Starting the nodes together would have
been simpler here, but a groove switched on while the click is already running needs the conversion,
so the audition proves the path slice 5 will use.

A hit takes a node whose last hit has ended. When none has, it takes the one that has rung longest and
schedules with `.interrupts`, which cuts that ring: the oldest voice is stolen, as a sampler does.

Not taken:
- **`AVAudioUnitSampler` / `ToneEngine`:** a separate engine with no sample-time scheduling, so a hit
  couldn't be placed on a click's sample.
- **An `AVAudioSourceNode` that mixes hits itself:** it would make a choke (an open hat cut by a closed
  one) and per-hit fades easy, but it is real-time code under Swift 6's checking, for a Debug tool.
  Slice 5 may revisit it if the choke needs it.

### D4. The grid is the metronome's own, on an engine of the audition's own

`AuditionSchedule` wraps the metronome's `MetronomeTimeline` (ADR 0325) on a 4/4 grid. Each tick it
hands out becomes, at the same sample, a click (on beats only, if the click is on) and a recording (if
the rhythm plays one there). Both are read off one event, so a hit can only land away from its click if
the file starts late, which is what is being listened for. A tempo change splices the way the
metronome's does (ADR 0047).

`SampleAuditionPlayer` owns its own `AVAudioEngine`, `ClickVoice` and `SampleVoice`, as the timbre
preview does (ADR 0114), so it can't disturb a session in progress. `AuditionDriver` is
`MetronomeScheduler`'s shape (a 10 ms timer on its own queue filling 100 ms ahead) with the schedule in
place of the bare timeline. The shipped `MetronomeScheduler` is untouched; how grooves join it is
slice 5's decision.

### D5. Nothing is trimmed or nudged

A file plays from its first sample, exactly as `AVAudioFile` decodes it, folded to mono and resampled to
44.1 kHz if it isn't already. The measurements are taken on those same samples. A delay in the file
(silence before the attack) or added by decoding (an AAC stream's priming, a resampler's latency) is
heard against the click and shown in the numbers, rather than hidden by a fix nobody chose.

### D6. What is measured, and when a row says so

The measurements are checks on a file, the way a level meter is. None of them grades playing
(ADR 0070).

| Reading | How | Flagged when |
| --- | --- | --- |
| **Starts** | the first sample within 24 dB of the file's peak (an attack rises in a millisecond or two, so the threshold moves the answer by far less than an ear hears, while staying clear of a quiet room) | after 5 ms: *trim to the attack* |
| **Peak** | dBFS | — |
| **Body** | RMS of the 50 ms from the start, to compare soft, medium and hard takes | — |
| **Clipped** | samples at 0.999 of full scale or more | 3 or more |
| **Lasts / rings** | the file's length; from the start until it last sits within 60 dB of its peak, in 10 ms blocks | — |
| **Tail** | the last 10 ms's peak against the file's | above −40 dB: *ends while still sounding, fade the last 0.1 s* |
| **Pitch** | a file named as a note: `PitchDetector` (ADR 0115) over 8 192 samples from 250 ms in, held to four semitones either side of the name so a harmonic can't read as the octave | beyond ±10 cents, or no clear reading |
| **Format** | read off the file | anything but WAV, 44.1 kHz, 16-bit, mono (the brief's delivery format) |
| **Name** | `SampleName` reads the brief's forms: `kick_m_2`, `hat_closed_s_3`, `bb2_s`, `cs4_h`, `mute_up_1`, and since 2026-12-05 `keys_fs3_h`, `clap_m_1`, `shaker_s_1` | a name the brief doesn't use |

### D7. Levels, takes and rhythms

A beat's level picks the take, in the metronome's own vocabulary: an **accent** plays the hard take
(`h`), a **beat** the medium (`m`), a **ghost** or a tick between beats the soft (`s`). A kit missing a
level plays the nearest it has, as recorded, never turned up or down to stand in for a take that wasn't
sent; a beat prefers the hard take to the soft. Alternate takes of a level take turns, counted per
level, so two medium takes alternate whatever plays between them.

The rhythms, each answering a question about the files:
- **Every beat**, the hard take on 1: does it land on the beat?
- **Beat 1**, the medium take once a bar: how does a held note ring out?
- **2 & 4**, the medium take: a backbeat.
- **Eighths**, medium on the beat and soft between: a hi-hat in time.
- **Hard, medium, soft**, then a rest: the three levels side by side.

The click is 4/4 on beats only, its timbre the player's own, and can be turned off. The tempo runs 40 to
240 BPM in fives, from 90, and changes live. A recording level slider sets the pool's volume against
the click's fixed one. Tapping a file plays it alone, once, without the click.

### D8. A group is a piece in one format

Files group by piece (a drum, a note, a strum's direction) **and** by format, so a WAV and its AAC
conversion are two groups, *Hi-hat, closed (WAV)* and *(M4A)*, each played in time as itself and heard
one after the other. A group lists soft to hard, then by take. Groups follow the brief: the kit in its
order, notes low to high, muted strums, and names the brief doesn't use last, each on its own.

### D9. Stand-ins with known answers

`scripts/make-audition-standins.py` writes twelve files named as the brief names them, each built to a
number, and prints what the screen should read. The AAC and Apple Lossless copies are made with
`afconvert`, the converter a shipped sound would go through, which the unit tests can't run:

| File | Built to read |
| --- | --- |
| `kick_s_1`, `kick_m_1`, `kick_h_1` | starts 0.0 ms; peaks −18, −6, −1 dB |
| `snare_m_1` | starts 50.0 ms late (flagged) |
| `snare_h_1` | clipped (flagged) |
| `hat_closed_m_1.wav` | starts 0.0 ms |
| `hat_closed_m_1.m4a` | AAC by `afconvert`: within 5 ms if decoding drops the 2 112 priming frames, about 48 ms if not |
| `hat_closed_m_1.caf` | Apple Lossless: starts 0.0 ms |
| `g3_m` | 196.0 Hz, 0 cents |
| `e4_h` | +15 cents, and ends while still sounding (both flagged) |
| `crash_m_1` | 48 kHz, 24-bit, stereo (flagged), still starting at 0.0 ms once converted |
| `Kick M 2` | not a name the brief uses (flagged) |

## Not decided here

- **How the test batch fits the session.** Since settled outside this ADR: on 2026-11-30 Tomisin chose to
  make it the first half hour of the session, with Tomisin there to check it on a phone. The batch's snare
  became `snare_h_1`, because the gain is set for the loudest hits. Both are proposed in the recording brief.
- **The format the sounds ship in** (lossless for drums, AAC for held notes: the backlog's proposal).
  This screen measures what a format does; it doesn't choose.
- **Trimming**, of lead silence or of long rings. Measured here, not done.
- **The choke** (an open hat cut off by a closed one), per-hit gain, and whether a missing level should
  be turned down to stand in. Slice 5's, with the voice it settles on.
- **How grooves join the shipped scheduler.**

## Consequences

- The test batch can be checked on the day: AirDrop, add, play in time, read the numbers.
- The two open sound questions get a measurement, not only an ear.
- Slice 5 starts with a voice whose timing is proven, a decoder and the brief's names.
- A release build carries none of it.
- A sixteenth node is a hard cap: a dense pattern of long rings at a slow tempo has its oldest rings
  cut. Fine for an audition; slice 5 sizes the pool against its grooves.

## Verification

On the iPhone 17 simulator (iOS 26.5), 2026-11-30.

**Unit tests**, 48 in seven classes, all pure or rendered offline:
- `SampleVoiceRenderTests`: an `AVAudioEngine` in offline manual rendering, the pool's nodes started
  1 000 frames after the click's. A hit handed over one eighth note after a click sounds exactly
  11 025 samples after the click's own first sample.
- `SampleFileLoaderTests`: real files written in each format. A 16-bit WAV loads sample for sample
  with its 50 ms of lead silence kept. A 3-second 48 kHz, 24-bit stereo WAV comes through whole and
  still starts on its first sample. An AAC `.m4a` starts within 5 ms once decoded. Apple Lossless
  decodes to the samples written.
- `SampleAnalysisTests`, `SampleNameTests`, `SampleKitTests` (with `AuditionReadoutTests`) and
  `AuditionScheduleTests`: every threshold in D6 against a signal built to it, all fourteen of the
  brief's guitar notes, the layer and take choice, the grouping, and every rhythm's hits at their
  click's sample.

**Mutants.** Six deliberate breaks, each made, run against its class and restored (checked byte for
byte against a pristine copy). Each was caught by the test meant to catch it:
- skipping the node-time conversion: the hit lands 1 000 samples late, the pool's later start;
- the tick counter never advancing: 2 & 4 plays nothing;
- one take counter shared by every level: the medium takes stop alternating;
- an onset at any non-zero sample: a quiet room's hiss reads as the attack;
- a stereo fold that sums instead of averaging: a 0.5 peak reads 1.06;
- a beat preferring the soft take to the hard: the fallback test fails.

Three of the first attempts didn't compile, because the Debug build treats warnings as errors and
each left a variable unused. They were rewritten so they built, and only then counted.

**The screen, end to end.** The twelve stand-ins (D9) were copied into the app's store on the
simulator and the screen opened from Settings ▸ Developer by a throwaway UI test, not committed, which
also played a group in time (the button turned to *Stop*) and a file once. Every reading matched what
its file was built to:
- `kick_s/m/h_1`: starts 0.0 ms, peaks −18.0, −6.0 and −1.0 dB.
- `snare_m_1`: *Starts 50.0 ms after the beat*. `snare_h_1`: *Clipped: 331 samples at full scale*.
- `g3_m`: 196.0 Hz, +0.0 cents. `e4_h`: 332.5 Hz, +15.0 cents, with both its flags.
- `crash_m_1`: its three format flags, starting 0.0 ms and lasting 2.50 s once converted. Its peak
  reads −2.7 dB, not the −6 it was written at, because resampling full-band noise brings out the peaks
  that fall between samples. A file in the brief's format is not resampled.
- `Kick M 2`: *Not a name the brief uses*.
- **`hat_closed_m_1.m4a`, converted by `afconvert` with 2 112 priming frames recorded in the file,
  starts at 0.0 ms**, the same as its WAV and Apple Lossless copies. Decoded through `AVAudioFile`,
  the encoder's priming does not make a hit late. This answers the backlog's reason for lossless drums.
  Whether AAC softens a hit's attack is for the ear, on the phone.

**The device pass, part one: the readings.** On Tomisin's iPhone 16 Pro (iOS 26.6), 2026-11-30, a
`run-device.sh` build. The twelve stand-ins were AirDropped to the phone, then added from Files ▸
Downloads with *Add recordings…*. All twelve were copied in: `devicectl` listed them in the app's
`Caches/SampleAudition`. Screenshots of the whole screen show every reading the same as on the
simulator, number for number, the list above. That includes **the AAC hat starting at 0.0 ms on the
phone**.

The phone also shows a level difference. The AAC hat peaks at −5.6 dB, where the same hit as WAV and as
Apple Lossless peaks at −6.0, and its body reads −16.6 dB against −16.2. Lossy coding reshapes the wave,
so a hit can decode louder than it went in. A drum delivered right up at full scale could therefore pass
full scale once it is AAC. If the drums ship as AAC, give them a little headroom, or measure each file
here after converting it.

**The device pass, part two: by ear.** Tomisin listened on the same phone, the same evening:
- *Kick ▸ Play in time*: "The kick plays in time".
- *Snare ▸ Play in time*: "the snare plays slightly after the beat but that's identified in the
  audition recordings". That is `snare_m_1`'s 50 ms, heard where the screen flags it.
- *G3 ▸ Play in time* on *Beat 1*: "the g3 rings out, you can't hear it get cut off".
- Going back out of the screen while a group played: "the sound stops".

One change came out of the pass. The screenshots showed the misnamed file's heading lower-cased
(*kick m 2*), because the title was taken from the stem the parser lower-cases. An unknown name's
heading is now the name as written (*Kick M 2*), so it can be matched to the file, while its grouping
still ignores case. `SampleNameTests` and `SampleKitTests` hold both.

**2026-12-05: the second brief's names.** The session recorded the guitar, the keys and some of the
kit, and the drums were left for a second brief, which adds a clap and a shaker for an Afrobeats
groove. The screen read neither the keys' `keys_c2_m` form nor those two pieces, so it would have
flagged every keys file as *Not a name the brief uses*. `SampleName` now reads a keys note as its own
kind, `keys`, so a keys E4 and a guitar E4 stay two groups, and its pitch is checked against its name
the same way. Keys list after the guitar and the muted strums, low to high. The kit order gains `clap`
and `shaker` after the crash. The second brief drops the ride bell and the crash, but the screen keeps
reading them in case the producer's patterns bring them back. `SampleNameTests` and `SampleKitTests`
hold all of it.
