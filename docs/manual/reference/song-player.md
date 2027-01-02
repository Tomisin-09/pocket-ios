# The song player

The waveform screen. Reached by tapping a song in the [library](home-and-library.md), or the
`JUMP BACK IN` card on Home. Procedure is in [looping](../looping.md); this page names the parts.

<!-- shot: reference/player | role: screen
     | alt: The song player with the title strip, the speed bar, the status line, the waveform, the transport and the Loops panel
     | state: seeded library, Binta, idle, Loops panel expanded -->

## The title strip

`Back to library` on the left. Beside it the song's title and artist, and on the right its speed,
which is its slowest loop's command tempo: *slowest 60%*, or *full speed*. The speed shows once a
loop has a command tempo. **Hold the title** to open
[Song details](home-and-library.md#song-details) — there is no button for it.

A song raised or lowered in [Edit song](home-and-library.md#edit-song) says so under those, in teal:
*+1 semitone*. Tap it to open Edit song. In landscape it sits beside the title.

## The speed bar

- **`Playback speed`** — the slider that slows the song down without changing its pitch. Its
  accessibility label states the current value.
- **The command line** — under the slider while a loop is running. `Command` on the left, with the
  loop's command tempo, or *—* before it has one. On the right, a capsule naming the playing speed,
  such as **Set 92% as command**, which makes that speed the loop's command, with an undo. When the
  playing speed and the command agree it reads `At command`. A backing track has the line too. See
  [setting a loop's command tempo](../looping.md#setting-a-loops-command-tempo).
- **`Reset`**, and the shortcuts beside it, return it to full speed or jump to a fixed fraction.
- **The BPM readout** shows the song's tempo, captioned `BPM`. It reads *Tempo not set* until you
  give the song one.
- **Holding the BPM readout** carries that tempo out of the song — to the metronome, or into a new
  exercise. It carries the number as shown, which is the song's tempo at the speed you have set.
- **The metronome button** turns a click on over the song. **Holding it** opens the tempo editor.
- **`Repeat the song`** loops the whole track rather than a marked span.

## The status line

The row beneath the speed bar, which changes with what you are doing.

- **`Loop controls`** — *tap* for the gesture cheatsheet, a nine-row popover reproduced in full in
  [gestures](../gestures.md). **Hold it for the player's own settings** — the four in
  [Settings ▸ Song player](settings.md#song-player), surfaced where they apply. This hold has no
  visible hint, which is why it is written down here and there.
- **`Follow`** — a chip. Off, pinch-zoom holds the spot under your fingers; on, it tracks the
  playhead.
- **`Set the 1`** — marks where the bar starts, so a click can line up with the music.

While a span is being drawn the line is replaced by the A/B strip; while you are placing the 1 it is
replaced by the downbeat bar. So those three states never overlap.

## The waveform

The drawing of the song, with a time ruler beneath it and the playhead across it.

- **Tap or drag** to seek. `Song position` is the accessible handle for the same thing.
- **Pinch** to zoom.
- **Hold and drag across it** to draw a loop directly.
- **`Marker`** drops a marker at the playhead (when no loop is running).
- A **minimap** strip under the waveform shows the whole song; it can be turned off in
  [Settings ▸ Song player](settings.md#song-player).

## The transport

`Back 10 seconds` · **`Play`** · `Forward 10 seconds`, with **`Loop`** and **`Marker`** either side
of them. Hold either skip button to change how far it jumps. Which side `Loop` sits on is a setting.

The three middle buttons are the same three with a loop running, and the skips then move within the
loop rather than the song — they stop at its ends, and never turn it off. Moving between loops is a
tap on a row in the Loops panel below.

With a loop running, `Loop` and `Marker` are replaced by a single **`Snag`** button, and the loop's
colour strip with its ✕ takes the other side.

## Snags

`Snag` marks the spot you are playing as one that went wrong. One tap — there is nothing to name and
nothing to confirm, so you can keep playing. Each one shows as a short crimson tick under the
waveform, so several in the same place read as a cluster.

Marks **inside the loop you are running** are drawn at full strength and the rest fade back, so what
stands out is what is in front of you. It goes by where a mark sits, not by which loop you made it
in — so a mark another loop left behind still counts if it falls inside this one. With no loop
running, all of them are drawn at full strength.

When your snags land close together, the status line offers to **tighten the loop around them**.
Taking it does not change the loop: it opens the shorter range as a live A / B span so you hear it
first, and `Save changes` is what commits it. If your snags are spread across the loop, nothing is
offered — that spread is telling you the trouble is not in one place.

Snags live in the `Snags` panel below, where you can jump to one, leave a line on it, or remove it. A
loop's row in the
`Loops` panel also shows how many marks fall inside it, so you can see which passage has been giving
trouble without opening anything.

Nothing scores them, and nothing charts them over time. A count says *where* the marks are, never
how you played. `Snag` is for you.

## A loop's span history

Hold a loop's row to open its settings, and under **Range** there is **How it got here** — every
time you changed that loop's range, newest first, with the speed you were playing at when you
changed it. A row reads *Narrowed · 0.85×*, or *Widened*, or *Moved* when the range shifted along
the song without getting shorter or longer.

Where an earlier range was wider than the one you are on now, the section offers to **widen back to
it** — one step back, to the range you were working at before, rather than all the way to where you
started. It does not change the loop: it opens that wider range as a live A / B span so you hear it
first, and `Save changes` is what commits it.

The section shows the three most recent changes, with `Show all` when there are more. It only
appears once a loop has a history.

<!-- not-in-source: "Show all" — the button reads "Show all 5 changes", the count assembled at runtime -->

## The panels

Three collapsible lists under the transport, each headed with its name and, when collapsed, a count.

### `Loops`

One row per loop: its name, its range as times, its command tempo once it has one, and — when there
are any — how many snags fall inside its range. Each row carries **play**, an
**adjust range** control that takes you back to the waveform to drag the ends, and a **ramp** control
that opens the loop automator.

**Hold a row** to open `Edit loop` — the sheet opens straight away, with no menu in between.

<!-- shot: reference/loops-panel | role: panel
     | alt: The Loops panel expanded, each row showing the loop name, its range, its command tempo and the play, adjust and automator controls
     | state: seeded library, Binta, Loops expanded -->

**Hold the panel header** to start selecting, then tap rows to act on several at once.

### `Markers`

One row per marker: its name and its time. Tapping a row seeks there. Holding one opens its edit
sheet. Marker names can also float over the timeline as you play up to them — a setting.

### `Snags`

One row per snag, in the order they fall in the song: the time, the loop you were running when you
marked it, and the speed you were playing at if it was not full tempo. Tapping a row goes there and
plays. The ✕ removes it.

<!-- shot: reference/snags-panel | role: screen
     | alt: The song player's Snags panel open with three snags, each with its time and loop, two at 75%, and a line under the first
     | state: seeded library, Binta, Loops folded, Snags opened -->

**Hold a row** to leave yourself a line about that snag, for when you come back: *What’s stopping you
here?* It saves to the Journal of the loop the row names, or, if that loop is gone, of the loop the
snag falls in now, and shows under the row from then on. Hold it again to change it, or clear it to take
it out. Removing the snag doesn't remove the line: it stays in the Journal as a note on that loop.

It's the same line `Name the notes` shows under its strip, so one written in either place shows in both.

The rows stay in song order rather than being grouped by loop, so two marks a beat apart sit
together even when you made them under different loops. A snag whose loop you have since deleted
keeps its place and simply shows no loop name.

A note you snagged in `Name the notes`, somewhere you were stuck working a lick out, is listed here too,
in its place in the song.

There is nothing else to a snag — no name, no colour, no rating — so there is no selection mode. It
starts collapsed.

## The sheets

### `Edit loop`

<!-- shot: reference/loop-edit | role: screen
     | alt: The top of the Edit loop sheet, showing About with the name, Favourite, Type and Range, and the Practise section beginning beneath it
     | state: seeded library, Binta, loop "Chords" held, Edit loop, top of the sheet -->

`Cancel` discards, `Done` keeps, including what you change on the screens its rows open.

- **`About`** — the name, a `Favourite` star, `Type` (with its ⓘ) and **`Range`**, the span as
  times. Tap `Range` for `Adjust range on waveform`, to go back and drag it, and **`How it got here`**
  once the range has changed.
- **`Practise`** — `Practice now`, **`Active listening`**,
  **`Watch it on the neck`** (once the loop's piece has a note on the neck: the lick on the neck,
  lit as the loop plays; see [practice](practice.md#watch-it-on-the-neck)), **`Improvise`**, and the
  **`Backing track`** switch, which marks the span as something to solo over.
- **`Progress`** — `Command tempo` and `Focus`, each with an ⓘ, defined in
  [the app's own words](../terms.md); then **`Journal`**, notes written against this loop, showing a
  count or `None`.

The rest is behind a row each:

- **`References`** — **`Where you learned it`**: links out to whatever explains this passage, with
  an `Add a link` button. See [where you learned it](../references.md).
- **`Works on & tags`** — **`Works on`**: the skills this loop serves, so the goals that can bring
  it into a session. `Add skills` states them, from the whole catalogue or your own. A tag that names
  a kind of drill adds that kind's skills too, each saying which tag it came from, and they go when
  the tag does. **`Tags`**: your own labels, plus a row of suggestions.
- **`Colour`** — how the span is drawn on the waveform, including `Custom colour`. The row shows the
  colour, and says `Auto` when it follows the loop's place in the song.

`Delete loop` is at the bottom.

### The loop automator

<!-- shot: reference/loop-automator | role: screen
     | alt: The loop automator sheet with the Start, Target, Steps and Loops per step fields above the ramp summary
     | state: seeded library, Binta, automator opened on "Chords" -->

A ramp for one loop, expressed in percentages of the song's speed: `Start`, `Target`, `Steps` and
`Loops / step`, with a summary of the climb above them and the BPM it works out to below.

**`Set ramp`** starts it, and the sheet stays open while it plays. The staircase lights the current
step, with the live speed, the step and the pass under it, and the fields lock. **`Stop ramp`** ends
it and pauses the song. **`Resume`** appears above it if something else paused the song. A ramp that
has played out reads *Done*, with **`Run again`**. It asks
`Which was the fastest step you played cleanly?` over a chip for each step's speed, none of them
picked. A pick lights that stair and puts **Set 92% as command** above `Run again`, which sets the
loop's command tempo to that step, closes the sheet and leaves an undo on the player. A pick that is
the command already reads *92% is already the command* instead. `Cancel` becomes `Close` once a ramp
has started, and leaving the sheet either way ends the ramp.

### The tempo editor

One way in — hold the metronome button on the speed bar. (Holding the **BPM** readout beside it used
to open this too; it now carries the tempo out instead.)

<!-- shot: reference/tempo-editor | role: screen
     | alt: The tempo sheet on a song with a tempo: play and Click at the top, the tempo card with Half and Double, and the section for the 1 beginning below
     | state: seeded library, Binta, tempo editor open -->

Titled `Set tempo`, it runs in the order you'd use it: find the tempo, hear it, then line up the bar.

- **`Play`** and **`Click`** sit at the top, so you can hear the tempo while you set it. The click
  plays what you've set before `Done`: the tempo, the 1 and the bar. `Cancel` puts the song's click
  back as it was, and `Done` keeps the switch as you left it. Until there's something to click, the
  strip says what's missing instead: *The click comes with a tempo*, or *Mark the 1 to hear the
  click*.
- **`Find the tempo`** comes first on a song with no tempo. It listens to the song for its beat and
  the 1, exact enough for a song played to a click to stay on the beat to the end. If it can't hear
  a steady beat, it says so.
- **The tempo** then takes its place: the number, where it came from (found, tapped, typed, or the
  song's own), and a line for the bar and its 1, such as *4 beats a bar · the 1 at 0:02*. Finding,
  tapping or typing a tempo turns the click on, so pressing `Play` is the check. A guitar playing
  every half-beat can read as double time: if the click comes twice a beat, `Half` fixes it, and
  `Double` does the reverse. Each shows the tempo it gives. On a found tempo both stay exact and
  place the 1 again.
- **`The 1`** appears once there's a tempo, with two questions to answer by ear with the click on.
  `Beats in a bar`: 3, 4, or `More…` for the other time signatures. `Which beat is the 1?`: one
  button a beat. The click plays the 1 higher, so choosing a beat moves that accent. Keep the one
  that sounds like the start of the bar. Under them, `Mark the 1 at the playhead` or
  `Set the 1 on the waveform`.
- Under that, the editor says what one tempo can't do: *Works best with songs played to a click. A
  song that speeds up or slows down will drift.*
- **The other ways to set it**, each saying when it's the one:
  - `Tap along` opens a page with a big pad, `Tap to the beat`. Play the song and tap along. *The
    reading follows your last few taps*, and tapping reads the playhead, so a loop or a slower speed
    still reads the song's true tempo. `Reset` starts again, and *Use 89 BPM* (with your reading)
    sets it and takes you back. The click stays quiet on this page.
  - `Type a tempo` opens a field in place. Type the number and press `Use`.
  - `Tap through the song` opens a screen of its own for a song whose tempo moves. Play the song and
    tap every beat to the end. Each tap becomes a beat, so the grid follows the band when it speeds
    up or slows down. `From the start` plays the song from the top, letting go of a loop first, and
    `Done` keeps them. A tap near a clear hit moves onto it, and a beat you miss is filled in. With
    no 1 set, start on a 1: the first tap becomes it.
  - `Find the tempo` is listed here too once the tempo shown came another way.

A song that has its beats opens the editor with **`The beats`**: how many there are, how far the
tempo moves, and `Use one tempo` to go back to a steady one. Setting a tempo any other way goes back
to one tempo too, and the tempo's card says so before `Done`. Either can be undone from the bar that
appears.

### The player settings sheet

Titled `Song player`, and reached only by **holding `Loop controls`**. It carries the same
controls as [Settings ▸ Song player](settings.md#song-player): `Loop control on left`,
`Show minimap`, `Show marker labels`, `Zoom follows playhead`, `Snap when seeking`, and the hold
tips' `Show hold tips` and `Show the tips again`.

### The others

- **Marker edit** — a marker's name and position.
- **Bulk edit** — `Type` and `Focus` across every loop you have selected.
- **Journal** — notes for this loop, from the `Journal` row of its edit sheet.
- **Active listening** and **Improvise** — the two alternative run modes, opened from the same sheet.
- **Watch it on the neck** — the loop's piece lit on the neck as it plays, from the same sheet.
- **The practice run** takes over the whole screen; it is covered in [practice](practice.md).

## Landscape

Turn the phone and the waveform takes the full width, with the panels moving into a drawer. The
controls are the same ones. `Loop controls`, `Follow` and `Grid` are at the top, beside the song's name, and so is the bar for
setting A and B or the 1. Where there isn't room for the words, `Loop controls` is its ⓘ and *+1 semitone* is *+1*.

With larger text, either way up, everything above your loops grows with it as far as there's room, so there's still a waveform to see.
Your loops, markers and snags grow all the way.

## On an iPad

On its side, an iPad shows the player in two columns. On the left are the speed bar, the waveform, the overview and the transport,
with `Markers` and `Snags` side by side under it. On the right are your loops, with the song's `Tab` under them.

**The tab follows the song.** It draws the notes you've worked out in `Active listening`, scrolls to the row that's playing and marks
it, and a tap on a row goes to that spot. Nothing is written there: that's done in [the song map](../songs.md#the-songs-tab). Before any loop has
notes it reads `Tab`, `None`, and opened it says *Notes you work out in Active listening show here as tab.*

In a narrower window, upright on an 11-inch iPad say, the player is the phone's one column, wider, and has no tab. In a short one,
a quarter of the screen say, it's the phone's on its side, with the loops in the drawer.
