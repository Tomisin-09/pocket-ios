# ADR 0434 — Find a triad, and stay in position

- **Status:** Accepted 2026-12-31. Tomisin: *"I also want to explore more triad puzzles. Something like find the 2nd inversion G triad on the
  D-G-B strings. Or something like within a section of the fretboard lets say 3-7, complete a I-V-vi-IV in c major, with the respective triads in
  the G B e strings."* I answered with a plan that has both, D1 and D3 as they're written here, and they approved it. The calls marked **mine**
  were made while building, for Tomisin to confirm or overturn. Built on `pocket-632-find-a-triad-and-stay-in-position`.
- **Date:** 2026-12-31
- **Amends:** ADR 0378 — **D2**: *Triads* asks for the shape as well as its name, on the strings you pick, and can ask only minor chords. *Stay
  in position* joins the Fretboard group: fifteen puzzles. **D9**: the other fourteen are the plan. **D12**: a bass has one set of three strings,
  its A, D and G, so neither puzzle asks it which. · ADR 0379 — **D7**: the other fourteen are the plan. · ADR 0380 — **D6**: the planner takes a
  question of
  *Stay in position* to last about 30 seconds, not 12. · ADR 0404 — **D6**: fifteen puzzles in four groups. · ADR 0418 — **D3**: *Stay in
  position* has a guide, and *Triads*' has a tip for finding one. **D5**: the other fourteen's guides are the plan with them.
- **Relates to:** 0313 (the triads on three strings, whose shapes these are) · 0378 D5 and 0404 D1 (what's missed comes back while the settings
  would ask it) · 0379 D4 (*Every place*, whose taps and *Show the rest* these borrow) · 0404 D2 (a neck you tap shows only the frets in play) ·
  0218 D1 (the common progressions) · 0070 (nothing here listens to playing)
- **Schema:** none. The puzzles' settings gain six keys, a missed *Triads* question one (`asksFor`), and *Stay in position*'s questions are a new
  kind. Older settings and questions read as they did (D1).

## Context

*Triads* showed three notes and asked which inversion they were. That's reading a shape. Playing one is the other way round: you know the chord,
and your hand has to find it. And a triad is worth knowing on three strings because the next chord is close by, which no puzzle showed.

## Decision

### D1 — *Triads* asks both ways, on the strings you pick

*Ask for* is **Name it**, **Find it** or **Both ways**, and *Strings* is any of G-B-e, D-G-B and A-D-G, one at least. *Find it* says *Find G's 2nd
inversion* and *On the D, G and B strings*, shows seven frets with those three strings lit (D2), and the player taps its three notes in any
order.

- A note found turns green and says what it is to the chord: R, 3 or 5. A fret on those strings that isn't in the shape is struck through, marked
  the same way, so a wrong 3rd shows as the ♭3 it is. A fret on any other string only plays.
- *Found 1 of 3* counts them, and **Show the rest** counts as a miss, as in *Every place* (0379 D4).
- *Chords* is **Major and minor**, **Major only** or **Minor only**. The first two were there already (0378 D2). Tomisin asked for the third the
  day this was merged: *"one more change I'd like to make is a minor only option. Right now it's major only or major and minor, I feel it would be
  beneficial to have minor only as an option"*. Set to it a round asks no major chord, one missed before waits (0404 D1), and its quickest time is
  its own (0435 D3). A build from before it reads it as *Major and minor*. Built on `pocket-637-triads-minor-only`. The third row pushes
  *Strings* under the edge of the sheet on an iPhone SE, until you scroll. One line of three buttons, as *Ask for* has, would have kept it in
  view. Tomisin, the same day: *"Leave it as it is"*.
- **A new list starts on *Both ways*,** and so does one whose settings have never been changed, since there's nothing kept to read. Settings kept
  before this read as *Name it*, and so does a saved round, so nothing the player has set up or put in a routine starts asking something else
  (**mine**).

### D2 — On seven frets, with the shape somewhere on them

It first showed the whole neck, and the shape was right anywhere on it. Tomisin, the day after, with a picture of it upright and one on its side:
*"I'm finding that the fretboard display is a bit too squished together for these triads questions, unless full screen is turned on. But even then
when the question is answered and the feedback is given it becomes squished again. This is tolerable for a mode like name the notes where a user can
set the fret range to the whole neck but I feel like for these exercises, the whole fretboard doesn't need to be shown"*. On an iPhone 17 thirteen
frets are about 27 points each upright, and 28 on its side once the answer is beside them. Apple asks for 44 (0404).

So it shows seven frets, as *Name it* does, and the same seven with the answer. On that phone they're about 50 points each, either way up.

**Which seven is mine.** Frets 3 to 9 wherever the whole shape is on them, and otherwise the end of the neck it's at, 0 to 6 or 6 to 12. *Name it*
has its shape in the middle, and here that would give it away. In one question of five, a player who knows the shape and not where its root is would
have one place to tap. On these three there are always three or more.

Two shapes can be played twice, on three open strings and at the 12th fret: G's 2nd inversion on D-G-B, and Em's 1st on G-B-e. It can ask for
either. The other isn't on the frets shown, and the answer says where it is.

Twelve of the 216 can't be played up to the 12th fret at all: low down they'd need a note below the nut, and up the neck the 13th fret. C minor's
2nd inversion on G-B-e is one. They're never asked. Built on `pocket-640-find-a-triad-on-seven-frets`.

### D3 — *Stay in position*: a progression, three strings, five frets

*Find the C chord*, then the G, the Am and the F, all on three strings and inside five frets. The player sets:

- **Chords:** the common progressions, or four chords from I, IV and V, those and the vi, or all six, as *Fill the gaps* has them. A seventh is
  asked as its triad.
- **Keys:** the common ones or all twelve.
- **Strings:** one set of three.
- **Where:** *Anywhere*, a new spot each time, or *One spot*, frets 3 to 7 until you move it.

A question is asked only where every chord has a shape in the spot. On G-B-e and D-G-B each of the nine spots holds every common progression in at
least three of the six common keys. A-D-G needs a sixth fret for that (**mine**): with five, some spots have no key for some of the progressions.

### D4 — One chord at a time, and the last one stays in view

- The chords sit in a row at the top. Find a chord's three notes and it sounds, its place in the row fills, and its shape stays on the neck as
  outlines while the next is looked for. That's the point of the puzzle: how little has to move.
- A note that isn't in the chord is struck through. The marks go once that chord is found, so the next one starts on a clean neck, and they're
  back when the answer shows the chord again. A right note that no shape in the spot uses is heard, and left at that. The guide says why.
- **One wrong note makes the whole question a miss** (**mine**), as in *Finish the scale*. The player still goes on to the last chord.
- **Show the rest** gives the question up. The notes found stay found, and a chord only half found is finished where it was begun.
- At the end the progression plays through, the neck following it, and a tap on a chord in the row shows its shape. The one on the neck is ringed
  in the row, and it stays there however the playing stops. The answer says how far any one string had to move: never more than four frets, and
  in nearly three questions in four no more than three.

### D5 — Each has its guide

*Stay in position*'s guide walks through I–V–vi–IV in C and says what moves at each step. *Triads*' has a tip for finding one. Every fact in them is
tested against every shape or question it's said of (0418 D6). Two were too strong when they were first written: that the next note is a fret or
two away, and that the notes two chords share can stay where they are. Inside a spot about one shared note in six has to move, and about one of
the others in seven goes further than two frets, so they say *often* and *usually*.

### D6 — On the plan, and what it works on

*Stay in position* is on the plan, as every puzzle but *Name the note* is. Saved as an exercise it works on chord construction, as *Triads* does.
A question of it is nine to twelve notes to find and then a progression to hear, so the planner takes it to last about 30 seconds, where a
question of any other puzzle is 12 (**mine**). At 12, a block given ten minutes would have run for more than twenty.

## Rejected

- **A puzzle of its own for finding a triad.** It's the same thing to know, asked from the other end, and *Find the note* and *Numbers in a key*
  already ask both ways from one row.
- **The whole neck, and the shape right anywhere on it.** It was built that way first, and the frets were too narrow (D2).
- **Seven frets with the shape in the middle of them.** They'd say where it is (D2).
- **Five frets on every set of strings.** The questions would have had to leave out progressions depending on where the hand was.
- **Showing the whole key inside the spot.** Then the answer is on the screen. The scale around a chord is its own puzzle.

## Consequences

- `ShapeHunt` is a shape being looked for, and `StayHunt` a row of them. *Chords in the scale*, if it's built, can use the first.
- The names are working names, as the others are (0378, Open).

## Verification

- **Every question there is.** `QuizFindTriadTests` and `QuizStayInPositionTests` go through every triad on every set of strings, and every common
  progression in every key and spot, on a guitar and a bass: each one asked has a shape for each chord, and no right note is struck. *Find it*
  always has the whole shape on the seven frets it shows, and at least three places it could be. In a spot, every place a chord can be played is
  right. `QuizGuideTriadFactsTests` holds the guides' facts to the same shapes.
- **How wide a fret is.** `QuizNeckFitTests` holds all three stretches to 44 points or more, asked and answered, upright and on its side.
  `QuizTriadUITests` reads it off the screen, and that the answer has the frets the question did.
- **On the round's own model** (`QuizTriadModelTests`): each tap is heard once, a wrong fret makes a miss, *Show the rest* finishes the shape that
  was begun, a chord in the row gives nothing away before the answer, and after it the neck stays on the last chord heard.
- **Driven** (`QuizTriadUITests`): *Find it* and *Stay in position* set up on their sheets and played, on two iPhones. Looked at on an iPhone 17
  Pro, the smallest iPhone and an iPad, in light and dark, at the largest text size, on its side, and with a bass. Looked at again in all
  those ways with its seven frets, on an iPhone 17, an iPhone SE and an iPad.
- **Read before it was pushed** by an agent that hadn't seen it built. The ring in the row, the marks that come back, the 30 seconds and the
  softer words in the guide came from that.
- **Twenty-three faults were put in one at a time or a few together,** and each failed its own check. Eight more went in with the seven frets,
  the whole neck and a centred one among them, and so did they.
- **What's saved, both ways.** Today's `main` and this wrote 840 and 900 questions, their settings and saved rounds, and each read the other's. This
  reads all of `main`'s, unchanged. `main` reads all of this one's but *Stay in position*, which it leaves alone, as it does any puzzle it doesn't
  know, and it asks a *Find it* question by its name.
- **Not tried:** a real device, and VoiceOver by ear.
