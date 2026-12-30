# ADR 0426 — A groove can play a fill

- **Status:** Accepted 2026-12-29. The producer sent three, and Tomisin asked *"are the fills something the user could toggle on/off?"*. They
  took it as it was put to them: one switch, off until it's turned on, and a fill in place of every eighth bar. The calls marked **mine**
  were made while building, for Tomisin to confirm or overturn. Built on `pocket-627-the-producers-grooves`, with ADR 0425.
- **Date:** 2026-12-29
- **Amends:** ADR 0361 — **D1**: a groove can have a fill beside its own bars. **D9**: the Groove page has a second switch, under a groove
  that has one.
- **Amends:** ADR 0390 — **D5**: the script reads a fill's file with its groove's.
- **Amended by:** ADR 0430 (2026-12-30) — D4: the switch is on the picked groove's card, and what it says is behind an ⓘ beside it.
  Turned on with the metronome stopped, it plays a bar of the groove and its fill.
- **Relates to:** 0358 and 0369 (the chords and their loop) · 0364 and 0368 (what a preset and an exercise keep) · 0132 (click withdrawal) ·
  0070 (nothing here is judged)
- **Schema:** none. The band kept with a preset or an exercise gains one optional word, written only when Fills is on.

## Context

A drummer marks the end of a phrase, and that tells you where you are in it. A groove that goes round the same way for ten minutes doesn't.
With the delivery came a fill for Rock, one for Boom bap and one for Lo-fi, a bar each.

## Decision

### D1 — A fill is one bar, in place of the groove's

Nothing of the groove plays under it. It comes from a file of its own, held to everything its groove's is, and a groove has one or none.

### D2 — It's every eighth bar

Eight bars is how long a phrase usually is in the music these three come from. They're counted from the play's first bar, or from the first
after the count-in it opened with, and the count starts over at a new meter and where chords begin, as a two-bar groove does (0425 D6).

After a fill the groove begins on its first bar (**mine**). In a groove of two bars, a fill at bar eight takes the place of the second, so it
would anyway. Over chords it can come at bar nine, and then it matters.

### D3 — Over chords it waits for their last bar

Once eight bars have gone by, the fill goes in the last bar of the chords' loop, so it always leads back to their first. A loop of four has
one every second time round, a loop of twelve every time, a loop of three every ninth bar. A fill in the middle of a progression sounds like
a drummer who's lost count.

### D4 — One switch, *Fills*, and it's off

It's on the Groove page, in the list, under the groove picked, and only while that groove has a fill in this meter. It says what it does:
*Plays a fill every eighth bar. With chords on, it waits for their last bar.* It starts off, since a click you practise with shouldn't begin to
surprise you by itself. The metronome remembers it, and a preset and an exercise keep it with the rest of the band. Pick another groove and it
stays as you left it, so it's there when you come back. While the groove picked has no fill, it doesn't count as a change to save.

Turned on or off, it's heard from the next bar. The drums never come in on a fill (**mine**): turned on for that bar, or given a new groove,
they play the groove's own.

Click withdrawal thins it as it does any other bar (0361 D4).

### D5 — It takes its groove's swing and its meters

A groove of eighths swings its *ands*, and one with sixteenths swings those and leaves the *ands* alone (0390 D2). What decides is the groove's own
notes. A fill with a sixteenth or two in it would otherwise move the *ands* for its one bar.

Lo-fi's fill is the one Tomisin hasn't heard as it plays. The page played it straight, after three straight bars of Lo-fi, and they chose
hard swing for Lo-fi from the clip above it. In the app all of it swings.

## Rejected

- **A switch for every groove, with nothing behind most of them.** Sixteen have no fill. A switch that does nothing is worse than none.
- **How often, as a setting.** Every four, eight or sixteen is one more thing to set before you play, and eight is what people expect.
- **Now and then, as a real drummer might.** You couldn't practise coming out of it, because you'd never know when.

## Not decided here

- **Fills for the other sixteen.** They'd be more files and nothing else.
- **A crash on the bar after.** It's what a drummer often does. The kit was cut with one (0357), and it doesn't ship, since nothing plays
  it.

## Consequences

- An older Red Moon reads a band with Fills on as it reads one without: it doesn't know the word.
- The drums now need to know which bar of the chords they're in, so the metronome fills the chords first and then tells them.

## Verification

- Tests hold where the fill falls: every eighth bar, over loops of one to twenty bars, after a count-in, a change of meter, chords turned on, a
  change of groove, and with the drums turned off and on. One runs the real engine with three bars of chords under it, and the fill comes in
  the ninth bar, not the eighth.
- A test on the Groove page turns it on, and finds it still on when the app comes back.
- **By ear, Tomisin's, owed:** the three fills on the phone, with chords and without.
