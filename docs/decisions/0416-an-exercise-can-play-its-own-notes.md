# ADR 0416 — An exercise can play its own notes while it runs

- **Status:** Accepted 2026-12-26, from Tomisin that day, finishing 1.7: *"Should we also consider adding the hear feature into
  exercises for example hearing the notes in a scale exercise?"* Offered a part under Backing, off until it's turned on, they took it
  for right after 1.7, and that evening moved it in: *"lets make notes in a run part of the plan, I'm feeling ambitious"*. The calls
  marked **mine** were made while building, for Tomisin to confirm or overturn. **They kept every one they were asked about, on
  2026-12-29.** Built on `pocket-620-notes-in-a-run`.
- **Date:** 2026-12-26
- **Amended by:** ADR 0423 (2026-12-29) — the last item of *Not decided here* is settled: the click counts you in whatever its switch says.
- **Amends:** ADR 0368 — **D3**: Backing has a *Notes* page, last, and Mix a fader for it, where the recorded guitar can play the drill
  (D1 here). **D5**: the click can go off under the notes too (D5 here). **D12**: the Mix page's line is *The click turns off while
  another part plays.*
- **Amends:** ADR 0369 — **D9**: the board, the strumming lane and the chord strip start again with the band after a pause (D2 here).
- **Amends:** ADR 0360 — **D2**: a take through a speaker turns the drill's notes down with the drone and the chords (D4 here).
- **Amends:** ADR 0065 — build 2's walk is measured from the first beat after the count-in in one place, and again from the first beat
  after a pause (D2 here). Under a swung click it swings (D3 here).
- **Amends:** ADR 0414 — the first item of its *Not decided here* is this.
- **Relates to:** 0381 (Hear, whose reading of a drill this is) · 0353 and 0364 (the band, and how a setup keeps it) · 0361 D2 and
  0390 D2 (what the click's swing reaches) · 0325 (the timeline) · 0263 (an exercise is on the plan)
- **Schema:** none. One key, `notes`, in the band an exercise already keeps, written only when it's been changed.

## Context

Hear plays a drill once, at the board's pace, before you start (0381, 0414 D3). Once the drill runs there's only the click, so the ear
has nothing to hold the hand to: a wrong note in a scale at 60 is easy to play for four bars without noticing.

A drill's chords have been in Backing since 0369. Its notes are the same kind of thing, a part the drill writes and the band plays, and
the path is there: `NotesFeed` places notes on the click's own timeline, sample by sample, and a drill's slots are already in beats.

## Decision

### D1 — Notes is a part of Backing

A page of its own, last: **Mix · Click · Drone · Chords · Groove · Notes**. It has one switch, *Play the drill's notes*, off until it's
turned on. The notes are the drill's, so there's nothing to choose; *Edit shape* changes them. Mix has a **Notes** fader, and the
Backing row says *The drill's notes*.

**Only where the recorded guitar can play the drill**: a scale, an arpeggio, triads, a picking run, or one drawn on the guitar's neck.
A chord drill and a strum drill are played by Backing's chords already. The bass has no recordings (0381 D7). Without notes to play the
page and the fader aren't there. A drill moved to the bass and back keeps the switch as it was.

### D2 — In step with the board

- **They wait out the count-in**, as the drone and the chords do (0360 D1). The first note falls on the first beat after it, where the
  board's walk begins.
- **After a pause the drill starts again from its first note**, with the click's first beat.
- **Recordings that load late come in at the next downbeat**, on the note the board is on by then, as the chords do (0369 D9).

**The board didn't start again with the click.** Found while building this. A pause sets the click back to the first beat of a bar, and
the band's chords with it. The board, the strumming lane and the chord strip each kept the count-in's length to count from, so after
*Resume* they stood still for that long, then ran that far behind for the rest of the run. Now one place says which beat the drill
begins on (`MetronomeStage.originBeat`), and every surface counts from it.

It's worked out as a play begins, from the count-in's length, as the band's is. The surfaces used to take the first beat they saw once
the count-in was over, so a screen held up at that moment for a beat (half a second at 120) started a beat late and stayed there.

### D3 — As Hear plays it, at the run's tempo

A slot is read as Hear reads it (0381 D2): picked on its beat and held for as long as it's written, let go as the next is picked, held
on through a tie, let go at a rest, strummed down where notes fall together, a bend sounding where it lands. A test plays the same
drills both ways and compares every note.

- **Every note is picked, at any tempo** (**mine**). Leaving some out where they come fast would play something other than the drill. A
  fast one is short, as it is under the hand.
- **They take the click's swing** (**mine**), as a groove does (0361 D2, 0390 D2). A note on the *and* lands on the click's *and*, and a
  quarter of a beat swings where the click plays sixteenths. A drill with a triplet anywhere in it stays straight. The board lights each
  note as it sounds; until now it walked straight under a swung click.

### D4 — With the chords, and under a take

**The notes and the drill's chords can both play** (**mine**), each with a fader. Triads over their own progression are worth hearing
together, and choosing one for the player would need a rule to explain.

A take through a speaker turns them down 10 dB with the rest of the band (0360 D2). Through headphones nothing changes.

### D5 — The click can go off under them

They keep time, so they count as a part (0368 D5, 0369 D7). The Mix page's line named each part that would do, and a fourth made it a
list, so it says *The click turns off while another part plays.*

### D6 — No lock of its own

An exercise is on the plan already (0263), so whoever can run one can hear its notes.

### D7 — A new tempo moves the notes with the click

A beat's notes are placed together, as the beat comes into the look-ahead. The trainer steps a moment after it hears a downbeat, and the
click takes the new tempo at once, so the rest of that beat's notes would have kept the old one: at 85 to 100, sixteenths 26, 53 and
79 ms late, and a crowd before the next beat. Now a change of tempo moves what's still to come, as it moves the clicks
(`MetronomeTimeline.Retiming`). One already due starts at once, and one that would be over is left out.

## Rejected

- **Hear, left running.** It has an engine and a clock of its own, and would drift from the click.
- **A switch on the run screen.** What plays with a drill is set in Backing (0368 D2), and the run screen has no row for it (0368 D9).
- **On from the start.** A drill you play along to is a different exercise from one you play. It should be asked for.
- **A plain tone for the bass.** Hear went without one until there were recordings, for the same reason (0381).

## Not decided here

- **The drums' off-beats and a strum on the *and* still keep the old tempo for that one beat**, as they have since 0358 and 0361. The
  same change would move them (`docs/backlog.md`).
- **With the click off, the count-in is silent** unless the drums play it, as it already is under the drone or the chords alone (0368
  D5). The number still counts on screen. Whether the click should count you in whatever the switch says is Tomisin's. **It does, since
  ADR 0423.**

## Verification

- `DrillLineTests`: for scales, arpeggios, picking runs, triads and drawn drills, ten times through and more, whatever slot begins is the
  one the board lights as it begins. In swung eighths and swung sixteenths each note falls on its click.
- `RunWalkTests`: nothing through the count-in, the drill's first beat unmoved by a beat the screen never read, and a swung note lit as it
  sounds.
- `DrillNotesScheduleTests`: the count-in, ties, rests, strums, coming in late and mid-drill, a changed drill, damping, a note the audio
  thread has passed, the same notes as Hear, and the whole path rendered to samples.
- `DrillNotesTempoTests`: through a trainer's steps every sixteenth sounds within two samples of its click, straight and swung; slower,
  much faster late in a beat, and beside clicks already queued.
- `DrillNotesOnTheRunTests`: put on as the exercise keeps them, following the drill, turned down under a take, the click's switch, and the
  guitar in memory only while they play.
- `DrillNotesLiveTests`, on a real engine: the audio thread is handed the notes, a new tempo moves them, a pause lets each go, and the
  drill begins where the count-in ends, and again with the click after a pause.
- `DrillNotesRenderTests`: from the recordings, faders level, a scale, broken triads and triads together at 60, 90 and 160 come in 1 to
  6 dB over the chords.
- `ExerciseBandTests`: the switch and the level kept with the exercise, and an exercise from before opening as it was.
- `ExerciseBandUITests`: turned on from its page, the row says so, Mix has the fader, the drill runs with it and *Save changes* keeps it;
  a chord drill has no such page.
- Each was seen failing with what it tests taken out.
- Filmed on a simulator, a scale, a chord change and a strum pattern through *Pause* and *Resume*: each starts again on the click's first
  beat. The page and the fader were looked at on a 375-point phone, a 402-point one, an iPad mini, and at the largest text size.
- **Tried by Tomisin, 2026-12-29, all working:** the notes coming in after the count-in and speeding up with the run, how loud they are
  against the chords, a swing, and *Pause* then *Resume*. Asked whether the click should count in with its switch off, they said yes: ADR
  0423.
