# ADR 0387 — A tapped reminder asks before it drops what's open

- **Status:** Accepted for the bug it fixes, which was in `docs/backlog.md` (found 2026-12-21) and which Tomisin
  put in the night's work of 2026-12-24. What happens when something would be lost (D2, D3) is my call, taken from
  what the same screens already ask, for Tomisin to confirm. Built on `pocket-584-a-reminder-over-an-open-screen`.
- **Date:** 2026-12-24
- **Amends:** ADR 0186 — **D6**: the tap still lands on the routine, by `uid`. What it lands *over* is decided here.
- **Relates to:** 0343 (leaving unsaved work asks), 0272 (leaving a routine asks), 0382 D3 (the sidebar, the other
  way out of every screen, and where a screen says what it's holding), 0273 D3 (a shared song, which waits for its
  *Open* and then stands over everything).
- **Amended by:** ADR 0400 (2026-12-24) — **D6**: closing one of those screens by hand asks as well.
- **Amended by:** ADR 0406 (2026-12-25) — **D3**: a shared song open over the routine's page is what you're in, so the tap closes
  it and goes back to the page. A page being edited is still left alone.
- **Schema:** none.

## Context

A practice reminder's tap opens its routine from Home (0186 D6). 0186 thought about a launch and about Home, and
not about a tap with something else open. What went wrong there, each reproduced by a UI test before the fix:

1. **A second reminder did nothing.** With the first one's routine open, tapping another's left the first on screen.
   `RoutineDetailView` keeps its routine in `State`, and SwiftUI kept the screen it had. With one of the first
   routine's blocks open, giving the screen an identity wasn't enough: SwiftUI swapped the routine underneath and
   left the block on top.
2. **Unsaved work went without a word.** Opening the routine clears Home's stack. A tab being written, or a routine
   being edited from the library, was gone.
3. **So did a routine being played.** Leaving one asks (0272), and a reminder is a way of leaving. It's also the
   likeliest thing to be doing when one arrives.
4. **Under a phone's Metronome, or a song shared from another app, the routine opened out of sight.** Both are covers
   from the root, over Home's stack.
5. **A routine's own reminder closed its player at *Tune up first?***, just after *Start routine*.

## Decision

| # | Decision |
|---|---|
| **D1** | **The routine takes the place of what's open.** A second reminder's routine replaces the first's, one step from Home, whatever was pushed on top of it. A phone's Metronome closes, which ends its click as Back does, and so does a shared song. |
| **D2** | **It asks first when that would lose something**, in the words the screen's own way out uses: *Leave without saving?* with what's lost (0343 D2), or *Leave this routine?* while one is being played (0272 D1). It's one question for everything that would go: with a note open over a routine being played it asks about the routine and says the note goes too. *Leave* goes to the reminder's routine. The other button stays, and the tap is spent. Nothing asks when there's nothing to lose, with one exception: a routine being edited counts from *Edit* on, changed or not, as it does for the iPad's sidebar. |
| **D3** | **A routine's own reminder is nothing to do while you're in it**: on its page, editing it, or in its player from the tune-up question to the finish screen. Reminders come at the time you practise, so this is the common case, and a question there would be about nothing. With one of its blocks open over it, the tap goes back to the routine. |
| **D4** | **A sheet with work in it counts**: a quick note, a goal, an edited loop, and any page the sheet has opened. They already held their own swipe (0343 D3), and closing the screen under a sheet closes the sheet. |
| **D5** | **A reminder whose routine is gone leaves what's open alone.** It used to close a reminder's routine that was already up. |
| **D6** | **It asks about words that the screen's own way out doesn't**: a name or description in *Exercise details*, a song's notes, a journal entry being written or edited, a note half written on a Done screen. 0343 D1 doesn't list them, and closing one of those by hand still says nothing. That's the person's own act. A reminder isn't. Whether those screens should ask too is in `docs/backlog.md`. |

## Not chosen

- **Opening it when the player is next free.** A routine that appears after *Save*, minutes after the tap, looks
  like the app going wrong.
- **Never moving, with a notice instead,** as a shared song does (0273 D3). A song that lands is news. A tapped
  reminder is a request to go somewhere.
- **A SwiftUI alert.** One belongs to a view, and a view can't present an alert over a sheet it already has up. The
  work a reminder would drop is often in that sheet, so the question is UIKit's alert, from whatever is on top.
- **Leaving the Metronome up,** as it was. It's the screen a reminder is most likely to find open, and the tap showed
  nothing.

## Consequences

- `LeaveQuestion` holds the words, and `LeaveAlert` asks them (`Pocket/UI/LeaveQuestion.swift`).
  `RootNavigation.leaveFromOutside` is the way in for anything that isn't a control on the screen: it asks, then
  `makeWay` closes the root's covers and pops to Home's own destination before that changes. A link opened from
  another app will need the same.
- `.holdsUnsavedWork` now matters on a phone, where before only an iPad's sidebar read it. A new sheet that keeps
  its work on *Save* takes `.sheetHoldsWork(_:losing:)`, which is the swipe and the reminder in one, **outside the
  sheet's own `NavigationStack`**. On the page inside it, the hold went as soon as the sheet opened another page.
- The shared song's cover is held by the root rather than by the receive host, which now sits inside `RootView`, so
  the sheets over that song can say what they hold.
- What stays up: a question already being asked. Home's own prompts and *Add this routine?* stand over the routine
  until they're answered.
- A take being recorded loses nothing: its screen keeps it as it closes.
- Not covered: a session from *Build a session* that hasn't been started, which 0343 D1 counts as a few settings and
  not work. Building it again is two taps.
