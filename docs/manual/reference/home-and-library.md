# Home and the Song library

## Home

The whole map. There is no tab bar: every screen opens from here and comes back here.

<!-- shot: reference/home | role: screen
     | alt: The Home screen with the greeting, Start today's session, Jump back in, the This week strip, the Practice and Metronome tiles, and the Song library and Journal tiles under Your stuff
     | state: seeded library, Home, one song recently practised -->

**Top bar.** A gear on the left opens [Settings](settings.md); the label is `Settings`. A green **+**
on the right is `Add a song` and opens the file picker.

**The greeting** changes with the time of day and, once you have given one, carries your artist name.
Under it, `Ready to practice?`.

**`Start today's session`** is the filled card in Practice's colour (red, in Blood Moon), and the
primary action. Under it, `Choose how long you have`: it opens a screen asking just that, and builds
the session from your goals. The same button is at the top of Practice. See
[Today's session](../sessions.md).

**`JUMP BACK IN`** appears once you have practised anything, and carries the last thing you
practised — a song with its artist and its speed, a routine with its block count, an exercise with
its command tempos, or a loop with its song, the mode you used and its command — along with when you
last played it. Tapping it reopens that thing: a song in the [song player](song-player.md), a routine on its own
screen, an exercise on its run screen, and a loop in the mode you left it in: `Practice`,
`Active listening` or `Improvise`. Only a loop you opened on its own counts; one you played inside a
routine leaves the routine on the card.

**Hold the card** to pin what it offers: `Most recent`, `Song`, `Routine`, `Exercise` or `Loop`. The
same choice is in [Settings ▸ Practice](settings.md#practice) under `Jump back in`. A pin you have
nothing for yet — `Routine`, before you have run one — shows the most recent of any kind until you do.

**`This week`** is three numbers over the last seven days: `Minutes`, `Days` and `Notes`. All three
count the same week, and none of them is a target — nothing here sets you a number to reach or
measures this week against the last one. **Tap it** for the
[`Practice log`](tools-and-journal.md#practice-log), the counted-up version of the same history at
three scales. The strip is not there at all until you have practised something — and neither,
therefore, is the way in.

**The destinations** are tiles, two to a row, under three headings. Each is a glyph and a name in its
own colour, and the colour is how you find it again. The one exception is on purpose: `Puzzles`
wears the Toolkit's colour, because the two are the Learn section's two doors.

- **`Practice`** opens the [Practice hub](practice.md); **`Metronome`** beside it opens over the
  whole screen.
- **`Your stuff`** holds **`Song library`** and **`Journal`**.
- **`Learn`** holds **`Toolkit`** and, beside it, **`Puzzles`**.

**`Puzzles`** opens the list of [puzzles](../puzzles.md) on the neck, intervals, scales and progressions. It
carries no lock: the list opens for everyone, and a puzzle that needs the plan shows its own.

The tiles carry no description. VoiceOver still reads one — *Practice, your exercises and training
runs* — so nothing was lost from the spoken screen. Before you have added a song, the `Song library`
tile carries one line of its own, `Add a song to get started`, and loses it once you have.

`JUMP BACK IN` includes a session from Today's session you started and have not saved, which stays
until you start the next one; its screen offers `Save` where a saved routine has `Edit`. See
[keeping one](../sessions.md#keeping-one). The routines you have played are on the Practice hub's
Routines shelf.

### On an iPad

A sidebar lists `Home`, the six destinations under their three headings, and `Settings`, with the green **+** at the top. Beside it,
Home keeps its tiles. `Hide sidebar` puts it away and `Show sidebar` brings it back. Upright on most iPads it's closed until you ask for
it, and Home's own bar has the button. See [getting started](../getting-started.md#on-an-ipad).

### The first run

A fresh install asks a short set of optional questions before anything else — your name and how you
play. They are covered in [getting started](../getting-started.md).
The library starts empty; Home shows no `JUMP BACK IN` card and no `This week` strip until
there is something to put in them, and the `Song library` tile reads `Add a song to get started`.

## The Song library

Reached from `Song library` on Home.

<!-- shot: reference/library | role: screen
     | alt: The Song library grouped into lettered sections, each row showing title, artist, loop and marker counts, collections and speed
     | state: seeded library, Library, sorted by title -->

**Top bar.** The sort control on the left is `Sort by`, and its glyph states the current order.
Beside it, `Filter by collection`. On the right, `Import songs`.
Underneath, a search field prompting `Songs and artists`.

**A row** carries the title, the artist, its loop and marker counts, any collections it belongs to,
and, once one of its loops has a command tempo, the song's speed: *slowest 70%*, or *full speed*. The
stripe down its left edge is coloured by that speed too. Tap it to open the [song player](song-player.md).

**Sections** group the list under whatever you are sorting by — initial letters under `Title`, and
under `Speed` four bands, slowest first: `Under 75%`, `75–99%`, `Full speed` and `Not measured`. Each
header carries a count. Sections collapse.

### Sort

The sort control opens a menu of `Title`, `Artist`, `Album`, `Genre`, `Speed` and
`Recently Added`, plus `Ascending` / `Descending`. The chosen key is what the sections are built
from, so changing it re-groups the list as well as re-ordering it.

### Filter

`Filter by collection` opens the facets you have actually used — collections, and the other
descriptive fields a song can carry. Within one facet the choices widen the result; across facets
they narrow it.

### The row's hold menu

Hold a row for `Details`, `Edit` and `Delete`. There is no delete swipe here, and no favourite.

### `Song details`

A read-only summary, with `Edit` in its toolbar.

<!-- shot: reference/song-details | role: screen
     | alt: The Song details sheet showing the title and artist with the key, tempo and length on one line and the song's speed under it, an empty About section, Practise with Map the song, Exercises and Build a routine for this song, and the Progress, References and Audio file rows
     | state: seeded library, song "Feels", Details from the row hold menu -->

- The title, artist, and album with its year. Under them, the key, tempo and length on one line
  and, once the song has a loop, its speed: *slowest 70%*, *full speed*, or `Not measured` until one
  of its loops has a command tempo.
- `About` — free text about the song, with `Edit notes`.
- **`Practise`** — `Map the song`, *your loops laid out where they play* (see
  [mapping the song](../songs.md#mapping-the-song)), then **`Exercises`**, which says how many drills
  are linked to the song (*4 linked*, or *None*), then `Build a routine for this song`. Inside
  `Exercises`: the linked drills, each opening its run screen when tapped and unlinking on a swipe,
  and `Link exercises`. With none linked it reads *No drills linked yet.*

The rest is behind a row each, and each row says what is behind it:

- **`Progress`** — how many loops the song has. Inside: `Speed`, and `Slowest loop`, the loop that
  sets it (when a loop has a command tempo), then **`Practice stats`**: counts of `Loops`, `Markers`
  and `Annotations`.
- **`References`** — **`Where you learned it`**: links out to the transcription or breakdown you
  worked from, with an `Add a link` button. See [where you learned it](../references.md).
- **`Audio file`** — the file's format and size, or *Missing* when the audio no longer resolves.
  Inside: the `File` row and `Replace audio file…` beneath it. The app's own words for what that
  does: *Points this song at a different file — for a song whose audio is missing, or one linked to
  the wrong track. Your loops, markers, takes and practice history all stay with the song.* Under
  them, `Send this song…` opens `Send this song` (`Sent as`, `Goes with it`, `Stays with you`, with
  `Cancel` and `Send…` in the bar), which sends the loops, markers and tempo and never the audio — *The
  audio stays with you: they add their own copy.* `Export audio file only…` opens the share sheet on
  the file itself, as you imported it — *for a DAW or another device*. It isn't offered until Red Moon
  holds its own copy of the song, which an older linked song gets the first time it plays;
  `Send this song…` is on every song. A song someone sends you opens on `Add this song?`, with
  `Cancel` and `Add`, and lands with no audio: `Open` on the confirmation shows it with
  `Find the file`. One you already have opens on `Add these loops?` instead: put its loops and markers
  on your own song, or `Add as a separate song`. `Next`, when the two recordings differ in length,
  opens `Check they line up` (`Earlier`, `Later`, and `Play` with the loop's name). The confirmation has
  `Open`, `Undo` and `OK`.
- **`Collections`** — their names. Shown only when the song is in one.

### `Edit song`

<!-- shot: reference/song-edit | role: screen
     | alt: The Edit song sheet with title, artist, album, genre, year, BPM, downbeat and the major/minor key picker
     | state: seeded library, Slow Bend, Edit from the row hold menu -->

`Cancel` discards, `Done` keeps. It carries:

- **`Details`** — `Title`, `Artist`, `Album`, `Genre`, `Year`, `BPM` and `Downbeat (s)`.
- **`Key`** — a `Major` / `Minor` switch and the twelve roots, with `Clear` to unset it. Its footer says
  the key is the one the record plays in.
- **`Pitch`** — `Raise or lower`, six semitones either way, with the key it lands in under it, then
  `Back to the recording`. Free.
- **`Collections`** — `Add a collection`.
- **`Notes`**.
- **`Practice stats`**, read-only, as above.

### Importing

`Import songs` opens the system file picker. One file is read under a card that names it, then opens.
Several are listed in a sheet as they're read, each *Added* or skipped with its reason, under a title
that counts along (*Importing 2 of 5*); tap an added song to open it, or `Done`. Files are copied into the app, so the original can move without
breaking the song. The empty library offers **`Import a song`** and **`Try the demo`** instead; the
demo is *Binta*, the song Home offers to start on, and it opens.

Procedure for all of this is in [songs](../songs.md).
