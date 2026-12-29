# ADR 0407 — A puzzle, on the Home Screen

- **Status:** Accepted 2026-12-25 for 1.7. Tomisin approved the look and D1 on *Red Moon plan widgets, Live Activity and
  watch*, and said *"I'd want widgets in 1.7 too please"*. The rest is the builder's. **What a player would notice was put to
  them on 2026-12-25, and they said *Fine* to each:** Name the note without the plan (D1), the hour, the half second and that
  nothing answered here is kept (D3), and where a tap leads (D4). Built on `pocket-607-a-puzzle-on-the-home-screen`.
- **Date:** 2026-12-25
- **Amends:** ADR 0396 — **D1**: a fifth widget, and the first that can be set. **D2**: its questions are a file of their own,
  and the widget writes one too: which question is up and what was tapped. **D4**: a round of puzzles is a place a tap can lead.
- **Relates to:** 0378 (D1, what a puzzle asks; D4, how an answer shows; D9, Name the note is free for good), 0379 D1 and 0404
  D1 (a puzzle keeps to its settings), 0404 again (a tap let go as something new shows), 0387 (what's asked when something is
  open), 0406 (the other widget on the plan)
- **Schema:** none. Two small files beside the one the widgets read.

## Context

Puzzles are short and need no guitar, so they're the part of Red Moon that suits a minute at a bus stop. An iOS 17 widget can
hold buttons that work with the app closed, and one question is about what a widget holds.

## Decision

**D1. It asks Name the note, free, and the plan can pick another.** Small and medium. On the plan, touch and hold it and choose
**Edit Widget** to pick **Two notes** or **Numbers in a key**: the ones that need no sound and have few enough answers. Two
notes only asks *Which interval?* here, since its other questions are answered on the neck. Without the plan the widget asks
Name the note whatever it's set to, so it never shows a lock, and one that was set to another goes back to it when the plan
does.

**D2. Red Moon makes the questions, and the widget only shows them.** Thirty at a time, by the puzzle's own rules, from its
settings, for the player's instrument and in the app's words, so a widget can't ask or say something a round wouldn't. Never the
same one twice running, and after the last comes the first, so it doesn't run out however long Red Moon stays closed. New ones
are made as Red Moon is left, when the puzzle has been set another way, when half have been asked, or after an update. Until then
they stay, so opening Red Moon doesn't change the question on the Home Screen.

**D3. A tap answers it, and Next asks another.** Four answers at most, because the seven of a round don't fit: the right one and
three of the others, in the order a round has them. Then a ✓ or a ✗, the right answer and where it is. The first answer tapped
counts. A tap within half a second of the last is let go, as in a round (0404): the second of a double tap would land on **Next**,
with the answer unread, or on an answer to the question after. An answer stays up for an hour and then gives way to the next
question, so this morning's isn't still there tonight. **Nothing is kept.** A question missed here doesn't come back in a round, no
time goes in the practice log, and nothing is counted.

**D4. A tap anywhere else goes on with it in Red Moon.** The small one has no room for answers, so that's all a tap on it does.
A round of the same puzzle opens over Home, as long as the ones on the list, starting with the question the widget had up. The
widget moves on to its next. If the puzzle has been set not to ask that one since, or another instrument picked, the round starts
with one it would ask. A round that's already asking something is left alone, whichever it is. If the question can't be
asked any more, because the plan has ended or newer ones have taken its place, the list of puzzles opens. When the tap is what
starts Red Moon, the App Store hasn't said yet whether there's a plan, and until it does there is one: the widget wouldn't have
had the puzzle otherwise. If the answer turns out to be no, a round that's already going is finished, and there's no **Another
round**.

**D5. The neck is the app's, six frets of it.** The highest string on top, the root a square, the strings that aren't in play
crossed out, and the answer in green. It shows the open strings and the nut when every note is by the 5th fret. Further up it
shows the frets round the notes, with the markers numbered underneath, because nothing else tells the 5th fret from the 7th.

## Alternatives considered

- **Build the puzzles into the widget.** It could make its own questions, but it can't open the store to see which instrument is
  yours, and some ninety files would come with it.
- **Show a lock on the plan's puzzles.** A widget that's all lock is a widget somebody takes off.
- **Seven answers on a large widget.** It takes half the Home Screen for one question.
- **Leave the answer up until Next.** The widget is looked at far more often than it's tapped, and mostly it would be showing
  something already answered.

## Not decided here

- **A question missed here coming back in a round**, or one missed in a round turning up here. Red Moon would have to read what
  the widget wrote.
- **The puzzles that need sound.** The app could play one with no screen, as it does the click (0405).
- **Lock Screen widgets.**

## Consequences

- iOS keeps which puzzle a widget is set to by its raw value in `WidgetPuzzle`. Rename one, and widgets set to it go back to Name
  the note.
- `WidgetFile` is how the app and the widgets read and write what they share. A field added to one of these files has to be
  Optional, and `scripts/check-archive.py` holds them to it. With no questions it can read, as before a restarted phone is first
  unlocked, the widget looks again every hour.
- **The iOS 26.5 simulator can't show another puzzle.** Any choice made in **Edit Widget** reaches the widget as its default
  there, so one set to Two notes still asks Name the note
  ([others see it too](https://developer.apple.com/forums/thread/827414)). It works on the iOS 18.5 and 27.3 simulators.
- **When Red Moon is first built with the iOS 27 SDK, try Edit Widget on iOS 26.**
  [Another app](https://github.com/o1xhack/CodexBar-Mobile/pull/188) found that its widgets, built with that SDK, got only their
  defaults there.
- **CI's build isn't signed, so it has no App Group.** There the UI tests that tap this widget keep its questions in a folder of
  their own (`WidgetTapSeed.folder`). A test that passes here, in a signed build, can still find nothing there.
- A round opened from outside is a cover of the root's, like a routine (0406): `RootNavigation.makeWay` closes it, and what
  arrives from another app waits for it.
- **Tried by Tomisin on their iPhone, 2026-12-25, all working:** answers and **Next** with Red Moon closed; another puzzle picked in
  **Edit Widget**, and two widgets asking two; going on with a question in Red Moon; and a look at it in light, dark, tinted
  and clear.
- **Seen by Tomisin, 2026-12-29:** an answer gives way to a new question after an hour, which the first answers came too soon to show.
