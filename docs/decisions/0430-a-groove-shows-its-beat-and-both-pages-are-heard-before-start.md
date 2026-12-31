# ADR 0430 — A groove shows its beat and its tempo, and what you tap is heard before Start

- **Status:** Accepted 2026-12-30. Tomisin asked whether the way the grooves are presented could be tweaked, for *"the ideal bpm"* on each,
  and for *"a way to preview the grooves as well as the chords within their sheets before starting the metronome"*. They tried it on a page
  that played, and said: *"I like the ideas on the mock up, including when you pick a groove it keeps the tempo."* The calls marked **mine**
  were made while building, for Tomisin to confirm or overturn. Built on `pocket-629-groove-tiles-and-listen`.
- **Date:** 2026-12-30
- **Amends:** ADR 0361 — **D9**: the Groove page's list, a line under each groove, is a card for the one picked over tiles for them all, and
  picking one turns the drums on.
- **Amends:** ADR 0425 — **D1**: `scripts/grooves.json` also gives each groove its family, how it feels and its tempo. The line that says what
  it plays is no longer on the page: it's what VoiceOver says of the picture.
- **Amends:** ADR 0426 — **D4**: *Fills* is on the picked groove's card, and what it says is behind an ⓘ beside it.
- **Amends:** ADR 0358 — **D1**: the bars' heading counts them, and the line under them says they go round. The bar being heard is ringed.
- **Amended by:** ADR 0432 (2026-12-30) — **D5**: every page in a sheet whose buttons scroll has the cure now, and so have nine buttons of the
  Chords page's own that this missed. And a list isn't free of the fault, as D5 said: on iOS 18 it does it after a rest. The cure itself
  stands, and so does what was measured on these two pages.
- **Relates to:** 0431 (the chords' rhythms, from the same mock-up, on a card like the groove's) · 0389 (a groove rests where it can't play)
  · 0368 and 0369 (the same pages on an exercise) · 0353 (the band's sheet) · 0303 and 0405 (the lock screen, and the click with no screen)
  · 0388 (an engine is made when its screen opens)
- **Schema:** none.

## Context

The page listed sixteen grooves in 4/4, each a name over a sentence. It took four screens to reach the last, and a sentence like *Hi-hat
sixteenths, ghost notes on the snare* only helps somebody who already hears it. Nothing said that Lo-fi is written at 70 and the bossa nova at
136, so at the metronome's own tempo most of them were met too fast or too slow. And the only way to hear one was to start the metronome, with
the chords and the click, and go back in to pick another.

## Decision

### D1 — Tiles, in families

Each groove is a tile with its name and its tempo, three across on a phone. They're under five headings, in the order the list had:

| Family | Grooves |
|---|---|
| Rock and funk | Rock · Funk · Ballad |
| R&B and hip-hop | R&B · Boom bap · Lo-fi |
| African and Latin | Afrobeats · Sangotedo Rhythm · Bossa nova |
| Jazz and blues | Jazz · Walking Jazz · Slow blues · Shuffle · Jazz waltz |
| Originals | Molawa's · Lekside's · Raven's · Deco's · AB's Groove |

The page still lists the ones that play in the meter, and all of them where none do (0389 D2). With one family there's no heading. The
families' names are **mine**.

Picking a groove turns the drums on. Somebody who picks one wants it, and the switch was a second tap that was easy to miss.

### D2 — The groove picked is on a card, with its beat drawn

Over the tiles: its name, how it feels in a few words, its beat over two bars, *Fills* where it has one, *Listen*, and its tempo.

The picture has three lanes, the cymbals over the snare over the kick, a line where each beat falls and a dot for each hit, bigger for a harder
one. A lane is named by what plays most in it (*Ride* in one groove, *Shaker* in another) and left out when nothing does. It shows the groove's
own swing. It doesn't move: the metronome's screen is what follows the beat. What the groove plays, in words, is what VoiceOver says of it.

The card is one height whichever groove is on it, so the tiles stay where they are under a finger (**mine**).

### D3 — Each has a tempo, offered and never taken

| 4/4 | | Other meters | |
|---|---|---|---|
| Lo-fi | 70 | Jazz waltz, 3/4 | 158 |
| Lekside's, Raven's, Deco's, AB's | 80 | Ballad, 6/8 | 214 |
| Boom bap | 90 | Slow blues, 12/8 | 180 |
| R&B | 95 | Shuffle, 12/8 | 300 |
| Rock, Funk, Afrobeats, Molawa's | 100 | | |
| Sangotedo Rhythm | 107 | | |
| Shuffle | 120 | | |
| Bossa nova, Jazz, Walking Jazz | 136 | | |

They're the producer's own, from his files. R&B's file says 90 and the demo Tomisin approved was played at 95, so it's 95. Jazz is Red Moon's
own, and has Walking Jazz's. In 6/8 and 12/8 they count eighths, as the metronome does. The shuffle was written at 360 of them a minute, and
300 is as fast as the metronome goes; in 4/4 a beat is three of them, so there it's 120.

**Picking a groove leaves the metronome's tempo alone.** The tempo is what a player has been working on, and finding it changed after a look
at the grooves would be the wrong surprise. *Set to 136 BPM*, on the card, moves it when it's wanted. An exercise has a tempo of its own, so on
its Backing sheet the card says *Best around 136 BPM* and there's nothing to press (**mine**).

`scripts/grooves-from-midi.py` refuses a groove with no family, no feel, or a tempo outside the range its brief gave.

### D4 — What you tap is heard, before Start

With the metronome stopped or paused:

| Tap | Plays |
|---|---|
| A groove, *Play a groove* on, or *Listen* on the card | Two bars of it, at its own tempo |
| *Fills* on | A bar of the groove and its fill |
| *Listen*, beside the bars | The chords once through, at the metronome's tempo or the exercise's |
| A bar, or a root, ♭ ♮ ♯ or type for one | That chord, struck once and left to ring for two seconds |
| A sound or a rhythm | The first two bars that have a chord, at the same tempo |

- There's **no click**, so what's heard is the groove or the chords and nothing else. The click's swing is in it, as it will be.
- It **ends by itself, on the beat**. A second tap on what's sounding stops it, and so do another tap, a change of page, closing the sheet and
  leaving the app.
- **Once the metronome plays, a tap is heard there**, from the next downbeat, and *Listen* isn't shown.
- **Nothing else notices.** The metronome's tempo, its time, the lock screen and the practice log stay as they were. A click started from a
  widget ends, as it does for Start (0405 D4).
- It plays at the parts' starting levels and not the Mix page's, so a fader left at nothing doesn't make a button that does nothing (**mine**).
- A groove that rests in this meter is heard, and drawn, in its own (**mine**).
- *Play chords*, *Start from*, Key and Bars are silent. They change all the bars at once, and *Listen* is right there: closing *Start from*,
  Key or the chord picker goes back up to the bars, with *Listen* over them. It used to stay where it was, past the end of a shorter page.

It has an engine of its own, made when either page opens. The band already plays from one clock that ends where it's told
(`MetronomeTimeline.endBeat`), so a preview is the real drums and the real chords, placed as Start places them.

### D5 — A scroll never presses

In a sheet, iOS presses a button as the finger that scrolled the page lifts: on iOS 18 whenever the scroll began on it, and on iOS 26 and
27 when the finger had rested there first, for as little as a fifth of a second. None of them does it outside a sheet, or in a `List`, which
is what the grooves were in. The tiles aren't, and the Chords page's bars and rhythms had been doing it since they came, where all it cost
was something picked by mistake. Now a press turns the drums on and plays.

Measured on the simulators, 2026-12-30:

| | iOS's own button, 18.5 | iOS's own button, 26.5 and 27.3 | As built, on all three |
|---|---|---|---|
| A scroll that begins on it at once | pressed, 3 of 3 | not pressed | not pressed |
| A finger that rests 0.2, 0.4 or 0.8 s, then scrolls | pressed, 3 of 3 | pressed, 3 of 3 on each | not pressed |
| The touch that stops a page coasting | pressed, 2 of 4 | not measured | not pressed, on 18.5 and 26.5 |
| A tap, 8 of them | pressed | pressed | pressed |
| Held for 1.2 s and let go | pressed | pressed | pressed |

The two pages' buttons are `.plainInSheet`, and their scroll views have `scrollsPastItsButtons()` (`Pocket/UI/InSheetButtonStyle.swift`).
So do Mix's, which scrolls at the largest text sizes. Click, Drone and Notes are lists.
They're iOS's own buttons still, with their dimming, their long press and their VoiceOver. Before one acts it asks the page: a press that
comes while a finger is scrolling it, or within a tenth of a second of that finger lifting, isn't one. The page knows from iOS's own account
of its scrolling (`onScrollPhaseChange`), which iOS 17 hasn't got. By other developers' reports the fault came with 18, and there's no iOS 17
simulator here to try it on.

**The app's other sheets that scroll their buttons aren't cured here.** The one that was tried has the fault: in the chord library, a scroll
that began on a shape put that chord in the drill and closed the sheet, at once on 18.5 and after 0.4 s at rest on 27.3. Cured since, with the
rest of them (0432).

## Rejected

- **Pressing them with a tap gesture.** No scroll presses one, and neither does a press held for a second and let go, which somebody who
  presses slowly would lose.
- **Following the finger with a gesture of our own.** Right in every row on iOS 18. On iOS 26 the page then didn't scroll at all.
- **Moving the metronome's tempo to the groove's when it's picked.** See D3.
- **Playing them on the metronome's own engine.** Its tempo, its time, its lock screen card and the practice it logs would each have to be
  kept out of it and put back.
- **A recording of each groove to play back.** It wouldn't take the click's swing, and every change to the kit would mean cutting nineteen
  again.
- **A picture that moves with the beat.** It would be a third thing doing it, after the metronome's dots and its chord card.

## Consequences

- `BandPreview` says what each tap plays and is tested without a sound. `BandPreviewPlayer` plays it, and is on the list of types a screen
  holds with `@MadeOnce` (0388). `BandPreviewPlayerTests` play them on a real engine.
- `PageScroll` says when a press isn't one, and `PageScrollTests` hold it to that. `testAScrollThatBeginsOnATilePicksNothing` scrolls from a
  tile both ways, and was seen to fail on 18.5 and on 26.5 without the cure.
- At the largest text sizes the Chords page puts *Start from* over *Key*, its rhythms one to a row, and arrows alone beside the picker's
  *Done*: each had been breaking or cutting its words there since it came.
- Opening the Groove or the Chords page stopped now loads that part's recordings, on or off, and they go when the sheet closes. They were
  loaded only once the part was turned on. The Chords page loads the drums' as well, for a rhythm heard with a groove (0431 D6).
- A groove added to `scripts/grooves.json` needs its family, its feel and its tempo before the script will write it.
- `docs/manual/metronome.md` and the reference page say what the two pages have now.
