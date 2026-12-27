# ADR 0360 — The band waits out the count-in, and turns down for a take

- **Status:** Accepted 2026-12-12. Tomisin made all three calls that day, answering the three
  questions left open after Chords on keys (ADR 0358) merged: *"the chords and drone should come in
  after the ramp's count-in otherwise they'll be unsync"*, and agreed that the backing turns down while
  a take records and that the 12-bar blues needs a different line under it in *Start from*. Built on
  `pocket-536-band-enters-after-count-in`.
- **Date:** 2026-12-12
- **Amends:** ADR 0353 (D6's *a ramp's count-in doesn't hold it back* is reversed: the drone waits the
  count-in out, D1)
- **Amended by:** ADR 0414 (2026-12-26) — **D2**: a song under a take on a loop turns down as well, by the same rule
  and as far. The drone and the chords are as they were.
- **Amended by:** ADR 0416 (2026-12-26) — **D2**: an exercise's own notes turn down for a take as the drone and the chords do.
- **Relates to:** 0358 (its chords were meant to come in on bar 1, after the count-in, and came in on
  the first downbeat instead: D1 makes them do what it said) · 0048 and 0052 (the ramp's count-in and
  where it ends) · 0325 (the timeline, which now marks the count-in's beats) · 0287 and 0069 (a take is
  the microphone only, and how clean it is depends on the route) · 0218 (the built-in progressions)
- **Schema:** none.

## Context

The free-play metronome's ramp counts in before it climbs: a bar of click, or as many bars as Settings
asks for, then the climb. The drone came in on the first downbeat of a play and so sounded under the
count-in, by design (0353 D6). The count-in only ended once its last beat had been heard, so by then the
next downbeat was already queued, and a drone waiting for it would have come in a bar late. The chords,
built later on the same downbeats, did the same, though 0358 had said they come in on bar 1.

Tomisin heard what that does: a ii–V–I that starts under the count-in is a bar ahead of the player, who
starts playing when the count-in ends. The loop's first bar and the player's first bar should be the
same bar.

Two smaller points were left open. A take is the microphone alone (0287), so through the phone's speaker
it records whatever the phone plays; the click is wanted there, but with the drone and the chords on,
the playing is buried. And *Start from*'s list of built-in progressions is shared with *Use a
progression*, where the blues' line, *Blues form — sets its own lengths*, says that the hold setting
doesn't apply to it. *Start from* has no hold setting, so the line says nothing there.

## Decisions

### D1 — The drone and the chords come in on the bar the count-in counts in to

The timeline marks each beat of a count-in, counted from the play's first beat as the engine counts
them, so the fill knows a count-in's beat when it queues it, not after it has been heard. The drone
and the chords don't come in on a marked downbeat; they come in on the first downbeat after. With a
one-bar count-in in 4/4 that is beat 5, where the climb begins.

What is already playing plays on. A ramp started while the band plays counts in over it, and a change
to a drone already sounding still crosses over at the next downbeat, count-in or not. The click is
unchanged: the count-in plays the meter, as it always has.

### D2 — A take through a speaker turns the drone and the chords down 10 dB

While a take records and the sound comes out of a speaker, the drone and the chords play 10 dB below
their levels, about half as loud to the ear: there to play against, and quieter than the playing. The
click is left alone; it is what the playing is heard against. Through headphones the microphone can't
hear them, so nothing changes. The route is the one the take records against, read when it begins
(0069 §2).

A take begins before anything sounds, so they start already turned down. When the take ends at
**■**, they come back up at the next Start, not straight away, because the drone is still fading out
and would jump half-way through its fade. A take that ends while the band plays on comes back up over
0.3 s, in ten steps.

### D3 — The blues says its chords in Start from

Under *12-bar blues*, *Start from* shows the chords it uses, as the numerals the rest of the list is
named by: **I7 – IV7 – V7**. Every other built-in keeps its line. *Use a progression* keeps *Blues form —
sets its own lengths*, which means something there.

## Not decided here

- **The drums.** When grooves come, the backlog's rule stands: the count-in is the click and the drums,
  so the drums play it. Whether a take turns the drums down with the rest of the backing is the
  grooves' call. *Decided in ADR 0361 (2026-12-12): the drums play the count-in (D3), and keep their
  level while a take records, as the click does (D5); this ADR's turn-down stays with the drone and
  the chords.*
- **The level.** 10 dB is a starting point, to be tried on the phone.

## Consequences

- `MetronomeTimeline.Beat` carries `countsIn`, and the drone takes the downbeats as beats, so it can read
  it. `MetronomeTimeline.Fill.downbeats` is worked out from the beats rather than kept beside them.
- The engine keeps the band's turn-down (`bandDuck`) and applies it as each play stretch begins.
- The manual's drone, chords, recording and ramp sections say when the band comes in and what a take
  does to it.

## Verification

- Unit tests: a count-in's beats are marked (`MetronomeTimelineTests`); the drone waits one out and comes
  in on the bar after, and one already sounding crosses over on a count-in's downbeat
  (`DroneScheduleTests`); the chords start on the bar after and, already playing, play on through one
  (`ChordScheduleTests`); the engine hands the timeline the count-in's beats
  (`MetronomeEngineAutomatorTests`); the turn-down's rule, its 10 dB, and its waiting for the next play
  while stopped (`BandDuckTests`); the blues' line (`ProgressionTemplateTests`). 124 tests in the eight
  classes this touches, 0 failures.
- Each new test was broken on purpose and seen to fail in the test meant to catch it: the chords' and
  the drone's count-in checks removed, the drone skipping every count-in downbeat, the chords stopping on
  one, the timeline marking the wrong beats, the turn-down applied while stopped, and the blues' line
  given to every other row.
- The whole unit suite (`PocketLogic`): 5 533 tests, 0 failures. `MetronomeChordsUITests` now reads the
  blues' row (*12-bar blues*, *I7 – IV7 – V7*) and photographs it; it and `MetronomeTakeUITests` pass.
- On the phone, 2026-12-12 (Tomisin, with ADR 0361's drums): a take through the speaker keeps the
  playing on top of the backing. Not yet heard there: the count-in.
