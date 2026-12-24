# ADR 0397 — An older take beside a newer one

- **Status:** Proposed 2026-12-24. Tomisin took this from the backlog (*"I'm also willing to pick up all the other tasks"*) and
  was asked nothing more about it, so every decision here is the builder's, for them to confirm.
- **Date:** 2026-12-24 (`pocket-594-then-and-now`)
- **Amends:** ADR 0174 — **decision 1**: a take's screen also leads to an older take of the same thing.
- **Relates to:** 0070 (Red Moon says nothing about how somebody played), 0151 (a take outlives its loop), 0153 (who may read a
  moving playhead), 0175 (a trim takes the moments it cuts with it), 0263 (what waits for the plan), 0287 (the metronome's
  takes), 0307 (take numbers), 0388 (a screen makes its player when it opens)
- **Schema:** none.

## Context

People record themselves so they can hear a change they can't feel. Red Moon keeps every take, dated and numbered, and could
play only one at a time, each on a screen of its own. To hear March beside October you left one, found the other in the list and
tried to remember the first.

It's also the one kind of progress this app can show. It plays two files and says nothing, and the ears doing the judging are
the player's own.

Two things made it less simple than it sounds. A take outlives the loop it was made on, so *takes of the same loop* can't lean
on there being a loop. And a trimmed take starts somewhere else in the music than it used to, so two takes can't be assumed to
begin at the same bar.

## Decision

**D1. Two takes go together when they were recorded against the same thing:** the same loop in any mode, the same exercise, the
same song, or the metronome. Where the loop or exercise is gone, the caption written when the take was made decides, among takes
that also lost theirs. A take of nothing in particular has no others. One with nothing recorded in it is never offered, nor
one whose recording isn't on this phone, as after a restore from a backup made without recordings.

**D2. The way in is a row on the take's own screen, *Then and now*, and it names the take it will play.** It offers the first
one ever recorded, since the two furthest apart have the most to tell; on that first one, it offers the latest. Either can be
changed there for any other. The row isn't shown where there's no other take, or while trimming.

**D3. The earlier is always above the later. Each has its own play button, strip and place, and one plays at a time.** Going
from one to the other and back carries on where each was left. **They aren't lined up, and nothing suggests they are:** one may
be trimmed, or played at another speed. Each strip is dragged to the part to be heard. **Both from the start** takes both back.

**D4. It says what a row in Takes says, and nothing else:** the take's name or number, when it was recorded, and for one made at
the metronome, the click it was played to. No difference in length, no tempo set against tempo, no word for which is better.

**D5. It's free,** as recording and listening back are. A take is the player's own.

## Not chosen

- **Starting both at the same moment, or one button that swaps between them mid-bar.** It's what a recording studio's A/B
  does, and it needs the two to line up. These don't, and a swap that lands two bars away says something untrue.
- **Two that play at once.** One would have to be quieter, and hearing yourself twice is a different exercise.
- **A row at the top of the Takes list too.** Two ways to one screen, before anyone has used the first.

## Consequences

- A take's screen is handed the takes on the list it came from, without any that are on their way to being deleted. *Then and
  now* works from copies of what it needs, so a take deleted while it's open can't bring the screen down.
- It has a player of its own. The take's screen stops its player as it goes, which happens just as this one appears.
- A drill practised for a year may have fifty takes, and the menu lists them all, newest first.
