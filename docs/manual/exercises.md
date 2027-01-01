# Exercises

An exercise is a drill you run against a click rather than against a song. No audio file, no
waveform — a name, a tempo, and something to play. Where a loop is a piece of music you are trying
to own, an exercise is a piece of technique you are trying to own, and the app treats the two as
different things all the way down.

Exercises live in **Practice ▸ Exercises**, reached from **Practice** on Home.

A fresh install arrives with seven of them — **Spider Walk**, **Chromatic Warm-up**, **Alternate
Picking**, **A Minor Pentatonic**, **Pop Changes**, **Legato** and **Strumming — Down-Up Eighths** —
so there is something to run before you have built anything. They are ordinary drills: rename them, retune them, duplicate them,
delete them.

## The library

<!-- shot: exercises/library | role: screen
     | alt: The Exercises library with drills grouped into collapsible template sections, each row showing its name and command tempo
     | state: seeded library, Practice ▸ Exercises, several templates present -->

Drills are grouped by **template** — the kind of drill they are — and each section collapses with a
tap on its header. What you collapse stays collapsed next time; a template you first use tomorrow
arrives open.

Each row carries the drill's name, the climb it is set up for — **Command → Reach**, in BPM, with
its rhythm — and a star when you have favourited it. Tap one to open its run screen.

- **Search** narrows by name.
- The **⋯** control in the toolbar holds **Favourites only**, **Sort by**, **Order**,
  **New folder…** and **Receive an exercise…**.
- **+** starts a new drill.

If your library holds drills for more than one instrument, a row of chips appears across the top —
**All**, then one per instrument you have. It is not there until it has something to do, and it goes
away again if it stops having something to do.

Hold any row for **Details**, **Add to folder…**, **Add to routine…**, **Duplicate**, **Favourite**
and **Delete**. **Add to routine…** lists your routines: tap one and the drill goes in as its last
block, tap it again to take it back out — see [Routines](routines.md#building-one). Duplicate is the
quickest way to make a variant of something you have already tuned. Delete goes
behind an undo toast — the drill is only really gone once the toast has passed.

## Folders

Folders group your drills however you want to group them — by grade, by technique, by student. They
are shared with your routines: a folder called **Beginner** is one folder, and each library shows
you its own half of it.

**You start with none.** Red Moon does not make any for you. Until you make one, the library shows a
single **New folder** row above your drills and is otherwise exactly as it was.

**Making one.** **New folder…** in the **⋯** menu makes a folder where you are currently standing.
Make one at the top of the library and it sits at the top; open a folder first and the new one goes
inside it. That is the only way to nest, and it is why a name with a `/` in it makes one folder with
a slash-shaped gap in the name rather than two levels you did not ask for.

**Filing something.** Hold a drill and tap **Add to folder…**, or open its **ⓘ** sheet and tap
**Folders**. Either way you get the folders you already have, offered so you reuse them
instead of retyping them.

**A drill can be in more than one folder.** That is why the verb is *add* and never *move*. A
warm-up that belongs in both **Grade 2** and **Picking** simply sits in both, and taking it out of
one leaves it in the other.

**Walking around.** Your folders live in a **Folders** section above your drills. Each carries a
count; tap one to go in, and a trail appears across the top that takes you back from any part of it.
The section folds away like any other — tap its header — and stays how you leave it. A folder shows everything at or below it,
so opening **Beginner** shows the drills filed in **Beginner/Warm-ups** too, and the top of the
library still shows everything you own.

Because a drill can be in two folders, **the counts do not add up to your library's total**. That is
the arithmetic of a drill being in two places rather than a mistake.

Search, sort and the favourites filter all work inside the folder you are standing in. If a search
finds nothing there, **Search all folders** is offered underneath — it keeps what you typed and
takes you back to the top.

**Renaming and deleting.** Hold a folder row for **Rename…** and **Delete folder**. Renaming carries
everything inside it along. **Deleting a folder never deletes a drill** — the folder goes, and the
drills in it stay in your library, in whatever other folders they were in. The confirmation counts
them for you before you decide.

## Running a drill

A run has two states, and the screen is different in each.

### Setting up

Stopped, the screen is the run you are about to do. If the drill carries a shape — a strum lane, a
fretboard, a chord progression — it is drawn at the top. Under that sit **Practice Settings**, the
**Backing** that plays under the drill, the staircase, and a **Journal** and **Takes** bar for what
you have already written and recorded against this drill.

<!-- shot: exercises/run-setup | role: screen
     | alt: An exercise run screen before starting, showing the Practice Settings and Backing rows with their summaries, the staircase, the Journal and Takes bar and Start training
     | state: seeded library, Exercises, "Alternate Picking" opened, stopped -->

**Practice Settings** sums up in one line the phases the run will play. Tap it to shape them: a sheet
opens with the staircase at the top and one row per phase under it, in the order they play. Each row
says what its phase will do; tap it to open its controls, one row at a time. While a row is open, that
phase's bars in the staircase are lit and the rest dim. **Done** closes the sheet, and your changes
wait on the screen for **Save changes** or **Start**, as the click's do.

- **Warm-up** — the climb up to command. **Start at** is the floor it climbs from. It moves with
  command: change Command and Start at keeps the same share of it.
- **Command** — the fastest you own it. This is the anchor everything else derives from, and it is
  defined in [the app's own words](terms.md). Its **Hold** is how long the run stays there, which
  is where the reps count.
- **Reach** — a brief touch above command. Worked out from your command tempo unless you set your
  own, in which case a **Reset to auto** appears to hand it back. The worked-out step is bigger for
  a slow drill: 10% above command while the notes come a second apart or slower, easing to 6% by
  two a second.
- **Back off** — easing down after the top, so you finish on control rather than at the edge.
  **Settle at** is where it ends, worked out or pinned the same way as the reach.

Every phase but Command has a switch on its row. Turn all three off and the run is command alone,
one tempo held for its **Hold**. A phase you switch off keeps its tempo for when you switch it back.

Inside a row, **Steps** is how many rungs that phase climbs or descends in, and the number is the
number of bars the staircase draws for it. **Each step** is how long every rung holds, in bars, up to
1,000. On a drill that comes round in whole bars, every hold goes by the drill's length: a drill 5 bars
long holds for 5, 10 or 15 bars, so each change of tempo lands where the drill starts again, and under
each hold it says how many times through the drill it plays, *once through* or *3 times through*. A
hold you had set before is read as the nearest whole number of times through. On a drill that doesn't
come round in whole bars, such as a run that goes straight on, the **−** and **+** move a bar at a
time. Hold either one to move faster.

When [Backing](#setting-up) plays chords of the drill's own, **Keep in step with the chords** sits under
the rows, on to start. On, every hold lasts until the drill and the chords start again together: a drill
5 bars long over 4 bars of chords holds for 20 bars, and each hold says what that is, *drill ×4, chords
×5*. That makes every hold at least 20 bars, so the run is longer. Turn it off and the holds go by the
drill again while the chords loop on their own. A drill that doesn't come round in whole bars goes by the
chords. Chords that follow the drill come round with it, so the switch isn't there.

<!-- shot: exercises/practice-settings | role: screen
     | alt: The Practice Settings sheet, with the staircase at the top and its command plateau lit, over four phase rows, Warm-up, Command, Reach and Back off, with Command open on its Tempo and Hold
     | state: seeded library, an exercise run screen, the Practice Settings sheet open on arrival -->

The **staircase** draws what those settings add up to — the **warm-up** climb, the wide **command**
plateau with its BPM over it, the **reach**, and the **back off** — so you can see the shape of the
run before you play a note of it. Under it, a line says how long the run is, roughly in time and
exactly in bars.

<!-- shot: exercises/staircase | role: band
     | alt: The training staircase with its warm-up steps, the wide command plateau labelled 90 BPM, the reach step and the back-off step
     | state: seeded library, an exercise run screen, staircase visible
     | crop: 0,790,1206,425 -->

**Backing** is what plays under the drill, in one row under Practice Settings. Its line names what
you'll hear: the meter and anything you've changed from it, as the metronome's control does, then the
drone, the chords, the drums and the drill's own notes if they play, as in *4/4 · ♫ · Swing light · Drone A ·
Am–Dm–Am–Em · Rock*. Chords that follow the drill read *The drill's chords*, and its notes *The drill's notes*.
With the click turned off under another part, the line starts *Click off*.

Tap it for **Backing**, the metronome's [band sheet](metronome.md#the-band) set for this drill. It
opens on **Click**, and has five pages, or six on a drill the guitar can play note by note:

- **Mix**: a fader and a power button for the click and each other part. The click
  can go off only while another part plays, so a drill is never saved silent: with
  nothing else playing, its button is dimmed. Drums that rest don't count: if only they were playing, changing the
  drill to a meter their groove isn't in brings the click back on. A click that's off still counts you in, and Mix says so.
- **Click**: the metronome's **Time & feel**, set for this drill. Its beat row is at the top, where
  tapping a beat changes how it sounds, then **Time signature**, **Grouping**, **Subdivision**,
  **Pattern** and **Swing**, which work as they do on [the metronome](metronome.md#time--feel). The
  time signature sets the drill's accents and the length of its count-in.
- **Drone**: on or off, its key, sound, voice and register, as on
  [the metronome](metronome.md#the-drone). On a drill that marks a key (a scale run, an arpeggio, a
  triads run, a drawn drill with a root), **Follow the drill's key** is on: the key grid shows the
  drill's key, the others faded, and moving the drill to another key in **Edit shape** takes the drone with it.
  Turn it off and the drone keeps a key of its own, starting from the one it was playing. A drill that
  marks no key, such as a picking run, has no switch, and its drone keeps its own key. The drone
  follows the drill, not the chords.
- **Chords**: the band's [chords](metronome.md#chords). On a drill with chords of its own (a chord
  change, Chords & Strum, a triads run, an arpeggio), **Follow the drill's chords** is on: the band
  plays the drill's chords with it, the strip reads *from the drill*, and changing them in **Edit
  shape** changes what the band plays. Turn it off and the drill gets a loop of its own, starting as the
  chords it was following. A drill whose chords change off the beat, or more than twice in a bar, can't
  be followed: the switch is dimmed, with a line saying why. Every other drill has a loop of its own,
  as on the metronome. On a drill that marks a key, the loop plays in it, Key reads *the drill's*, and
  moving the drill in **Edit shape** takes the chords with it. A minor drill, such as a minor scale or
  the blues, starts on minor chords, *Am–Dm–Am–Em* in A; every other starts on *A–E–F♯m–D*.
  **Listen** plays the chords once through at the drill's command tempo, before you start.
- **Groove**: the drums, and **Fills** on a groove that has one, as on [the metronome](metronome.md#groove).
  Tap a groove to hear it before you start. Its card says the tempo it suits, and the drill keeps its own.
  Under them, turn the click down on **Mix**, or pick **Downbeat** on the **Click** page.
- **Notes**: **Play the drill's notes** plays each one on a guitar as the board lights it, at the run's tempo and
  faster as the run speeds up, so you can play along. It's off until you turn it on. A scale, an arpeggio, triads, a
  picking run and a drill you drew have it. Chord and strumming drills don't, since their chords have a page, and nor
  does the bass. With the click in swung eighths or sixteenths the notes swing with it, unless the drill has triplets
  in it. To hear a drill once before you start, use [**Hear**](#hearing-it) on its card.

The subdivision belongs to the click, not to the drill. A drill played in sixteenths still clicks
once a beat until you choose otherwise, and giving its click eighths leaves the notes it plays and
its command tempo where they were.

A strum drill whose click plays its pattern — **Strumming click follows the pattern** in Settings,
on unless you turn it off — says *Plays the strum pattern* on the row instead, and its **Click** page
keeps only the time signature, since the pattern sets the beats.

The drone, the chords and the drill's notes come in on bar 1, after the count-in, and the drums play the count-in
with the click, which counts you in even when it's turned off. The drill's band is its own: changing it here leaves the
metronome's alone.

The row isn't there when the drill is a block in a routine. The sheet says so under its pages: *In a
routine this plays as saved. Change it here.*

Edits here are held until you commit them. **Start training** commits and plays; a **Save changes**
button appears when the setup differs from what is stored, if you want to keep the tuning without
running it now. Leaving without either discards the edits.

### Running

**Start training** counts you in, then the screen becomes the drill's own surface animating along with
the click, and under it the live BPM, large, a line saying what the ramp does next, and a row of marks,
one for each step of the run. The line names the phase you're in, the next step and how far off it is,
and the top of the run: *Command · +5 in 3 bars, to 100*. On the last step it says when the run ends,
*Back off · ends in 4 bars*, and in the last bar before a change it says the change, *Speeding up to
95*. The marks fill as the run goes through its steps, so you can see how far through it you are. The
staircase is for planning, so it isn't there while you play. When you pause, it comes back under the
BPM in the marks' place, with the step you reached lit, and the BPM stays where it was.

When [Backing](#setting-up) plays chords, a card above the board says the chord the band is on and the
next one: *Bar 2 of 4*, the chord large with its Roman numeral, and *Next · in 3* with the next chord
and its numeral, counting the beats to the change. The numerals are counted from the chords' key and
coloured as **Watch it on the neck** colours a song's chords: blue where the music rests, amber where it
moves away, rose where it wants to go home. During the count-in the card waits with bar 1's chord as
next.

<!-- shot: exercises/run-live | role: screen
     | alt: An exercise running: the beat dots, the live BPM, the line saying what the ramp does next and the row of step marks, with Stop and Pause at the bottom
     | state: seeded library, an exercise run screen, running past the count-in -->

The transport gives you **Pause** / **Resume** and a **stop** that ends the run and clears the ramp.
The screen stays awake while you play, unless you have turned that off in Settings.

While the run plays, the **quick note** button in the toolbar keeps a thought before it goes. It is
not there when you are stopped, because the **Journal** bar under the staircase writes notes too.
The **ⓘ** is reachable at any point, including mid-run, and opens the drill's reference
sheet, **Exercise details** — its name, template, description, linked songs, meter and rhythm, and under **Works on** the skills
it works on, so the goals that can bring it into a session. Each skill has its own **ⓘ**. Change its name, its
description or its mastery and **Done** keeps it. Until then **Cancel** takes the share control's place: it asks, and then
leaves everything as it was.

Its template sets where **Works on** starts. **Change skills** narrows that to what this drill is
really for, or adds skills its template doesn't name — any skill in the catalogue, or one of your
own — and the section then says *Set by you*. **Use its type’s skills** puts it back. A drill whose
template has skills always keeps at least one, since that button is the way back to none of your
own. A Basic or **Your own practice** exercise starts with nothing here, and **Add skills** is how
it says what it's for — on this sheet, or on the form where you make it, which has its own **Works
on** under the songs and names the goals those skills serve. A Warm-up works on no skill, and has no
**Works on**.

You can also arm a **recording** before you start, which captures your playing through the mic as a
take. That is covered with the rest of the journal.

### Finishing

A run that reaches the end of its staircase on its own lands on a completion screen: **Nice work**,
then an optional mastery rating, an optional note, and the offer to move your command tempo up to
the reach you just played. A run with **Reach** off never went above command, so it offers no move
up. Moving your command tempo starts the rating again at the new tempo, and the drill's **Progress**
section shows the old one as *Last rated 5 at 70 BPM*.

Switch the offer on and it shows three rows, **Warm-up**, **Command** and **Reach**, each as where
it was and where it's going: *60 → 66*. The warm-up and the reach move with command as you step it,
by the same rules as on the run screen, until you step one of them yourself. A row is left out when
the run had that phase switched off. Nothing changes unless you switch the offer on, and switching it
on without moving anything changes nothing either. The rating leans the offer until you switch it
on: rate a run highly and it offers to go up, low and it offers to settle down, and a 3 offers
nothing. Once it is on, rating the run doesn't change it, so you can set the tempo first and rate
afterwards. Switch it off to let the rating lean it again.

If you write a note on the same screen and move the command tempo, the note keeps the move as well as
the tempo you played at: *96 → 102 BPM*.

A run you stop by hand does not land there and does not log. The practice log records runs that
finished, because a run cut short has no honest length to claim.

**See Help & FAQs: "Does Red Moon score my playing?"**

## Making your own

**+** in the Exercises toolbar opens the two-step create sheet.

### Step one — the kind of drill

First **Guitar or bass**, which sets the neck for the scale, arpeggio and fretboard drills; the rest
ignore it. Then the template itself. This is the one choice you cannot change afterwards — it fixes
how the drill is built, how it runs, and which section it lives in.

Bass is offered a shorter list: a lane of
down and up strum arrows describes something bassists do not do, so Strumming and Chords & Strum are
not offered there. Chords stays — bass chords are real.

| Template | What it is for |
|---|---|
| **Basic** | A plain tempo drill on the click. |
| **Warm-up** | Loosen up before the real work. |
| **Strumming** | Down / up / rest arrow lane over the click. |
| **Picking** | Alternate-picking accuracy and speed. |
| **Scales** | Run scales in time — push the tempo clean. |
| **Chords** | Change chords cleanly on the beat. |
| **Chords & Strum** | Strum a groove while the chords change under it. |
| **Arpeggios** | Run chord tones across the neck, in position. |
| **Legato** | Hammer-ons and pull-offs, even and smooth. |
| **Your own practice** | Write your own — anything Red Moon doesn't cover. |

Those one-liners are the app's, taken from the picker itself.

**Puzzles** isn't in this list: a round of puzzles becomes an exercise from the Puzzles list, with the
puzzles already ticked. See [Puzzles](puzzles.md).

### Step two — the details

The second step is titled for what you picked — **New warm-up**, **New scales**, and so on.

<!-- shot: exercises/configure | role: screen
     | alt: The New warm-up configure step showing the Name field and the fretboard run editor with its Generate and Draw your own control
     | state: New exercise sheet, Warm-up template chosen, top of the configure step -->

- **Name** — filled in from what you choose below it, such as *A minor pentatonic · fret 5* or
  *G–C–D changes*, and it keeps up as you change those choices. Type over it and it stays as you typed
  it. Clear it and the suggestion comes back. Basic, Rhythm, Ear training, Theory, Your own practice
  and a drill you draw yourself have nothing to name it from, so they start empty, and **Create** waits
  for a name.
- **The shape** — if your template has an editor, it opens here, seeded so there is always something
  to run. Scales, Arpeggios and the warm-up family offer **Generate** or **Draw your own**: generate
  and you set a finger pattern, where on the neck it starts, how far across it travels and whether
  it moves; draw and the neck comes first, the same guitar neck Name the notes uses, with
  **Names on** over it to show each spot's note name, or **Names off** to hide them. Tap the neck
  and the note goes in at the **+**, which moves on; the row straight under the neck keeps the note you're
  on in the middle, draws a bar line at the end of each bar, and grows as you go, with no limit. The line
  under the row says what a tap will do. Tap a note in the row to change it; the line then offers
  **Insert before** it and **Take** it **out**. The three notes either side of yours are numbered on the
  neck. **Length**, under the row, is how long a note lasts: a quarter, an eighth, a triplet or a
  sixteenth. It sets the note you've picked, and every note you place after it, so a run of eighths stays
  eighths; **All notes** gives the whole run that length, keeping every note in order. The row draws the
  rhythm under the notes, beams and all, and a bar line wherever the lengths fill a bar; the line over it
  says how short the last bar is. The tempo is counted in the fastest note, and the line under **Length**
  says which. **Rest**, beside ↶ ↷, writes a rest, and **Tie** holds a note on: on a note you've picked,
  it ties it to the one before when that's the same string and fret, and at the **+** it holds the last
  note on for the length you've chosen. A tied note is written *(7)* under an arc, and isn't picked again.
  **Techniques**, under ↶ ↷, opens on **Into it**, **Bend**, **Vibrato** and
  **Slide off**; shut, it says what's on the note, *None on this note* or *Hammer-on · Vibrato*. It starts
  shut, except in a Legato drill, where the joins are the point. **Into it** joins a note to the one
  before it on the same string: a hammer-on, pull-off or slide. **Bend** (¼, ½, whole or 1½ steps, with
  **Pre-bend** and **Release** from ½ up), **Vibrato** and **Slide off** (**Down** the neck or **Up** it)
  go on the note itself, as in Name the notes: the row writes them after the fret as tab does, *7b9*,
  *7b9r*, *7pb9*, *7b¼*, *7~*, *7\\*, and the board draws them on the note being played.
  **Hear** plays a bend where it lands, as the note it's named, and a ¼ bend as its own fret: a recording
  can't be bent. Tap **Guide**,
  beside **Names**, to pick a key and a scale or arpeggio on one sheet: its notes are marked across the
  neck, roots ringed, and the next drawing opens on the guide you last picked. **♯ ♭** names the neck in
  sharps or in flats. Either way
  the board walks it through, above the editor when you generate and at the bottom when you draw, or,
  with **Animate exercises** off, **Watch** walks it once. The line under the board says how fast it
  walks: 60 BPM, or 30 for a broken triad, whatever the exercise's tempo. **Hear** plays one pass on a
  guitar at that pace, the board walking with it from the first note, each note held for as long as it's
  written. With **Up and back** on, it ends on the note it started from. It reads **Stop** while it
  plays, and stops for good when you leave the editor, change the drill or leave the app. A bass
  exercise has no **Hear** yet. Each jump from one note to the next shows
  as a small arrow pointing the way your hand goes, left off where two notes are too close for one;
  **Arrows between notes** in **Display** turns them off, here and on the run screen.
  A **Legato** drill works out its own hammer-ons and pull-offs: the first note on each string is
  picked, and every note after it on that string is hammered on going up or pulled off coming down.
  As the board walks, each one is drawn as a curve under the string marked *h* or *p*. Drawing your
  own, the joins show in the row; change one with **Into it**, or choose **Picked** to pick that note.
- **Your command tempo** — the fastest you can play it cleanly right now. Everything else in the
  staircase derives from it, which is why it is the number the form asks for.
- **Time signature** — sets the run's accents and count-in length. Defaults to 4/4.
- **Songs** — link the songs this drill is for. The link shows on the song too.
- **Works on** — on a Basic or **Your own practice** drill, which have no skills of their own, **Add
  skills** says what it's for, and the section names the goals those skills serve. Other templates
  start from their own skills, which you can change from the drill's **ⓘ**.

**Arpeggios** on a guitar drill asks for a shape under **Generate**: **Box**, the arpeggio laid out in
one position, or **Triads**, each chord as three notes on three neighbouring strings. Choose a **Key**,
the **Strings**, and the **Chords**: the key's own chord, the **Key’s seven**, or a **Progression** from
the built-ins and *My progressions*. A progression is copied in, so changing it later leaves the drill
as it was, and its chords hold for their bars. A seventh or ninth plays its triad, and a power chord,
which has no third, rests. **Where** is **Up the neck** or **Stay in frets**. Staying in frets shades
the two frets you set on the board, and each chord takes the shape nearest the one before. A chord
with no shape in that range rests, and the editor names it and offers nearby ranges that hold every
chord. As it plays, the chord is named over the board with its numeral and the chord after it, and its
three notes take its colour, with its root ringed. When the chord changes, dashed rings mark the notes
your fingers just left. Under the board, a strip lists the chords in order, each with its numeral, its
inversion and its frets, and lights the one being played. **Advanced** holds **Play as**: **Broken**
plays each chord a note at a time, and **Together** lights all three at once and holds them for the same
time. It also holds the rhythm, **Up and back**, **Repeats** and, when the key's seven climbs the
neck, **Climb in**: the inversion it climbs in.

**Position** steps a scale or an arpeggio through its five shapes along the neck, and says where each has its
lowest root: *Root on low E · Fret 5*. The one most players learn first is marked **Most common**, and a new
exercise opens on it. So does a change: choose another scale, chord or root, and the run goes to the most
common shape of that. Many scales have a **Layout** too. **3 Notes / String** opens on **Pattern 1**, which
starts on the root, and **Extended**, a pentatonic's climb along the neck, on the better known of its two
shapes. A bass drill has one box, and no **Position**.

A generated **Box**, for Scales or Arpeggios, can go **Root to root**, under **Advanced**: from the shape's
lowest root up to its highest and back. Off, it plays the whole shape, and turns round on whatever note the
last string ends on. The line under the switch says where the run goes, *Two octaves, A up to A and back.*
A new exercise has it on in the shapes that hold two octaves from root to root, each scale's most common one
among them, and off in the others, where it would leave out half the notes. Turn it on or off yourself and
it stays that way as you change shape. An exercise made before the switch was there plays its whole shape,
as it did.

**Octaves** is two or one. At one, **Which octave** chooses between the **Lower** and the **Upper**. Root to
root, each goes from one root to the next, and a shape that holds a single octave that way has neither
choice. Over the whole shape, **Lower** goes up from where the run starts, and **Upper** is the top of the
shape, down an octave from its highest note, so **Start from the lowest root note** steps aside while it's
chosen. On a bass drill the boxes run from root to root already, so there's no switch. A bass scale has
**Octaves**, and a bass arpeggio always plays its two.

**Sequence**, for a scale or an arpeggio, is the order its notes come in. **Straight** goes from each note
to the next. The others start a group on each note in turn: **In 3rds**, **In 4ths** and **In 6ths** play the
note and then the one that far above it, **In triads** plays the three-note chord on it, and **Groups of 3**
and **Groups of 4** run up from it. A jump is only called a 3rd or a 4th where it is one. In a pentatonic, a
blues or a bebop scale, and in every arpeggio, the first two are **Skip one** and **Skip two**, for the notes
they pass over, and a diminished scale has **In 3rds** and **Skip two**. The line under the row says the
notes the run starts with: *A D, C E, D G and so on, up and back.*

You're offered the sequences the run can play. 6ths, for one, need two octaves of a seven-note scale. Change
to a scale, a shape or an octave that can't play the one you chose, and the run goes straight until it can
again.

A sequence plays its top note twice as it turns round, then comes back the way it went. It plays its lowest
note twice as well, as it ends and as it starts again, which keeps the groups in step with the click. On the
board, the dot of a note played twice in a row fades for a moment and comes back.

Every generated run has **Repeats** under **Up and back**: in **Movement** for a picking run, and
under **Advanced** for a scale, an arpeggio or a triads run. It says how the run comes round. **Straight on**, where a new
run starts, goes from the last note straight into the first. **On beat 1** rests until the bar line,
so each time through starts on beat 1, and **After a bar's rest** rests a bar more, a breath even for
a run that already ends on the bar line. The rests are in the run's own rhythm, and a run that comes
back ends on the note it started from before it rests. The line under the row says what the rest comes
to, such as *Rests for 1 note, then starts again on beat 1*, and the board above plays the rest. The
**ⓘ** beside **Repeats** says what each of the three does. A triads run through a progression doesn't
have it: its chords already hold for their bars.

A chord progression is built a chord at a time, and each chord carries its own controls: the name
opens the picker to swap it, the stepper sets how many beats it is held for, and the up and down
arrows move it along the progression. So an order you got wrong is a couple of taps to fix rather
than a chord to delete and rebuild. The arrows appear once there are two chords to order.

The chord picker shows one set of shapes at a time: **My chords**, **Movable**, **Triads**,
**Shells**, **Open**, **Sus & 6ths** and **Jazz & altered**, or on bass **My chords** and **Bass
shapes**. Swipe sideways, tap a name in the row of tabs, or use the arrows either side of the page's
name. **Add chord** opens on the page you last picked a chord from. A search looks through every page
at once and lists what it finds under each page's name. A page with nothing at the chosen root stays
and says so.

The picker has a **Root** row above the chords. Choose a root and every movable shape is drawn as the
chord it makes there, *Cm7* at its real fret, so one tap puts that chord in. Your chords and the open
shapes narrow to that root. **Any** shows everything, and a shape then asks for its root when you tap
it. **♯ ♭** at the top names the roots in sharps or in flats, and a chord you build too. **Add chord**
opens on **Any**. Swapping opens on the root of the chord you're changing and on its
page, with its shape marked: another shape at the same root is one tap, and the same shape somewhere
else is two, the root and then the marked shape.

**Use a progression**, under **Add chord**, fills the drill for you instead. Nothing is added until you
ask — a chord drill still starts empty.

<!-- shot: exercises/use-a-progression | role: screen
     | alt: The Use a progression sheet on its Progressions tab, with the row of keys, the four-chord loop selected and its four chords drawn as diagrams above the Add 4 chords button
     | state: New exercise sheet, Chords template chosen, Use a progression tapped -->

- **Progressions** lists standard ones — I – IV – V, the four-chord loop, the 12-bar blues and more —
  under a row of keys. Pick a key and the selected progression shows the chords it would add, drawn as
  the shapes a hand reaches for: an open shape where there is one, a barre where there isn't. The
  numerals over each chord say where it sits in the key. Tap any chord to swap it before adding.
- **Your progressions**, above them, are the ones you have written. **New progression** writes one
  without leaving the drill: give it a name, say what key it is **Written in**, and tap chords in —
  the key's own chords are laid out for you and **Any chord** reaches the rest. Chord names come first
  and numerals underneath, so you never need to read a numeral to write one, and because it is saved
  as numerals it plays in whatever key you pick later. Manage them in the
  [Toolkit](toolkit.md#my-progressions).
- **Two chords** is for drilling a single change. **Pick your own two** takes any pair, your saved
  chords included, and the common changes — Am ↔ E, C ↔ G, a first barre — stay as the exact shapes
  shown, because the change is in the grip.
- **Hold each chord** sets how long every chord lasts: **1 bar** of the drill's time signature,
  **2 beats** or **1 beat**. A shorter hold is faster changes at the same tempo. The blues keeps its own
  lengths.
- **Use my chords where they fit** lets a chord you've saved stand in for the standard shape wherever
  it is the same chord, marked *yours*.

The button reads how many chords it will add — **Add 4 chords** — and they arrive as ordinary chords
you can swap, re-time or move like any other. If the drill already has chords, it asks whether to
**Replace them** or **Add after them**. Nothing counts or scores the changes.

**Create** saves it and drops you straight onto its run screen, so making a drill and playing it are
one move.

### Hearing it

Open a drill on the guitar's neck and its card has **Hear**, beside **Edit shape**. It plays what the card
shows once through on a guitar, with the board walking along, at the pace under the board and not the
drill's tempo. On a chord drill it strums each chord in turn and lights the one you're hearing. Tap
**Stop** to end it early; starting the drill or opening anything over it ends it too. In a routine it's
there until you press Start. Bass drills and strumming patterns don't have it.

### Changing it later

The shape is editable after the fact: open the drill, and **Edit shape** sits in the header of its
preview card. **Done** keeps the change; **Cancel** leaves it as it was, and asks first if you've
changed anything. The name, description and song links live on the **ⓘ** detail sheet. Only the
template is fixed.

**Renaming.** The name is the first line of **About** on the **ⓘ** sheet. Change it and tap **Done**.
Routines that use the drill show the new name; journal entries keep the name it had when you
practised it. A drill always has a name, so if you clear the line and tap **Done**, it keeps the old one. A drill made in a newer version of Red Moon (one that came in an archive or a shared
routine) plays with the click alone, and **Edit shape** says so rather than changing it.

That sheet also holds **Where you learned it** — links out to the lesson or tab page the drill came
from, so a drill you built in February still says who taught it to you in June. See
[Where you learned it](references.md).

Its **Songs** section is a way through, not just a label: tapping a linked song opens that song in
the player. It is there while you are setting a drill up, and stands down — the songs still listed,
just not tappable — once the drill is running, or when the drill is a block inside a routine.
Opening a song from either would strand the thing you were in the middle of.

Changing how many notes per beat a drill plays asks you what should happen to its command tempo,
because the two mean nothing apart.

## Handing one to somebody else

A drill can go to another player on its own, without the routine around it. Open its **ⓘ** detail
sheet and tap the share control in the toolbar. **Send a link** packs the drill inside a web address,
and **Send a file** writes it into one small file. Both go to the share sheet, so you send it however
you send anything else. [A link or a file](routines.md#a-link-or-a-file) says how the two differ.

The shape is what crosses — the drill, its click with its meter, subdivision and swing, its tempo plan and ramp, its tags,
and the name and description you wrote. The control goes while something on the sheet is waiting for **Done**, so
what you send is always what you've kept.

**It goes with the tempo you practise it at**, as somewhere for them to start. Set a drill at 70 for a student and it
opens at 70 on their phone, with a warm-up worked out under it. If you've only just changed the tempo, tap
**Save changes** first: what goes is what's saved.

**Where you keep it does not cross.** Your folders are your filing, and a drill arrives in the other
player's library unfiled, for them to put wherever they put things.

**What you have done with the drill does not go with it.** Not your mastery rating, not its progress, not
when you last practised it, not your star. Their first run is what measures it for them, so the tempo
arrives as a place to start and never as something they have reached. Your song links and your **Where you
learned it** links stay with you too — those point at files and pages on your device.

Nothing is uploaded: the file is written on your device and handed to the share sheet, and where it
goes after that is your choice alone.

## Receiving one

The same file opens on the other side, and there are two ways in — the same two a shared routine
uses.

**Tap it wherever it arrived** — in Messages, in Mail, in Files, in an AirDrop — and Red Moon opens.
If another app offers to open it, choose Red Moon from the list. If you are in the middle of something
in Red Moon, playing a routine for instance, it comes up once you have closed that.

**Or fetch it yourself.** Exercises ▸ the options control ▸ **Receive an exercise…** opens a file
picker showing the practice files it can read and nothing else, which is the way in when the file has
been sitting in Files or iCloud Drive for a week.

Either way, Red Moon shows you **what is in the file before it lands**: the drill's name, its kind,
its meter and its tempo plan (for a round of puzzles, its puzzles and how many questions each round
asks), the sender's version and the day they wrote it. Nothing is written
until you tap **Add**, and what lands is your own copy — nothing already in your library is changed
or replaced. Adding the same file twice gives you two drills, which is the honest answer when the app
cannot know whether you meant to.

The two pickers are not fussy about which is which: a shared exercise picked from the Routines screen
still lands in your exercises, and Red Moon says where it went. **Open**, on that message, goes straight to it.

**You can keep an exercise you were sent without the plan.** It's in **Practice**, under **Sent to you**.
Open it to read its tempo, the notes that came with it and what it plays, send it on, or delete it.
**Start** needs the plan, and so does changing it. Once the plan starts, the same page is the whole exercise.

**See Help & FAQs: "What's free, and what is the plan for?"**

## Your own practice

The last template is the one for practice the app does not model — sight-reading, transcribing,
singing while you play, dialling in your pedals, building loops on a looper, something a teacher
set. Instead of a shape and a tempo it takes your own written instructions, and it runs as a timer
with those instructions on screen.

It has no tempo and no meter on purpose: most of what belongs in one has no BPM at all, and a
setting the run screen never reads is a question with no honest answer.

There is a tick box for **I can do this without my instrument**. That is what lets the block turn up
in an away-from-your-instrument session — see [Today's session](sessions.md). The app cannot tell
from what you wrote, so it asks.

Nothing reads your instructions but you.

## Next

- [Put exercises in an order and play them](routines.md)
- [Let the app plan a session around a goal](sessions.md)
- [The app's own words](terms.md)
