# Practice

Reached from the `Practice` card on Home.

Without the plan, Practice shows what the plan adds. Any routine or exercise somebody has sent you stands
above that, under `Sent to you`: tap one to read it.

## The hub

<!-- shot: reference/practice-hub | role: screen
     | alt: The Practice hub with the Start today's session button, then the Routines, Exercises and Loops shelves, each with an All link
     | state: seeded library, Practice hub, routines present -->

A button and three shelves. Each shelf is one row; swipe it sideways for more, and its `All` link
(with the count beside it) opens the whole library.

- **`Start today's session`**, subtitled `Choose how long you have`, opens Today's session. It is
  the same button as Home's. When you have started a session and not saved it, a slim row under the
  button carries its name over `Not saved yet`, and opens it, with `Save` in its toolbar. With no
  such session there is no row.
- **`Routines`** — up to three of your saved routines, favourites first, then the ones you played
  most recently, then `New routine`. The **play** button starts one; the rest of the card opens
  it. Each shows its blocks and length, then its next reminder if one is on, otherwise how many
  times you have practised it and when.
- **`Exercises`** — a tile for each kind of drill you have, in the same order as the New exercise
  list, with `New exercise` at the end. A tile opens that kind alone: a card with its one-line
  description and `New`, which starts a drill of that kind without asking which kind, then the
  drills themselves.
- **`Loops`** — a tile for each song with loops, the song you practised most recently first. A
  tile opens the loops library for that song alone.

<!-- not-in-source: "Not saved yet" — the line is assembled with the session's length and when it
     was started, so it is never one literal. -->

## `Today's session`

- **`How long have you got?`** — three buttons, `Quick`, `Focused` and `Full`, each with its
  minutes and what it is built as, such as *A warm-up, six blocks and a play-through*. Tapping one
  builds the session and opens it on the review screen. The one matching how long you said you
  practise most days carries `Your usual`.
- **`Away from your instrument`** — a switch, with `Built from your loops and saved puzzles` under
  it. With it on, each length says how many blocks of listening work it builds. It resets each time.
- **`Shaped by`**, pinned at the bottom — a sentence saying which goals the session will follow, and
  `Edit goals`, which opens the Goals sheet.

The review screen and what happens when nothing resolves are in [Today's session](../sessions.md).

## `Goals`

<!-- shot: reference/long-term-goals | role: screen
     | alt: The Goals sheet on its Long-term tab, with the Use for this session switch, a numbered list of goals each showing its skill count, and Add a long-term goal below
     | state: seeded library, Today's session ▸ Edit goals ▸ Long-term, two goals ranked -->

A sheet with two tabs, **Today** and **Long-term**, each showing how many goals it holds, and `Done`
in its toolbar. At the top of each tab is one switch, `Use for this session`, with a line under it
saying what that list does: today's goals are *Dealt first, before your long-term goals*, the
long-term ones *Dealt in this order, after today's goals*. Switched off, the line says the session
leaves that list out. The tab you are looking at decides nothing; the switches do.

<!-- not-in-source: 'Long-term' — the tab reads Long-term with its count after it, so it is never one
     literal. The same goes for Today. -->

**Today** lists the goals you set today, newest first, each row with `Make long-term`, and
`Add a goal for today` below them. Swipe a goal to delete it. With none, it reads *Nothing set for
today. A goal here steers just today's sessions, then clears itself overnight.* The footer says
*Today's goals clear themselves overnight. Make one long-term to keep it.*

**Long-term** is the ranked list: a numbered list under `Ranked`, each row carrying the goal's name
and its skill count, plus its target song when it has one, or for a set how many songs it holds.
Below them, `Add a long-term goal`. Its starting points add `Prepare a set` to the shared list. A
set's editor has a `Songs` section instead of a target song, with `Choose songs` to tick several at
once.

Beside `Ranked` is `Reorder`, which is off until there are two goals to reorder; while you drag it
reads `Done reordering`.

With none, the tab reads *Nothing here yet. A long-term goal is something you're working toward with
no deadline attached. The higher it sits, the harder it pulls when a session is built.* The footer
below the list says *Order them however you like. The top of the list pulls hardest when a session is
built.*

There is a ceiling of ten. On reaching it the `Add a long-term goal` row goes away, `Make long-term`
on the Today tab is unavailable, and the footer says *That's 10, the most a ranking stays meaningful
at. Mark one met or delete one to add another.*

Goals you have marked met collect under `Met`, footed *Kept here, and no longer shaping new
sessions.* Procedure is in [Today's session](../sessions.md).

## `Routines`

<!-- shot: reference/routines-library | role: screen
     | alt: The Routines library listing four routines, each with a play button, its blocks and rests and its length, and under the one that has been run, how many times and when
     | state: seeded library, Practice ▸ Routines, at least one routine run before -->

A list of routines, each row carrying its name and what it is made of — `4 blocks · 2 rests` — with a
**play** control on the row itself and the routine's estimated length. A routine that estimates at
nothing carries no length. The toolbar carries `List options` then `New routine`, in that order.

Once a routine has been run, a second line underneath carries how many times it has been practised
and when it last was.

The list holds the routines you have saved. A session from Today's session or a quick session that
you started and did not save is not on it, and not in the count on Practice; it is on the Today's
session card, and in Jump back in on Home, until the next one replaces it. See
[keeping one](../sessions.md#keeping-one).

<!-- not-in-source: "4 blocks · 2 rests" — counted per routine at render time, so the row's summary
     is never one literal. The words either side of the counts are. -->

`List options` holds `Sort by` — `Recently Added`, `Name`, `Last Practised`, `Length` — with
`Order`, the `Favourites only` filter, and `Generate a quick session`, which skips the goals
entirely. A search field above the list matches a routine's name and its description.

Tapping a row opens the routine, where its blocks are listed under `Practise` and can be reordered,
added to and removed. Above the blocks it carries its description under `About` — read-only, and
drawn only when there is one to draw, until `Edit` turns it into a field. Below the blocks, under
`Progress`, a saved routine states its `Estimated length`, its `Last practised` date and how many
times it has been practised. Below that it carries a `References` section — read-only until you tap
`Edit`, which is what puts `Add a link` on it, the same gate the blocks are behind. See
[where you learned it](../references.md). A generated session that has not been saved yet does not
show the section at all. Procedure is in [routines](../routines.md).

A saved routine's toolbar carries a share control beside `Edit`, `Send this routine`, which opens
`Send this routine`: `Link` or `File`, `Sent as`, `Goes with it` and `Stays with you`, with `Cancel` and
`Send…` in the bar. On a routine whose blocks play a song or a loop it also has the `Include the songs`
switch and the `Songs` it would carry with how many loops each has (their loops and markers go, their
audio doesn't), and `Stays with you` is headed by `The songs’ audio files`.

## `Exercises`

<!-- shot: reference/exercises-library | role: screen
     | alt: The Exercises library with drills grouped into collapsible template sections, each row showing its name and command tempos
     | state: seeded library, Practice ▸ Exercises, the first-run drills present -->

Drills grouped into collapsible sections by **template** — the kind of drill they are — with a count
on each header. A row shows the drill's name and its tempo line: `Command 90 → 95 BPM · 16ths`, which
is the command tempo, the reach above it, and the rhythm. With the reach switched off the reach
drops out: `Command 90 BPM · 16ths`.

<!-- not-in-source: "Command 90 → 95 BPM · 16ths" — assembled from the drill's own numbers, and the
     rhythm clause drops out entirely on a drill that states no note rate. -->
<!-- not-in-source: "Command 90 BPM · 16ths" — the same line for a drill with Reach off (ADR 0221 D6). -->

The toolbar carries `List options` then `New exercise`. A search field above the list prompts by name.

**More sections can exist than the create sheet offers.** Grouping covers every template the app has
ever had, so a drill made under one that has since been withdrawn still lists under its own heading,
still opens and still runs. Withdrawing a template from the picker never reaches backwards into a
library. The ten you can create today are listed in [exercises](../exercises.md).

### The run screen

Opened by tapping a drill.

- **The shape** — a fretboard, a chord progression, a strum lane — is drawn at the top, if the drill
  carries one. Many do not.
- **`Practice Settings`** is a row that sums up the run and opens a sheet: the staircase at the top,
  lighting the open row's phase, and under it four phase rows — `Warm-up`, `Command`, `Reach` and
  `Back off` — each with a one-line summary, and a switch on every row but `Command`. `Done` closes it. Tapping a row opens it: `Start at`, `Steps` and
  `Each step` in the warm-up; `Tempo` and `Hold` in command; `Tempo`, `Steps` and `Each step` in the
  reach; `Settle at`, `Steps` and `Each step` in the back off. A `Reset to auto` button appears once
  you have overridden the reach or the back off. While `Backing` plays chords of the drill's own, a
  `Keep in step with the chords` switch sits under the rows, with a line saying what the holds go by.
- **`Backing`** is what plays under the drill, with one row naming the meter, what differs from it,
  and the drone, the chords, the drums and the drill's own notes that play. The row opens the band sheet
  for the drill, on `Click`, with the pages `Mix`, `Click`, `Drone`, `Chords` and `Groove`, and `Notes`
  where the recorded guitar can play the drill. `Click` is `Time & feel`:
  the beat row (`Tap a beat to change it`), then `Time signature`, `Grouping`, `Subdivision`,
  `Pattern` and `Swing`, without the metronome's `Click withdrawal`. On a strum drill whose click
  plays its pattern, the row says `Plays the strum pattern`. `Drone` has `Follow the drill's key` on
  a drill that marks one; `Chords` has `Follow the drill's chords` on a drill with chords of its own.
  `Notes` is one switch, `Play the drill's notes`.
  Under the row: `In a routine this plays as saved. Change it here.`
  The section is left out when the drill is a block in a routine.
- **The staircase** shows the tempo plan as steps, lighting the open row's phase, with the run's
  length under it.
- **A `Journal` and `Takes` bar** holds what you have already written and recorded against this
  drill.
- **`Start training`** commits and runs. Beside it, the **record** control arms a take.
- **`Exercise details`** — the ⓘ — opens the drill's reference sheet, with the share control at the
  top left: its name and description under `About`, kept when you tap `Done` (change one and a `Cancel` takes the
  share control's place until then), then a row each for `Progress`, `Songs`, `References` (a `Where you learned it` section
  with an `Add a link` button), `Folders` and `Feel & skills` (the feel, what it works on, and the
  template chip). Each row says what is behind it.
- **The ✏️** writes a [journal note](tools-and-journal.md#journal) without touching the run. It
  shows while running and inside a routine; stopped, the `Journal` bar writes notes.

While running, the screen shows the drill's surface, the live BPM large under it, a count-in if you
have one turned on (`Counting in`), and pause / resume. Under the BPM, in place of the staircase, one
line says what the ramp does next: the phase, the next step and the top of the run (*Command · +5 in 3
bars, to 100*), *ends in* on the last step, and the coming change in the last bar before it. Under the
line, a row of marks, one per step of the run, fills as far as the run has come. When `Backing` plays
chords, a card above the board shows the bar (*Bar 2 of 4*), the chord being played with its numeral,
and *Next · in 3* with the next chord and its numeral, coloured as `Watch it on the neck` colours them.
Paused, the staircase is back under the BPM in the marks' place, with the step you reached lit.
`Stop and reset` ends it. A run that finishes on its own lands on a completion
screen; one you stop by hand does not log.

### On an iPad

On its side, an iPad has the drill on the left, drawn larger, and what goes with it on the right. `Start` and `Pause` move nothing.

- **On its own**, an exercise or a loop has `Journal` there, with a field to write a note and your latest ones, then `Takes`, which
  plays the last one where it is, then the practice settings and `Backing`. Your notes stay open while it plays, and the rest waits
  until you stop.
- **In a routine**, its blocks are there, each with what it plays and how long it runs, and the one you're on is marked. Tap a block to
  go to it. `Previous` and `Skip` are under them.

Paused, the staircase is on the right, with the step you reached lit. Upright, and at the largest text sizes, the run has one column,
as on a phone.

## `Loops`

<!-- shot: reference/loops-library | role: screen
     | alt: The Loops library grouped by song, each measured loop showing its command tempo and the next step up, the others saying No command tempo yet, each with a Listen button
     | state: seeded library, some loops measured and some not, Practice ▸ Loops -->

Every loop across all your songs, in one list — the practice-side view of what the
[song player](song-player.md) creates. A loop with a command tempo shows it and the next step up. One
without says `No command tempo yet`, and tapping it still opens its run, starting from the loop's own
speed; starting the run gives it a command tempo. A search field above the list prompts
`Loops and songs`.

Hold a row for the ways it can run, `Watch it on the neck` once its piece has a note on the neck,
`Add to routine…` and **Favourite**. There is **no delete here**: a loop belongs to its song, and is
removed from the song player.

Empty, it explains that loops appear once you have drawn one on a song. A loop on an Apple Music
song is not listed, because its audio can't be played here.

## The other run modes

A loop can be run three ways, launched from its edit sheet in the song player or from its row in
`Loops`:

- **The ordinary loop run** — play it, slow it, ramp it. Its `Practice Settings` are the drill run
  screen's four phase rows, with every tempo a percentage of the song's speed and every hold a
  number of passes through the loop rather than bars. While it plays, the speed is large and the line
  under it says what the ramp does next in the same way, in passes: *Command · +5% in 2 passes, to
  100%*, with the step marks under it.
- **`Active listening`** — hear it and answer, rather than play along.
- **`Improvise`** — the loop as a bed to solo over.

Each has its own run screen, and each writes into the journal with its own tag.

### Another key

In `Active listening`, beside the tempo under the play button, − and + under *key* move the loop up or
down a semitone at a time, six either way, which reaches all twelve keys. The speed stays where it is.
The line under them says the key you're hearing, *B♭ minor · 3 up* for a lick in G minor, or how far it
moved when the song has no key. `Original key` puts it back. It starts at the recording's key each time you
open the screen, and nothing about it is saved.

On a song raised or lowered in Edit song, the stepper's 0 is the song as it plays, and the line says so,
*G♯ minor · song raised 1*. It still reaches all twelve keys: on a song raised 1 it runs from −7 to +5.

Moved, your saved names are the answer, so the *Transcribe* card hides them while you listen. Its button
names the notes in the key you're hearing, over the same taps, with `Count again` beside it. Names you make
there aren't kept, and the ones you saved stay as they are. Counting works the same in any key.

### Count the notes

The last section of `Active listening`, under its `Note what you hear` box, is a card for working a loop
out by ear. Its title says what the loop holds: *Transcribe this lick*, *Transcribe this riff*, or
*Transcribe these chords*. Along its top, *Count · Name · Tab* shows where you are, with a tick on each
step that's done and a ring round the next one. Count is done once a pass is saved, Name once every note
has a name, and Tab once every note is on the neck. A chords loop stops at Name. Until a pass is saved, the
card shows a blank tab, `Your tab appears here`, and a `Count the notes` button.

`Count the notes` opens a sheet of its own. Its play button, beside the tempo's − and +, starts and stops
the same loop as the big button behind it, at the same tempo. While the loop plays, tap the pad once for
every note you hear. It fills the bottom third of the sheet, where your thumbs reach when you hold the
phone in both hands. Each pass through the loop gets its own row of dots, the one playing now on top, so
you can see when your passes agree. Tap a row to pick that pass. `Show beats` adds the song's beat lines
and a count for each beat. It stays off until you turn it on, and only appears once the song has a tempo
and its 1. A pass of more than 24 notes gets a suggestion under the rows once the loop stops: loops of
around 16 notes are easier to transcribe, so a long lick goes easier as two or three loops.

Pick the pass you trust and tap `Save`, at the top. The line beside `Clear` says which pass it keeps.
The sheet closes, the loop stops, and the piece is on the card, with `Name the notes` and `Count again`
under it. `Cancel` closes the sheet and keeps your passes until you leave `Active listening`: the card says
how many you've counted, and they're still there when you open it again. Naming starts from the saved
piece. Nothing is named on a pass, because `Clear` would throw the names away with it.
`Name the notes` lays the saved piece out as a strip of numbered notes, and opens on the first one you
haven't named yet. Tap one to hear it with the
notes just before it, ending on it, so you hear how the line got there; each is ringed as it plays.
*Hear 3 notes* at the top right of the strip sets how many: *Just the note*, up to eight, or *Up to the
note*, which plays every note of the pass before it. Red Moon remembers it. Beside the play button,
− and + set the speed, the same control as under `Active listening`: a run too fast to name at full
speed can be slowed down here, and a tapped note plays at that speed too. To hear the notes as a line,
the play button at the start of the strip plays the whole
loop at that speed, ringing each note as it goes by; on Fret & string, where you placed each
note also lights up on the neck as it plays, moving the way you played it: a bend glides up to where it
lands, and back down if you released it, a pre-bend lights where it's heard, vibrato shakes, a hammer-on or pull-off lights where it started and snaps across, a slide
travels along the string, and a slide off runs along it and goes out. With Reduce Motion each only fades in. Tap a note to stop and hear it.

`Repeat`, the loop arrow after − and +, plays the note you're naming the way tapping it does, again and
again, with a gap as long as what it played, 1.4 seconds at least, for you to play it back in. Name a
note or place it and Repeat moves on with you, playing the next one a moment later, so your finger is off
the screen first; tap any note to hear it at once. While the loop plays, or *Missed a note?* listens,
Repeat waits, and it picks up after. With Repeat on, the play button always plays the loop. Repeat stays
on, the next time you name a piece too, until you tap it off. On a small phone, or with large text,
*Hear 3 notes* moves to a line under these controls.

If you find a note you didn't count, or one you counted that isn't there, you don't have to count again.
*Missed a note?* under the strip plays from the note before the one you're on to the note after, with a
pad: tap it once where you hear the missing note, and it goes in where you tapped, unnamed. *Take note
12 out* removes the note you're on, and its name. `Undo` puts either back until you change something
else.

<!-- shot: reference/name-the-notes | role: screen
     | alt: Name the notes on Fret & string for the Verse riff, on note 6, the first with no name: the strip of notes with snags at 5 and 8, Higher, Same and Lower from note 5, and the neck with the three notes before it numbered
     | state: map seed, Slow Bend ▸ Verse riff ▸ Active listening ▸ Name the notes -->

Then say what it was on one of two sheets (the ⓘ beside `Chords` and `Into it` explains each): `Fret & string` for where you played it, or `By ear` for what
you heard. Fret & string is the neck: tap where you played the note, and it moves straight on to the
next one without playing anything; only tapping a note in the strip plays. The marks below stay on the
note you just placed, and the line above them says which, until you place the next. With `Chords` on it
stays put, since a chord is several taps. The neck is a guitar's, and with `Names on` over it every
empty spot carries its note name on the wood; tap it for `Names off` to see only the neck and what's
placed. It's one switch with the tab writer and Draw your own. The three notes
before the one you're naming are filled and the three after it ringed, fading the further they are, each
with its number, so a lick reads in order even where it comes back to the same fret; the rest of the
pass sits faintly behind them. The row over the neck, *Guitar · Standard* until you change it, sets
guitar or bass and the tuning for this piece only; a new tuning keeps your frets, and a new instrument
clears them after asking. On a song raised or lowered in Edit song, the row says so, *Guitar · Standard ·
song raised 1*, and the piece is kept against the record. If you named its frets before the song was
moved, a note over the strip says they no longer match what you hear and offers to move every fret on its
own string, *Move them up 1*; a note that would fall off the neck is named there and left for you to name
again. `Leave them` keeps them as they are. Under the neck, `Into it` says how you got to the note: `Picked`,
`Hammer-on`, `Pull-off` or `Slide`, and after a bent note, `Release`. A quick hammer-on or slide can sound like one note or two, so it
goes however you tapped it. If you heard two notes and tapped twice, the join comes from the note
before when it's on the same string, and the line under the choices names it. The note before can be a
chord: if one string was hammered while the rest rang on, place only that string on the second tap. Place
one that was still ringing and the line says so, with a link that takes it out, *Take G9 out*. If you heard
one note and tapped once, pick how it started and tap the fret it started on (the frets it can't have come from
fade out); a slide can also come in from nowhere, `From below` or `From above`. In a chord, a hammer-on
or pull-off moves one note: tap the fret it started on, on that note's string, and the rest of the chord
is held, so a B string hammered from the barre writes *5h7* while the other strings ring. The start is
always the fret you tap, whether that's the barre or the middle finger of an m7. If a second string moved
with it, `Another string too?` waits for where that one started, so a G and B barred at 9 can hammer to 11
and 10. If the whole chord moved the same distance, `The whole chord moved?` moves every note as many
frets. A slide moves the whole chord: tap where one of its notes started and the rest follow.
`Heard as one note?` moves a join from the note before into the note. On a chord it's `Heard as one?`, and
asks for one string at a time.
`Bend`, `~ Vibrato` and `Slide off` mark the note itself. Once a note is bent, `Pre-bend`
and `Release` say how: `Pre-bend` if you pushed the string before you picked it, `Release` if you let it
back down before the next note, and both for a pre-bend let down. A bend held and then let down as a
note of its own is two taps: on the second, `Release` under `Into it` puts it where the bend was, and
the line under the choices names the bent note it comes down from. A bend changes the note, so a bent
note reads as the note it reaches, as a note with a quick start does, and a released bend as the fret
it comes back to. A `¼` bend is a small curl that stops short of the next fret, so the note keeps its own
name. `Slide off` is for a note you leave by sliding away to nowhere, `Down` the neck or `Up` it. In a chord
every fretted string goes, and the next note can't be joined to it. The marks go into the tab the usual way,
the same however you tapped them: *7b9*, *7b9r7*, *7pb9*, *7b¼*, *7~*, *5h7*, *8/10*, */10*, *7/* and *7\\*,
and a bend released on its own tap writes *7b9r7* across the two. Turn on
`Chords` to place more than one note: one per string, as in My chords, so a double-stop, a triad and a
full chord are the same taps. The neck names what you placed, a chord such as *Am/C* or, for two notes
that aren't one, the interval between them. A **muted note**, struck with no pitch, is the ✕ beside each
string's letter, which stays in view at any fret: tap it and the note is muted on that string, and the
sheet moves on as it does for a fret. With `Chords` on, ✕s go into the chord, so a chuck across several
strings, or a chord strummed through a muted string, is the same taps. A muted note has no marks and no
way in. The tab writes it *x*, and the line of names ✕. In My chords a ✕ means a string you don't play;
here a string you don't play just has nothing on it. By ear has the twelve note names and, under them,
`Muted` for a click you heard but can't place, then the kinds of chord grouped by how many notes they
hold. The kind you pick stays picked. With `Note` picked, tapping a name saves it and moves on, and so
does `Muted`, so a solo named by ear is one tap a note. A chord stays on its chip once you tap its root,
so its kind can come after it, the way you'd say it: D, then `m7`. Tap the next chip to move on, and
hear it. A note placed on the neck reads on By ear as the
note it sounds, and naming it something else there asks first. ↶ and ↷, at the right of the row over
the neck and in the same place beside `What did you hear?` on By ear, undo and redo any change made on
this visit: a fret, a mark, a name, a note taken out or tapped in, a new tuning. With a keyboard, ⌘Z,
⇧⌘Z and ⌘Y work too. `Next unnamed`, under the sheet, jumps to the next note without a name. Red Moon
never plays your answer: tap the note in the strip, play it on your own instrument, and you decide
whether they match.

When the last note gets its name, the line by the count says so in green: ✓ *All 11 named*, and on a
lick, how many you named by ear and haven't placed on the neck, *3 not on the neck yet*. On a Chords loop
it's just *All 10 named*: a progression named by ear is finished as it is. `Done` fills in, Repeat stops
(tap a note to start it again), and a banner under the line offers one thing to do next.
`Watch it on the neck` keeps your names, as `Done` does, and opens Watch on them. If you named every note
by ear there's nothing to light, so it's `Play it through`, the loop with each note ringed as it goes
by, and in another key it says your names aren't kept. Take a name back with ↶, or add a note you
missed, and the banner goes until every note has a name again. It never says whether a name is right.

On Fret & string you can say which way a note went before you place it. The row over the neck names
the note before the one you're naming, *From note 5 · D*, with `Higher`, `Same` and `Lower` beside it.
Pick one and the neck dims every spot the note can't be. `Same` leaves only the four or five places
that pitch is played. Dimmed spots still take a tap. Placing the note takes the arrow off, and Red Moon
never says your note and your arrow disagree. The note before is compared where it lands: a held bend
counts at its bent pitch, and a released one at its fret.

Nothing dims until the note before is placed, so you can go through a pass saying only which way each
note went, then place the notes afterwards. Tap a note, listen, and pick an arrow. Each arrow waits on
its note in the strip and dims the neck once the note before it is placed. Tap a lit arrow again to take
it off. The arrows aren't saved. The row isn't on By ear, where a name has no octave, and it isn't on a
loop of chords.

**See Help & FAQs: "Do I tap a hammer-on, slide or bend once or twice?"**

<!-- shot: reference/name-by-ear | role: screen
     | alt: Name the notes on By ear: the strip of notes over the twelve note names and the kinds of chord grouped by how many notes they hold
     | state: map seed, the same sheet switched to By ear -->

Hold a note in the strip to **snag** it, somewhere you're stuck, and hold it again to take the snag off;
a hold never plays the note. It's the same crimson snag you make on the practice screen while you play,
so it shows on the waveform and in the `Snags` panel too, and a snag made while playing shows here on
the note it's nearest. Under the strip, `Add a line` leaves yourself a line about it for when you come
back. It saves to the loop's journal straight away, and it's the same line the `Snags` panel shows under
that snag, so one written in either place shows in both. Go on to another note, or tap `Done`, with one
half written, and it's kept. `Next snag` goes to the next one.

`Done` writes the names onto the saved piece. On the *Transcribe* card it reads as one line (*98 notes
· Guitar · Standard · 6 unnamed*), then its tab in rows that fit the screen, each saying which notes it
holds. A name you gave by ear, or a chord, sits above the strings where it falls, and so does the *x* of
a note you named `Muted` by ear; an unnamed note is a dot, and four or more unnamed in a row are counted. A piece named only by ear is its names, in fours.
Once every note has a name, a green *✓ All 98 named* sits under the tab. `Snags on this piece` lists
where you got stuck, with your lines, and tapping one opens `Name the notes` on that note. The piece is
listed in the journal under `Pieces`. Saving another pass from `Count again` keeps this one as an earlier
version.

If you make the loop longer after counting it, the card says so under the piece: *The loop is longer than
when you counted it: 3.2 s more at the end.* `Count the new part` opens the count on just the part you
added. It plays from a beat or two before the new part, so you hear the way in, and each row shades that
lead-in. Taps there aren't counted, and the pad says *Wait for the new part*. A loop that grew at its start
plays on a little into what you'd counted instead. `Save` adds what you tapped to the piece, unnamed, and every
name you've already given stays, so `Name the notes` opens on the first new note. If the part you
added has nothing in it, `No new notes` tells the card so.

If you make the loop shorter, the notes it no longer holds stay on the tab, since you might only be drilling
one bar of it. The card says how many (*2 notes are past the loop's end now.*), and `Take them out` takes
them off the piece. Either way, the piece as it was is kept in `Versions`.

<!-- shot: reference/saved-piece | role: screen
     | alt: Active listening for the Verse riff scrolled to the Transcribe card: the piece's line, its tab, Snags on this piece with a line under one, then Watch it on the neck over Name the notes and Count again
     | state: map seed, Slow Bend ▸ Verse riff ▸ Active listening, scrolled to the saved piece -->

### `Versions`

Every count you save is kept, and so is every other way you play it. `Versions`, at the foot of the
*Transcribe* card, lists them: the one in use first, marked *✓ In use*, then the rest, newest first,
each with its date. Each says where it sits on the neck (*Frets 5–8 · G to B strings*), and each of the
others says how it compares with the one in use: *Same notes, played another way*, *Same count · 2 notes
differ*, *8 notes · a different count*. It says what's different, never which is better.

`Name the notes` on any version names that one, where it is. Naming one you're not using doesn't change
what the song map shows. `Play it another way` copies a version and opens `Name the notes` on the copy,
on `Fret & string`, with every note where it was: move the ones you'd play somewhere else, and `Done`
keeps the copy as a new version. `Cancel` keeps nothing, and neither does `Done` if you changed nothing.
`Watch it on the neck` plays a version that has a note on the neck. `Use this version` makes another one
the one in use, and the song map, its tab and the journal follow it. `Delete` removes one you don't want,
after asking. You can't delete the one in use: use another one first.

On the song map's tab, `Versions` shows once there's more than one. There's no naming there, because
nothing plays to name against, so you can use a version, delete one or watch one.

### `Watch it on the neck`

Once a piece has a note placed on the neck, `Watch it on the neck` plays the loop and shows you the lick
on the neck as it goes. It's the guitar neck the editors draw, with the lick's notes on the wood and the
rest of the neck bare. It sits above `Name the notes` on the *Transcribe* card, filled in once every note
has a name, in the loop's edit sheet
after `Active listening`, in the loop's hold menu in `Loops`, on the song map's tab for the loop, on the
piece in the journal, on the banner `Name the notes` shows once every note has a name, and on each
version in `Versions`. It doesn't show for a piece named only by ear, which has nothing to light, or for
a song whose audio can't play on this phone.

When a loop has more than one version on the neck, they sit under the loop's name, *✓ Frets 5–8* for
the one in use, and a line above them says which one you're watching. Tap one to switch, even while it
plays.

On the song map it also plays **what you pick**: tap the eye beside a section's bars, or hold its name and
choose `Watch it on the neck`; or tap `Pick` at the top of the map, or `Pick pieces…` on a piece, pick what you
want, and tap `Watch` on the bar. The song plays from the
start of the first piece picked to the end of the last, and only the picks light. A piece between them that
isn't picked plays and stays dark, and the neck says `Not picked` while it does. The top of the sheet names
what was picked and the bars it covers, and the play button says where it starts.

When the song has chords on its map, the notes take the colour of the chord the song is on as they're
played, picked or not: blue for the chords where the song rests (I, VI, III), amber for the ones that
move away (IV, II), rose for the ones that want to go home (V, VII), and silver for a chord outside the
key. Over the neck sit the chord's name and its Roman numeral, counted from the song's key, and what
comes next: *Am · i*, *then G · VII*. The heard note is filled with the chord's colour, the other notes
over the same chord are tinted with it, and the first note of each chord carries its name. A numeral
drawn as an outline is a chord on a note of the key but not the key's own, and the line under it says
what the key's own would be. Only the colour and the name show: under notes, a chord's shape is never
drawn. With only chords picked, each shape lights in its colour. If the song has no key, the chords show
their names alone, and `Set the key` opens `Edit song`.
<!-- not-in-source: "Not picked" — built at runtime with the piece's name, "Not picked: Solo 5" (ADR 0308 D3, SongMapPicking.Watch.notPicked) -->

<!-- shot: reference/watch-on-neck | role: screen
     | alt: Watch it on the neck for the Verse riff, stopped: every spot the lick uses drawn on the neck, the notes in order under it, and the play button beside the tempo
     | state: map seed, Slow Bend ▸ Verse riff ▸ Edit loop ▸ Watch it on the neck, stopped -->

Every spot the lick uses is drawn on the neck, so you can see its shape before anything plays. Tap play,
and the note being heard turns solid and glows the way you played it, with its marks: a bend's arrow, a
hammer-on's curve, a slide's arrow. The notes in order sit under the neck, the one being heard ringed,
and the line over them says which it is and how you played it: *Note 3 of 11*, *G string, fret 5,
hammered on from 3*. A note you named by ear has nothing to light, so only its chip is ringed. The neck
opens on the lick and moves only when the note being heard goes past the frets on screen. When the loop
stops, the map stays.

The tempo starts at the loop's command tempo, and − and + move it in steps of 5%. The screen stays awake
while it's open, so you can play along without touching the phone. Only the recording sounds: Red Moon
never plays your answers back. Nothing is logged and nothing is recorded here. `Done` closes it.
