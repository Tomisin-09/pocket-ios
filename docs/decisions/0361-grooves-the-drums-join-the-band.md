# ADR 0361 — Grooves: the drums join the band, with two stand-ins

- **Status:** Accepted 2026-12-12. Tomisin heard the two grooves rendered from the cut kit and approved
  them as they are (*"I'm happy with the grooves"*). The same day, Tomisin answered the two questions
  the grooves raised: no click setting of their own (D6), and the drums keep their level through a
  take (D5).
  Built on `pocket-537-grooves`, stacked on ADR 0360's branch.
- **Date:** 2026-12-12
- **Amended by:** ADR 0363 (2026-12-13) — its open question, the drums in the playing view, is settled:
  the Groove is a switch in the band row, and its lanes are not drawn (0363 D5). The rest stands.
- **Amended by:** ADR 0389 (2026-12-24, Proposed) — D1: a groove's name is no longer a closed list. D9: what the tile and
  the page say when the groove picked rests. Rock, Jazz and the rest stand.
- **Amended by:** ADR 0390 (2026-12-24, Proposed) — D1: a groove can have sixteenths and be two bars long. D2: a groove can
  have a swing of its own, heard where the click plays none of its notes, and a 12/8 groove plays in 4/4 too. Rock and Jazz
  play note for note as they did, and the rest stands.
- **Amended by:** ADR 0425 (2026-12-29) — D1: the producer's Rock takes over the name, and Jazz is one of nineteen. D7: the
  trims, with three grooves a little under the rest. D8: 66 hits ship. D10: who wrote the grooves is credited too. How they
  play, and when, stands.
- **Amended by:** ADR 0426 (2026-12-29) — D1: a groove can have a fill. D9: the Groove page has a switch for it, off to start.
- **Amended by:** ADR 0430 (2026-12-30) — D9: the page's list, a line under each groove, is tiles by family with the one picked on a
  card over them, its beat drawn and its tempo offered. Picking one turns the drums on, and stopped, plays two bars of it.
- **Relates to:** 0353 (the band: its Groove tile and page join D3 and D5) · 0357 (the CC0 kit and the
  cut it ships from) · 0358 (the keys' renderer and voice, which the drums now share, and Sound credits)
  · 0360 (the count-in and the take, whose *Not decided here* left the drums to this ADR) · 0132 (click
  withdrawal) · 0325 (the timeline the drums are placed on) · 0326 (the beat row and swing)
- **Schema:** none. The groove's settings are app settings, like the chords'.

## Context

1.7 makes the metronome a band (ADR 0353), and grooves are its fifth slice: drum patterns, picked
rather than edited, built from single recorded hits on the metronome's clock (`docs/backlog.md`,
*1.7: the metronome becomes a band*, items 5, 8, 9 and 13). The producer is writing the grooves. Until
they arrive, Tomisin asked for a simple rock groove and a simple jazz groove to stand in, so the drums
can be built and heard now.

The kit is ADR 0357's: every piece from Virtuosity Drums, with Big Rusty's kick for the rock side, cut
into named hits at three strengths. Both stand-ins were rendered from that cut and heard on 2026-12-12
(`comparisons/grooves/` in the sound sources folder, made by `render-grooves.py`): rock at 90 and
120 BPM, jazz at 120 and 160. Each is the beat Tomisin chose by ear on 2026-12-11, without its fills.

## Decisions

### D1 — Two stand-in grooves, Rock and Jazz, stored as data

A groove is a table of hits: the beat, where in the beat, the piece and its strength. Nothing about a
groove is code, so the producer's grooves join, or replace, these as more tables.

- **Rock.** Closed hi-hat on every eighth, medium on the beats and soft on the *ands*; the kick hard on
  1 and medium on 3 and the *and* of 3; the snare hard on 2 and 4. Big Rusty's kick.
- **Jazz.** The ride medium on 1 and 3, hard on 2 and 4, and soft on the triplet skip before 3 and
  before 1; the hi-hat's foot medium on 2 and 4, with a cross-stick on 4; Virtuosity's kick, soft
  (feathered), on every beat.

### D2 — The drums keep to the click's grid

The drums are placed on the beats the timeline passes, as the chords are (ADR 0358 D2), so a tempo
change, a ramp and a meter change reach them. Rock's *ands* land where the click's do: swung when the
click is in Eighths with a swing, straight otherwise. Jazz's skip is written as a triplet and played
as written, so it swings the same at every setting.

**4/4 only, for now.** In any other meter the drums rest, the Groove page says there are none for it
yet, and the tile says so too. Back in 4/4, they come in again at the next downbeat. (The backlog's
order stands: 12/8, 6/8 and 3/4 next.)

### D3 — When they play

- **From the first downbeat of a play, through a count-in.** The count-in is the click and the drums
  (backlog item 9, confirmed by Tomisin on 2026-11-30); the drone and the chords still wait it out
  (ADR 0360 D1).
- **Turned on, or a new groove picked, while playing:** from the next downbeat (backlog item 13).
- **Turned off, paused or stopped:** hits not yet heard are taken out, and what is ringing is stopped
  over 30 ms, as a hand stops a cymbal.
- **On time or not at all.** A hit the audio thread has already passed is left out rather than played
  late. It happens only in the moment a phone falls asleep, as for the chords (ADR 0358 D7), and a
  late drum sounds like a mistake where a missing one sounds like a rest.

### D4 — Withdrawal thins the drums with the click

The backlog's rule (item 9): in a bar where withdrawal keeps only the click's downbeat, the drums keep
only the groove's hits on beat 1; in a bar where the click falls silent, so do the drums. What is
already ringing rings on. The drone and the chords play on, as before.

### D5 — A take doesn't turn the drums down

Tomisin, 2026-12-12: the drums keep their level while a take records, as the click does. ADR 0360
D2's turn-down stays with the drone and the chords.

### D6 — No click setting of their own

The backlog had the click under a groove set to *Full*, *Downbeat* or *Off*. Tomisin, 2026-12-12: the
controls that do that already exist, the Mix page's click level and power button, and the beat row's
*Downbeat* pattern. The Groove page says where they are.

### D7 — The sound and its level

- **One hi-hat.** A closed or foot stroke stops the one before it, over 30 ms, as on a real hi-hat.
- **Takes alternate.** Each piece at each strength plays its recorded takes in turn.
- **Each groove has its own trim**, so the two sound about as loud as each other: Rock −5.6 dB and Jazz
  +10.9 dB. Measured on the renders Tomisin approved, with BS.1770 loudness, that puts both at about
  −30.5 LUFS at full fader, 3 dB under the chords at theirs, with the drums alone peaking under
  −4 dBFS. Left at the cut's own levels, the jazz kit, played softly, is 16 dB quieter than the rock.
- **The fader starts at 80%**, as the chords' does. The level is a starting point, to be tried on the
  phone.

### D8 — Shipped lossless: only the hits the grooves use

26 hits ship, as Apple Lossless in CAF: 0.94 MB. AAC at the keys' 128 kbit/s would be 0.77 MB, so
lossless costs 0.17 MB here, and it means the drums play exactly what Tomisin approved, each hit starting on its first
sample with no encoder priming to rely on. `scripts/encode-drums.py` makes them from the cut and writes
`drums-provenance.json`, which traces each file to the cut and to its library. The cut WAVs and the
libraries stay out of the repo (ADR 0357 D2). The hits load when the groove is turned on, off the main
thread, and are let go when it's turned off: about 12 MB decoded, most of it the ride's eight-second
tails.

### D9 — Where it lives

- **A Groove tile** on the stopped metronome, after Ramp, Drone and Chords, saying the groove it will
  play (ADR 0353 D3).
- **A Groove page** in the band sheet (Mix · Click · Drone · Chords · Groove): on or off, and the
  grooves to pick from, each with a line saying what it plays.
- **A Groove fader** on the Mix page.
- **App settings**, as the chords' are: off to start, Rock, at 80%. A preset will save them with the
  rest of the band (ADR 0353 slice 3). **Free**, like the rest of the band (backlog item 8).

### D10 — Credits

Sound credits (ADR 0358 D9) lists the drums: Virtuosity Drums by Versilian Studios, and Big Rusty
Drums by Karoryfer Samples, both CC0, under the same line that none of them endorses Red Moon.

## Not decided here

- **The producer's grooves**: which of these they replace, and the other four 4/4 grooves the backlog
  plans.
- **The band's headroom as a whole.** The drone leaves room for the loudest click (ADR 0352), but at
  full levels the click, the drums, the chords and the drone landing on one downbeat can pass full
  scale. A mix-wide answer, a trim like the song player's (ADR 0140 §5) or something else, is its own
  decision, made with the phone. On 2026-12-12 Tomisin heard nothing distort with every fader up.
- **The drums in the playing view** (ADR 0353 slice 2). The backlog's rule stands: the drum lanes are
  not animated. Settled by ADR 0363 D5: the Groove is a switch in the band row, with no lanes.

## Consequences

- The keys' renderer and voice become `NoteRenderer` and `NoteVoice`, shared by the keys and the drums,
  with the damping time as a parameter: 0.1 s for a chord, 30 ms for a drum. What the scheduler hands
  each of them is one generic `NotesFeed`.
- `MetronomeTimeline.Beat` carries the beat's length, for the triplet, and the bar's withdrawal, for
  D4.
- The engine plays a fourth part. Stopping waits for the drums' 30 ms as it does for the chords'
  damping.
- The manual's metronome page gains the groove, and its recording, count-in and withdrawal lines name
  the drums.

## Verification

Built and checked on the simulator (iPhone 17) on 2026-12-12; not yet on a phone.

- **Unit tests.** PocketLogic: 5,568 tests, 0 failures, 35 of them new. `DrumScheduleTests` (17) runs
  the schedule on a toy clock and on the real timeline. `DrumGrooveTests` (10) holds the approved
  patterns as written, each groove's kick, the meter, the trims and the settings. `DrumRenderTests` (3)
  plays the whole path, `DrumsFeed` into `NoteRenderer`, at 44.1 kHz. `MetronomeTimelineBeatsTests` and
  `MetronomeBandTests` gain the beat's length and withdrawal, and the take that leaves the drums alone.
- **Each new test fails when what it guards is broken.** Twenty-two mutants in four runs, each caught
  by the test aimed at it, read from the log by name and line:
  - In `DrumSchedule`, fourteen. The drums wait out the count-in, come in before their hits have
    loaded, or come in at once when turned on. The hi-hat doesn't choke. A triplet is placed by
    halves, an *and* a frame late, and a passed hit late. Withdrawal and the meter are ignored. A new
    groove is taken at once, or one picked before the drums come in is dropped. A stop, or turning
    off, stops nothing. One take only. Rock's trim on every hit.
  - Four in the timeline, the engine and the grooves: the beat's length set to a tick's; withdrawal's
    level read the wrong way round; a take's duck reaching the drums; the jazz trim taken away.
  - Three more: every engine given drums; every meter taken as fitting a groove; a change not
    saved. The last passed until the test that says a change is kept was made to read what is
    saved, as it now does.
  - On the Groove page, the groove not picked marked as picked: the UI test fails at *Rock is marked
    once picked*.
- **Loudness**, from the render test's BS.1770 measure at 120 BPM and full fader: rock −30.47 LUFS;
  jazz −41.39 LUFS untrimmed, so about −30.5 with its +10.9 dB. Both peak under −4 dBFS, and no hit is
  missed.
- **The shipped hits.** Every one reaches 24 dB under its peak within 133 samples (3.0 ms) of its
  start, against the 176 the test allows: a probe that set the limit below zero failed for all 26 and
  printed each. `encode-drums.py` checks each cut WAV's checksum and length, and that each CAF decodes
  back to it exactly. Run twice, it writes the same bytes, and the decode check fails when the encode
  is AAC. The built app holds the 26 files and both provenance files.
- **UI tests.** `MetronomeGrooveUITests` passes: the tile opens the page, the groove picked is marked
  and is what the tile says, the Mix page has the drums' fader at 80%, and turned off the tile reads
  *Off*. It ran with the seven other classes that open the metronome or the band sheet, 16 tests:
  15 passed, and one preset test, which reads a text field straight after typing into it, failed once
  and then passed three times alone; this change doesn't touch it. The Groove page, the Mix page's four
  faders, the four tiles and Sound credits were looked at in screenshots.
- **Lint** (`--strict`) and `scripts/check-manual.py` pass; a misspelt control name on the reference
  page fails C9.
- **On the phone**, 2026-12-12 (Tomisin): the kick lands with the click; rock and jazz are as loud as
  each other through the speaker; nothing is noticeable when the phone locks while they play; a
  take's playing sits on top of the backing; and with every fader up, nothing distorts. Not yet tried
  there: headphones.
