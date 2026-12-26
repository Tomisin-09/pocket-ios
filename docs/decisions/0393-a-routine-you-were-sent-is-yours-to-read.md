# ADR 0393 — A routine you were sent is yours to read

- **Status:** Accepted 2026-12-24. **D1 is Tomisin's** (*"Also happy for someone without the plan to see and keep a routine they
  sent"*, 2026-12-23), and so is the mock-up it was drawn on. The rest are the builder's, and Tomisin marked the
  ones put to them *Fine*. Built on `pocket-590-a-routine-you-were-sent`.
- **Date:** 2026-12-24
- **Amended by:** ADR 0399 (2026-12-24, Proposed) — an exercise sent on its own is read and kept the same way. **D5**: *Sent to
  you* lists those too.
- **Amended by:** ADR 0398 (2026-12-24, Proposed) — **D2**: the tempo in the preview is the sender's own, since it goes with the
  drill now. It's still read off the drill that will land.
- **Amends:** ADR 0188 — **D9**: a routine's preview lists its blocks, where it counted them. It's still shown before
  anything lands, and it still says what won't play here.
- **Amends:** ADR 0256 — **D2**: a shared routine is received, read and kept without the plan; a shared exercise still waits.
  **D3**: a received routine's page isn't a wall, and its Start is. **D4**: *"no read-only mode"* has one exception, a
  routine somebody sent.
- **Amends:** ADR 0263 — **D1**: keeping what you were sent is keeping. **D2**: what waits for the plan is running a routine or
  changing it.
- **Amends:** ADR 0264 — **D6**: when the plan has ended, a routine you were sent isn't one that *opens with the plan*. In
  *Attach to…* its row says *references show with the plan*, which is what waits.
- **Amends:** ADR 0356 — **D4**: the routine's preview gives the name without the build and the date when there is a name, and a
  kept routine says *From Ade*, which is where it's from and not who wrote it. A name claiming to be Red Moon is still never
  shown, on either, or after a restore.
- **Relates to:** 0186 (a routine's reminder), 0193 (Jump back in), 0209 (a drill on its own), 0236 (the songs that come with
  it), 0273 (the *Added* message's Open), 0355 (no audio), 0387 (leaving something open), 0392 (links)
- **Schema:** one additive optional, `Routine.receivedFrom`, and the same key in the archive.

## Context

Somebody sends you a routine. Until now, without the plan, tapping it showed a wall: you couldn't see what you'd been sent,
let alone keep it. The person most likely to meet that wall is somebody who has just installed Red Moon because a friend or a
teacher sent them something, and it told them nothing about it.

Reading isn't practising. ADR 0263 already drew the line there: *a feature that plays or keeps is free; a feature that
practises is the plan*.

## Decision

**D1. Without the plan you can see a routine you're sent, keep it, and read it again.** Playing it needs the plan, and so does
changing it.

**D2. The preview lists what's inside, and it's the same for everyone.** Every block in order, with a drill's target tempo or
the song a loop comes from, then the songs, the notes, and the name the sender gave. The list is read off the routine that
will land and not off the file, so the two can't disagree. That includes a drill's tempo: it's the one the drill arrives at,
which can be lower than the sender's own, because the tempo they measured stays with them (0188 D5).

**D3. A kept routine opens on a page to read.** Who sent it and when, its notes, its blocks, how long it takes, when you last
practised it, and **Start** with a lock on it. A song or a loop opens the song player, which is free. There's no Edit.
**Start** brings up the wall in a sheet, and *Not now* comes back to the page. You can send it on, as ADR 0209 D3 already
allowed.

> **Looked at again on 2026-12-25:** Tomisin kept **Start** locked for launch.

**D4. The app keeps the name the sender gave.** `Routine.receivedFrom` is the name, or empty when there was none, or `nil` on
a routine that wasn't received. It's also what tells the app a routine may be read without the plan. It's taken from the
checked name and never from what the file says about itself. It goes in your backup, and it's cleared when you send the
routine on, so nobody learns who sent it to you. A copy you make with Duplicate is your own.

**D5. Practice lists what you were sent above its wall**, under **Sent to you**. Without that, a routine kept without the plan
would have no way back to it. The *Added* message has an **Open** button too, with and without the plan. Home opens the
routine, so ADR 0387's question is asked first if something isn't saved.

**D6. The exercises that came with it can be looked at from the routine.** The tempo they're heading for, the sender's notes,
and what they play, drawn. Nothing there plays, changes or logs. They're in the exercise library too, which is in Practice
and waits with it.

**D7. The plan starting turns the page into the whole routine, where it stands.** The plan lapsing turns it back. A routine
you made yourself meets its wall as before, with *Everything you made is still here.*

**D8. You can delete one without the plan.** The only other delete is in the library, behind the wall. Its songs and exercises
stay, as they do when any routine is deleted.

## Consequences

- **A routine received before this isn't marked**, so it stays behind the wall. The app can't tell it from one you made.
- What's free stays free after a release (0256 D8), so D1 can be widened later and never narrowed.
- `RoutineItemRow`'s words are `RoutineBlockLine` now, drawn in three places from one maker. The routine's own screen says
  exactly what it said.
- An exercise's own preview, *Add this exercise?*, printed a target nothing had kept up since ADR 0075, and so promised a tempo
  the drill that landed didn't climb to. It reads the drill that lands now, as the routine's does.
- The hosted tests in `SentRoutineGateTests` cover the plan starting and lapsing under an open page. **A real purchase in the
  sandbox, from the kept page, is still owed by hand.**

## Not decided here

- **What tempo a sent drill should arrive at.** Decided the same day: the sender's, as a start (0398).
- **An exercise sent on its own.** Decided the same day: free to read and keep too (0399).
- *From Ade* on the whole routine screen, for somebody on the plan.
- *Receive a routine…*, which picks a file, is inside Practice, so without the plan the way in is tapping the file.
