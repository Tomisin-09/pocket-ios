# ADR 0342 — The tab writer folds its techniques under one row, and keeps a tab only on *Done*

- **Status:** Accepted. Decided with Tomisin on 2026-12-06, from the phone pass of ADR 0341's slice 2 (rhythm in
  Write a tab): *"There's a stutter/delay when you tap a note on the fretboard, which doesn't happen in Name the
  notes or Draw your own"*, and *"could we add the technique button?"*. **D2 revised the same day**, before
  the branch left the machine, from the next phone pass: *"It still feels quite laggy. Let's remove autosave
  in that case, tapping Done should suffice. If the user decides to go back, then there should be a warning
  that the work will be lost."* Built on `pocket-516-tab-rhythm`, after slice 2.
- **Date:** 2026-12-06
- **Amends:** ADR 0340 — **D4**'s *Draw your own only*: the tab writer takes the same *Techniques* row (D1
  here). Name the notes still draws its marks whole and open, as D4 says. D1–D3 stand, and D1's row and D2's
  shut line are the writer's too.
- **Amends:** ADR 0235 — **D2**'s *It saves as you go* and *a new tab is kept on its first note or first
  letter of title*: the writer keeps a tab only on *Done*, and *Back* with work unkept asks first (D2 here).
  **D3**: the shared neck is drawn in two pieces, the neck with *Chords* under it, then the marks behind
  *Techniques* (D1 here). The rest of D2 and D3 stands: a tab with no notes and no title is never kept.
- **Relates to:** 0336 D9 (one editor for three users, whose `NeckEditorPiece` this uses) · 0337 D5 (Draw
  your own's neck drawn in two pieces, the shape the writer takes here) · 0341 D9 (the writer's rhythm, whose
  phone pass this came from) · 0318 (a save the player asked for reports its failure)
- **Schema:** none.

## Context

**The stutter.** Timed on the simulator with throwaway counters (Debug, as the phone build is), a tap on the
neck in Draw your own redrew the neck once and only the two or three spots that changed: about 5 ms. In the
tab writer the same tap took 60–200 ms. The writer saved the tab on every change, and My tabs, still alive
under the writer, watches every tab: each save redrew its list, which decodes every tab to say what's in it,
and that redrew the writer again. It happened twice per tap, once as the change landed and once as SwiftData
committed it, so each tap ran the writer three times and decoded every saved tab twice. It wasn't slice 2's:
`main`'s writer saved on every change too, and the list already decoded each row. It grows with the number of
tabs kept, which is why the phone, with real tabs on it, showed it.

**Saving after a pause wasn't enough.** The first answer saved 0.6 s after the taps paused, and a burst of quick
taps measured 9–12 ms each. But a tab is written a note at a time, looking at the neck between taps, and those
gaps are longer than 0.6 s: the save, and My tabs' redraw with it, still came after almost every tap, now
landing just as the next one did. On the phone it still felt laggy. Name the notes and Draw your own never had
this because neither saves until *Done*.

**The marks.** ADR 0340 folded *Into it*, *Bend* and *Vibrato* under one row in Draw your own and kept them
open in the writer, on the grounds that a bend or a slide is part of what a tab says. On the phone, with
rhythm's *Length*, *Rest* and *Tie* now in the writer too, Tomisin asked for the same row there.

## Decision

| # | Decision |
|---|---|
| **D1** | **The writer's marks behind *Techniques*** (Tomisin, 2026-12-06). Under the neck and *Chords*, where the marks were: 0340's row, `EditorDisclosureHeader`, saying what's on the note the marks go on (*None on note 1*, *Hammer-on · Vibrato*), with the same rule (`NeckTechniques`). Tapped, *Into it*, *Bend* and *Vibrato* open under it as they were. It opens **shut** each time the writer opens, as Draw your own's does outside Legato; open or shut isn't stored. *Chords* stays under the neck, outside the row: it changes what a tap writes, not what's on the note. |
| **D2** | **Kept on *Done*, and nowhere else** (Tomisin, 2026-12-06, revised). Writing touches nothing saved until *Done*, which keeps the tab and saves at once; a save that fails says so and the writer stays open (0318). A new tab is made on *Done* if it has a note or a title; one opened and closed unchanged isn't written, so it doesn't move up My tabs. **Back with work unkept asks first**: *Leave without saving?*, with what's lost under it (*This tab won't be kept.*, or *Your changes to this tab won't be kept.*), *Leave*, and *Keep editing*. Work unkept means, for a new tab, a note or a title; for one being edited, anything different from how it opened, so a change undone back asks nothing. While there is some, the swipe back from the edge is off, since it can't ask; with none, Back and the swipe are the system's own. |

## Not chosen

- **Save once the taps pause** (D2 as first built). It fixed quick bursts and not the way a tab is written: a
  save after almost every deliberate tap.
- **Keep saving and make My tabs cheaper.** Caching each row's summary would cut the decodes, but the list
  would still redraw under the writer, and redraw the writer, on every save.
- **Save when the app goes to the background.** Not asked, and it would keep a tab the player hadn't kept, a
  tab Back would then call lost. The cost: a tab not yet kept is gone if iOS closes Red Moon in the
  background.
- **A switch to keep *Techniques* open.** Not asked. Each visit opens shut, as Draw your own's does.
- **The row in Name the notes.** Not asked; not decided here. 0340 D4 stands for it.

## Consequences

- `TabWriterView` draws `NeckNoteEditor` as `.neck` and `.marks` with `techniquesHeader` (`tab.techniques`)
  between them. It writes the tab only in `done()`, when `hasUnkeptWork`, and saves with `saveOrLog()`
  (`saveFailedAlert` on failure). `opened` holds the tab as the writer first read it, so an older tab that
  kept no strings doesn't count as changed by the tuner's being filled in.
- `LeaveButton` and `leaveWarningBack` (`Pocket/UI/LeaveWarning.swift`) are the question, in one place:
  the dialog hangs from the button, so on iOS 26 its popover points at Back.
- My tabs saves a delete as it happens (`saveOrLog()` in its `PocketRowDelete`), as Journal does, rather than
  leaving it to autosave. A UI test's tab, deleted and then killed with the app, had been coming back, four a
  run, until the list's count passed the screen.
- `MyTabsUITests+Leaving` writes nothing and goes straight back; then writes a note and a title, finds Back
  asking and saying the tab won't be kept, stays and still has the note, leaves, and finds no such tab.
  `MyTabsUITests+Techniques` writes a note, finds *Techniques* shut and reading *None on note 1* with no
  marks drawn, opens it, puts on vibrato, and reads *Vibrato* on the shut row; it keeps the tab with *Done*.
- The manual's *Writing a tab* says the marks are behind *Techniques* and that *Done* keeps the tab. Its
  writer figure joins the reshoot.

## As built

`pocket-516-tab-rhythm`, after slice 2 (590e392). The first D2 was counted on the iPhone 17 simulator (iOS
26.5, Debug) with a throwaway `Logger`, then removed: before, each tap ran the writer's body three times and
My tabs twice, with 18–20 payload decodes, over 60–200 ms; with saving after a pause, a burst of taps ran the
writer's body once and My tabs not at all, over 9–12 ms. The revised D2 wasn't timed: nothing is written while
writing, so My tabs has nothing to redraw for. The phone is the test of how it feels. `MyTabsUITests` ran 5 of
5; two broken builds, Back never asking and *Leave* keeping the tab, each failed the leaving test at the line
that checks it. The warning was seen in the run's screenshot, a popover from Back on iOS 26.

**The lag left after D2 wasn't the save** (pocket-517, 2026-12-06). On the phone, a tapped note still came
in late, and slowed down it *faded* in over about half a second while the strip had already moved on. Each
spot is a `Button` styled `.plain`, which eases its label back from the pressed look over 0.47 s as the finger
lifts, and the note the tap placed was drawn inside that ease. Logged on the simulator with a throwaway
`.transaction` logger: all 8 taps redrew the tapped dot in a 0.47 s animation, its neighbours in none. The spots
now take `NeckSpotButtonStyle`, with no pressed look and nothing in the dot eased in, and the neck changes in
one frame per tap. Name the notes and Draw your own share the neck, so they had the same fade and the same fix.
D2 stands: the saves it removed were a cost of their own, measured above.
