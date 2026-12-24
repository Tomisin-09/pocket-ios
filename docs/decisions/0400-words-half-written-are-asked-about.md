# ADR 0400 — Words half written are asked about before they go

- **Status:** Proposed 2026-12-24. **D1 is Tomisin's** (*"Yes, ask there too"*, asked whether it should ask everywhere before
  typed words are lost, 2026-12-24). The rest are the builder's calls, for Tomisin to confirm. Built on
  `pocket-599-ask-before-words-are-lost`.
- **Date:** 2026-12-24
- **Amends:** ADR 0343 — **D1**: these screens join the ones that ask.
- **Amends:** ADR 0387 — **D6**: closing one of them by hand asks too, not only a tapped reminder.
- **Amends:** ADR 0339 — **D1**: while *Exercise details* has something to keep, *Cancel* has its share control's place. **D3**:
  so a drill can't be shared mid-rename.
- **Amends:** ADR 0209 — **D3**: the share control goes while there's something to keep, for the reason a routine's does.
- **Amends:** ADR 0207 — **D2**: in an exercise's or a loop's own *Journal*, a tap on an entry's words opens the entry.
- **Relates to:** 0136 F2 (a block of your own is its instructions), 0142 (the box a note is written in), 0172 (a linked song
  opens in the player), 0234 D7 and 0238 (a line on a snag), 0243 (a session is yours for today until you save it), 0272
  (leaving a routine asks), 0318 (a save that fails says so)
- **Schema:** none.

## Context

ADR 0343 gave *Leave without saving?* to the screens where something's made. ADR 0387, checking what a tapped reminder would
drop, found four more that lost typed words when you closed them yourself: a new name or description in *Exercise details*, a
song's notes, a journal entry being changed, and a note half written under a loop, in your own practice or at the end of a
routine. Reading every other place a person types found five the list had missed: **a routine's *Cancel***, which dropped a
whole edit at a touch; **a session built for you**, which Back took away with the name and the description you'd given it; **a
line on a snag** in *Name the notes*; the Back that *Practice now* puts over the song player; and **a sheet open over a
routine's block**, which went when the block ended by itself, with a quick note half typed or a phrase half named.

## Decision

**D1. Every one of them asks**, when there's something to lose and not otherwise, in 0343's words:

- *Exercise details*: its name, description and mastery, and a block of your own's instructions.
- *Song details*, with its notes being edited.
- An exercise's or a loop's *Journal*: an entry being written, and one being changed. The same in the Journal itself.
- The note on *Active listening*, *Improvise*, *Your own practice* and the loop trainer, wherever it was opened from.
- A routine's finish screen.
- *Cancel* on a routine being made or changed. *Edit* and then *Cancel*, with nothing touched, still doesn't ask.
- Back from a session built for you: today's, a song's, a collection's, or pieces put together on the map. Only once it's been
  named, described, or its blocks changed. As it was built, it can be built again.
- *Name the notes*, with a snag's line half written.

A sheet won't swipe away meanwhile, and a pushed screen's Back is the one that asks (0343 D3). The swipe holds for a page open
inside the sheet too: an entry being changed in a *Journal*, a routine built in *Song details*. Where a sheet's only way out is
*Done*, *Done* is what asks.

**D2. *Exercise details* gains a *Cancel*, only while something in it isn't kept yet, where its share control was.** With its
swipe held it needs a way out that isn't keeping, as Edit shape did (0343 D4). It's opened to read far more than to change, so
the bar it opens on stays as it was. The two together left no room for the title: it sat off centre, and a small phone cut it
to *Exercise d…*. And with a *Cancel* there's an edit to cancel, so 0209's reason for hiding a routine's control while it's
edited holds here too: what you sent could be what you then thought better of.

**D3. Leaving asks. Finishing keeps.** A routine's block can end by itself, with nobody there to answer, and *Done with this
block* is a yes and not a way out. So what's written on a block goes in the Journal, as *Save to Journal* would have put it:
on Done, on Skip, on going back a block, when its time runs out, and when the routine is left. A loop's run that finishes
with a note half written hands the words to its Done screen; stopped by hand, it leaves the note's card up until the next one.

In *Name the notes*, *Done* keeps a snag's line, and so does going on to another note, or anything that moves the notes: one put
in or taken out, and ↶ or ↷ over either. The line is about its note, and after any of those another note stands where that one
did. An emptied box is nothing to keep, and takes nothing away: only the line's own *Save* takes it out of the Journal.

A way out that's about something else keeps as well. A song linked to an exercise opens in the player when you tap it, and *Set
the tempo and the 1*, on a song's map, goes to the waveform. Each closes a sheet that nobody was asked about, so what was being
written in it is kept, as *Done* and *Update* keep it. Tapping a linked song did that already, for all but a new name.

**D4. A routine waits for a sheet with something in it to lose.** The block ends as it did, and its run goes in the log. The
routine moves on when the sheet closes. With nothing in it to lose, it moves on at once and the sheet goes, as before. That
holds for whatever is opened over a block: a quick note, *Exercise details*, a *Journal*, a take's note, *Name the notes*.

**D5. *Leave this routine?* says so when a note would go too**: one being written on a block's Done screen, in the words a
reminder's question already used (0387 D2).

**D6. The screen holds the words, not the box they're typed in.** The screen is what's left, so it's what can ask, and a row in
a form comes and goes as it scrolls.

**D7. In a unit's own *Journal*, a tap anywhere on an entry opens it.** The feed's rows show their words in full on a tap
(0207 D2). This sheet's are the same rows inside a link, so the words took the tap and the link got nothing: a short entry
did nothing at all when you tapped what it said.

*Your own practice*'s instructions show why. The box held them and saved them itself as it went off screen. With text large
enough to scroll it right out of sight, the new instructions were already in the store when *Done* wrote back the ones the sheet
had opened on. `HalfWrittenWordsUITests` lost nine lines that way before the change.

## Not chosen

- **Keeping a half-written note however a screen closes.** Somebody who thinks better of it would find it in their Journal, and
  *Cancel* would be a kind of *Save*.
- **Asking when a block ends.** A routine moves on by itself, and a question would hold up the next block with nobody there.
- **Keeping what's in a sheet when its block ends.** Half a new name would become the exercise's name.
- **A *Cancel* on *Exercise details* for good.** Most visits change nothing, and it would leave nowhere for the share control.

## Not decided here

- The note on *Add to Red Moon*, in the share sheet. It's another app's screen, and what was shared can be shared again.
- A name typed in a small alert (a folder, a piece, a take). *Cancel* is beside it and the name is a word or two.
- A tapped reminder over a routine being edited still asks from *Edit* on, changed or not (0387 D2).
- *Record* and *Keep my length*, on a block of a session built for you. Each is one switch, quicker to set again than to answer
  about, which is what 0343 left out.
- An iPad turned on its side hides a loop's note card, words and all, until it's turned back. Nothing's lost, and Back asks.

## Consequences

- `LeaveButton` asks whether there's anything to lose **as it's tapped**. A routine's sandbox doesn't redraw its bar for every
  change, and a value read when the bar was drawn would be out of date.
- `leaveWarningBack(…, named:)` gives a full-screen cover its Back, under a name of its own.
- `JournalNoteComposer` takes a binding. A new host has to say what becomes of the words: `.keepsNote(…)` in a routine, or one
  of the three that ask.
- A change put back by hand still counts in a routine's edit. Its sandbox knows that something was touched, and not what.
- `sheetHoldsWork` gives its sheet an id, and whatever is held inside says which sheet it's in (`RootNavigation.Sheet`). That
  holds the swipe for a page, and it's what a routine waits for. A page can't hold the swipe for itself: where two views in a
  sheet say whether it can be swiped away, SwiftUI takes the outer one's word, and the sheet's own word was *yes*. So a sheet
  with nothing of its own to lose still says `sheetHoldsWork()` when its pages might have, as *Build a session* does.
  `SheetSwipeTests` reads the answer off the sheet UIKit puts up.
- A block's own screen is never what its routine waits for, even if it holds something: it would be waiting for the block it was
  trying to leave (`playsRoutine`).
- Clearing what's written while the routine waits leaves nothing to lose, so it moves on then, and the sheet goes.
