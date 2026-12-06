# ADR 0342 — The tab writer folds its techniques under one row, and saves once the taps pause

- **Status:** Accepted. Decided with Tomisin on 2026-12-06, from the phone pass of ADR 0341's slice 2 (rhythm in
  Write a tab): *"There's a stutter/delay when you tap a note on the fretboard, which doesn't happen in Name the
  notes or Draw your own"*, and *"could we add the technique button?"*. Built on `pocket-516-tab-rhythm`, after
  slice 2, as its own commit.
- **Date:** 2026-12-06
- **Amends:** ADR 0340 — **D4**'s *Draw your own only*: the tab writer takes the same *Techniques* row (D1
  here). Name the notes still draws its marks whole and open, as D4 says. D1–D3 stand, and D1's row and D2's
  shut line are the writer's too.
- **Amends:** ADR 0235 — **D2**'s *It saves as you go*: still so, once the taps pause, and at once on *Done*, on
  leaving and when the app leaves the foreground (D2 here). **D3**: the shared neck is drawn in two pieces, the
  neck with *Chords* under it, then the marks behind *Techniques* (D1 here). The rest of D2 and D3 stands.
- **Relates to:** 0336 D9 (one editor for three users, whose `NeckEditorPiece` this uses) · 0337 D5 (Draw
  your own's neck drawn in two pieces, the shape the writer takes here) · 0341 D9 (the writer's rhythm, whose
  phone pass this came from)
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

**The marks.** ADR 0340 folded *Into it*, *Bend* and *Vibrato* under one row in Draw your own and kept them
open in the writer, on the grounds that a bend or a slide is part of what a tab says. On the phone, with
rhythm's *Length*, *Rest* and *Tie* now in the writer too, Tomisin asked for the same row there.

## Decision

| # | Decision |
|---|---|
| **D1** | **The writer's marks behind *Techniques*** (Tomisin, 2026-12-06). Under the neck and *Chords*, where the marks were: 0340's row, `EditorDisclosureHeader`, saying what's on the note the marks go on (*None on note 1*, *Hammer-on · Vibrato*), with the same rule (`NeckTechniques`). Tapped, *Into it*, *Bend* and *Vibrato* open under it as they were. It opens **shut** each time the writer opens, as Draw your own's does outside Legato; open or shut isn't stored. *Chords* stays under the neck, outside the row: it changes what a tap writes, not what's on the note. |
| **D2** | **Saved once the taps pause.** A change waits 0.6 s for the next; another change starts the wait again. *Done*, leaving the writer by Back, and the app leaving the foreground save at once. Nothing else changes: the tab is still made on its first note or letter of title, an emptied tab this visit made still goes on leaving, and ↶ ↷ still step each change. |

## Not chosen

- **Keep saving every tap and make My tabs cheaper.** Caching each row's summary would cut the decodes, but
  the list would still redraw under the writer, and redraw the writer, on every tap.
- **Save only on *Done*.** A tab written and left by Back or a swipe home would be safe only through the
  leaving and background saves; saving after a pause keeps *it saves as you go* true while writing.
- **A switch to keep *Techniques* open.** Not asked. Each visit opens shut, as Draw your own's does.
- **The row in Name the notes.** Not asked; not decided here. 0340 D4 stands for it.

## Consequences

- `TabWriterView` draws `NeckNoteEditor` as `.neck` and `.marks` with `techniquesHeader` (`tab.techniques`)
  between them, and saves through `saveSoon()` (a cancelled-and-restarted `Task`, `savePause` 0.6 s) and
  `saveNow()` (*Done*, `onDisappear`, `scenePhase` leaving `.active`).
- `MyTabsUITests+Techniques` writes a note, finds *Techniques* shut and reading *None on note 1* with no marks
  drawn, opens it, puts on vibrato, and reads *Vibrato* on the shut row; it then saves with *Done*.
  `testWritingATabAddsItToMyTabs` and the rhythm test already find a tab saved by *Done* in the list.
- The manual's *Writing a tab* says the marks are behind *Techniques*. Its writer figure joins the reshoot.

## As built

`pocket-516-tab-rhythm`, after slice 2 (590e392). Counted on the iPhone 17 simulator (iOS 26.5, Debug) with a
throwaway `Logger`, then removed: before, each tap ran the writer's body three times and My tabs twice, with
18–20 payload decodes, over 60–200 ms; after, the writer's body once and My tabs not at all, over 9–12 ms (the
first tap or two up to 38 ms). The shut and open row were seen in the driven run's screenshots.
