# ADR 0441 — Feel the song: a tap on each bar, and a tick as you drag

- **Status:** Accepted 2027-01-02. Both haptics were decided on 2026-07-01 and kept for the finishing touches (`docs/backlog.md`), and Tomisin
  asked for them in 1.7 on 2027-01-02 (*"Let's fit in the haptics"*), with the accessibility work. The calls marked **mine** are for Tomisin to
  confirm or overturn. Built on `pocket-649-feel-the-bars`.
- **Date:** 2027-01-02
- **Amends:** ADR 0050 — its one **Haptics** switch stays the master, and two more stand under it.
- **Relates to:** 0051 (when a song has bar lines) · 0080 (what a drag lands on) · 0162 D2 (*Sound & feel*) · 0440 (the accessibility work it ships with)
- **Schema:** none. Two preferences, `hapticsEachBar` and `hapticsWhileDragging`, and no stored value means off.

## Context

Every haptic in the app confirms something the player just did. Nothing lets them feel the song itself. A tap on each bar keeps the place while the
eyes are on the neck, and a tick for each thing a finger drags over says where it is in a strip a centimetre tall. Both help more people than they
were planned for: someone who hears little can feel where the bars are, and someone who can't see the waveform well can count along it.

## Decision

### D1 — A tap on the first beat of every bar, as the song plays

- It follows the playhead, so half speed is half as often.
- Only where the song has its bar lines: a tempo and the **1** (0051). Whether **Grid** is showing them makes no difference.
- Only for playing on. A seek over ten bars is nothing. A loop going round is felt where it starts on the 1, saved or only marked out.
- Pressing play on the 1 isn't a tap of its own, since the button just was (**mine**). The song plays from the audio frame before it, so a bar
  a tenth of a millisecond ahead counts as left.

### D2 — A tick as a finger drags the playhead

- A marker, and where a loop starts or ends, is a light tap. A beat or a bar is the smaller tick a picker makes.
- Every beat while 24 or fewer are on the screen, then only the bars, and with more than 24 of those neither (**mine**). Closer together than that
  it's a buzz. Zooming in brings them back.
- The minimap is the whole song, so it has the markers and the loops alone.
- One step of a fast drag can go over several. That's one tick, the last of them, and a marker before a bar.

### D3 — Off until asked for, and under **Haptics**

**Feel each bar** and **Feel the song as you drag**, in Settings ▸ Sound & feel, under the switch that turns every haptic off.

### D4 — An iPad isn't offered any of them

It has nothing to make them with, so the three switches aren't there (**mine**). Until now it had the first, which did nothing.

## Rejected

- **Choosing between beats, bars and off.** At 120 a beat is every half second, and a hand stops noticing it.
- **A different tap as a loop comes round.** Still a good idea, and it waits until the bars have been played with.

## Consequences

- What's crossed is worked out in `SongLines` and `DragDetents`, which are pure and tested. Whether the taps feel right, and whether they come with the
  sound, can only be judged on a phone.
- `PlayheadWatcher` works the bars out where the playhead isn't read, so the 120 Hz path only searches a list that's already made.
