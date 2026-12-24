# ADR 0399 — An exercise you were sent is yours to read, too

- **Status:** Proposed 2026-12-24. **D1 is Tomisin's** (*"Free to see and keep, like a routine"*, asked about a single exercise
  sent without the plan, 2026-12-24). The rest are the builder's calls, for Tomisin to confirm. Built on
  `pocket-598-an-exercise-you-were-sent`.
- **Date:** 2026-12-24
- **Amends:** ADR 0393 — **Not decided here**: an exercise sent on its own is free to read and keep now. **D5**: *Sent to you*
  lists the exercises beside the routines. **D8**'s delete goes for one as well.
- **Amends:** ADR 0256 — **D2**: a shared exercise no longer waits behind the plan. **D3**: its page isn't a wall, and its Start
  is. **D4**: a second exception to *"no read-only mode"*.
- **Amends:** ADR 0263 — **D1**: keeping an exercise you were sent is keeping. **D2**: what waits for the plan is practising it or
  changing it.
- **Amends:** ADR 0264 — **D6**: when the plan has ended, its row in *Attach to…* says *references show with the plan*, as a sent
  routine's does.
- **Amends:** ADR 0209 — **D5**: nothing asks for the plan when a file opens, whatever it holds. The *Added* message has
  **Open**.
- **Relates to:** 0236 D7 (a drill is sent without a name), 0387 (leaving something open), 0392 (links), 0398 (the tempo it
  comes with)
- **Schema:** one additive optional, `Exercise.receivedFrom`, and the same key in the archive.

## Context

ADR 0393 let somebody without the plan read and keep a routine they're sent. One exercise still met the wall, so a teacher who
sent a single drill sent a picture of a price. It was left open there, and the same rule answers it: *a feature that plays or
keeps is free; a feature that practises is the plan* (0263).

## Decision

**D1. Without the plan you can see an exercise you're sent, keep it, and read it again.** Practising it needs the plan, and so
does changing it.

**D2. It's marked as it lands**, in `Exercise.receivedFrom`, by the rules `Routine.receivedFrom` has: never read from the file,
kept in your backup, cleared when you send it on, and not on a copy you make with Duplicate. It's always empty for now, since
an exercise is sent without a name. **Only one sent on its own is marked.** One that came in a routine is read from that
routine, and marking each would list a routine's six exercises beside it.

**D3. It opens on a page to read.** When it came; the tempo it came with and the one it's heading for, *70 → 77 BPM*; the notes
the sender wrote; what it plays, drawn; and **Start** with a lock on it. It can be sent on, and it can be deleted, which the
library behind the wall can't do for it. *Exercise details* isn't there: that's where one is changed.

**D4. *Sent to you* lists both**, newest first. An exercise's line is *Exercise · added today*, so it isn't taken for a
routine.

**D5. *Added* says where it is and has Open**, with and without the plan. Home opens it, so what isn't saved is asked about
first (0387).

**D6. The plan starting turns the page into the exercise, where it stands,** and the plan lapsing turns it back. One you made
meets its wall as before. A block being played in a routine never shows the page.

## Consequences

- **One received before this isn't marked**, so it stays behind the wall.
- One you were sent and have since changed on the plan is read as you left it. References you filed on it show with the plan.
- *Exercise details* and this page send with one control, `ExerciseSendControl`, so they can't come to differ. The two pages
  share their Start the same way (`SentStartPanel`).

## Not decided here

- Who sent it. An exercise goes without a name, and the page has room for one.
- *Receive an exercise…*, which picks a file, is inside Practice, so without the plan the way in is tapping the file or the link.
