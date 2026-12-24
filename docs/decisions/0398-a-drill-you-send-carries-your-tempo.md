# ADR 0398 — A drill you send carries your tempo

- **Status:** Proposed 2026-12-24. **D1 is Tomisin's**: asked what tempo a drill you send should arrive at, they chose *"Send my
  tempo as a start"* (2026-12-24). D2 to D4 are the builder's, for them to confirm.
- **Date:** 2026-12-24 (`pocket-596-a-drill-carries-its-tempo`)
- **Amends:** ADR 0188 — **D5**: the tempo a drill is practised at crosses, as a number to start from. The rest of D5 stands, and
  so does its reason: nothing arrives as *measured*, and no rating, history or take crosses at all.
- **Amends:** ADR 0209 — **D2**: the same for a drill sent on its own, which goes through the same function.
- **Amends:** ADR 0236 — **D6**: the send screen says each exercise goes with its tempo, and *Stays with you* no longer lists the
  speeds you've reached.
- **Amends:** ADR 0392 — **D3**: why the minutes are the receiver's figure. The tempo is no longer part of it: a warm-up the sender
  moved is, and a block whose song stayed behind.
- **Amends:** ADR 0393 — **D2**: the tempo in the preview is the sender's own. It's still read off the drill that will land.
- **Relates to:** 0045 (a command tempo is measured), 0070 (Red Moon doesn't grade playing), 0075 (the reach is worked out from the
  command), 0129 (the warm-up's floor)
- **Schema:** none. Nothing new in the file.

## Context

A drill with a measured tempo has two numbers: the tempo you play it at (the command) and the warm-up you climb from, about 15%
lower. Sending left the first out, because a measured tempo is a fact about the player (0188 D5). What crossed was the second, and
the phone that got it took it for the tempo to practise at.

So every drill arrived one warm-up slower than it was sent. *Pop Changes* is 70 → 77 BPM on the sender's phone, and landed as
59 → 65. Nothing on the other phone said so: the preview prints what will land (0393 D2), and it was true. A teacher setting 70
would have had to notice that the student had 59.

The tempo a teacher sets is part of the exercise. How fast somebody can play it isn't. The app keeps both in one number.

## Decision

**D1. A drill goes with the tempo you practise it at, as somewhere to start.** It lands as the drill's tempo, with nothing to say
anybody measured it, so the receiver has no rating and no progress on it, and their first run is what measures it.

**D2. The warm-up is worked out again on the other phone**, under that tempo, as it is for any drill whose tempo nobody has
measured. One you've moved by hand doesn't cross. A reach or a back off you've set does, as before.

**D3. The send screen says it goes.** *Goes with it* ends with *"Each exercise goes with your tempo for it, as a place to start"*, unless
nothing in the routine has a tempo. *Stays with you* said *"the speeds you've reached"*, and now says *"Mastery, and your
progress"*.

**D4. Loops are as they were.** A loop you send goes with the speed it's set to, and the command tempo you've reached on it stays
(0236 D4). Nobody was asked about those, and a loop's speed was already the one it plays at.

## Not chosen

- **Sending it as a measured tempo.** The receiver's exercise would say they'd reached a tempo somebody else had. That's what 0188 D5
  is for, and it still holds.
- **A field of its own in the file, "the sender's tempo".** An older Red Moon would ignore it and go on landing the warm-up. The tempo in
  the field every version already reads works on all of them.
- **Asking each time you send.** One more question on a screen that's about what goes, for something you'd nearly always want.

## Consequences

- An older Red Moon that opens a new file gets the sender's tempo too, since the field is the one it always read.
- Files and links already sent say what they said. They land at the warm-up.
- The words sent with a link can give a shorter time than the sender's own screen, when the sender's warm-up starts lower than the one worked
  out for the receiver. It's still the time the receiver's screen will show.
- A drill passed on goes with the tempo of whoever passed it on.
