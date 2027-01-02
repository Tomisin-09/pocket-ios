# Looping

A loop is a span of a song you have marked so you can play it again without hunting for it. It is
the centre of the app: almost everything else either helps you make one, run one, or remember what
happened while you did.

Open a song from the library and you land on the player, which is where all of this happens.

## The player, band by band

<!-- shot: song-player/portrait-idle | role: screen
     | alt: The song player in portrait, showing the song strip, speed bar, status line, waveform, time ruler, minimap and transport
     | state: seeded library, Binta, idle at full speed, no loop active -->

From the top:

1. **The song strip** — title, artist and, once a loop has a command tempo, how fast you can play
   the song: *slowest 60%*, or *full speed*. Hold it for the song's details.
2. **The speed bar** — the current speed, a slider, the effective BPM, a repeat toggle and the
   metronome. While a loop is running, a line under the slider shows its
   [command tempo](#setting-a-loops-command-tempo). Underneath sit **0.25×**, **0.50×** and
   **0.75×** shortcuts and a **Reset**.
3. **The status line** — **Loop controls** on the left, a **Follow** toggle, and **Set the 1**. It
   is replaced by the A/B strip while you are making a loop, and by the downbeat controls while you
   are placing the 1.
4. **The waveform** — the song drawn out, with your loops and markers on it.
5. **The time ruler** — where you are, in minutes and seconds.
6. **The minimap** — the whole song at a glance while the waveform is zoomed in. You can turn it
   off.
7. **The transport** — play and pause, skip, and the **Loop** and **Marker** controls.

Below the cockpit are the **Loops** and **Markers** panels, listing what you have saved on this
song.

## Making a loop

There are two ways, and they produce the same thing.

**Tap twice.** Play up to the start of the passage and tap **Loop** — that drops the A point. Keep
playing to the end and tap **Loop** again to drop B. The span is now live.

<!-- shot: looping/ab-forming | role: band
     | alt: The A/B strip with the start point dropped and the end not yet set, prompting for B
     | state: seeded library, Binta, playing, loop start dropped, end not set
     | crop: 0,690,1206,530 -->

**Or draw it.** Hold anywhere on the waveform and drag across the passage. One gesture, both ends.

Either way the status line turns into the **A/B strip**, which offers a play button to audition the
span, its start and end times, **Save as loop**, and an **✕** to throw it away and carry on
playing. A span you do not save is temporary — it disappears when you clear it.

### Getting the ends right

Drag the **A** or **B** handle to move either end. Pinch the waveform to zoom in first if you are
working to a beat rather than a bar — the further in you are zoomed, the finer the drag.

Once a loop is saved you can still change its span: tap the slider on its row in the **Loops** panel.
Its **A** and **B** handles come back on the waveform, and the loop plays as you drag them. The strip
says the loop's name and its new times. **Save changes** keeps them, and **✕** leaves the loop as it was.

## Running a loop

Tapping a saved loop in the **Loops** panel makes it the active one, and playback confines itself to
that span, going round until you stop it. Each row carries the loop's name, its start and end times
and, once you have set one, its command tempo, plus two controls: one to adjust its range, one to set
up its automator.

While a loop is active the transport switches to its compact form and the loop's name reads above the
centre controls. The skip buttons keep doing what they do on the full song — they move you back and
forward by their own number of seconds — except that inside a loop they move you around **inside the
loop**. A skip toward either end stops at that end and the loop keeps running, so nothing you tap
here can turn the loop off. The **✕** on the colour strip is what does that.

To move to a different loop, tap its row in the **Loops** panel. To start the loop again from the
top, tap where it starts on the waveform.

<!-- shot: looping/loop-active | role: band
     | alt: The transport in its active form with the loop's name above the controls and the loop's colour strip on the right
     | state: seeded library, Binta, loop "Chords" active and repeating
     | crop: 0,1590,1206,224 -->

## Slowing it down

The slider on the speed bar sets playback speed as a multiple of the original, and **0.25×**,
**0.50×** and **0.75×** are one tap away underneath it. **Reset** puts it back to full speed. The
pitch does not follow the speed, so a slowed passage still sounds like the record — you are not
retuning your guitar to practise.

<!-- shot: looping/speed-bar | role: band
     | alt: The speed bar showing the speed control, the metronome button and the effective BPM readout
     | state: seeded library, Binta, speed reduced below 100%
     | crop: 0,370,1206,280 -->

The **BPM** readout on the same bar shows the effective tempo — the song's tempo multiplied by the
speed you have chosen — so you can see what you are actually playing at rather than what the record
does.

Holding the metronome button beside it opens the tempo editor. Holding the **BPM readout itself**
does something else: it carries that tempo out of the song, to the metronome or into a new exercise.
What it carries is the number you can see — the effective tempo, not the record's.

**See Help & FAQs: "Does slowing a song down change its pitch?"**

### Setting a loop's command tempo

A loop's command tempo is the fastest speed you can play it cleanly. While a loop is running, the
line under the slider shows it: **Command 85%**, or **Command —** before you have set one. Beside it
a button names the speed you are playing at, such as **Set 92% as command**. When the loop sounds
clean at that speed, tap it. The command moves there, and so does the loop's warm-up, which is also
where its ramp starts. A message at the bottom says what the command was, and **Undo** puts it all
back. When the slider sits on the command, the line reads **At command** instead.

Nothing sets the command for you: it moves only when you tap. A finished ramp offers the same button,
for the step you pick (below).

A backing track has the line too. Its command is the speed **Improvise** opens it at, and the song's
own speed leaves it out.

### Ramping the speed automatically

A loop can step its own speed up (or down) as it repeats. Open the automator with the **A** control
on the loop's row and set where it starts, where it is heading, how many steps to take, and how many
times round to stay on each one. The per-step change is worked out for you.

**Set ramp** plays the loop from the top at the start speed, and the sheet stays open while the ramp
runs. The staircase lights the step you are on. Under it are the speed (and the BPM, if the song has
a tempo) and where you are, such as *Step 3/7 · loop 1 of 2*. The fields lock while it plays.

- **Stop ramp** ends it and pauses the song. The speed stays where the ramp had got to.
- If something else pauses the song, such as a call or headphones coming out, the sheet says
  *paused* and offers **Resume**.
- When the ramp has played its last pass, the song stops and goes back to the loop's start, and the
  sheet says **Done**. It asks *Which was the fastest step you played cleanly?*, with a button for
  each step's speed. Nothing is picked for you. Pick one and **Set 92% as command** appears above
  **Run again**: it sets the loop's command tempo to that step and closes the sheet, and the player
  offers **Undo**. If the step you pick is the command already, the sheet says so instead. **Run
  again** plays the ramp from the top. Change a field first and the button goes back to **Set
  ramp**.

**Leaving the sheet ends the ramp**, whether with **Close** or by swiping it down, and pauses the
song if the ramp was playing. If you only opened it to look, **Cancel** leaves the song as it was.

<!-- shot: looping/automator | role: screen
     | alt: The automator sheet with a start speed, a target, the number of steps and loops per step, and the derived per-step change
     | state: seeded library, Binta, loop "Chords", automator open -->

**See Help & FAQs: "What is a ramp?"**

## The click

The metronome button on the speed bar turns a click on over the top of the song. For it to land in
the right place the app needs two things: the song's tempo, and where beat one is.

**The tempo.** Hold the metronome button to open the tempo editor. Start with **Find the tempo**:
the app listens to the song for its beat and the 1, and turns the click on so you can press **Play**
and hear whether it's right. If the click is twice as fast as the song, or half, **Half** and
**Double** fix it. The editor then asks how many beats are in a bar, and which beat is the 1: choose
one, and the click's higher note moves to it. It works best on a song played to a click; one that
speeds up or slows down will drift.

If you'd rather, **Tap along** or **Type a tempo** instead. Tapping reads the playhead rather than
your finger, so a loop or a slowed-down speed still reads the song's true tempo. The reading follows
your **last few taps** rather than everything you have tapped, so on a song that drifts you can keep
tapping through the section you actually care about and the number will settle on it.

<!-- shot: looping/tempo-editor | role: screen
     | alt: The tempo editor on a song with a tempo: play and Click at the top, then the tempo with its beats in a bar, where the 1 is, and Half and Double
     | state: seeded library, Binta, tempo editor open -->

**The 1.** **Set the 1** on the status line tells the app where the bar starts. Play along and tap
the 1, or drag the handle onto a peak in the waveform, then commit with the tick. If a song's grid
drifts later on, you can correct it from that point rather than starting again.

**See Help & FAQs: "The click drifts out of time with my song. Why?"**

## Markers

A marker is a labelled point rather than a span — *solo starts*, *key change*, *back to the head*.
Drop one with the **Marker** control on the transport; hold a marker's row to edit its label or
time, and tap the row to jump there.

Marker labels can float over the timeline as the playhead approaches them; that is a switch in the
player's settings.

The same sheet has **Starts a section**. Switch it on and the song's map begins a new section at
that marker. With it on, **Same as** is for a section that plays like an earlier one, as Verse 2 often
plays like Verse 1: the map heads it *as Verse 1*, so there's nothing to work out twice. See
[Mapping the song](songs.md#mapping-the-song).

## Describing a loop

Hold a loop's row to open **Edit loop**. It carries:

- **About** — what to call it, a **Favourite** star, its **Type**, and its **Range**: its start and
  end as times. Tap **Range** for **Adjust range on waveform**, to go back and drag the ends.
- **Practise** — the ways to play it, and **Backing track**, which marks the span as a bed to solo
  over and files it under Backing tracks elsewhere in the app.
- **Progress** — **Command tempo** and **Focus**, and the loop's **Journal**. These and Type are the
  app's own vocabulary, defined in [the app's own words](terms.md).
- **References** — **Where you learned it**: links to whatever explains this passage. A loop is
  usually the most specific thing to hang one on: the video covers *these* eight bars. See
  [Where you learned it](references.md).
- **Works on & tags** — what the loop works on, and your own labels, for finding loops across songs
  later.
- **Colour** — how it's drawn on the waveform.

**Cancel** discards your changes; **Done** keeps them.

<!-- shot: looping/loop-edit-practice | role: panel
     | alt: The Progress section of the loop edit sheet showing Command tempo and Focus, each with an ⓘ, and the Journal row
     | state: seeded library, Binta, loop "Chords" edit sheet, scrolled to Progress -->

## Working on several loops at once

Hold the **Loops** panel header to start selecting. Tap the loops you want, and a bar appears with
what you can do to all of them together — including a bulk edit sheet carrying **Type** and
**Focus**.

<!-- shot: looping/multi-select | role: panel
     | alt: The Loops panel in selection mode with two loops selected and the selection bar showing
     | state: seeded library, Binta, Loops panel header held, two loops selected -->

Deleting from here goes through the same undo toast as anywhere else — the loops are only really
gone once it has passed.

## What the practice log counts

The [practice log](journal-and-practice-log.md) keeps the time the song player plays, not the time it
is open: a paused song, or the screen left open with nothing playing, adds nothing.

- **A loop you play** for 30 seconds or more on a visit, in one go or coming back to it, is time on
  that loop, under **Loops** with the time you give it anywhere else.
- **Everything else is Exploring**: playing the song, setting A and B, adjusting a loop's range, and a
  loop you only heard for a few seconds after saving it. It is listed by song, and counts like any
  other practice, so a day spent making loops is a day practised. Under 30 seconds of it on a visit,
  such as a quick listen to check a song, isn't logged.

## Landscape

Turn the phone and the waveform takes the full width, with the loops and markers moving into a
drawer at the side. The same gestures apply; there is simply more waveform to be precise on. `Loop controls`, `Follow` and
`Grid` move up beside the song's name. Tap the slider on a loop's row there and the drawer shuts, so its **A** and **B** are in reach.

<!-- shot: song-player/landscape | role: band
     | alt: The player in landscape, the waveform across the left and the loops drawer open down the right
     | state: seeded library, Binta, landscape, drawer open -->

## Next

- [Every hold, swipe and pinch](gestures.md)
- [The app's own words](terms.md)
