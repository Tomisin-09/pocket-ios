# ADR 0401 — A routine's page builds its routine when it opens

- **Status:** Proposed 2026-12-24. Tomisin asked for the fix, having asked whether anything else did what the Library's rows
  did before ADR 0388. How it's done is the builder's call. Built on `pocket-601-a-routine-made-once`.
- **Date:** 2026-12-24
- **Relates to:** 0388 (the same mistake with an audio engine, and the same cure), 0071 (the page's private copy, which
  *Cancel* drops and *Save* keeps), 0111 and 0118 (the two sheets that build a routine), 0232 D11 (*Put it together* opens
  the same page), 0243 (a planner's session), 0256 D3 (nothing is built behind the wall), 0400 D1 (what Back compares with).
- **Schema:** none.

## Context

A routine's page works on a private copy: a `ModelContext` of its own, with autosave off, and the routine in it.
`RoutineDetailView` made that copy in `init`, with `State(initialValue:)`. For a session built for you the copy is a whole
routine, so `init` read every exercise, loop and song there is and built the blocks out of them.

SwiftUI makes a page far more often than it opens one:

- **`navigationDestination(isPresented:)` makes its page with every redraw of the screen it's on, open or not.** *Song
  details* has one behind **Build a routine for this song**, and its notes are typed into its own state, so it built a routine
  with every letter. **Build a session**, from a collection, built one each time a length was picked.
- **`navigationDestination(item:)` waits until there's something to open**, then makes the page again with every redraw while
  it's open. *Today's session* redraws whenever the practice log changes, so it built its session again after every block,
  behind the player.

Measured in a throwaway copy of the app, with the real screens and a made-up library: 40 drills, 30 loops, 12 songs and 500
runs, then three times that. It was a Debug build on the iPhone 17 simulator, and it hasn't been timed on the phone. One audio
engine took 12 ms in the same run.

| | Routines built before | Now |
|---|---|---|
| *Song details* opened | 1 or 2 | none |
| A letter typed in its notes | 1, 25 to 67 ms | none |
| *Build a session* opened | 2, 39 to 102 ms | none |
| Another length picked on it | 1, 29 to 57 ms | none |
| A block finished, with *Today's session* under the player | 4, 94 to 219 ms | none |
| The tap that opens the routine's page | 1 or 2 | 1 |

## Decision

| # | Decision |
|---|---|
| **D1** | **The page holds its copy with `@MadeOnce`** (ADR 0388): the context, the routine in it, and how the routine was when the page opened are one object, `RoutineSandbox`. It's made when the page first draws, once a visit. |
| **D2** | **The page changed, and nothing that opens it did.** So Quick session, *Put it together*, the cards on Practice and *Jump back in* have the same cure. A saved routine's copy was never dear, about 0.1 ms, but Practice made one for every card with every redraw, and now makes none. |
| **D3** | **What a page is built from is worked out before, and handed over.** Which blocks a session has is still chosen as the screen behind draws. That's cheap (4 ms at most here), and leaving it until the page opens isn't safe: `@State` set by the tap that opens a page was still read as it had been before the tap (tried on iOS 18.5 and 26.5), and **Build** sets the shuffle that way. |
| **D4** | **Tests count them.** In a Debug build `RoutineSandbox.madeSoFar` says how many have been made. `RoutineMadeOnOpeningTests` holds a page that isn't open to none, however often the two sheets redraw, and an open one to one a visit, however often the screen behind does. |

## Not chosen

- **An `if` around the page in each sheet.** Tried, and it works for the two sheets. It does nothing for *Today's session*,
  whose page is open, and every screen that opens a routine from now on would have to remember it.
- **Building it in `.task`.** The page would open empty and fill in.
- **The lint from 0388 D5.** It knows a list of types that hold an audio engine, and there's one page to hold here. The
  tests hold it.

## Consequences

- The tap that opens a session built for you pays for building it, once. **The first after a launch is about a tenth of a
  second slower for it**: 1.1 to 1.4 s from tap to page on the iOS 18.5 simulator, where it was 0.9 to 1.2, because the first
  one used to be built, and thrown away, ahead of the tap. The ones after it take as long as they did.
- **Seen once, and not explained:** on iOS 18.5 the page was drawn 502 times in the two seconds after a tap, where it's drawn 2
  to 4. It didn't come back in 28 more openings, nor in 28 with the code as it was, which draws the page as often and for the
  same reasons. If the page is ever reported slow to open on iOS 18, start there.
- What Practice and the Exercises library work out again with every redraw is untouched: that's repeated work on a screen
  that's open or behind another, not a page made before its time.
