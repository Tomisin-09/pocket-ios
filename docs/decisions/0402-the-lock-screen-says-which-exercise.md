# ADR 0402 — The lock screen says which exercise is playing

- **Status:** Accepted 2026-12-25. Tomisin, on being asked whether an exercise's name should replace *Metronome* there:
  *"yes lets change it. this is a priority"*. Built on `pocket-602-the-lock-screen-says-which-exercise` for 1.7. What an
  exercise with no name is called there (D2) was put to them the same day: *Fine*.
- **Date:** 2026-12-25
- **Amends:** ADR 0303 — **D4**'s metronome row: *Metronome* is now the Metronome's own title, and the two previews'. A click
  played for an exercise is titled by the exercise.
- **Relates to:** 0025 (Now Playing), 0136 (a freeform block's own click), 0405 (the click with Red Moon closed)
- **Schema:** none.

## Context

ADR 0303 gave everything that plays a title on the lock screen. A loop, a song and a take say their own names. Every
exercise said *Metronome*, because the engine under all of them is the metronome's. In a routine that's the only word the
lock screen has for half an hour of different things, and it's what a watch shows too.

## Decision

**D1. A click played for an exercise is titled by the exercise.** That's a run, on its own or in a routine, and a freeform
block's click. The line beneath stays the tempo and the meter, *80 BPM · 4/4*, which move as the run climbs.

**D2. An exercise with no name is called what its screen calls it**: *Exercise*, or *Your own practice* for a freeform block.

**D3. A new name shows at once**, even with the click going.

**D4. The Metronome is still *Metronome*,** and so are the two previews in the editors: a few seconds of a tempo or a strum,
for something that may not have a name yet.

## Alternatives considered

- **The routine's name as well.** There are two lines, and the tempo earns the second. The routine is what you chose; the
  exercise is what you'd look down to check.
- **The preset's name on the Metronome.** Not asked for, and a preset can be changed the moment it's loaded.

## Consequences

- The name is handed to the engine by the screen that plays it. A new screen that plays the click for something with a name
  has to do the same, or it says *Metronome*.
- **Tried by Tomisin on their iPhone, 2026-12-25, and working:** the title on the lock screen through a routine with the phone
  locked. The same check asked about a watch, and nothing was said of one.
