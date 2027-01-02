# ADR 0437 — The song player on its side fits the screen

- **Status:** Accepted 2026-12-31. I found it while retaking the manual's picture of it, showed Tomisin both pictures and asked whether to fix
  it on a branch of its own. *"Sure let's go with that."* How it's laid out is **mine**, for Tomisin to confirm or overturn. Built on
  `pocket-639-the-player-fits-on-its-side`, and went in with the 1.7 pictures, from `pocket-638-the-1-7-pictures`.
- **Date:** 2027-01-01
- **Amends:** ADR 0042 — the line with *Follow* and *Grid* is in the header beside the song's name, and the header and the transport can't be
  pushed off the screen. The waveform still takes the height that's left. The policy, the drawer and the slim bars stand.
- **Amends:** ADR 0220 — in landscape the first song's guide is beside the waveform, not above it, and scrolls when it's taller.
- **Amended by:** ADR 0438 (2027-01-01) — D4's *"Upright nothing stops, as before"*: upright the text stops too. Both faults under *Not fixed
  here* are fixed. An iPad's window has this layout up to 595 pt of the player's own height, and not only under a 500 pt window. Everything
  about a phone on its side stands.
- **Relates to:** 0359 D3 (the command line, a row more in landscape) · 0024 and 0154 (placing the 1, and correcting it) · 0041 (A and B) ·
  0244 (the hold tips) · 0382 D2 (the same layout in an iPad's short window)
- **Schema:** none.

## Context

You turn the phone for the waveform: twice the width to place A and B on. It costs height. An iPhone 17 on its side leaves the player 382 pt.

The player needed 424 pt as it opened, 454 with a loop on, and 523 with a first song's guide. Its rows had come one at a time: the chips for
*Follow* and *Grid*, the command line, the guide. They were one stack, with a waveform that took 120 pt at the least. Nothing gave way, and a
stack that's too tall is centred, so it ran off both ends of the screen:

- **With a loop on**, Back and the drawer's button were cut by the top of the screen, and so was the song's name. Play was cut by the bottom.
- **With the guide**, Back, the name, Play, Marker and Loop were all off it. The guide said *Tap Loop*, and there was no Loop to tap. The way
  out was to turn the phone back.

One test turned a phone, and asked only whether the player had turned. A screen that's too tall builds, and looks right upright.

## Decision

### D1 — What can stand beside something does

On its side there's width to spare and no height, so two rows move:

- **The status line goes in the header**, between the song's name and the drawer's button: *Loop controls*, *Follow* and *Grid*. While you set
  A and B, or the 1, the bar for that takes its place, on one row. Two of those have the most to say: placing the 1, and moving a saved
  loop's ends, which gives the loop's name and its times. For those the song's name leaves until you're done.
- **The first song's guide stands beside the waveform**, which keeps about the width it has upright. When there's more to say than there's
  height, the guide scrolls inside its card. Its ✕ stays put.

With the 12 pt of space the header had above it, that's enough for every iPhone.

**An iPad's short window keeps the status line's own row** (0382 D2 gives it this layout under 500 pt tall). I made its window as small as it
goes: 375 by 486. That's narrower than any phone on its side, and the header needs 408. It's also taller than any of them, so the row fits. The
line is in the header only where the player is under 440 pt tall, which is every phone and no iPad window. Beside the guide the time ruler
there has room for two of its six times, and shows the start and the end.

### D2 — Back and Play are outside what can run short

The header is pinned to the top and the transport to the bottom. The speed bar and the waveform are between them, and only they can be
squeezed, or cut if it ever comes to that. So a row added later can make the waveform short, and it can't take Back or Play away.

The waveform gives way down to 48 pt, from 120: 40 for its marker and loop bands, and a line of sound. No iPhone gets near that unless its
display is zoomed (the table below).

### D3 — Words give way in order

Short of width, in the header: *+2 semitones* becomes *+2*, and *Loop controls* becomes its ⓘ. Then the end of the song's name goes. *Follow*,
*Grid*, *Set the 1* and the buttons are never cut. VoiceOver still says the whole of each.

Short of height: the overview strip goes under 360 pt, on a mini, and the artist's name under 340, on a zoomed display. The strip goes by the
phone and its text, and not by what's playing, so it doesn't come and go with a loop.

### D4 — Larger text stops where the waveform would go

On its side the rows grow with the text up to *xxxLarge*, and up to *xLarge* on a zoomed display. Past that they'd leave no waveform, which is
what the phone was turned for. The bar for placing the 1 stops a step or two sooner, and so does the transport, whose bar is as tall at any
size. Upright nothing stops, as before.

### D5 — Nothing chosen by what fits has a list in it

`ViewThatFits` makes what it's choosing from as it measures. When something beside it fades away, iOS lays out what's left on a thread of
its own, and a `ForEach` in there then asks for its rows on that thread. They belong to the main one, so Swift stops the app.

The ruler's short form was first chosen that way, and the app closed on an iPad as a song began to play with its tab open: both of
`IPadSongTabUITests`' tests, each time they ran. So the ruler is told how many times to show. The guide's card, which scrolls when it's too
tall, shows its one step without a list.

**No unit test can see this:** in their host iOS measures everything on the main thread. An app of one screen, made for it, can. On iOS 18.5
and 26.5 it stopped each time iOS left the main thread with the list in a `ViewThatFits`, and never with the same list in a plain row, or with
its rows made beforehand.

Some older screens have a list in a `ViewThatFits`, like the metronome's dots and the tuner's strings. They stay. No test has stopped on one,
and that app didn't either, arranged as they are. Most are in a scroll view or a form, where iOS kept to the main thread.

## What it comes to

The waveform's height, in points, at the standard text size. Of each, 40 is its marker and loop bands. Upright it's 140.

| iPhone | What it leaves the player | As it opens | With a loop on |
|---|---|---|---|
| 17 Pro Max | 832 × 420 | 166 | 132 |
| 17 | 750 × 382 | 128 | 94 |
| SE | 667 × 375 | 121 | 87 |
| 15 | 734 × 372 | 118 | 84 |
| 16e | 750 × 369 | 115 | 81 |
| 13 mini, with no overview strip | 712 × 354 | 136 | 102 |
| SE with the display zoomed | 568 × 320 | 113 | 79 |
| 17 with the display zoomed | 597 × 303 | 96 | 62 |

With a loop on there's a row more, the command line. It used to be 120 whatever the phone, with the ends of the player off the screen.

## Not chosen

- **Only let the waveform shrink.** With a loop on, an iPhone 17 would have 48 pt of it, and the guide still didn't fit.
- **Let the player scroll.** Play could still be off the screen, and a drag on the waveform already means something.
- **Hide the command line in landscape.** 0359 D3 put it there because landscape is where a loop gets played over and over.
- **No guide in landscape.** A player can turn the phone in the middle of it, and the next thing to do would vanish.
- **Put the speed bar in the header too.** The slider is the one thing on the screen you drag to an exact place, and it needs the length.

## Consequences

- `SongPlayerRail` is the player on its side, with its own drawer. `RailRoom` says what there's room for, from the player's size and its text.
  `PracticeCockpit` takes one, or nothing upright and on an iPad, where its rows are as they were.
- `SongPlayerRailTests` measures it at every iPhone's size and in an iPad's smallest window, in sixteen states and four text sizes, without
  turning anything. **A new row in the player fails there first.** `SongPlayerTurnedUITests` turns a simulator and looks for Back, Play, Marker
  and Loop.
- The manual's picture of the player on its side is retaken with this.
- An iPad window short enough for this layout (0382 D2) has its header and transport pinned too, and the guide beside the waveform. Its rows are
  as they were.
- **Not fixed here**, and both so before this. I found them while checking that nothing upright had changed. At the accessibility text sizes
  the player upright is wider than an iPhone's screen, and is cut at both sides. And at any text size, the bar for moving a saved loop's
  ends cuts the end time when the loop has a name as long as *Verse riff*.
