# ADR 0420 — Strings hammered apart, a quarter bend, and a slide off

- **Status:** Accepted 2026-12-28, from Tomisin that day: *"double stop hammer ons/pull offs, e.g. barring the the G and B string on
  the 9th fret and hammering/pulling off on the 10th fret B string and 11th fret G string"*. They asked what else could be better about
  marking techniques, and to the four things put to them said *"yes, build them all on the same branch"*. The calls marked **mine**
  were made while building, for Tomisin to confirm or overturn. **They kept every one they were asked about, on 2026-12-29.** Built on
  `pocket-624-a-tick-for-a-clean-round`.
- **Date:** 2026-12-28
- **Amends:** ADR 0227 — **D5**: a tap can be joined to one before it that holds more strings (D2 here), and a bend gains a fifth size, a
  quarter step (D3). **D9**: a note gains two optional keys, `quarterBend` and `slideOff` (D5). **D10**: a slide out to nowhere (`7\`) is
  lifted (D4), and so is a join from a shape to one of its own strings (D2). A join from a single note into a shape stays out, with the
  rest of D10.
- **Amends:** ADR 0230 — **D6**: hammered on or pulled off, the strings of a shape can each start at a fret of their own (D1). A slide
  still moves a shape as one.
- **Amends:** ADR 0234 — **D5**: the glow gains two motions, a curl and a run off the end (D3, D4).
- **Amends:** ADR 0252 — **D1**: one tap still moves one string; *Another string too?* gives one more its own start (D1). **D2**:
  *Moved into place as one?* is a slide's alone; a hammered shape asks string by string. Two of its parked pieces are built: *Several
  notes, each with its own start*, by another gesture, and *Joins from a chord to a single note*. Its Consequences said the second
  already worked, which was wrong.
- **Amends:** ADR 0288 — **D1**: the sizes are None, ¼, ½, Whole and 1½, and a quarter step has neither *Pre-bend* nor *Release* (D3).
  **D7**: a slide out to nowhere is lifted (D4).
- **Amends:** ADR 0336 — **D6**: a drill's note can hold a quarter bend and a slide off, two more optional keys (D3 to D5).
- **Amends:** ADR 0341 — **D4**, **D9**: a note that slid off can't be held on by a tie (D4).
- **Relates to:** 0225 (the tap is what was heard; nothing is detected) · 0251 (a Legato drill's automatic joins read the same rule) · 0296
  (a bend that slid off isn't there to let down) · 0340 (what *Techniques* says is on the note) · 0381 (a recording can't be bent) · 0394
  D2 (what a sent tab's version number is for) · 0070 (never grades)
- **Schema:** none. Two optional keys inside the JSON of a piece, a written tab and a drill, all three still at version 1.

## Context

The lick, on the neck in *Name the notes*: G11 and B10 on one tap, *Hammer-on*, B9. The B came out right, `9h10`. Tapping G9 then took the
B's start away and gave the G one. *The whole chord moved?* gives every string the same number of frets, so the G started at 10. There
was no way to say it on one tap.

Tapped as two notes it did work: the barre, then B10 and G11 joined to it. But a chord with *one* string hammered out of it didn't. The
rule was that both taps hold the same strings, so the B alone was *not on the same strings* as the barre. ADR 0252 had said that worked.
Nothing tested it.

## Decision

### D1 — Each string from a fret of its own

- **One string is one tap, as before.** *Hammer-on* or *Pull-off*, tap where it started, done. *Another string too?* is then under it: tap
  it, tap where that string started, done. It comes back while there's a string left that could have moved.
- It isn't *keep tapping, then Done*, which Tomisin turned down in October (0252): nothing changes for a chord with one string moving, and
  there's no mode to leave.
- **The rule** (`NeckJoin.leadInsFit`): the strings that move are all hammered or all pulled, each any distance. A slide where every string
  moves still goes the same number of frets, the way a hand slides.
- **The line names each one:** *G and B strings hammered on from fret 9.* · *G string pulled off from fret 11, B string from fret 10.* ·
  *B string hammered on from fret 9; the G string held.*
- *Change where it started*, with strings told apart, changes the one you tap and leaves the rest.
- **Joined from the tap before, then heard as one:** *Heard as one?* asks string by string too (**mine**). It was *Moved into place as
  one?*, which could only shift them all alike. A slide keeps that.

### D2 — One string of a chord that's still ringing

- Heard as two notes: tap 1 is the chord, tap 2 is the string that moved, alone. It joins from the chord: a hammer-on, a pull-off or a
  slide. The tab is `B|-9h10--|` over `G|-9-----|`.
- **The rule** (`NeckJoin.check`): every string of this tap was on the one before. That one can hold more.
- One note into a chord still doesn't join. The chord's other strings have nothing to come from.
- On the neck the *h* sits between the two frets. Where that would put it over the ringing string's number, it moves aside.
- **The string that's still ringing, placed again,** stops the join, since it didn't move. The line says so and one link fixes it (**mine**):
  *G9 hasn't moved from note 1. Still ringing?* **Take G9 out**.

### D3 — A quarter bend

- *Bend* is None · **¼** · ½ · Whole · 1½. ¼ is the blues curl: pushed a little sharp, short of the next fret.
- **It's named by its own fret** (**mine**), since it reaches no other note. The tab writes `7b¼`, the line says *bent a quarter step*.
- **No *Pre-bend* or *Release*** (**mine**): it's only ever curled up. Choosing ¼ clears both, and the next note isn't offered *Release*.
- It's drawn as a short curl off the note with ¼ at its tip, and no ghost. The glow leans halfway to the next fret and stays there.
- **Hear** plays its fret, as a recording can't be bent (0381).

### D4 — Slide off

- **\ Slide off** sits beside **~ Vibrato**, on a row under the bend (**mine**: *Vibrato* was on the row with *Pre-bend* and *Release*).
  Turned on, it goes down the neck, the usual way, and **Down | Up** appears (**mine**).
- **It takes the whole chord**, whichever note is ringed: a hand slides the shape (0252 D1). An open string has no finger on it, so it stays.
- The tab writes it last, `7\`, `7/`, `7b9~\`, and the two dashes after it keep it apart from a slide to the next note, `9\7`.
- **The next note has no fret to come from**, so it can't be joined to it or tied on, and the line says why. A join or a tie already there
  goes, as one that stops fitting always does. *Tie* at the empty + is off after it. In a Legato drill the next note is picked.
- **Hear** plays the note and leaves the slide out, as it does a slide in.
- It's drawn as an arrow out along the string with the mark on it, under the string, or over it when the note was slid or hammered in on
  that side. On the run screen it's there while the note is being played, and stops at the board's edge. The glow runs along the string
  and goes out.

### D5 — What's stored

- `"quarterBend": true` and `"slideOff": "down"` or `"up"`, written only when set, the same in a piece, a written tab and a drill.
- **A quarter bend isn't a size of `bend`.** That key is a number of semitones that older builds read, and a quarter step is none.
- **An older build** drops both and keeps the fret, which is how each is named here. It reads the strings' own starts and draws them, and its
  next change to that note drops them, as it needed them all to move alike.
- A way off this build doesn't know reads as none. In a drill it's kept as text, so it can't stop the rest of the drill opening.
- **No version number is raised.** 0394 D2 says a later mark raises a tab's own, so that a build that would drop it refuses it instead. No
  version on sale opens a sent tab: 1.7 will be the first, with these in it. Once it's out, the next mark does raise it.

### D6 — In all three editors

*Name the notes*, *Write a tab* and *Draw your own* share the neck (0336), so D3 and D4 are in all of them (**mine**, for Draw your own).
A drill holds one note a slot, so D1 and D2 have nothing to do there.

A fifth size made the *Bend* row too wide for one line at the larger text sizes, and *Into it* already was at the largest. Both ran off the
side of the screen. They now take as many rows as they need, with the name over them. At the ordinary sizes nothing moves.

## Not decided here

- **A hammer-on from nowhere:** a note tapped on by the fretting hand, never picked.
- **A slide into the first note in Draw your own,** where a drill's note has no start inside it (0336 D5).
- **Chords in Draw your own.**
- Trills, palm muting, harmonics and tapping stay out (0227 D10, 0252).

## Rejected

- **Working the second string's start out from the first**, as a barre would have it. A start isn't always the barre (0252's Context).
- **A slide off for each string.** Two strings leaving in different directions isn't something a hand does.
- **Telling the player to tap the ringing note twice** to take it out, as the first draft of D2's line did. When that note was already the
  ringed one, the first tap took it out and the second put it back. One link does it every time.

## Verification

- `DoubleStopLegatoTests`: the lick on one tap and back again, tap by tap, with its tab and its words; when another string is offered; a
  ringing chord; the string taken out; the *h* clear of a ringing string's number.
- `QuarterBendTests`, `SlideOffTests`: the names, the tab, the glow, the words, what's stored, what odd or older data reads as, and what
  the next note can do.
- `SharedToolkitTests`: a tab with all three arrives whole, and one that slides off a way this build doesn't know is refused as newer.
- Each was seen to fail without the change it's for, except two that hold what was already so: a shape with two starts comes back as it
  was saved, and *¼* is as wide as a digit in the tab's font.
- What an older build reads (D5) was asked and not assumed: `main`'s own reader was given the JSON this writes, for an answer on the neck
  and for a drill's note.
- **Tried by Tomisin, 2026-12-29, all working:** their double stop on one tap and back again, the lick by ear on a real loop, a string out
  of a ringing chord, the quarter bend, the slide off, both on a running board, and the *r* on one string alone. VoiceOver on *Another
  string too?* and *Slide off* is for the accessibility review (`docs/backlog.md`).
