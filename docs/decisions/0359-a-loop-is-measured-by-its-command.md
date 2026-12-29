# ADR 0359 — A loop is measured by its command, and the song player sets it in one tap

- **Status:** Accepted. Tomisin, 2026-12-12: *"the command tempo should represent the max speed at a
  clean level, mastery adds an unnecessary dimension … we should scrap mastery at a song player
  level. however for drills and exercises it provides a useful measurement for how that drill went
  and at the end of the day, it leads back to the command tempo"*, and *"there should be an easier
  way to establish a command tempo, without having to go into the loop settings"*. The placement was
  chosen the same day on the canvas *Setting command tempo on the song player*
  (https://claude.ai/artifact/E7t3UAWm6Cu6TmmyqGeGei): **C, a command line**. Also decided that day:
  a drill's Done card keeps its rating (D5), and the ratings already given simply stop showing (D2).
  Built on `pocket-535-command-not-mastery` in three slices (below). Details settled during the build
  are marked **Decided in the build**, for review.
- **Date:** 2026-12-12. D14 was added on 2026-12-27.
- **Amends:** ADR 0036 (a loop's `mastery`, and the song's average of it, stop being a measure;
  `commandTempo` is the one, D1, D2) · ADR 0039 (the loop row keeps its command badge and loses its
  dots, D1) · ADR 0250 D8 (the song's speed line stands alone on the title strip, D1), D9 (Song
  details lose the Mastery row and *N of M loops rated*, D1), D10 (*Mastered* reads the measured
  command alone, D12) and D1, D7 for loops (nothing is left to set aside, D5) · ADR 0258 (the Song
  details header, which it gave the dots and their count, keeps the speed line alone, D1) · ADR 0260 D3 (a finished song ramp asks for
  the fastest clean step, D6) · ADR 0042 (the compact speed bar carries the command line while a
  loop is armed, D3) · ADR 0169 (its loop half: a loop's rating is no longer stamped, D5; the
  exercise half stands) · ADR 0072 (a loop's need is its distance from full speed, D11) · ADR 0117
  (*loops mastered* counts loops at full speed, D12) · ADR 0035 (the Songs library's Mastery
  grouping becomes Speed, D7) · ADR 0056 (the Loops library's Mastery sort goes, D8) · ADR 0187 (a
  loop's context leaves out its stored rating, D13)
- **Relates to:** 0070 (the app never grades, and never sets command on its own, D4) · 0134 (the
  Done card's lean by rating, unchanged, D5) · 0333 (the warm-up follows command; the tap writes
  through it, D4) · 0348 (the Done card's tempo card, unchanged) · 0019 (the Undo toast) · 0124 (the
  speed bar's row, unchanged) · 0013 (the automator) · 0353 (the metronome's own ramp, untouched)
- **Schema:** none. `Loop.mastery`, `masteryAtSpeed` and `previousMastery` stay, unread (D2).

## Context

The song player showed two measures. Dots on its title strip were the average of the song's loop
ratings (0036), with the slowest loop's speed under them (0250 D8). Each loop row had dots and a
command badge (0039). ADR 0036 meant them as two axes, cleanliness and speed. Since 0169 and 0250,
though, a rating belongs to the tempo it was given at, and is set aside when command moves. In
practice the two had become one claim, *clean at this command*, said twice.

On a song the record is the finish line. A loop you play cleanly at 100% is done, and below that the
command says how far there is to go. Exercises are different: they have no record to reach, and
their rating keeps its job. They are out of scope here.

Setting a loop's command took its edit sheet (hold the row, then the Command stepper) or a drill's
Done card. The song player, where loops are mostly played, had no quick way to say *that was clean
at this speed*.

Three placements for a one-tap control were drawn on 2026-12-12: A, the presets row; B, Repeat's
slot; C, a line of its own. Tomisin chose C.

## Decision

### D1. Command is a loop's measure, and ratings leave every song and loop surface

For a loop, the command is the fastest speed you play it cleanly, as a percent of the record. It is
the only measure a loop or a song shows. The dots go from:

- the song player's title strip and its loop rows,
- Song details: the header line, and the Progress screen's Mastery row with *N of M loops rated*,
- the Songs library's cards, the Loops library's rows and Home's song and loop cards,
- the loop's edit sheet, which loses its Mastery field (D10).

What stays is each loop's command badge, and the song's speed: *slowest 70%*, or *full speed*
(`SongSpeed`, 0250 D8). That becomes the song's one progress line wherever the dots were.

**Decided in the build:** Song details' header says *Not measured* for a song whose loops have no
command yet, and nothing for a song with no loops, where there is nothing to measure. The Progress
screen's first row is **Speed**, *Not measured* until a loop has a command, and *Slowest loop* names
the loop alone, since its speed is the row above; the footer says what the speed is (D13).

### D2. The ratings already given stay in the data and stop showing

No migration. `Loop.mastery`, `masteryAtSpeed` and `previousMastery` stay in the schema and in
archives, so a file from an older build still opens here, and one from this build still opens in an
older one. Nothing on screen reads them, and after D5 nothing writes them either. `Song.mastery`,
`ratedLoopCount` and `MasteryRollup` go: they were derived, never stored.

### D3. The song player's command line

While a loop is armed, the speed bar gains a line under the slider:

- On the left, *Command 85%*, or *Command —* when the loop has none yet.
- On the right, **Set 92% as command**, a capsule in the Practice colour (as the automator's button
  is), while the playing speed (in whole percent, as the badge rounds it) differs from the command.
  When they agree it reads **At command**, with a seal.

It shows in portrait and in landscape. In landscape the bar grows by a row, about 35 pt: the words
are worth it, and landscape is where a loop gets played over and over. The presets row is unchanged
and still portrait only (0042). With no loop armed there is no line, since the whole song has no
command of its own.

**Decided in the build:** a backing track gets no line either. It is played along to rather than
practised (0135), which is why the song's speed already leaves it out. (**Reversed by D14:** it has
the line.) The capsule is drawn at the preset pills' size, so the bar is as tall as the canvas
showed, but it answers a tap over 44 pt.

### D4. *Set as command* writes what the Done card writes, with Undo

The tap writes the playing speed's whole percent as the loop's command, through the same paths the
Done card's tempo card lands by:

- above the old command it **raises**, carrying the warm-up up in proportion (0333 D1);
- below it, it **settles**: the warm-up comes down in proportion and a backoff pin the new command
  has caught up with is cleared (0134);
- with no command yet, it raises.

A toast says *Command set to 92%* over *Verse riff · was 85%* (*· first command* when there was
none), with **Undo**. Undo puts the loop's tempos back exactly as they were: the command, the
warm-up and both pins. The app never sets a command by itself (0070); the tap is the player saying
*that was clean*.

### D5. A drill's Done card keeps its rating, and the rating describes the run

On a loop drill (from the Loops library, or a routine's loop block), *How clean did that feel?*
stays. It leans the command offer as before (raise, settle or nothing, 0134 §2; held once the card is
switched on, 0348 D1–D2). That is how a rating leads back to command.

It is no longer stamped on the loop (`Loop.rateMastery` goes), so the card opens blank every run
rather than showing the last rating. A loop's command move no longer sets a rating aside, because
there is none to set aside, and the launch backfill (0250 D7) stops touching loops. A note written on
the Done screen still records the run's rating, as it records the tempo it was played at (0250 D6).
A loop note written anywhere else records none.

Exercises are unchanged: their rating is stamped, shown, set aside and planned on as before.

**Decided in the build:** a loop note's rating shows where the note recorded one, on its row and in
its editor, and nowhere else. A loop's journal page compares its first and latest command alone,
*75% → 90%*: only a Done screen's note records a rating now, so the two ends would often show dots on
one side only. `Loop.moveCommand(to:)` stays the one door a command moves by, writing the command
alone. Neither undo, D4's toast or the edit sheet's, puts a rating back, since nothing on screen sets
one.

**Found in the build:** a copy the song map made stays the map's to shift or remove until it has
practice history (0310 D5), and a rating counted as history. A loop rated before this still counts.
A Done-card rating now leaves no trace on the loop, so a copy run as a drill with no note reads as
untouched, as an unrated run already did.

### D6. The automator asks for the fastest clean step

When a song ramp plays out (0260 D3, *Finished*), the hero asks *Which was the fastest step you
played cleanly?* over one chip per plateau, holding the ramp's own speeds. Nothing is picked for
you, so until a chip is picked *Run again* is the only button. A pick lights that stair, and brings
**Set 92% as command**, in the Practice colour, above **Run again**. The button writes through D4,
then closes the sheet, and the player's toast confirms it with Undo. Editing a field still returns
the sheet to *Idle* (0260 D3), and the chips go with it.

**Decided in the build:** the canvas asked *Which step was the last clean one?* The sheet asks for
the **fastest** instead, because a ramp can run down as well as up, and on a ramp down the last
step is the slowest. A pick that is already the loop's command says so (*92% is already the
command*, with the seal) and leaves *Run again* as the one button, as the speed bar reads *At
command*: a button that wrote nothing would close the sheet with no word of why. One chip is shown
per whole percent, so a fine ramp that plays 70.2% and then 70.4% offers 70% once.

### D7. The Songs library groups by speed

The *Mastery* grouping becomes *Speed*. Its sections follow the song's slowest measured loop:
*Under 75%*, *75–99%*, *Full speed*, then *Not measured*, slowest first, as the mastery tiers put
*Needs work* first. The card's colour stripe follows the same four tiers, in the colours the mastery
tiers had (the marker orange, the Library's teal, green, and neutral), and the card's dots give way to
its speed line. A library left grouped by Mastery opens grouped by Speed: the stored value is kept.

**Decided in the build:** the tier edges at 75% and 100%. Inside a tier the songs go slowest
first too, then by title, so the descending flip reads fastest first. At accessibility text sizes
the card's speed line goes under the rest of the card: beside it, the title was squeezed to a few
letters.

### D8. The Loops library sorts by command

The *Mastery* sort goes, and *Command* stays. A library left sorted by Mastery opens sorted by
Command. Its rows keep their command badge and lose their dots.

**Found in the build:** the Loops library's rows already showed no dots, so the sort is the change.

### D9. Home's cards

A song's card shows its speed line where its dots were, and a loop's shows its command (*—* when it
has none). Exercise cards keep their dots.

**Decided in the build:** a song with no measured loop reads *—* too, the em dash an unrated
exercise shows, and VoiceOver says *Not measured* (*No command yet* for a loop). A loop last played
in Improvise still shows nothing: a bed to solo over isn't something you measure yourself on, which
is why its run logs no tempo either. The words sit beside the title, or under it when they don't
fit: at the largest text sizes, beside it, they squeezed the title to *…*.

### D10. The loop's edit sheet

The Mastery field and its *Rated at…* caption go. The Command stepper stays, and its ⓘ says what
command now means: *The fastest speed you play this loop cleanly, as a % of the original.*

### D11. The planner reads a loop's need from its command

For a loop, the need term `1 − mastery/5` becomes its distance from full speed, on the **measured**
command: `(1 − command) / (1 − 0.25)`, clamped to 0…1.

- A loop never measured needs 1, as an unrated one did.
- At 100% or more it needs 0. It is retired, as a 5 was, until its command comes down.
- In between it is a straight line from the bottom of the slider (25%) to the record, which lines up
  with the old scale: 85% weighs as a 4 did, 70% as a 3, 55% as a 2.

There is no stale floor (0169), since a command is always current. Exercises keep their term.

**Decided in the build:** the line's bottom at 25%, the slider's own bottom. The term reads the
measured command, never the effective one, for D12's reason: an unmeasured loop's practice speed
would read as owned. A song run keeps its need of 1.

### D12. *Mastered* means a measured command at full speed

The Practice log's *Mastered* tile counts loops whose **measured** command is 100% or more, by
`SongSpeed.isFullSpeed`, the same rounding as the badge. ADR 0250 D10 read the effective command
because the rating it paired with was given at that speed. Without the rating, an unmeasured loop's
practice speed (1.0 by default) would count every untouched loop as mastered.

### D13. The words, and what the coach is told

The loop's Mastery ⓘ goes. Command's ⓘ says D10's sentence, and Song details' explains the speed
line. The manual's song player, Song details, library and terms pages follow, as does the FAQ. The
AI coach's context (0187) stops sending a loop's stored rating. A note's recorded rating is still
sent with the note.

**Decided in the build:** the FAQ answer quotes a loop's Command ⓘ and an exercise's, since the
Mastery ⓘ it quoted has gone; it still quotes rather than restates (0145 D5). The terms page keeps a
*Mastery* section with no quote: it is the Done card's question, and it is kept on an exercise. The
songs page and the loop sheet's reference, which slice 2 left describing dots and a Mastery row,
follow too.

### D14. A backing track has the line too (Tomisin, 2026-12-27)

D3's build note kept the line off a backing track. In use that read as a missing feature: the one
loop on Tomisin's iPad had just been marked as a backing track, so the song player there seemed to
have no way to set a command, while the iPhone's had. Asked whether to show it there too: *"Yes, show
it on backing tracks too"*.

A command already means something on a backing track. It is the speed the song player and *Improvise*
open it at (0089, 0135), *Put it together* asks for it (0232), and *Edit loop* and a finished ramp set
it. The speed bar was the one place that hid it. So the line shows while any loop is armed, and its tap
writes what D4 says, with the same Undo.

**What stays:** the song's speed leaves a backing track out (`SongSpeed`). A bed slowed down to solo
over says nothing about how fast the song can be played. The planner (D11) and *Mastered* (D12) read
every loop's measured command, a backing track's included, as they already did.

**Tried by Tomisin, 2026-12-29, and working:** the line on a backing track slowed down, its button, and *Improvise* opening it at
that speed.

## What this leaves alone

- **Exercises:** the rating, its dots, the stamp, the set-aside, the planner's term and the Done card.
- **The journal:** notes keep the ratings they recorded.
- **Archives:** they carry the loop fields as before (D2).
- **The metronome's ramp** (0353): it has no loop and no command.
- **The send screens:** *Mastery, and the speeds you've reached* is still listed among what stays with
  you. It is true of a routine's drills, and of a loop's old rating, which stays too.

## Slices

All three land on one branch and in one pull request, so `main` never shows a song's dots in one
place and not in another.

1. **The song player:** D1 on the player (the title strip and the loop rows), D3, D4 and D6.
2. **The other surfaces:** D1 everywhere else, and D7–D10. D13's Command ⓘ and Song details' words
   came with them: D10 changes the ⓘ, and the Progress screen's footer had to say what the speed is.
3. **The logic:** D2's derived code, D5, D11, D12 and the rest of D13.

## Alternatives rejected

- **A, the presets row.** The capsules would replace 0.25×, 0.50× and 0.75× while a loop plays. It
  is tight on the narrowest phones and at larger text, and landscape has no presets row, so it has no
  door there.
- **B, Repeat's slot.** It costs no space and works in landscape, but an icon alone has to be learnt.
  It also makes one button two controls, Repeat or Set command, depending on whether a loop is armed.
- **A mark on the slider.** The thumb covers about ±14% of the range, so the mark hides just when it
  matters.
- **Keeping a loop's rating as a second axis** (0036's case). On a song the record is the finish
  line, so the speed played cleanly already says it. Since 0250 a rating only ever meant *clean at
  this command*, the same claim twice.
- **Pre-picking the target on a finished ramp.** It would save a clean run a tap, but it puts a
  claim in the player's mouth.

## Consequences

- The song player's title strip shows the song's speed alone, and its rows show the command badge
  alone.
- Two taps set a command from the player: play the loop at a speed, then *Set as command*. A ramp
  sets one from its last screen.
- Pure logic gains tests: the command line's state (D3), the write and its undo (D4), the planner's
  loop term (D11) and *Mastered* (D12).
- The manual's figures of the song player, Song details, the Songs library, Home and the loop's
  edit sheet go stale. They are reshot once slice 2 is built.
