# ADR 0325 — The click is queued off the main thread, and a beat keeps its own sound

- **Status:** Accepted. Slice 1 of 1.7's six (`docs/backlog.md`, *1.7: the metronome becomes a band*),
  built on `pocket-494-engine-timing-meter-storage`. D1–D2 were agreed with Tomisin on 2026-11-29, and
  D3's beat-tap and next-downbeat rules, D7's one stored value and the count-in reading on 2026-11-30.
  The device pass and the store upgrade on Tomisin's iPhone passed on 2026-11-30 (see *Verification*).
- **Date:** 2026-11-30
- **Amends:** ADR 0043 — the click is now queued by its own thread, not the main-thread `Timer`
  (D1), and a meter or subdivision change waits for the next downbeat instead of restarting the grid
  on a fresh beat 0 (D3). The sample-clock grid, the transport and the tracker stand. · ADR 0047 —
  its Decision kept the hard re-anchor for a **manual** tempo change; a manual change now splices at
  the last queued tick exactly as an automator step does (D3). The splice math, `MetronomeGrid`,
  stands unchanged. · ADR 0114 — a timbre voices a fourth level, the **ghost** (D6), derived from its
  beat. The three existing voicings, and `.click`'s byte-for-byte guard, are unchanged.
- **Amended by:** ADR 0358 (2026-12-11) — while the keys play and the phone renders large slices (a
  locked phone asks for 85 ms at once), the look-ahead grows to three slices and a little, 267 ms at
  48 kHz, so a chord is placed before the audio thread has rendered past it (0358 D7). Awake it is
  100 ms, as D1 has it, and every decision above stands.
- **Relates to:** 0132 (click withdrawal: §8's rule that a manual disruption restarts the cycle full
  is kept, D4) · 0071 R5 (the strum preview's place in the precedence chain, kept) · 0077 §5 (the
  drone seam, slice 4) · 0189 (schema criteria; this change is additive) · 0313 D4 (an editor
  doesn't write over what it can't read; D7 is how a setup with several fields answers the same
  problem)
- **Schema:** additive. `Exercise.metronomeSetupPayload: Data?`, optional with no declaration default;
  `ExerciseRecord.metronomeSetup: JSONValue?`, optional. No migration. Nothing is written for an
  exercise whose beats are its meter's own, so every existing exercise keeps a `nil` payload.

## Context

1.7 turns the metronome into a band: a beat row (accent, beat, ghost, off), grouping and swing, a drone,
drum grooves and chord loops (the backlog has the plan and the mockup). Two things in today's engine
stand in the way, and the plan's risk review (2026-11-29) put them in a first slice of their own.

**The click is queued from the main thread.** `StandaloneMetronomeEngine` topped up its look-ahead
from a 20 ms `Timer.scheduledTimer`. That timer runs in the run loop's default mode, so it does not
fire while a scroll view is tracking a finger, and anything that holds the main thread (a sheet
opening, a heavy layout pass) holds it too. The click survived because the look-ahead was 300 ms. A
band can't keep a long look-ahead: `AVAudioPlayerNode` can only cancel *everything* it has queued, so
every edit was applied by flushing the node (`reanchorPhase`) and restarting the grid on a fresh beat
0. Flushing a click costs nothing. Flushing a ringing cymbal or a strummed chord cuts it off mid-note.

**A beat's sound has nowhere to live.** `Exercise.accentBeats` says only accented or not, and ghost
and off need more. The backlog says `TimeSignature.forStored` matches accents against the presets, so
an edited row would cost the meter its name. **That is not what the code does**: it matches on beats
and note value alone and returns the *preset's* accents, so a stored row would not lose the name, it
would be thrown away. The conclusion is the same: the row has to be stored apart from the meter.

## Decision

### D1. The look-ahead is filled off the main thread

`MetronomeScheduler` owns a serial queue at `.userInteractive` and a `DispatchSourceTimer` on it that
fires every **10 ms** and queues every tick due within **100 ms** (beat 0 is placed 60 ms ahead of the
render head, as before). What it schedules is decided by `MetronomeTimeline`, a pure value held behind
a lock: the main thread writes tempo, grid and flags into it, and the queue fills it. The voice is
handed over as `ClickVoice.Handle`, the player node and its buffers, `@unchecked Sendable` because the
buffers are never written after hand-over and `AVAudioPlayerNode`'s scheduling and render-time calls
may be made from any thread. Nothing on the queue touches the engine graph.

The main-thread timer stays for what belongs to the screen: the session clock, the ramp, the count-in
and the lit dot. It is now added in the **common** run-loop modes, so the dots keep moving while the
screen scrolls.

### D2. Nothing queued is taken back

No edit flushes the node. Pause and stop still do, because they end the sound. Before flushing, the
scheduler is stopped and waits out any fill in flight, so nothing is queued after the flush.

### D3. When a change lands

| Change | Playing | Why |
|---|---|---|
| A beat's state (the row) | the next beat not yet queued, within 100 ms | agreed: a tap applies at once |
| Tempo, manual or ramp | spliced at the last queued tick; the bar keeps its place | can't wait (a slider), can't restart (D2) |
| Meter | the next downbeat | agreed: a new meter waits for the downbeat |
| Subdivision | the next downbeat | it changes the grid's shape, like a meter |
| A strum preview's slots | its shape's rule: same shape at once, a new one at the downbeat | |

Stopped or paused, every change applies at once, and a start or resume begins a fresh grid. Tempo and
subdivision were not in the list agreed on 2026-11-30. These rows are this ADR's reading of the same
principle, recorded so they can be argued with. Grouping, a groove and a progression (slices 2, 5
and 6) take the downbeat rule.

A grid with a new shape starts a **segment** at the downbeat: ticks are counted from the segment's own
tick 0, which is always a downbeat, so every bar boundary is a multiple of the bar's ticks and the
withdrawal and strum arithmetic is unchanged. The segment just closed is kept until the listener has
heard past the boundary, so the old meter's last beats still light the right dot.

### D4. The beat count runs on

`currentBeat` counts the whole play stretch and is no longer reset by a tempo, meter or subdivision
change. A drill that reads it (the fretboard, the strum lane, the chord changes) keeps its place
through a tempo change; before, the count restarted at −1 and the drill's display jumped. The dots read
a new `beatInBar`, the heard beat's place in the bar of the meter that was sounding.

ADR 0132 §8 holds: a manual tempo change drops the withdrawal cycle's origin, and a new segment starts
without one, so after a manual disruption the cycle restarts at bars 1–2 full. The count-in flags are
now set before `start()`, because the scheduler's first fill runs at once on its own thread.

### D5. A beat's sound is kept apart from its meter

`BeatState` is accent, beat, ghost or off. The engine holds `beatStates`, always one per beat of the
meter, beside `timeSignature`. A new meter brings its own row (`BeatState.defaults(for:)`, its
accents); setting the same meter again keeps an edited one. `TimeSignature` stays the meter: beats,
note value, name and context.

### D6. A ghost is the beat, softly

`ClickLevel.ghost` is the beat's own voice at `ClickTimbre.ghostGain` (0.4), the same samples scaled,
so it reads as a beat you feel rather than a different sound. Its amplitude sits below every timbre's
subdivision tick. Slice 2 tunes it by ear. (Heard on the phone on 2026-11-30 and kept at 0.4,
ADR 0326.)

### D7. One stored value

`MetronomeSetup` is everything 1.7 adds to how the click sounds, stored as one JSON payload on the
exercise (`metronomeSetupPayload`), as `templatePayload` already is. Slice 1 stores the row; later
slices add their fields, each optional and decoded with `decodeIfPresent`, because a failed decode
would lose every setting at once. A beat state this build doesn't know reads as a beat.

The meter stays in `beatsPerBar` and `noteValue`, so its name can't be lost. `accentBeats` keeps being
written, from the row, so a build without the setup still hears the accents. A row that is the
meter's own is not stored.

**A write keeps what it doesn't know.** `MetronomeSetup.payload(_:over:)` replaces the keys this build
owns and keeps every other key in the stored object. ADR 0313 D4 answers the same problem by refusing
to write; a setup holds several independent settings, and refusing would lock a 1.7.0 build out of an
exercise's beats because of a drone it can't play. The cost: a later field that depends on the row
(grouping, say) must check that the row still fits it.

### D8. Where an exercise goes, its setup goes

`Exercise.setMeter(_:)` is the one writer: the same meter keeps its row, a new one starts from its own.
The run screen's save, the freeform block's meter picker and the run screens' engine loads go through
it or `beatStates`. Duplicating an exercise copies the payload; the archive and a shared drill carry it
as `metronomeSetup`, untyped, so fields this build doesn't know travel too. An exercise with no setup
writes no key, so its record is byte-identical to one an older build wrote.

## Not in this slice

- **Nothing edits the row yet.** The beat row is slice 2. So is the meter sheet's rename to *Time &
  feel*. (Built: ADR 0326 D1, D3.)
- **The previews play the meter's own row**: the command-tempo preview, the strum preview and the
  routine block preview. Slice 2, when a row can differ. (Built: ADR 0326 D7.)
- **Save as exercise** carries the metronome's meter and not its row. Slice 2, when the metronome's row
  becomes editable. (Built: ADR 0326 D7.)
- **An off beat's subdivision ticks still sound.** Slice 2 decides. (Decided: they do, ADR 0326 D4.)
- **The song player's click** (ADR 0026) is untouched; the backlog keeps the question open.

## Consequences

- Three behaviour changes a player can hear. A tempo change while playing no longer restarts the bar,
  so dragging the slider no longer fires an accent at every step. A meter or subdivision change
  finishes the bar first. The click no longer depends on the main thread at all.
- The engine's core file drops from 398 to 369 lines; the scheduling decision moved to
  `MetronomeTimeline`, which is pure and tested without audio.
- `ClickWithdrawalEngineTests` pass unchanged: `scheduledLevel(forTick:ticksPerBeat:)`,
  `captureDrillOrigin` and `drillOriginTick` stay on the engine and read the timeline.

## Verification

- `MetronomeTimelineTests` (14): queuing on the grid, the splice, a meter and a subdivision waiting
  for the downbeat, a tap applying at once, the heard beat across a boundary, withdrawal restarting full
  in a new meter, the count-in.
- `MetronomeSchedulerTests` (3), on the real engine: beats keep being queued while the main thread is
  blocked for 1.5 s. Checked by mutation: with the scheduler's timer moved onto the main queue the test
  fails (0 beats queued, 2 expected). Skipped, not failed, on a host whose audio never renders.
- `MetronomeSetupTests` (14) and `MetronomeBeatRowTests` (5): old exercises play their meter's accents,
  a row survives a save, unknown keys survive a write, a missing key decodes, the archive round trip,
  a received drill and a duplicate keep the row, and a ghost is the beat at 0.4.
- **On Tomisin's iPhone, 2026-11-30.** By ear, passed: the click steady while scrolling and while
  sheets open; a slider drag continuous with no extra accents; a meter change landing on the downbeat;
  the dot on the click heard, over Bluetooth too. The store upgrade (`docs/swiftdata-gotchas.md`): this
  build installed over the phone's real store, whose schema is 1.6.1's (no model file changed between
  1.6.1 and this branch's base). A read-only copy pulled afterwards has the new
  `ZMETRONOMESETUPPAYLOAD` column, all 50 exercises added before the install (the earliest on
  2026-07-15), 3,158 history transactions from before it, and every payload `NULL`.
