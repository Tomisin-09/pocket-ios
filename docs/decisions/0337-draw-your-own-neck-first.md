# ADR 0337 — Draw your own puts the neck first, and Watch it on the neck goes onto the wood

- **Status:** Accepted. Decided with Tomisin on 2026-12-04, from a phone screenshot of New scales ▸ Draw
  your own after ADR 0336's three slices landed. Tomisin chose the layout (neck first) and Watch's scope (the
  look now, the moving strings later) from three and two options. The combined guide sheet and the bigger
  ↶ ↷ were Tomisin's asks. D5–D7 came after a try of D1–D4 on the phone: four tweaks proposed from its screenshots,
  and *"do all of them"*. Built on `pocket-509-draw-neck-first-watch-wood`.
- **Date:** 2026-12-04
- **Amends:** ADR 0336 — **D7**'s *"Watch's own neck stays parked"*: Watch now draws the same guitar neck
  (D4 here). The strings that move stay parked. **D8**'s order: the preview moves from the top of the
  editor to the bottom (D1 here), still alone in its row. **D2**'s ↶ ↷ become the writer's bordered
  buttons (D3 here). **D1**'s one editor is drawn in two pieces for Draw your own, the row between them
  (D5 here). **D7**'s inlays on the wood are left out beside a dot (D7 here). The rest of 0336 stands.
  ADR 0254 — **D4**, the neck Watch draws: on the wood, with bare empty spots instead of faint names (D4
  here), and no inlay beside one of the lick's notes (D7 here). What lights, the glow, the marks and
  following stand. ADR 0107 — the guide's two menus, a scale and then a key, become one pill and one sheet
  (D2 here), and the last guide is kept on the phone (D6 here). What it marks, and that nothing snaps,
  stand.
- **Amended by:** ADR 0340 (Draw your own folds its techniques under one row, 2026-12-05) — **D5**'s *Into
  it*, *Bend* and *Vibrato* stay under ↶ ↷ and above the subdivision, but behind a *Techniques* row, shut
  unless the drill is Legato. The rest of D5, the row straight under the neck, stands.
- **Amended by:** ADR 0341 (A length per note, and ties, 2026-12-05) — **D5**'s order: the subdivision,
  now *Length*, moves from under the marks to between the row and ↶ ↷, under the notes it changes. The rest
  of D5 stands.
- **Amended by:** ADR 0433 (2026-12-31) — **D2**: ♯ | ♭ is on the neck's top row after *Names*, and a guide whose name leaves no room for
  the two has the row to itself, with them under it. One pill and one sheet stand.
- **Relates to:** 0293 D1 (the preview stays alone in its row; only its place moves) · 0297 (the chord
  picker's row of root chips, which the guide's keys copy) · the shared picker surfaces (a list in a sheet
  rather than a long menu) · 0235 (the writer, whose ↶ ↷ are now shared) · 0252 D3 (Name the notes' smaller
  ↶ ↷ on the neck's row, unchanged)
- **Schema:** none. Nothing on a drill or a piece changes. The guide is kept in the phone's settings, not
  on the drill (D6): three new keys, cleared under `-uiTesting`.

## Context

ADR 0336 put Draw your own on the editor Name the notes and the writer share, then gave all three a guitar
neck. On the phone, New scales ▸ Draw your own then showed, from the top: the run's preview, the
subdivision, the row with its **+**, ↶ ↷ with *Rest* and *Clear*, the *Guide* row, the *Names* pill on a row
of its own, and only then the neck, just under the bottom edge. Tomisin: *"it's not immediately obvious that
there's a fretboard to trace."*

Three more things came with it. ↶ ↷ were bare glyphs and too small to hit; the tab writer's are bordered
buttons. *Guide* took a row that grew a second menu, for the key, once a scale was picked, and *Names* sat
on its own row under it, so the space between them changed with the guide. And Tomisin had assumed the guitar
neck would reach *Watch it on the neck*, which 0336 D7 had kept parked with the strings that move.

## Decision

| # | Decision |
|---|---|
| **D1** | **The neck first** (Tomisin, 2026-12-04). Under *Generate · Draw your own*: the *Guide* and *Names* row, the neck with *Into it*, *Bend* and *Vibrato*, then the subdivision, the row, ↶ ↷ with *Rest* and *Clear*, the line that says how, and last *Display* over the preview. The whole neck is on screen when the editor opens. Generate is unchanged: its preview is its own editor's and stays at the top, where the run it declares is the thing to look at. Draw your own's row now sits under its neck, where the writer's sits above; Draw your own lives in a long form under the name and the mode, and the neck is what has to be found. D5 then moves the row up, straight under the neck, and the marks under it. |
| **D2** | **The guide on the neck's row, picked on one sheet.** A pill beside *Names* says what it marks, *Off* or *A Minor Pentatonic*, and opens a sheet with the twelve keys as a row of chips and the scales (or arpeggios) as a list under them, *Off* first. Each pick marks the neck as it's made, and *Done* closes. A key picked while the guide is off is the key the next scale opens in. *Names* keeps its width, and the longest titles (*C♯ Diminished (whole–half)*) scale down to fit beside it. |
| **D3** | **↶ ↷ are the writer's bordered buttons**, one shared view (`EditHistoryButton`), so the two can't drift. They don't take ⌘Z here, as the writer's do: Draw your own shares its form with the exercise's name field, whose own ⌘Z a shortcut would take. Name the notes keeps its smaller pair on the neck's top row (0252 D3). |
| **D4** | **Watch it on the neck on the wood** (Tomisin, 2026-12-04: the look now, the strings later). The board, wires, strings and inlays the editors draw (`NeckWood`). The lick's notes are dots on the wood, the note being heard solid and tinted by its chord as before (0308 D4), and an empty spot is bare wood, with no name: the 2026-11-19 mockup's *"empty spots have no faint names"*. Watch has no *Names* pill. The ✕ column keeps its ring. **Strings that move** (a bend bowing the string, vibrato shaking it) **stay parked** in the backlog. With Watch moved, no board draws the dot grid, so `FretNeckBoard`'s `look` and its inlay row are removed. |
| **D5** | **The row straight under the neck, the marks under the row** (Tomisin, 2026-12-04, after a phone pass). Under the neck: the row, its line, ↶ ↷ with *Rest* and *Clear*, then *Into it*, *Bend* and *Vibrato*, then the subdivision, then *Display* over the preview. D1 had put the marks between the neck and the row, as the other two editors have them, so a tap on the neck filled a row some 300 points lower, past a block of controls that are greyed out until a note is placed. Now the note shows just under the finger, and the marks sit under the note they change. The shared editor is drawn in two pieces for this (`NeckEditorPiece`: `.neck`, `.marks`); it holds no state of its own, so the two can't disagree. Name the notes and the writer draw it whole, as before. The paragraph at the foot that said how to use it goes: the line under the row says what a tap will do, in the writer's words (*Tap the neck for the first note.*, *Tap the neck for note 3.*, *Each tap adds a note before 4.*). |
| **D6** | **The last guide is kept** (2026-12-04). Draw your own opens on the guide last picked, on the phone, not on the drill: tracing several runs in A minor pentatonic is one pick, not one per exercise. The scales' canvas and the arpeggios' keep their own, since each lists its own, and the key is shared. A name the canvas's list doesn't hold opens off. |
| **D7** | **No inlay beside a dot** (2026-12-04). An inlay is a 9-point circle half a string's pitch from the strings either side of it, so it touched a note's dot there and read as a second, smaller note: the G string's at 5 and 7 most of all, on Watch where the rest of the neck is bare. An inlay with a dot on a string beside it at its fret is left out while the dot is there (`NeckWood.shownInlays`), as a real one goes under the finger. A dot is a placed note, a guide's note, or on Watch a note of the lick. In all four necks. |

## Not chosen

- **The writer's order, preview last** (the row above the neck). Same place for the row in both editors,
  but the neck starts two thirds of the way down: on a 17 Pro its bottom string just fits, and a smaller
  phone cuts it off.
- **The preview folded behind *Show preview*, order unchanged.** A tap and a remembered state to add, and
  the neck still sits low. With the neck first, the preview below it costs nothing on opening.
- **One menu with the keys as a submenu.** Twenty options and a submenu is past what a menu holds; the
  app's long choices are lists in a sheet.
- **The marks between the neck and the row** (D1 as first built, the other editors' order). Kept the
  three editors alike, but the row a tap fills sat past a block of controls with nothing to act on yet.
- **↶ ↷ in the neck's top row**, as Name the notes has them. The row already holds the guide and *Names*,
  and the longest guide only just fits beside *Names*.
- **A smaller inlay** (D7). Smaller still reads as a dot under a note; there's no size at which a circle
  half a pitch from a string doesn't.
- **The guide stored on the drill** (D6). A drawing aid would then become part of what an exercise is, a
  schema change, for a choice that's about the player's next few drawings, not about the run.
- **Watch's names following the *Names* switch.** Watch is for showing, and the mockup that asked for the
  wood drew it bare. One switch shared with the editors would also put a pill on a screen with nothing to
  place.

## Consequences

- `NeckNoteEditor` gains a `leading` slot on its top row, beside the instrument (Draw your own passes the
  guide; the other two pass nothing), and a `piece` (D5), `.whole` unless an owner says otherwise.
  `NeckGuideSheet` is new; the guide's menus are gone. `NeckNamesPill` never wraps.
- `FretNeckBoard` and `NeckWood` take the spots drawn as dots (D7). Draw your own's guide is three
  `AppSettings` keys (`drawGuideScale`, `drawGuideArpeggio`, `drawGuideRoot`), cleared at launch under
  `-uiTesting` as the Names switch is, so one test's guide can't open the next test's editor on it.
- The guide's sheet hangs off the neck's row in the form, as sheets that lost their writes on iOS 18 did.
  Here a pick only redraws the spots and never adds or removes a row, and a UI test
  (`DrawYourOwnLayoutUITests`) picks a key and a scale through it, so CI's iOS 18 checks it.
- The manual's Draw your own passage and Watch's figure describe the old order and the dot grid: the prose
  is updated here, and the figures join the reshoot owed for 0336.

## As built

`pocket-509-draw-neck-first-watch-wood`. Hosted in the app on the iPhone 17 simulator (iOS 26.5): the neck's
bottom string on screen as Draw your own opens; the sheet with A and Minor Pentatonic picked; the pill at
*Off*, at *A Minor Pentatonic* and at *C♯ Diminished (whole–half)* beside an unsqueezed *Names on*; ↶ ↷
bordered under the row with the preview below; Watch playing and stopped on the wood. Two layout faults were
found in the shots and fixed before commit: a caption free to wrap squeezed *Off* to "…" and then "O ff",
and the longest title squeezed *Names* to "Na m…".

Verified: lint `--strict` clean; PocketLogic 5,125/0; UI 16/16 across `DrawYourOwnLayoutUITests`,
`WatchOnNeckUITests`, `NameTheNotesUITests`, `MyTabsUITests`, `SuggestedExerciseNameUITests` and
`ExerciseInstrumentUITests`; check-manual green (C16 on the three back edges). Two mutants were caught by the
assertions written for them: the preview back on top (the low E string ends at 847 points, past an iPhone
SE's 667) and *Names* free to shrink (48 points). A first form of the neck check, *"on screen"*, let the
first mutant through on the iPhone 17's taller screen, so it now measures against the smallest phone.
Owed: a device pass, and CI's iOS 18 run of the guide's sheet.

D5–D7, on the same branch after the phone pass: the row's **+** starts under the neck's bottom string as the
editor opens, with *Tap the neck for the first note.* under it, then *Tap the neck for note 2.* once one is
placed; a form left unsaved and a new one opened on *C♯ Diminished (whole–half)*; *Vibrato* lit under ↶'s row;
with *A Minor Pentatonic* on, the inlay at 3 drawn and those at 5 and 7, beside the guide's notes, left out;
Watch's lick with no inlay under its C and D on the G string, and 3 and 9 still drawn. Verified: lint
`--strict` clean; PocketLogic 5,134/0 (nine new: the inlays beside a dot, the two guides' keys and their
reset); UI 17/17 across the six classes above and `PracticeAsTriadsUITests`; check-manual green. Three
mutants, each caught where it was aimed: the marks back between the neck and the row (the **+** 190 points
under the neck, against 110), the guide held in the view's state (a new form opened *Off*), and every inlay
drawn (seven failures in the new inlay tests). A first form of the second, a key made new on each `init`,
failed sooner, on the first pick: a view's `init` runs on every redraw of its parent, so it lost the guide
within the form too, and proved nothing about a new one.
