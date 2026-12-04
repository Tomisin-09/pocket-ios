# ADR 0335 — The chord picker is pages

- **Status:** Accepted. Built on `pocket-504-chord-picker-pages`. From Tomisin's phone notes of
  2026-12-02. The pages were agreed from a mockup on 2026-12-03, and so were where *Add* opens (D3) and
  what an empty page does (D5).
- **Date:** 2026-12-03
- **Amends:** ADR 0109 — D2 (Insert sections fold under a chevron, and a search unfolds them): there are
  no sections left to fold. Each set is a page (D1 here), and a search is one list grouped by page (D2
  here). D1, the triads themselves, stands. ADR 0122 — §3 seeded the Tier-2 section folded. It is the
  *Sus & 6ths* page now, and a page needs no fold. The rest of §3 (Tier 2 in the picker,
  `MovableChordSheet` retired) and §1, §2 and §4 stand. ADR 0297 — D7 (the folded section opens for its
  own shape) goes with the fold. D6's last sentence, "the grip is the one scrolled to", changes: each
  page marks and scrolls to its own chip, and a swap opens on the grip's page (D4 here). D1–D5 stand.
  ADR 0329 — D8 put *Jazz & altered* last and starting collapsed. It is the last page, and nothing
  starts collapsed. D8's grouped builder menu stands.
- **Relates to:** 0103 (the search-first picker and its Insert grid) · 0164 (bass shapes, its own page)
  · 0241 (`PeriodPager`, the swipe-and-arrows pattern followed here) · 0293 (the stutter, which this
  does not fix; see Consequences) · 0313 and 0330 (triads and shells, two of the pages)
- **Schema:** none. Two `UserDefaults` keys, one per neck, hold the page *Add* opens on (D3).

## Context

The picker's Insert side grew a set at a time: My chords, movable shapes and open shapes (0103), then
triads (0109), Tier 2 (0122), diminished and augmented triads (0313), the nine chord types as *Jazz &
altered* (0329) and shells (0330). Each was a section in one long scroll. The two advanced sections
started folded so the first screen stayed short, and a search unfolded everything.

By 1.7 that scroll held seven sets. Shells sat under twelve barres and thirty triads, and the two
folded sections showed only their headers. The picker was among Tomisin's phone notes of 2026-12-02.
The mockup made in reviewing them (https://claude.ai/artifact/8LcBH6yokHifY1iyT416bR, three
artboards: the pages, a search, a swap) put each set on a page of its own, and he liked it on
2026-12-03.

## Decision

### D1. One page per set, reached three ways

Guitar has seven pages, in the order the sections had: **My chords · Movable · Triads · Shells · Open ·
Sus & 6ths · Jazz & altered**. Bass has two: **My chords · Bass shapes**, since six-string geometry
has no four-string reading (0164).

A page is reached by:

- **swiping** the grid sideways;
- **a row of named tabs** above it, so every page is in sight without swiping to find it. Seven don't
  fit across a phone, so the row scrolls and keeps the page showing in view. A tab says the short name
  (*Sus & 6ths*); VoiceOver says the whole one (*Sus, 6ths, 9ths, dim & aug*);
- **the arrows** either side of the page's name, which a swipe can't replace: a swipe can't be seen, and
  VoiceOver needs a control to land on (as `PeriodHeader` has, 0241). They stop at either end; the
  pages don't wrap round.

Under the page's name, a line says where it sits and what it holds: *2 of 7 · 12 shapes*. My chords
counts *chords*, the rest *shapes*.

Nothing folds any more. The fold existed to keep one scroll short, and a page per set does that. So
`collapsedSections`, the chevron headers and the swap's exception to the fold (0297 D7) all go.

The search field, *Insert · Build a chord*, and the root row (0297 D3) stay where they were, above the
tabs. The root applies to every page.

### D2. A search leaves the pages

A search on a page would hide matches on the other six as surely as a folded section hid them. So
while there is a search, the tabs and arrows step aside and the picker shows **one list, grouped under
each page's name** with its count (*Shells · 4*), headed by *10 matches on 3 pages*. Clearing the
search brings the pages back on the page that was showing. *No chords match* and *Build one instead*
stay as they were.

### D3. *Add* opens where you left off

*Decided by Tomisin, 2026-12-03, over "My chords, else Movable" and "always Movable".* *Add* opens on
the page the last chord was picked from, so building a progression of shells means finding Shells
once, not before every chord. It is kept per neck, because the pages differ: guitar and bass each have
a key (`AppSettings.chordPickerPageKey(for:)`). It is written when a chip is picked, from any page or
from the search list, and not when a page is merely looked at or a chord is built in the placer. Until
there is one, guitar opens on Movable and bass on Bass shapes, since an empty My chords is no first page
for a new player. A remembered page the neck doesn't have is ignored.

*Add* still opens on **Any** (0297 D3). The root isn't remembered; only the page is.

### D4. A swap opens on its chord's page

A swap opens on the page of the chord it replaces, on its root (0297 D3), with its chip marked:

- a movable shape's page is its set's, whatever the root, since the shape is marked at every root;
- a bass shape's is Bass shapes, and an open shape's is Open;
- anything else is the player's own, or a chord built and never saved, and opens on My chords. A saved
  one is marked there.

Where a chord is two chips (the F barre is the E-shape at F and an open chord), the shape's page wins,
as the shape won the scroll in 0297 D6. Each page is now its own scroll view, so each marks and scrolls
to its own chip: Open shows its F marked too. The line under the swap's page names the chord: *5 of 7 ·
swapping C*.

### D5. An empty page stays, and says why

*Decided by Tomisin, 2026-12-03, over pages dropping out of the row.* Every page is always in the row,
so the tabs never shift as the root changes. Only the fixed pages can be empty, because a movable shape
is drawn at every root:

- Open at a root with no open chord: *No open C♯ chords · Choose Any to see every open shape.*
- My chords at a root none of yours is on: *No saved C♯ chords · Choose Any to see all of yours.*
- My chords with nothing saved for this neck: *No saved chords yet · Build a chord and save it, and it
  waits here.* with a **Build a chord** button under it.

### D6. The "slide to any root" label goes

The movable sections' headers carried a *slide to any root* capsule. The headers are gone. The root row
over the pages says it, and a tap on it shows it.

### D7. Only the page on screen draws

The pager is a lazy horizontal `ScrollView` with paging (`scrollTargetBehavior(.paging)`,
`scrollPosition(id:)`), as `PeriodPager` is, not a page-style `TabView`. Only the page on screen builds
its chord boxes. Without a search, the grip filters return their sets as they are, rather than placing
every grip at the root to build search text nobody is reading.

## Consequences

- **Pure logic, unit-tested** (`ChordPickerPageTests`, 18): the pages per neck and their names; every
  grip's page, and every grip a swap can mark has one; the opening page from a remembered value,
  including one the neck doesn't have; the swap's page for every placeable grip at two roots, every
  open-library chord, every bass shape and a chord of the player's own; the arrows' ends; the caption;
  the empty messages; the search line; and that the reset clears both keys.
- **Launch under `-uiTesting` clears the remembered pages** (`AppSettings.resetChordPickerPages`), beside
  the other remembered layouts, so a test that picks a shell doesn't open the next test's *Add* on
  Shells.
- **`ChordSwapUITests`** now also swipes Movable to Triads, brings Movable back by its tab, opens the
  swap of an open C on Open, checks an empty page at C♯, searches, and checks *Add* reopens on Open.
  Its screenshots were looked at. `ExerciseInstrumentUITests` (bass) passes unchanged.
- **The ADR 0293 stutter isn't fixed here.** Tomisin saw it in the picker on 2026-12-01; it was planned
  as its own branch after the chord types. A page draws a fraction of what the scroll did, and a root
  tap with no search no longer places every grip to build search text, so the picker's part of it may
  be smaller. That is for the device to say, not assumed.
- **Owed on the phone:** swiping with a thumb, the tab row following, the arrows, Add remembering after
  the app is closed, and a swap of a shell.

## Alternatives considered

- **Keep the folds and add a jump row.** A row of section names that scrolls the long list to a section.
  It keeps one scroll, so a set is still found by passing the others, and the folds stay to keep it
  short. The mockup's pages were liked over it.
- **A page-style `TabView`.** It gives the swipe for free, but it isn't lazy in the same way, and
  `PeriodPager` already chose the paging `ScrollView` for that reason (0241).
- **Search within the page showing.** Fewer results, but a match on another page would be invisible,
  which is the fold's problem again.
