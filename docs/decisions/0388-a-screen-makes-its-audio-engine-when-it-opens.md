# ADR 0388 — A screen makes its audio engine when it opens

- **Status:** Proposed. Built on `pocket-585-a-player-made-once`, 2026-12-24, for Tomisin to confirm after trying it on
  the phone.
- **Date:** 2026-12-24
- **Amends:** ADR 0007: the song player's view still owns its model, and now makes it when it first draws, not in `init`.
- **Relates to:** 0025 and 0140 (a new engine for each visit, still so), 0029 (clean on entry, wiped on exit), 0153 (only
  what draws the playhead reads it), 0256 D3 (nothing is built behind the wall), 0382 D3 (a resized window rebuilds nothing).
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

## Decision

| # | Decision |
|---|---|
| **D1** | **A screen that owns a player holds it with `@MadeOnce`** (`Pocket/UI/MadeOnce.swift`): made when the screen first draws, once, and kept for as long as the screen is open. It takes the recipe where `@State` takes the thing, and it's a `@StateObject` underneath, so a row that shows the same screen twice gives each visit its own. |
| **D2** | **The song player and the eleven screens above hold theirs that way.** What each does is unchanged: a visit still starts clean and ends by letting go of everything (0029), and a second song or a second block still gets its own. |
| **D3** | **Tests count engines.** In a Debug build `TimeStretcher.madeSoFar` says how many have been made, and `EnginesMadeOnOpeningTests` holds each of the twelve screens to none before it opens, and the song player to one however often the screen behind it changes. |

## Not chosen

- **`NavigationLink(value:)` for the Library's rows.** It's the usual cure, and it doesn't fit: Home's path holds
  `HomePlace`s, a song has no lasting id to put in one, and the sheets would have gone on making theirs.
- **A lazy engine inside the model.** Tried on 2026-12-23: the model was still made for every row, and some engines with it.
- **`@StateObject` on the player itself.** It needs `ObservableObject`, and these classes are `@Observable`.
- **Making the player in `.task`.** The first frame would have nothing to draw.

## Consequences

- Opening a song now pays for its engine at the tap, where it used to be paid for when the row was drawn. That's one
  engine in place of one for every row.
- The metronome's five screens still make theirs early. They're cheaper and in no list, and are in `docs/backlog.md`.
- The song player still lays its page out thousands of times when a device is starved of time. **This doesn't cure that**;
  what it is and isn't is in `docs/backlog.md`.
