# ADR 0438 — The song player upright fits the screen

- **Status:** Accepted 2027-01-01. I listed four older faults of the song player for Tomisin after ADR 0437, and asked whether to fix them on a
  branch of their own. *"Ya please."* How each is fixed is **mine**, for Tomisin to confirm or overturn. Built on
  `pocket-641-older-player-faults`.
- **Date:** 2027-01-01
- **Amends:** ADR 0437 — its D4 left the player upright as it was, where the text never stopped growing. It stops now. What it listed as *Not
  fixed here* is fixed here. And a short iPad window has the sideways player up to 595 pt of the player's own height, and not only under
  a 500 pt window.
- **Amends:** ADR 0382 — D4's waveform gives way to 96 pt, from 140, on an iPad as on a phone. Markers and snags are under the transport from
  670 pt of the player's height, from 640. Every full-screen iPad is as it was.
- **Amends:** ADR 0220 — upright too, the first song's guide shows only the step you're on, where its three don't fit.
- **Relates to:** 0063 (a saved loop's edges don't drag, since July) · 0041 (A and B) · 0359 D3 (the command line) · 0149 (the guide)
- **Schema:** none.

## Context

ADR 0437 made the player fit a phone on its side, and found that upright it didn't always fit either. Its rows had been added one at a time
there too, and nothing measured them.

**Too wide.** At the largest text size the speed bar needs 680 pt. An iPhone 17 has 370 for it, and an SE 343. A stack that's too wide is
centred, so the speed, Back and ✕ went off one side, and *Reset*, *Grid* and Loop off the other. It started at the first of the accessibility
sizes, and on an SE two sizes before that. With the display zoomed a phone is 320 pt wide, and it was cut at the standard size as well.

**Too tall.** On an iPhone SE the first song's guide made the player 136 pt taller than the screen **at the standard text size**: the top of
Back was gone, and so was the guide's last line. On every other iPhone but the largest the guide's second step, with its hint about the click, was 5 to
55 pt too tall.

**An iPad's window, too.** iPadOS puts a window in a quarter of the screen. On a 13-inch that's 516 pt tall, just over the line where the
player turns to its sideways layout, and its rows didn't fit under it.

Two more, both about moving a saved loop's ends. The bar for it put the loop's name and its times on one line and cut whatever came last: with
a loop called *Verse riff*, an iPhone 17 said *0:06…* and never the end, which is what you're setting. And on its side you start from the slider
on the loop's row, in the drawer, which then stayed open over the A and B you need to drag.

Last, *Loop controls* said to drag a saved loop's edge. ADR 0063 took that away in July.

## Decision

### D1 — Short of height, the waveform gives way, and the guide says one thing

Upright the waveform is 140 pt tall, and gives way to 96 when what's round it needs the height. Of that, 40 are its marker and loop bands.

The order is fixed. The guide takes what it needs, then the rows, then the loops, which always have 90 pt: their name and the first of them,
at the standard text size. Shorter still, the rows stand 12 pt apart and not 16, and then the overview strip goes. One phone is without it: an SE with its display zoomed.

The guide shows its three steps where they fit, and only the one you're on where they don't, as it does on its side. Where that one doesn't
fit either, in large text on a small phone, it scrolls inside its card.

**At the standard text size two things look different on an iPhone.** An SE shows the guide a step at a time, and so does a mini while the
click's hint is on it. And *Set 85% as command* is as large as its design has it, as it always was on an iPad. The stack had never offered the
speed bar its whole height, so its words were drawn at three quarters: 9 pt. The bar is 4 pt taller for it, with a loop on.

### D2 — Larger text stops where the rows no longer fit across

Above the loops, text grows up to *xxxLarge* on a phone, and to *xLarge* with its display zoomed. That's what ADR 0437 gives a phone on its
side. A full-screen iPad has the width for the largest size there is, but for an 11-inch or a mini on its side, which haven't the height.

**The loops and the markers don't stop.** They scroll, so they can grow. A loop's row at the accessibility sizes is laid out downwards: its
name, its times, its command, and its two buttons under them. Side by side, the name was *Ver…* and the times *0:1…*. The guide stops at
*xxxLarge* on a phone, as it did on its side, since larger there'd be a line of it to read at a time. On an iPad it grows as far as the rows.

### D3 — Words give way in order

As on its side: *+2 semitones* becomes *+2*, and *Loop controls* becomes its ⓘ. That's on a phone with its display zoomed, and on one narrower
than an iPhone 17 at the largest size the rows go to, where the ruler shows four times and not six as well. Then the song's name loses its end.

### D4 — The bar for a loop's ends says both, and the drawer gets out of the way

The loop's name is over its times, in two small lines, as tall together as the buttons beside them. Only the name can be cut. A new span
has no name, so a long song's times take two lines where there isn't room for one.

On its side, the slider on a loop's row shuts the drawer.

### D5 — A short window has the sideways player

Under 595 pt of its own height a player has the layout of a phone on its side, with its loops in the drawer: that's what the rows and one loop
need in the largest text they go to. A phone with its display zoomed is left out. It's 548 pt tall at the least, and its rows are made for it.

It goes by the player's height and not by the room a keyboard leaves. Typing a speed brings one up under the player, which now ignores it, or
the overview strip would come and go as you typed.

## Not chosen

- **Let the player scroll upright.** A drag on the waveform already means something, and Play could still be off the screen.
- **Put the speed bar on two lines at the largest sizes.** It would be a third of an SE's screen, and the waveform's height would pay for it.
- **Hide the presets in large text.** They're the quickest way to slow a song down.
- **iOS's large preview when you hold a small button.** A hold on most of these already does something else.

## Consequences

- `SongPlayerStack` is the player upright, out of `WaveformPracticeView`. `CockpitRoom` says what its rows have room for, as `RailRoom` does on
  its side. `SongPlayerLayout` takes the player's size, and not only its width.
- `SongPlayerUprightTests` measures it at eight iPhones' sizes and in an iPad's windows, in everything it can be doing, up to the largest text. **A
  new row in the player fails there**, or in `SongPlayerRailTests`, before it pushes anything off a screen. Both read each text as it's drawn, and fail
  if one is cut. Both had moving a loop's ends wrong: the loop is on while you do it, so the command's row is there as well.
- ADR 0437's D5 holds upright: nothing here that's chosen by what fits has a list in it. The guide's three steps are made by name.
- The manual says how to move a loop's ends as the app does, and its picture of *Loop controls* is retaken.
