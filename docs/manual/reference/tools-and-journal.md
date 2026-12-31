# Metronome, Journal, Practice log and the Toolkit

## Metronome

Reached from the `Metronome` card on Home, and it takes the whole screen. Procedure is in
[the metronome](../metronome.md).

<!-- shot: reference/metronome | role: screen
     | alt: The metronome screen with the beat dots, the BPM readout over the tempo tape, the Ramp and Drone tiles under The band, and TAP, Start and record at the bottom
     | state: Metronome open, stopped -->

**Top bar.** A back chevron on the left. The title in the middle. On the right, the 🔖
`Presets`, which opens the sheet below.

**The beat dots** run across the top, one per beat in the bar, each a button, *Beat 1 of 4* and so
on, whose value is `Accent`, `Beat`, `Ghost` or `Off`. A tap moves it to the next. Size and outline
show the state; a dashed ring is off. With a subdivision on, smaller dots sit between them. The dots
dim in step with a withdrawn bar rather than carrying on. Under them, *Tap a beat to change it*.
**The meter control** sits below that, showing the time signature and what has been changed from it.
With a preset loaded, its name sits under the meter with `Unload preset` (✕), and an **Update** button
under that while the screen differs from it.

**The tempo readout** is the BPM number with its Italian marking under it. The caption changes to
`Downbeats only` or `Click withdrawn` while the click is thinning out.

**The controls** — `Decrease tempo` and `Increase tempo` flank the readout; under it the `Tempo`
tape, a ruler marked with the Italian tempo names that you drag sideways, left for faster.

**`THE BAND`** — a tile for each part that plays with the click: `Ramp`, `Drone`, `Chords` and
`Groove`. Each says what it is set to, or `Off`, and has a power button in its corner that turns it
on or off where it is. A tap anywhere else on the tile opens its sheet.

**The transport** is pinned at the bottom: `Tap to set tempo` (*TAP*), then `Start`, becoming `Pause`
and then `Resume`, with
`Stop and reset` appearing beside it once anything is running. While the click is stopped, the record
button `Record this session` sits on the other side of `Start`, and under them a line counts the takes
recorded here, *3 takes on the metronome*, which opens them. While a take is recording, a red dot and
its running time sit above the buttons.

### While the click plays

The screen changes while the click plays, and goes back when it pauses or stops.

**Top bar.** The title has a line under it: the chords' bar, *Bar 5 of 12 · 4/4*; the bars since
starting, *Bar 7 · 4/4*; *Counting in · 4/4* while a ramp counts in; `Paused` while paused.

**The chord card**, with `Chords` on: `Now` over the chord being heard, `Next` over the next different
chord, with the beats until it (*Next · in 8*), then the line of four bars, the one being heard
outlined. A loop longer than four bars adds *Line 2 of 3*, with a dot for each line up to eight.
VoiceOver reads the card as one line: *Chord now D7, next A7 in 8 beats, line 2 of 3*.

**The beat dots and the tempo**, larger, with `Decrease tempo` and `Increase tempo`. The line under the
tempo says what a running ramp does next.

**`THE BAND`**, with `Tap to turn on or off` and `Mix`, which opens the band sheet's `Mix` page. Under
them a switch for each part, `Click`, `Drone`, `Chords` and `Groove`, each `On` or `Off`.

**The transport**: `Tap to set tempo`, `Stop and reset` and `Pause`.

### The Ramp sheet

Opened from the `Ramp` tile, titled `Ramp`, at full height. A `Ramp the tempo` switch, and once it is
on, `By Bars` or `By Time`, then `Increase by`, `Every`, `Up to`, a `No limit` switch, the ramp
staircase, and `Start ramp` pinned to the bottom edge. `Done` closes it.

### The band sheet

Opened from the `Drone`, `Chords` or `Groove` tile, titled `The band`, at full height; the click
plays on under it until `Done`. Five pages:

- **`Mix`** — a level for `Click`, `Drone`, `Chords` and `Groove`, each a vertical fader with its
  percentage above it and a power button under it.
- **`Click`** — the click's sound, the same list as in Settings.
- **`Drone`** — `Play a drone`; `Follow the chords' key`; `Key`, twelve buttons from C to B; `Sound`,
  `Organ`, `Reed` or `Pad`; `Voice`, `Root`, `Root + 5th` or `+ Octave`; and `Register`, `Low` or
  `Middle`.
- **`Chords`** — `Play chords`, with an ⓘ; the bars, with `Listen` beside their count while the metronome
  isn't playing (`Stop` while they're heard), and `Clear` (`Undo` under them after it); `Bars`, − and +;
  `Start from`; `Key`, twelve buttons from C to B; `SOUND`, `Keys` or `Guitar`; and `RHYTHM`: the
  one picked, on a card that draws it, with `Listen` and `With` a groove while the metronome isn't playing (each
  `Stop` while it's heard); then every rhythm the sound has in this meter. In 4/4, for the keys, `On 1`,
  `Two-feel`, `Charleston`, `Push`, `Mix`, `Boom-chick`, `Bossa`, `Stabs` and `Yours`, and under
  `One note at a time`, `Up and down` and `Rolling`; for the guitar, `Folk`, `Down-up`, `Reggae` and `Yours`
  under `Strum`, `Up and down`, `Rolling` and `Travis` under `Pick`, and the keys' first eight under `Comp`. In
  any other meter, `On 1`, `Yours`, and `Two-feel`, `Boom-chick` or `Up and down` where they have a bar. The card
  of `Yours` has the bar in eighths, each a button, and in 4/4 `Every beat`, `3-3-2` and `Off the beat`. Tapping a
  bar opens its picker: `Split this bar` (on a split bar, a button for each half's chord, `Second chord on` with − and +,
  and `Join`), the root, `♭`, `♮` or `♯`, the types under `Common` and `More`, `No chord`, and `Previous`,
  `Next` and `Done`.
- **`Groove`** — `Play a groove`, with an ⓘ; then the groove picked, on a card with its beat drawn: `Fills`,
  with an ⓘ, on `Rock`, `Boom bap` and `Lo-fi`; `Listen` while the metronome isn't playing (`Stop` while it's
  heard); and `Set to` its tempo, which reads `You're at` once the metronome is there. Under it, every groove
  that plays in this meter, each a tile with its tempo. In 4/4: under `Rock and funk`, `Rock` and `Funk`; under
  `R&B and hip-hop`, `R&B`, `Boom bap` and `Lo-fi`; under `African and Latin`, `Afrobeats`, `Sangotedo Rhythm`
  and `Bossa nova`; under `Jazz and blues`, `Jazz`, `Walking Jazz` and `Shuffle`; under `Originals`,
  `Molawa's Groove`, `Lekside's Groove`, `Raven's Groove`, `Deco's Groove` and `AB's Groove`. In 12/8:
  `Slow blues` and `Shuffle`. In 6/8: `Ballad`. In 3/4: `Jazz waltz`. In a meter none of them plays in, all
  nineteen. When the groove picked can't play, because of the meter or because it came from a newer Red Moon,
  a line under the switch says the drums rest.

<!-- not-in-source: "Set to" — the button reads "Set to 100 BPM", the groove's own tempo put in at runtime (ADR 0430 D3) -->
<!-- not-in-source: "You're at" — the same place reads "You're at 100 BPM" once the metronome is there (ADR 0430 D3) -->
<!-- not-in-source: "With" — the button reads "With Rock", the groove put in at runtime (ADR 0431 D6) -->

### The Presets sheet

Opened from the bookmark, and titled `Presets`. `Save as a preset` asks for a name.
`Save as exercise…` opens the New exercise sheet on its template step. The footer under them says
`A preset keeps the tempo, the bar and the band.` Under *Your presets*, newest first, each says its
tempo, its meter and the parts it plays, and has a ⋯ menu (`Make exercise…` · `Send this preset…` ·
`Rename` · `Delete`); the loaded one is ticked. Tap to load. When loading would replace bars that no preset holds, it asks
`Replace your chords?` first, with `Replace` and `Cancel`. Swipe left for `Rename` and `Delete`.
`Send this preset` says what goes and who it's `Sent as`, with `Send…` in the toolbar. One that arrives opens on
`Add this preset?`: its tempo, its bar and each part that plays, `Play it`, `Goes in`, and `Add` to keep it.
Without the plan `Save as a preset`, `Save as exercise…`, `Make exercise…`, `Send this preset…` and `Add` have a lock,
and open the plan's page. So does the loaded preset's *Update*, on the Metronome.

### The Time & feel sheet

Opened from the meter control, and titled `Time & feel`. Every option is a chip, four to a row.

<!-- shot: reference/metronome-settings | role: screen
     | alt: The top of the Time & feel sheet, showing the seven Time signature chips, the Subdivision chips and the Pattern chips; Swing and Click withdrawal follow below the fold
     | state: Metronome open, meter control tapped, scrolled to the top -->

- **`Time signature`** — seven presets; the chosen one's music is named beside the heading.
- **`Grouping`** — for 5/4 and 7/8 only, each grouping as a chip showing its shape, footnoted *The
  first beat of each group is accented.*
- **`Subdivision`** — `None`, `Eighths`, `Triplets`, `Sixteenths`, footnoted *Extra clicks between
  the beats, quieter than the beat itself.*
- **`Pattern`** — `All`, `2 & 4`, `Downbeat`, `Offbeats`, with *Custom* beside the heading once a beat
  has been tapped. `2 & 4` is dimmed outside 4/4, and `Offbeats` without a subdivision.
- **`Swing`** — `Straight`, `Light`, `Medium`, `Hard`, dimmed unless the subdivision is `Eighths` or
  `Sixteenths`.
- **`Click withdrawal`** — `Off`, `Gentle`, `Standard`, `Deep`, with the chosen one's line saying what
  it does across the eight-bar cycle, and what the cycle is for.

Edits apply live. There is no commit step.

### On an iPad

One screen, stopped and playing alike, so nothing moves when you press `Start`. On its side the tempo is on the left, over the
buttons. On the right are the chord card, whenever `Chords` is on, the band's tiles, and the ramp's settings, open, with `Start ramp`
at the top of them. Upright they're in one column in that order.

The band has a `Click` tile in place of the `Ramp` one: it says the click's level, opens the mix, and turns the click off and on.

## Journal

Reached from `Journal` on Home.

<!-- shot: reference/journal | role: screen
     | alt: The Journal timeline with the All / Notes / Takes / Pieces filter and day sections mixing notes and takes
     | state: seeded library, Journal, notes and a take across two days -->

**Top bar.** `Journal options` — the ⋯ — then the ＋, `Add to Journal`, which holds `Write a note`
and `Record a take`. Underneath, a search field prompting
`Search by song, exercise, template or date`.

**`Journal options`** holds a `Sort` picker of `Newest first` / `Oldest first`.

**The scope control** — `All`, `Notes`, `Takes`, `Pieces`.

**The feed** groups by day under `Today`, `Yesterday` and then dated headers.

- **A note** shows its kind chip, the time, the text, an owner caption, and the snapshot it kept.
- **A take** shows a play control, its name, its length and the time, plus its owner caption.
- **A piece** is a loop's saved transcription from `Count the notes`: 🧩 Piece, the time it last
  changed, one line saying how many notes it has and how many are unnamed, and the loop. *See the
  notes* opens its tab, or its names if it was named by ear, in place, and *Hide the notes* folds it
  again. There is one per loop, always the current version; saving again or editing its names moves it
  to that day. Tap the loop to open it in `Active listening`, where `Name the notes` is. It has no hold
  menu.
- **The owner caption** is a link where the thing still exists and has a screen to open; plain text
  otherwise. A loop opens where the note was written: a Listen or Transcribed note opens `Active listening`,
  an Improv note opens `Improvise`, and anything else opens the loop's ordinary practice once it has a
  command tempo. A line left on a snag in `Name the notes` names its note (*Intro lick · note 23*) and
  opens `Name the notes` there.
- **The count** (*6 entries*) ends the caption line when that exercise or loop has more than one row
  under the current scope. It, and *Show all 6 for …* in the hold menu, open the exercise's or loop's
  rows on their own screen: a header with its name and the first and latest tempo its notes kept,
  `All` / `Notes` / `Takes`, the rows without captions, and `Open` in the top bar. Nothing on
  that screen is saved; Back returns to the feed where you left it.

**Delete** is a left swipe on a note or a take (the swipe shows the button; it never deletes on its
own) and the last item in the hold menu. A take's hold menu leads with `Rename`, then `Export take…`;
renaming is also a right swipe. A take you haven't named reads `Take 3`, numbered where it was recorded.
<!-- not-in-source: "Take 3" — built at runtime from the take's number (ADR 0307, TakeNumbering.name) -->

Empty, the wording follows the scope you are in — `Nothing here yet`, `No notes yet` or
`No takes yet` — and a search with no hits says `No matches`.

### `Record a take`

From `Add to Journal`. One round control — `Start recording`, then `Stop and save this take` while it
runs — with the timer and the headphone cue beneath it, and a line saying the take saves straight to
your Journal. `Done` closes it, and is unavailable while a take is recording; so is swiping the sheet
away. A kept take is confirmed in place, and the sheet stays open for another.

### `Quick note`

<!-- shot: reference/quick-note | role: screen
     | alt: The Quick note sheet with the What just happened? field, the kind chips and the line stating where the note saves
     | state: an exercise run screen, quick note tapped -->

One field prompting `What just happened?`, the kind chips, and a line naming where the note lands.
`Cancel` discards; `Save` is unavailable until you have typed something. The sheet touches no
transport.

Which chips appear depends on where you opened it — a note with no unit behind it is offered four
rather than seven. The full table is in [the journal](../journal-and-practice-log.md#the-kinds).

### The Journal on an iPad

On its side, and upright on a 13-inch, the `Practice log` stands beside the timeline, with its own ⋯. In a narrower window the Journal
is the timeline alone, and Home's `This week` opens the log, as it always does.

## `Practice log`

Reached from the `This week` strip on `Home`. The strip is not drawn until something has
been practised, so neither is the way in.

<!-- shot: reference/progress | role: screen
     | alt: The Practice log screen with This week's bar chart, the arrows beside its title, and What you played under it
     | state: seeded library, Home, This week strip tapped, several weeks of history -->

- **`This week`** — minutes and days, over a bar per day. **‹** and **›** beside the title step back
  and forward a week, as does swiping the chart; once you have gone back, `This week` in the header
  returns to now, and the title names the week instead.
- **The month section** — its heading names the month it is showing (*August*), because a calendar
  grid with no month on it is ambiguous once you have scrolled past the top. Minutes, days, new
  tempos when there are any, the longest day once there are two days to compare, and a grid shaded
  against a typical day of that month, with a `Less` → `More` key. It pages like the week,
  with `This month` to return.
- **`What you played`** — under both, the period's time by kind, largest first; tap a kind to open it
  onto the exercises, loops or songs. `By kind` and `By song` regroup it: by song, each song with its
  time, opening onto the kinds of work that time went on. With a long-term goal, `By goal` joins
  them: each goal with its time, opening onto kinds of work (a set onto its songs), and `Free play` (*Practice no goal
  names*) opening onto the songs it went on. A goal with no time reads *0 min*. Tap a practised bar
  or day to narrow it to that day, and the date beside the title to widen it again.
- **More about** ‹month› — at the foot of the month section, following its pager, and absent for a month with nothing
  in it. A month that is over has its recap first (in the first week of the next month, a card
  above This week opens it too): `Tempos` lists the drills that reached a new tempo and the songs
  played most, `Month` the month's grid, and `Share this picture` sends the picture. `When you play` shows the month's minutes by `Time of day` or by `Day`, or its sittings by
  `Length`. `Goals`, once you have a long-term goal, lists your goals in rank order with their time
  and when each was last practised, then `Free play`, then `Time most days`: `You chose` and
  `A middle day you played`. Each row shows its answer before you open it.
- **`All-time`** — time played and sessions with the date you started, and
  **`What you've built`**: counts of `Exercises`, `Loops`, `Mastered` and `Notes`.
- **⋯** (top right) — `Export spreadsheet…`: every run as a row of a CSV file, through the share
  sheet.

With no finished runs it says `Nothing here yet` and describes what will fill it, and has no ⋯.

Nothing on this screen is a grade, and there is no target anywhere on it.

## Toolkit

Reached from `Toolkit` on Home. Six sections, each carrying a count or a state.

<!-- shot: reference/toolkit | role: screen
     | alt: The Toolkit hub listing My chords, My progressions, My tabs, References, Tuner, Glossary and Help & FAQs
     | state: Toolkit open -->

| Section | Subtitle | Trailing |
|---|---|---|
| `My chords` | `Your saved voicings` | How many, or `None yet` |
| `My progressions` | `Progressions you've written` | How many, or `None yet` |
| `My tabs` | `Tabs you write on the neck` | How many, or `None yet` |
| `Tuner` | `Tune by ear or mic` | Its instrument, `Guitar` or `Bass` |
| `Glossary` | `Chord, scale & theory terms` | The term count |
| `Help & FAQs` | `How Red Moon works` | The answer count |

### `Tuner`

<!-- shot: reference/tuner | role: screen
     | alt: The tuner listening, with the note disc, the cents gauge, the string circles and the reference pitch caption
     | state: Toolkit ▸ Tuner, microphone allowed
     | device: iPhone — the tuner needs a microphone hearing a real string; a simulator has none and photographs an idle gauge -->

It needs the microphone; refused, it says `Microphone access is off` and offers `Open Settings`.

The note disc names what it heard and colours itself in or out of tune, over a needle gauge flanked
by `♭ Flat` and `Sharp ♯`. The status line above reads `Listening…`, then `Too flat, tune up` or
`Too sharp, tune down`, then `You're in tune!`.

In guided mode a row of string circles sits underneath, captioned `Tap a string to hear it`; the one
nearest what you are playing is the target. Chromatic mode replaces the row with a single **Hear**
button, and has **♯ ♭** beside `Tune settings`, to name notes in sharps or in flats; guided names them
as the tuning does. The bottom caption names the reference pitch and the tuning.

`Tune settings` in the toolbar opens `Instrument`, `Mode`, `Tuning`, `Reference pitch` and
`Success chime`.

### `My chords`

A grid of saved voicings, newest first, with **+** (`Build a chord`) in the toolbar. Tap one for its
detail — a large diagram, **Hear**, `Rename` and `Delete`, with `Send this chord` in the toolbar. Empty, it
reads `No saved chords yet`.

### `My progressions`

A list of written progressions, newest first — each row its name, its chords and its numerals — with
**+** (`New progression`) in the toolbar. Tap one to open it in the builder: a name, `Written in`,
`Chords`, `Chords in the key`, `Any chord` with its `Chord type`, `Save`, `Send this progression…` and
`Delete progression`. Swipe a row to delete it; hold one for `Send this progression…`. Empty, it reads
`No progressions yet`.

### `My tabs`

A list of written tabs, the one changed last first, each row its title, when it changed, and its notes,
sections and instrument, with **+** (`New tab`) in the toolbar. Tap one to read it, with `Edit` and
`Send or export tab` (`Send this tab…`, `Plain text` or `PDF`) in the toolbar. Hold or
swipe a row for `Rename` and `Delete`; a delete has an undo toast. Empty, it reads `No tabs yet` and
offers `Write a tab`.

The writer: a title field (`Name this tab`); the strip, its **+** and the line under it, which offers
`Back to the end` while the **+** is in front of a note; **↶ ↷**, `Bar line` and `Section`, which opens a
list of names, `Or type a name` and `Take the heading off`; the neck, under the instrument and tuning
and `Names on` (or `Names off`), with `Chords`, `Into it` (and `Release` after a bent note), `Bend` (and `Pre-bend` and `Release` once a
note is bent), `~ Vibrato` and `Slide off` (and `Down` and `Up` once it's on); and
`The tab so far`. `Done` goes back.

### Sending and receiving

`Send this chord`, `Send this progression` and `Send this tab` say what goes and who it's `Sent as`, with
`Send…` in the toolbar. One that arrives opens on `Add this chord?`, `Add this progression?` or
`Add this tab?`: it's drawn, **Hear** plays a chord or a progression, `Goes in` names where it will be
kept, and `Add` keeps it. One that's there already has only `Done`.

### `Glossary`

Terms grouped into `Chords`, `Scales & modes`, `Intervals & pitch`, `Technique` and `General`,
filtered live by a field prompting `Search terms`. This is where every musical word is defined.

### `Help & FAQs`

Questions grouped by area, each expanding its answer in place. `Search help` matches inside the
answers as well as the questions, and force-opens every match while you are searching.

The same screen is reachable from [Settings ▸ Help & About](settings.md#help--about), which also
carries `Contact Support`.
