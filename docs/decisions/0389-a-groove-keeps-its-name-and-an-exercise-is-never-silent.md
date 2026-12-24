# ADR 0389 — A groove keeps its name, and an exercise whose drums rest keeps its click

- **Status:** Accepted 2026-12-24. Tomisin marked the call put to them, D3's click that comes back by itself, *Fine*, and put
  everything in 1.7. Built on `pocket-586-a-groove-keeps-its-name`. **1.7 should have it**: it's the first version on sale
  that plays grooves, so what it does with one it hasn't got is what each of the producer's will meet there.
- **Date:** 2026-12-24
- **Amends:** ADR 0361 — D1: a groove's name is no longer a closed list. D9: what the tile and the page say when the
  groove picked rests. Rock, Jazz and the rest stand. · ADR 0364 — D9: a groove this build doesn't know keeps its name and
  rests, rather than reading as the default. · ADR 0368 — D5: drums that rest in the exercise's meter don't count as
  playing.
- **Relates to:** 0356 D7 (what comes in from a file is held to a range), 0369 D7 (the chords count as playing).
- **Schema:** none. The stored words don't change.

## Context

1. **A groove this build didn't know was lost.** Its name read as Rock, Rock played, and the next save wrote `rock`. The
   producer's twelve come after 1.7, so an exercise sent from a later version, or a backup brought back to an older one,
   would meet exactly that.
2. **An exercise could play nothing at all.** 0368 D5 says it never does: the click goes off only while another part
   plays. The question asked was whether the drums were *switched on*. Rock and Jazz are both in 4/4, so in 3/4, with the
   click off and only the drums on, nothing sounded. Changing the exercise's meter got there, and so did *Save as
   exercise…* from a metronome in 3/4.

The first makes the second worse: a groove that rests everywhere, under a click that's off, is silence.

## Decision

| # | Decision |
|---|---|
| **D1** | **A groove keeps its name, known or not.** One this build hasn't got plays in no meter, and is written back as it came. A name that's empty or longer than 40 bytes reads as the default. The name itself is never shown, so nothing in a file someone sent reaches the screen. |
| **D2** | **The tile and the page say why the drums rest**: the words are below. The app doesn't pick a groove for the player. Where a meter has grooves the page lists those, and where it has none, all of them, as now. |
| **D3** | **On an exercise, drums that rest don't count as playing.** With no drone or chords on, the click comes back when the meter changes to one they rest in, and an exercise kept that way opens with it on. **Mix** then says why its button does nothing: *The drums are resting, so the click stays on.* Back in 4/4 it stays on until the player turns it off. The metronome keeps its own rule: its click can always go off. |

| The groove picked | The tile | The page |
|---|---|---|
| plays here | its title | nothing more |
| rests, and others play here | *Pick one for 12/8* | *Rock is in 4/4, so the drums rest in 12/8. Pick a groove for 12/8 below.* |
| rests, and none play here | *None in 3/4 yet* | as before |
| isn't in this build | *Needs a newer Red Moon* | *This groove came from a newer Red Moon, so the drums rest. Update the app to hear it, or pick another below.* |

## Not chosen

- **Rock in its place,** as before. It isn't the groove that was chosen, and saving loses the one that was.
- **The nearest groove that fits.** The app would be choosing for the player, and the choice would be saved.
- **Showing the stored name.** It's a word from somebody else's file.

## Consequences

- *Pick one for 12/8* can't be reached until a groove is written in another meter.
- No version on sale reads a groove the old way: 1.6.1 has no band. Test builds of 1.7 from before this do.
- `GrooveStanding` (pure) holds the words, and `BandSetup.forExercise(beatsPerBar:)` and `clickCanGoOff(beatsPerBar:)`
  now ask for the meter.
