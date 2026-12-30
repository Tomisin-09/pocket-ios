# ADR 0423 — A click that's turned off still counts you in

- **Status:** Accepted 2026-12-29. Tomisin's, from the page of checks for 1.7: asked *With the click off, should it still count you
  in?*, they chose **Click the count-in**. The calls marked **mine** were made while building, for Tomisin to confirm or overturn. Built
  on `pocket-626-the-count-in-clicks-and-undo-waits`, with ADR 0424.
- **Date:** 2026-12-29
- **Amends:** ADR 0353 — **D5**: the click's power button on Mix turns off everything but a count-in. ADR 0368 — **D5**: so does the switch
  an exercise keeps. ADR 0416 — the last item of its *Not decided here* is this.
- **Relates to:** 0361 D3 (a count-in is the click and the drums) · 0360 D1 and 0416 D2 (the drone, the chords and the drill's notes wait
  it out) · 0389 D3 (an exercise is never silent) · 0325 (the timeline, which queues ahead of what's heard)
- **Schema:** none.

## Context

An exercise's click can go off while another part plays (0368 D5), and the metronome's whenever you like. The drone, the chords and a
drill's own notes all wait for the bar the count-in counts in to. So with the click off and no drums, a count-in was a bar of silence with
a number on the screen, and you can't come in on time from a count you can't hear. It had been like that since the drone went into
exercises.

## Decision

### D1 — The count-in clicks, whatever the switch says

At the level its fader is at, with the accents, the subdivision and the sound it has when it's on. From the first beat after, there's none.
The switch doesn't move, and nothing kept with an exercise or a preset changes.

It's the same for an exercise by itself, for one in a routine and for the metronome's ramp, which are all the count-ins the metronome's
engine has. A loop counts in on the song player's click, and isn't part of this.

**With the drums on it clicks as well** (**mine**). They play the count-in already, so that one could be heard, and the question left it
out. But a count-in is the click and the drums (0361 D3), and the Groove page says so: *Plays the count-in with the click*. With the click
off that wasn't true. The click stopping is also how you hear that the drill has begun, where a groove only goes on.

### D2 — The count-in and not a beat more

A click that was off went on being queued, with its voice turned down to nothing. Turning that up for the count-in and down again after it
let the drill's second beat click as well, a sixth quieter: iOS takes in a change of volume when it next has something to play, and fades
to it across the first 20 ms of that, and a click is loudest at its start. It's also why a click turned off by hand could be heard once
more.

So a click that's off isn't queued at all, but for the beats of a count-in, which the timeline knows as it queues them (0360 D1). The voice
stays at its fader's level. Turned back on, the click is heard from the next one still to be queued, a tenth of a second away at most.

A ramp started while the metronome plays counts in from the next beat. With the click off that beat may have gone by unqueued, so the count
starts on the first that hasn't.

### D3 — Mix says so

With the click off and a count-in to come, the line under the page's first one is *The click still counts you in.* (**mine**) On the
metronome that's only with a ramp set, since that's all it counts in to. With **Count-in** off in Settings it isn't there.

Its place is kept whatever it says, or nothing (**mine**). A line that came as a power button was tapped moved everything under it down, by
17 points at the ordinary text size and several times that at the largest. A second tap near the top of the button would have landed on the
fader above it, and set that part's level to next to nothing. The lines about the click staying on (0368 D5, 0389 D3) came and went the same
way, and are kept a place too.

## Rejected

- **Clicking only when the drums don't.** See D1.
- **Turning the switch on for the bar.** It's the player's, and *Save changes* would have taken it for an edit.
- **Turning the voice up for the bar.** Built first, and heard to leak into the drill. See D2.

## Not decided here

- **A click that's on with its fader at zero is still silent through a count-in.** That's the level it was given.

## Verification

- **The volume, measured.** Three tones on one player node, with its volume set to nothing in the silence after the first: the second
  began at nine tenths of its loudness and was gone 24 ms in, and the third was silent. The same on iOS 26.5 and 18.5
  (`docs/audio-gotchas.md`).
- `ClickCountsInTests`: with a ramp asked for in the middle of a play, the count-in's clicks are queued, in eighths, and none before or
  after, while every bar is still reported for the band. A ramp asked for at 300 BPM, twelve times over, never counts in from a beat that
  has gone by. The click's volume is its fader's, on or off. What Mix says, and when, and that it keeps a place for each line. And a real
  engine's own output, listened to: four clicks, then four beats of silence.
- `ExerciseBandUITests`: the line on Mix with the click off, the power buttons staying where they are as it comes and goes, and the click
  back on.
- Each was seen failing with what it tests taken out.
- **By ear, Tomisin's:** an exercise with the drone on and the click off, and the same with the drums on. **Both sounded right,
  2026-12-29.**
