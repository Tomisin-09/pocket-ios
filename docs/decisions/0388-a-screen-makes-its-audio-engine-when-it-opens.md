# ADR 0388 — A screen makes its audio engine when it opens

- **Status:** Accepted 2026-12-24, once Tomisin had tried it on the phone (iPhone 16 Pro, iOS 27.2.1): the Library scrolled, a
  song's loop started as before, and AirPods connecting during an exercise and during a loop didn't close the app. Built on
  `pocket-585-a-player-made-once` and, for the click's screens (D3) and the lint (D5), `pocket-597-the-clicks-engine-when-it-opens`.
- **Date:** 2026-12-24
- **Amends:** ADR 0007: the song player's view still owns its model, and now makes it when it first draws, not in `init`.
- **Relates to:** 0025 and 0140 (a new engine for each visit, still so), 0029 (clean on entry, wiped on exit), 0153 (only
  what draws the playhead reads it), 0256 D3 (nothing is built behind the wall), 0382 D3 (a resized window rebuilds nothing),
  0401 (the same cure for a routine's page, which built a whole routine each time it was made).
- **Schema:** none.

## Context

`WaveformPracticeView` made its model in `init`, with `State(initialValue:)`, and the model makes an audio engine.
`State` keeps the first value it's given, but it's given one **every time the view is made**, and SwiftUI makes views
freely:

- A `NavigationLink` makes its destination along with its own row. So the Library made a player and an engine for every
  song on screen, and all of them again after every save, every time its list redrew.
- A sheet's or a pushed screen's closure runs again with every change to the screen that holds it. So an open song had
  another made, and thrown away, each time Home redrew behind it.
- The model's `init` reads the song's waveform and speed. Made inside a list's body, that made the list watch them, and
  the player writes one of them when a loop starts.

Measured on the simulator (iPhone 17, iOS 26.5), never on a phone: one UI test, which opens one song, made
**42** engines on 2026-12-24 before this change and **2** with it. On 2026-12-23 the same test made 107, before new exercises
were saved as they're made. An engine took 17 ms there.

Eleven other screens held a loop's or a song's player the same way: Active listening and Improvise (two each), the loop
trainer, listening and improvising in a routine, playing along to a song, the two previews of a routine's blocks, and
*Watch it on the neck*.

**So did six with a click or a microphone, and one of those crashed.** They're the Metronome, an exercise, a block in your
own words, an exercise's block in a routine, the tuner, and the sounds in Settings. Being in no list, they were left for
later, until a UI test died with a bad memory access on 2026-12-24 while the Mac's headphones connected and dropped. Its log
shows the open exercise made again and again behind the Home Screen, six engines in six seconds, each thrown away for the
next. The last was told its hardware had changed a tenth of a second after it was let go, and the app was gone in less than
that again. No crash report was saved, so that's the likeliest cause and not a proven one. On a phone it would be headphones
connecting while an exercise is open. Run with nothing connecting, the same test threw **42** engines away unused before
this change, and **none** with it.

## Decision

| # | Decision |
|---|---|
| **D1** | **A screen that owns a player holds it with `@MadeOnce`** (`Pocket/UI/MadeOnce.swift`): made when the screen first draws, once, and kept for as long as the screen is open. It takes the recipe where `@State` takes the thing, and it's a `@StateObject` underneath, so a row that shows the same screen twice gives each visit its own. |
| **D2** | **The song player and the eleven screens above hold theirs that way.** What each does is unchanged: a visit still starts clean and ends by letting go of everything (0029), and a second song or a second block still gets its own. |
| **D3** | **So do the six with a click or a microphone.** A screen that's closing asks whether it ever made one: `$click?.stop()` has nothing to stop when it didn't, where `click.stop()` made one first. So a block in your own words with no click never makes any. The Developer list's two, in Debug builds only, are held the same way: the quiz guitar and the recordings' audition. |
| **D4** | **Tests count engines.** In a Debug build `TimeStretcher.madeSoFar` and `StandaloneMetronomeEngine.madeSoFar` say how many have been made. `EnginesMadeOnOpeningTests` holds each of the twelve screens, and four of the six, to none before it opens; and the song player and those four to one, however often the screen behind changes. The tuner and Settings' sounds aren't counted. |
| **D5** | **The lint catches the next one.** `audio_engine_made_with_state` in `.swiftlint.yml` fails on a `@State` that holds something with an audio engine in it. The types are a list written by hand, so a new one has to be added to it. |

## Not chosen

- **`NavigationLink(value:)` for the Library's rows.** It's the usual cure, and it doesn't fit: Home's path holds
  `HomePlace`s, a song has no lasting id to put in one, and the sheets would have gone on making theirs.
- **A lazy engine inside the model.** Tried on 2026-12-23: the model was still made for every row, and some engines with it.
- **`@StateObject` on the player itself.** It needs `ObservableObject`, and these classes are `@Observable`.
- **Making the player in `.task`.** The first frame would have nothing to draw.

## Consequences

- Opening a song now pays for its engine at the tap, where it used to be paid for when the row was drawn. That's one
  engine in place of one for every row.
- One engine is still let go as its screen closes, as it always was, and headphones connecting at that moment could still
  meet it. It's one a visit, stopped first, and not one for every redraw.
- The song player still lays its page out thousands of times when a device is starved of time. **This doesn't cure that**;
  what it is and isn't is in `docs/backlog.md`.
