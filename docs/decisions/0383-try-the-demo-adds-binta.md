# ADR 0383 — Try the demo adds Binta

- **Status:** Accepted 2026-12-20, from Tomisin's calls. On a fresh install on the iPad: *"How come the
  demo is slow bend instead of Binta?"*, then *"yes, make try the demo add binta"*, and *"keep it on this
  branch though"*, so it is built on `pocket-562-ipad-foundations` beside the iPad's first slice. While
  it was being built, Tomisin asked whether Binta was the intake song and Slow Bend the one showing
  loops and settings. It is (Context). Offered Binta as built, Slow Bend kept, or Binta with loops
  already on it, Tomisin chose the first: *"go with Binta as built"*. That covers the three things
  decided while building: the button opens the song (D2), shows a spinner while the song is read (D3),
  and finishes a delete still waiting on Undo before it adopts (D4).
- **Date:** 2026-12-20
- **Amends:** ADR 0219 — **§9**'s *"Try the demo is untouched"*. The button now adds the starter track.
  The rest of §9 stands: `Song.sample()` stays where it is for the previews, `ScreenshotSeed` and the
  manual's figures, and it and the starter track stay distinct (`StarterTrackTests`).
- **Relates to:** ADR 0011 (the explicit empty-library choice this keeps), ADR 0237 (which removed
  0219's entitlement difference between the two songs), ADR 0182 (a deleted song takes its file with
  it), ADR 0149 (the first-song guide)

## Context

A fresh install had two doors to a first song, and they led to different songs built for different
jobs.

- Home's **A song to start on** card adds ***Binta***, a real eighty-one-second recording, written and
  recorded by us (ADR 0219). It is the intake song. It arrives with its tempo, bar lines and two
  markers, and with **no loop**, so that the first loop is the player's: the first-song guide stops
  playback on *Chords start* and *Solo start* for them to make it, then has them slow it down and keep
  it (ADR 0219 D1, 0220).
- The Library's empty state offers **Try the demo**, which inserted `Song.sample()`: ***Slow Bend***, a
  song already set up, with two loops at their speeds and repeats, two markers and two collections,
  over thirty seconds of generated arpeggio rather than music.

0219 §9 left the button alone on purpose. `Song.sample()` backs 25-odd previews, `ScreenshotSeed` and
about twenty manual figures that navigate by its loop and marker names. None of those go through the
button: each inserts `Song.sample()` itself. The reason protected the function, not the button. 0219's
other difference between the two songs, entitlement, went with the paywall (ADR 0237, 0256).

## Decision

**D1. Try the demo adds Binta**, through `SongImporter.adoptStarterTrack(into:)`, which Home's card
now calls too: the bundled file is copied and its waveform read off the main actor, then the song is
inserted with 0220's tempo, downbeat, grid lines and two markers. One function, so the song can't
arrive two ways. The button keeps its label and its place.

**D2. It opens Binta**, as a one-song import from the Library opens its song and as Home's card does
(0219: adopting the starter track *is* an import). So a player who tries the demo lands in the
first-song guide, on real music. Before, the button put Slow Bend in the list and stayed on the
Library.

**D3. While Binta is read, about a second, the button is disabled and a spinner sits beside it.** A
second tap can't add it twice. The Library's empty state shows only with no song in it, which is the
other half of `importStarterTrack`'s rule that its caller never calls it twice.

**D4. A delete still waiting on Undo is finished first.** The starter track's file is named for its
frozen id (`starter-binta`), not a fresh one per import, and a deleted song takes its file with it (ADR
0182). A Binta deleted a moment before, still pending in the Undo window, would otherwise delete the new
copy's file when its own delete ran, which leaving the Library does. Home's card never meets this, since
leaving the Library has already finished the delete.

**D5. `Song.sample()` stays where it is**, behind no button now. The previews, the seeds and the
manual's Slow Bend figures are untouched.

## Consequences

- A new player gets the same song from either door, the real one, and the guide that teaches the loop
  by having them make it.
- `StarterTrackUITests.testTryTheDemoAddsBintaEvenWithADeleteStillPending` drives the button. It
  deletes Binta before tapping it, so the adoption runs with that delete pending (the Undo window is
  two minutes under `-uiTesting`), then opens the song again and checks its audio is still there.
- The manual: `songs.md` described the demo as a track *with loops and markers already on it*, which
  Binta is not. It and `reference/home-and-library.md` now say the demo is Binta. The empty-library
  figure still holds: the label didn't change.

## Alternatives

- **Leave the button on Slow Bend** (0219 §9): a song already set up, to look at. Not chosen: its loops
  are someone else's, on a generated arpeggio, and the real song with the guide was one screen away.
- **Binta with loops already on it**, as `ScreenshotSeed` dresses it for the manual's player figures.
  Not chosen: the guide on Binta expects no loop, since making the first one is what it teaches, and
  the two doors would give two versions of one song under one frozen id.
- **Add Binta without opening it**, as the button did with Slow Bend. Not chosen (D2): every other way
  a single song arrives opens it, and the button's name asks to try it.
