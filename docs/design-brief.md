# Pocket — Design Brief & Working Guide (for Claude Design)

This document is the single source of truth for designing Pocket's UI with
Claude. It is **self-contained** — you can paste it (or link it) at the start of
a design session even where Claude has no repo access. Keep it updated as the
design system evolves; it is the contract between design intent and the SwiftUI
implementation.

> **How to use this doc:** Read §1–§4 once for context and the design system.
> Then drive each design session with §6 (the working protocol) and §7 (the
> per-screen request template). §8 is the checklist before a design is accepted.

---

## 1. Product in one paragraph

Pocket is a **native iOS** guitar-practice app (Swift / SwiftUI, iOS 17+,
phone-first, portrait). It attaches practice data — loops, markers, notes,
routines — to songs the user already owns, acting as an intelligence layer over
their music library rather than replacing it. The audience is guitarists who
think seriously about practice.

**Ethos: quality over speed.** Every interaction should feel *musical,
unhurried, and intentional* — like a thoughtful collaborator, not a productivity
tool. Animations should feel like a musical phrase, not a form submission.

---

## 2. Hard constraints (design within these)

- **Platform:** iOS native. Design with **native iOS patterns** — SF Symbols,
  system navigation/sheets, Dynamic Type, safe areas, 44pt minimum touch
  targets, standard gestures. Avoid web-isms (hover states, custom scrollbars,
  CSS-only effects) that don't map to SwiftUI.
- **Dark-first, light-supported.** The practice screen is used in low light
  (evening practice, on a stand), so **design dark first** — background is
  near-black `#040404`, not pure black; the blue accents and per-loop colours
  read best against black (ADR 0023). The app also supports a **light**
  appearance (`#F0E3D8` cream, ADR 0062), following the system setting — every
  new colour needs a light *and* dark value verified for contrast, not just a
  dark one.
- **Audio reality:** the waveform/speed/loop engine runs on **DRM-free local &
  iCloud files** only. **There is no Apple Music surface to design for** — v1 ships
  no MusicKit and no media-library access at all, so there are no Apple Music track
  cards, and nothing requests the music-library permission. Should a browse path
  ever be built, it would be **browse/metadata only**: never a waveform or speed
  control, just metadata and an "open in Music" affordance. (See
  `docs/decisions/0001-audio-source-local-first.md`.)
- **Orientation:** portrait everywhere except the **practice screen**, which also
  supports landscape (ADR 0042) — sideways gives the waveform the full width for precise
  A/B dragging, with loops/markers in a slide-in drawer. A round of puzzles can be turned on its side and held there
  (*Full screen*, ADR 0404 D7), so a neck has the phone's length. All other screens stay portrait.
- **Accessibility is not optional:** legible contrast on dark, Dynamic Type
  support, VoiceOver labels, and "Reduce Motion" alternatives for the musical
  animations. **Half of that now has a mechanism** (ADR 0213): `POCKET_SHOOT_AX=1` on the shoot
  plus `scripts/ax-audit.py` finds a control with no label, a label that is an SF Symbol name, a
  target under 44pt, and two controls sharing a name — and `POCKET_SHOOT_CONTENT_SIZE` drives the
  same screens at an accessibility text size. The other half cannot be mechanised: VoiceOver's
  focus order, its swipe order and whether a label *reads* like a sentence need a person with the
  phone. A green audit is "no absences", not "accessible".

---

## 3. The design system (the contract)

These map directly to `Pocket/UI/DesignTokens.swift`. **Always reference token
names, never raw hex.** If a design needs a value that isn't a token, name the
new token and note it so it can be added to the code in the same change.

### 3.1 Colour — functional, never decorative

Colour carries meaning and is consistent everywhere:

The brand **terracotta** leads (ADR 0081, red since ADR 0292): the blood moon's colour wears the
Practice space — the app's most-used surface — and its "Start today's session" CTA, so the brand hue
carries the home. **Green** is the live state, **plum** the metronome tool, **teal** the songs
place, **pink** the Toolkit reference hub (ADR 0096 — a "study/reference" tone
clear of the triad; indigo/violet until ADR 0312 D5 moved it clear of the Metronome's plum, 10.1 away since ADR 0440), and warm **gold** the Journal space (ADR 0100 — a "notebook/ink"
tone for personal practice history, the fifth home hue); the detail-waveform bars are terracotta too (ADR 0292). Hue carries meaning, and the per-loop
identity hues are kept out of these families. The table is grouped by **semantic
role** — the seam a swappable theme would use: a theme is a role → hue *mapping*, which is how
ADR 0292 made the **Blood Moon** colouring the only one, swapping Practice↔Library to
terracotta-led without a second baked palette (ADR 0081), with `mastery` tracking whichever hue
Practice wears. **ADR 0311 (built for 1.6, with ADR 0312 making the themes part of the plan and the logo and App Icon follow them, and ADR 0314 letting the player keep one moon's icon instead) brings that seam into use:** eight moon
themes, picked in Settings → Appearance, each mapping Practice, the song player and every space onto
shared colour families, while the colours that carry a meaning (green, red, the loops, the chords)
stay put. Blood Moon stays the default, so the values in the table below are Blood Moon's.
**One exception, for the look (ADR 0316):** the Settings hub's row icons wear the theme's Practice
colour, under Red Moon's lockup. They mean nothing by it, and no other place follows from it.
**A ramp wears its tool's colour, live states included:** the metronome's automator is plum, and the
song player's wears Practice's hue, its lit step and the armed **A** on a loop row as well. That is the
family the tool belongs to, not a look, so it is not a second exception; green stays the live state
everywhere else.

**Light + dark appearance (ADR 0062), pinnable in Settings (ADR 0063).** The app
follows the system Light/Dark setting by default; **Settings → Appearance** can pin
Light or Dark instead. Every token below resolves from an Asset Catalog colour set
with separate light and dark values — not one hex reused. Colours tuned to glow on
near-black measurably fail contrast on the cream surface (and vice versa), so each
pair was chosen and verified against real WCAG ratios, not assumed.
`textSecondary`/`barDefault`/`barPlayed` are baked as flat contrast-matched pairs (a
shared opacity would land at very different contrast once the base flips); most other
tokens are `ink` (an adaptive near-black/white base) composed with `.opacity()`, so
they stay correct over any backdrop. The wash/CTA/gridline tokens below are also
baked flat rather than a shared opacity, for the same reason but in the *other*
direction — a low-opacity blend that reads as a soft tint on cream reads as
near-invisible on near-black (ADR 0063).

| Token | Dark | Light | Meaning |
|---|---|---|---|
| `background` | `#040404` | `#F0E3D8` | App surface |
| `ink` | white | `#1A1A1A` | Adaptive foreground base for `textPrimary` + surface fills |
| `textPrimary` | white | `#1A1A1A` | Primary text (= `ink`) |
| `textSecondary` | `#AAAAAA` | `#464341` | Secondary/labels |
| `surfaceSubtle` | ink @ 5% | ink @ 5% | Hairline dividers, thin strokes |
| `surfaceStandard` | ink @ 9% | ink @ 9% | Cards, pills, capsules, toggle "off" states |
| `surfaceEmphasis` | ink @ 18% | ink @ 18% | Selected/highlighted chip or row |
| `surfaceBorder` | ink @ 15% | ink @ 15% | Capsule/badge stroke outlines. Ink @ 60% with Increase Contrast, as every `line(_:)` is at least (ADR 0440 D4) |
| `waveformBar` | `#E07E57` @ 85% | `#993117` @ 85% | Detail-waveform bar, ahead of the playhead (the song) — the `Terracotta` hue itself since ADR 0292 (teal before, ADR 0081) |
| `waveformBarPlayed` | `#E07E57` @ 40% | `#993117` @ 40% | Detail-waveform bar, behind the playhead (recedes) |
| `waveformAccent` | `#E07E57` | `#993117` | Full-opacity song accent — the practice-screen speed slider, the speed bar's repeat + metronome controls (and the metronome's "no tempo yet" badge, ADR 0124), the tempo sheet and the custom speed-entry CTA; matches the bars. Terracotta since ADR 0292; never the metronome plum (ADR 0081) |
| `gridLine` | `#4E4C48` | `#968F88` | Beat-grid downbeat lines — baked flat, not `ink.opacity()` (ADR 0062/0063) |
| `active` / `confirm` | green | green | Live state / confirm-save, as a **fill** (system dynamic colour): a wash, the playing region. Never words: see `activeText` |
| `activeText` / `confirmText` | `#30D158` | `#1A622C` | The same greens as **words and symbols**, and as the fill under words in the page's colour (ADR 0440 D2; the first was Name the notes' *✓ All N named*, ADR 0373 D5). System green is 1.76 : 1 on the cream; this is 5.90 there and 4.53 on a tint of itself |
| `dangerText` | `#FF5950` | `#A0251E` | The delete red as **words and symbols** (ADR 0440 D2): *Delete loop*, an error, a ✗. A delete button on a page takes it from `.deleteWords()` on its label |
| `markerText` | `#FF9F0A` | `#7D4900` | Amber as **words**, and a root's ring on the neck (ADR 0440 D2) |
| `kindGoal` / `kindStruggle` / `kindIdea` / `kindSession` | `#2B95FF` / `#FF9F0A` / `#FF5476` / `#C66CF3` | `#0052AC` / `#7D4900` / `#A60020` / `#8022B0` | A Journal entry's kind, where no space's or state's colour says it: the system's blue, orange, pink and purple, made strong enough to read on a tint of themselves (ADR 0440 D2) |
| `wrongMark` | `#FF453A` | `#AD0900` | The red ✗ that starts a wrong answer's headline in a puzzle (ADR 0378 D4, as changed on 2026-12-19). System red is 2.36 : 1 on the answer card in light, too faint, so light is its hue at 34 % lightness (4.97 : 1 on the card) and dark is system red's own (5.08 : 1). `BrandColorContrastTests` holds it to 4.5 : 1 on the card |
| `danger` | red | red | Discard / delete / destructive, as a **fill** (system dynamic colour): a swipe's button. Never words: see `dangerText` |
| `metronome` | plum `#A085D6` | `#523285` | The metronome **tool** — the one home hue that has never moved (ADR 0081, ADR 0292). Accent on the home tile and the standalone metronome screen. (Plum from ADR 0063, both values moved by ADR 0440 D1; handed its teal to `practice` in 0081.) |
| `metronomeCTA` | `#8D7EA6` | `#593399` | Metronome's primary-button fill — a solid CTA fill needs its own contrast recipe (ADR 0062 follow-up) |
| `metronomeCardWash` / `metronomeCircleWash` | `#2C203E` / `#3E2C56` | `#C2A7CF` / `#D0BAD2` | Home metronome card/icon-circle tint — baked flat per appearance |
| `metronomeStage` / `metronomeStageInk` / `metronomeStageLabel` | `#3E2C56` / white / `#E6D9F0` | `#523285` / white / `#E6D9F0` | The chord card on the playing metronome (ADR 0363 D9). Dark mode takes the plum's circle wash, not the plum: white on `#A085D6` is 3.08 : 1. The strip's washes over it are white at 10 % and 12 %, light enough that the names still pass 4.5 : 1 (`BrandColorContrastTests`) |
| `practice` | terracotta `#E07E57` | `#993117` | The **Practice** space (ADR 0046) and the app's **brand hero** — the blood-moon red since ADR 0292, which made ADR 0081's Blood Moon the only colouring. Leads the home + the "Start today's session" CTA; ~120 call sites reskin from this one token. The light value is darker than the logo's `#C24A2C` so small text clears 4.5 : 1 on everything it's written on (5.95 on cream, 4.51 on a tint of itself); `ReadableColourTests` holds it |
| `practiceCTA` | `#E39872` | `#B23F20` | Practice's primary-button fill (incl. "Start today's session"), same rationale as `metronomeCTA`; `background` ink on it is 8.79 : 1 dark, 4.60 : 1 light |
| `practiceCardWash` / `practiceCircleWash` | `#37241B` / `#4A2C1E` | `#E8C7B6` / `#EFD6C7` | Home/Practice-hub card/icon-circle tint — baked flat per appearance |
| `library` | teal `#60A8C7` | `#24586E` | The **songs place** — the home "Song library" strip; teal since ADR 0292 swapped it with Practice (terracotta before, ADR 0081), completing the terracotta · plum · teal home triad. |
| `libraryCardWash` / `libraryCircleWash` | `#153A44` / `#1D4E5C` | `#ACCBD3` / `#C2D2D5` | Song-library strip card/icon-circle tint — baked flat per appearance |
| `toolkit` | pink `#D97DB9` | `#873774` | The **Toolkit** hub (ADR 0096) — the fourth home tile + reference destination, the **Puzzles** tile beside it and the puzzles themselves (ADR 0378 D7; the player's own tile, ADR 0235, before it), and the tab writer's neck. A "study/reference" hue kept clear of the terracotta · plum · teal triad. **Pink** since ADR 0312 D5: the indigo/violet before it (`#9E8CE6` / `#4B3F94`) sat 3.9 from the Metronome's plum, the pink sits 10.1 away. The same family as Pink Moon's Practice, which is why Pink Moon's Toolkit is terracotta |
| `toolkitCardWash` / `toolkitCircleWash` | `#34232F` / `#452A3E` | `#E3C4D9` / `#ECD3E4` | Toolkit strip + hub-section card/icon-circle tint — baked flat per appearance |
| `toolkitCTA` | `#D697C3` | `#9F4188` | The Toolkit's filled button, which only the Puzzles draw (*Start*, *Next*, *Check*, *Another round*; ADR 0378). It is the theme's Toolkit family's CTA, as `practiceCTA` is Practice's, so a moon theme changes it with the rest. `background` ink on it is 8.86 : 1 dark, 4.65 : 1 light; `BrandColorContrastTests` holds 4.5 : 1 in every theme and look |
| `journal` | gold `#D2A954` | `#6F510B` | The **Journal** space (ADR 0100) — the fifth home tile + read-only practice-history destination. A warm "notebook/ink" hue clear of the terracotta · plum · teal triad and the Toolkit; also tints the space's owner-attribution captions |
| `journalCardWash` / `journalCircleWash` | `#2A2211` / `#342A15` | `#E2D1A1` / `#DDC991` | Journal tile card/icon-circle tint — baked flat per appearance. **The light pair was darkened on device (ADR 0197 D9).** The old `#F0E7CE` sat at a **1.02** luminance ratio against the `#F0E3D8` background — last of the six by a distance, the next weakest being crimson at 1.14 and the median 1.23 — so on a full-width strip it read as a faint tint and at tile size it read as nothing at all. Same hue (44°) and same saturation (0.53), lightness 0.875 → 0.76, which lands it at **1.20**, mid-pack between crimson and terracotta. The circle moved with it by the same 0.042 of lightness, so the glyph disc keeps its 1.08 separation from the card. Dark mode was untouched — it was never the weak one |
| `oracle` | crimson `#E4738F` | `#972D4C` | The **Red Moon Oracle** (ADR 0187 D16) — the sixth home tile, leading the **Learn** section. **Deliberately not ADR 0081's Blood Moon**, which D16 nominated: measured against this table, Blood Moon *is* the terracotta family (its light value `#C24A2C` is `library`'s, byte for byte; its dark `#E3694A` sits a few degrees off `#E07E57`), so shipping it would have given two home spaces one colour in light mode — the exact failure §3.1 says the accent families exist to prevent. Crimson keeps the red the name asks for while reading as **wine** rather than orange: clear of terracotta, clear of plum's violet. Blood Moon stays available as a **theme** (Slice 2), which is what it was always for |
| `oracleCardWash` / `oracleCircleWash` | `#371C22` / `#44222B` | `#EBD1D9` / `#E7C9D2` | Oracle strip + reading-card tint — baked flat per appearance, ratios lifted from the Indigo trio so the sixth hue sits at the same weight as the five before it |
| `confirmWash` | `#13421E` | `#B4DAAF` | "Add a song" tint — baked flat, same rationale (ADR 0063) |
| `fine` | `#EAF2FF` (high-key) | `#1F3651` (low-key) | Fine-mode precision selection — same cool hue, inverted key |
| `mastery` | terracotta `#E07E57` | `#993117` | Mastery dots, where a rating is still shown: an exercise (Home's card, its details), every drill's Done card, and the rating a Journal note recorded; a song or a loop has none since ADR 0359, being measured by its command — **tracks the brand hero** `practice` (ADR 0081, so terracotta since ADR 0292), never the metronome plum |
| `marker` | orange | orange | Amber, as a **fill** (ADR 0023): the tuner's disc when the note is off, a root in Draw your own's guide. Never words: see `markerText` |
| `pin` | `#C66CF3` | `#8022B0` | Waveform markers, single-point, and the count on a cluster of them (ADR 0440 D2; the system's purple before) |
| `loopPalette` | red/orange/gold/magenta/violet/blue | deepened twins, same hues | Per-loop **identity** colour (ADR 0023); plain non-brand hues since ADR 0063 — a loop's job is to be distinguishable, not brand-consistent |
| `chord(degree:)` | I `#4C9DFF` · VI `#7FB8FF` · III `#A9D2FF` · IV `#F5B841` · II `#F7DC86` · V `#FF6F91` · VII `#FFA8BD` · outside `#C7C7CC` | I `#0048A7` · VI `#265BA1` · III `#416698` · IV `#7D4F00` · II `#786228` · V `#A60D4B` · VII `#A63F73` · outside `#606069` | A chord's colour in *Watch it on the neck*, by its root's degree in the song's key (ADR 0308 D7): **home** blue (I, VI, III), **moving away** amber (IV, II), **tension** rose (V, VII), silver outside the key. One asset per entry (`ChordOne`…`ChordSeven`, `ChordOutside`) with both appearances; `chordInk` (white / `#040404`) sits on them as a fill. Clear of green, red, purple and terracotta; the numeral beside every colour does the work for a player who can't tell the hues apart. The light values are worked out from contrast and owe a look on the phone |
| `barDefault` | `#5C5C5C` | `#88817A` | Neutral "off" fill — empty mastery dots, minimap base track |
| `barPlayed` | `#313131` | `#C1B6AD` | Neutral track (minimap) |

**A word reads at 4.5 : 1 and a symbol at 3 : 1, on everything it's drawn on** (ADR 0440): the page, a chip, a
tint of itself, its space's card, a list's row. So the hues above split in two: `active`, `confirm`, `danger` and
`marker` **fill**, and their `…Text` twins **write**. Lint holds that split, and `ReadableColourTests` the numbers, in
every theme and look. There's no fainter grey than `textSecondary` for words. Words go on a space's **card** wash, never
on its circle wash, which is made for a symbol. A chip's tint is laid on the page's colour (`chipGround(_:)`), not on
what's behind it. A filled button is `.filled`, iOS's own with its words in `background`: iOS writes in white. With
**Increase Contrast** on, each set's high-contrast value takes words to 7 : 1 on the page, and lines drawn with `line(_:)`
get stronger.

The detail waveform is tinted the **brand anchor** (terracotta since ADR 0292, teal before it, ADR 0081) so the
song reads as themed chrome, stays distinct from the neutral **beat
grid** behind it (ADR 0022), and lets the **green** live state and the **per-loop
coloured** annotations pop against it. The capture overlays (forming/punch wash) use
`active` (green) and remain bounded by the playhead. Per-loop colour encodes loop
**identity**, with overlap shown by row position and loop *state* carried by line
weight/opacity (ADR 0023, superseding ADR 0018's colour-is-state rule). The
`loopPalette` deliberately avoids the functional hues — purple (markers) and green (live state) — so a
loop never blends into the active wash. It was also chosen clear of the bars' teal; since ADR 0292 the
bars are terracotta, between its red and orange, which lean on their saturation and their lane to read
as a loop rather than as chrome. A saved loop's range can only be edited via its edit sheet's explicit
**"Adjust range on waveform"** — a loop's edge is not directly draggable on the
waveform itself (ADR 0063); the active loop's boundary is marked with a bold static
line instead of a grabbable knob.

No gradients **except** the tempo-automator progress bar (to signal progression
from comfortable to target speed).

**The brand mark stays its own thing.** The "Red Moon" mark (app icon + the in-app
logo/mark/wordmark, ADR 0061) is **vector** artwork, two-tone: since ADR 0292 the **blood moon**, a
`#c24a2c` crescent with an `#e3694a` inner face, one image for both appearances (the blue art it
replaced, `#17698a` / `#90b3cb`, inverted between them). (A raster "Red Moon PRO" wordmark headed the
paywall until the paywall went, ADR 0237.) The mark is the same family as `practice`, but not the
same values: the light-mode token is the darker `#993117`, for text contrast. **Don't flatten them
together.** The per-space accent families (Teal / Terracotta / Plum / Gold / Pink / Crimson, and the moon themes' Jade, Corn, Silver, Harvest and Cold, ADR 0311) are
what tell you which space you're in; retuning one must never be able to desync the mark, so
logo-adjacent chrome takes its colour from the artwork, not from `PocketColor.practice`.
(⚠ **The blood moon's two hex values are the Terracotta family.** That was fine for a *theme*,
which reskins everything at once, and is what ADR 0292 did with it; it is fatal for a *space accent*,
which exists to differ from the others, which is why ADR 0187's Oracle took Crimson instead of the
Blood Moon its D16 nominated. Now that Practice wears the terracotta, the Oracle's crimson is the
one to keep clear of it.)
Elsewhere, don't reach for a literal hex in views; go through
`PocketColor.practice`/`.metronome`/`.library`, and use the other tokens for the rest.

### 3.2 Typography

- **Monospace** for *all* time values and BPM (e.g. `1:51`, `0.90×`, `76 BPM`) —
  use the `pocketMono` font helper. This keeps numbers from jittering as they
  change.
- **Futura** for *all* prose/UI text — use the `Font.futura(_:weight:)` helper (ADR
  0061). It echoes the "Red Moon" wordmark. Futura ships **Medium** (base) and
  **Bold**; the helper maps semibold/bold/heavy → Futura-Bold and `.headline` → Bold to
  keep emphasis. Do **not** call `.font(.headline)` / `.system(...)` directly — route
  everything through `futura`/`pocketMono` so the family stays swappable from one place.
- **The font is the player's to change** (ADR 0440 D5). `TextFace` holds the choice, and `Font.futura` asks it: *Plain font* draws every word in
  Apple's own at Futura's sizes, and with iOS's Bold Text on every word is Futura-Bold, about 18% wider. So a width that holds a word in
  Futura-Medium isn't measured until it has been tried in all four.
- **No word is broken or shrunk to fit: its row goes to one column** (ADR 0440 D7). `WholeWords` is a text that says how wide its longest word
  is and `EvenRow` a row that says what its widest needs, so a `ViewThatFits` round them gives way at the size where a word would break, and
  not before. `LabeledContent` puts a value under its title at the accessibility text sizes. The rest are in `RowsThatFit.swift`: `LineEnds` for
  two short things on a line, `RowOrColumn` for what's beside a name, `RowTitle` and `RowArrow` for a row that opens something, `EvenGrid` for
  tiles, `NameAndInfo` for a name and its ⓘ. `lineLimitUntilLarge(_:)` is a line limit that lets go at those sizes, or grows (`then:`). A pill
  whose words can need a second line is a card there, its corners 24: a capsule's round ends cut into them. A word wider than the whole line gets
  a hyphen from `WholeWords` and `RowTitle`, and from nothing else in Futura. A symbol in a fixed circle stops growing at `.xxxLarge`.
- **What's tapped is 44 points by 44, whatever it's drawn at** (ADR 0440 D8). `roomToTouch()` goes on what the button draws, inside its label, and
  moves nothing. Where the next button is nearer, give it the width up to that one. Two arrows over one another are `MoveArrows`, half the row each.
  A row of things to press one of, like a rating, is one adjustable control to VoiceOver (`MasteryRating`), never a row of buttons without a state.
  A button that's only a symbol is named with `symbolButton(_:_:)`, which also shows it large while it's held, in large text.
  A plain button that's only words has `wordsToTap()` on them: the same room, and a line under them with iOS's Button Shapes on.
- **Nothing slides in with Reduce Motion on** (ADR 0440 D9): a transition is `.slides(from:)`, which fades there, never `.move`.
- **Lists use the app's own `Section` and `LabeledContent`** (ADR 0440 D6), by SwiftUI's names: iOS's grey for titles, notes and values is
  3.1 : 1 on the cream. SwiftUI's are `SwiftUI.Section` and `SwiftUI.LabeledContent`.
- Respect **Dynamic Type** — `futura` is built with `relativeTo:` so styles still scale;
  don't hard-code point sizes where a text style fits.
- **A row that sets a name beside its control puts the control under the name at the accessibility
  text sizes** (`LabeledControlRow`, as the song card does with its speed). Side by side at those sizes,
  the run editors' menus broke words in two (*Repea/ts*) and Practice Settings cut its values to *…*. A
  row whose control is wide enough to run out of room at the standard sizes measures instead
  (`stacksWhenTight`): beside the name while the two fit on one line, under it when they don't. A
  disclosure header puts its summary under its title at those sizes. A fixed width that holds a value
  scales with the value's text style there (`StepperValueWidth`). An ⓘ's explanation opens in a sheet
  that scrolls at those sizes, not the 260-point popover (`InfoExplanation`).
- **Words in a place that can't grow stop at the largest size it holds.** A dot, a fret's column and a string's row stay the
  size they are, so the necks' words stop at `NeckGeometry.largestText`, and a tuner's string circles and a chord board's dots have
  caps of their own. Past those, every sharp and flat was *…*. Where the place can grow it does, with `@ScaledMetric`, as the column
  of fret numbers beside a chord board does.
- **A page built round a picture gives the picture less of a short screen, and scrolls once that isn't enough**
  (`ViewThatFits(in: .vertical)`, the page first and the same page in a `ScrollView` after it). The tuner's note and needle shrink
  together on an iPhone SE. At the largest text sizes it scrolls. `LargeTextFitsTests` draws each of these from the smallest text to
  the largest, down to 320 points wide (Display Zoom), and counts the words that lost their end. A green build and a view's own height
  can't tell you that.
- **Navigation-bar titles** are Futura too, via a single global `UINavigationBarAppearance`
  (`NavigationBarStyle`, applied at launch and when the font changes — ADR 0110), since SwiftUI's `.navigationTitle` has no
  native font hook. Only the title font changes; bar backgrounds are untouched. Screens that need a
  custom centre (Home wordmark, Metronome header) still use a `.principal` toolbar item.
- **Segmented controls** are Futura-Medium the same way, via `UISegmentedControl.appearance()`
  (`SegmentedControlStyle`, applied at launch beside the bar style), because SwiftUI ignores `.font`
  on a segmented `Picker`. Medium in both states, since Bold would change a label's width as the
  selection moves. 13 pt, scaled with Dynamic Type up to 17 pt so a five-segment control doesn't
  truncate, and up to 14 with Bold Text on, which is as wide. Until 2026-11-15 every segmented control drew in the system font.
- **Segments the app draws itself**, for what a system one can't do: a picture beside the word, or one
  choice greyed while the other stays. They are `QuizSegments`, `MarkSegments` and, on the send screens,
  **Link | File** (`SendWaySection`, ADR 0392): a `surfaceStandard` track, the chosen one on
  `surfaceEmphasis` with its word in bold, 38 pt tall. Its words never truncate, and it stacks when the
  two don't fit side by side.

### 3.3 Motion

- Interactions feel musical: the amber ring filling on a hold, the loop region
  appearing on the second tap, the creation sheet sliding in from below.
- Timing should feel deliberate. Provide a **Reduce Motion** fallback (e.g.
  cross-fade instead of slide; instant fill instead of radial sweep).
- **Motion that stands for playing moves the way it was played** (ADR 0234 D5). On the naming neck, a
  bend glides to where it lands, a quarter bend leans halfway to the next fret, vibrato shakes, a hammer-on
  or pull-off lights where it started and snaps across, a slide travels along the string, and a slide off
  runs along it and goes out (ADR 0420); a picked note pops. It is drawn under the dots and never moves the
  board, and with Reduce Motion it only fades.

### 3.4 Component conventions

- Collapsible panels use a **chevron** and show a **summary line when collapsed**
  (the user is never left wondering what's hidden). Example collapsed song-info
  header: `G minor · slowest 70% · Groove / lead phrasing`.
- **A grouped list's sections collapse from their headers** (`CollapsibleLibrarySection`): a leading
  chevron, an **optional icon**, the section title, and a trailing **count** — the summary line,
  shown in both states so the header doesn't grow a number the moment you shut it. The icon is
  offered only where the bucket already *means* something that owns a glyph — Exercises groups by
  template, and a template has one; grouping by initial letter, speed or song title does not, and
  inventing a symbol for "#" or "Under 75%" would be decoration rather than recognition. It is
  decorative even where it appears: the header's accessibility label stays title + count. **The
  title is always in the primary ink**, whether it is a template, a song, a site or a letter; the
  chevron and the count stay secondary. A column of collapsed headings in secondary reads as a
  disabled list. Built as a
  `Section` with a tappable
  header, never a `DisclosureGroup` inside the list, which would indent the rows out of the row
  grammar (`.pocketRowActions` swipes, full-width taps) every list shares. **Collapse is what
  persists, not expansion**, so a bucket that appears later arrives open; and a **live search forces
  every section open**, since a query matching rows inside a shut section is the one way a collapse
  reads as a bug.
- Mode/selection controls are **pills**.
- **A toggle whose effect isn't immediately visible carries its state as a filled chip**
  (`ToggleChip`): capsule fill at 18% of the space's accent over the page's colour, a 1 pt stroke in the accent, and the
  content in the accent — against `surfaceStandard` / `surfaceBorder` / `textSecondary` when off.
  Its symbol is a tick while it's on (`SwitchChipLabel`, ADR 0440 D9): in grey the two fills are close.
  Tinted text alone is not enough signal. The waveform's **Follow** control is the case that set the
  rule: its only cue was `textPrimary` vs `textSecondary`, and because pinch-zoom anchoring doesn't
  show until your *next* pinch, a working control read as a dead one.
  **Then the whole row follows.** A toggle whose effect *is* immediate (**Grid**) doesn't need the
  cue for its own sake, but a toggle sitting next to a chip has to be one too — two controls of the
  same kind that look like different kinds is its own failure. The rule is per row, not per control.
  What stays out is anything that isn't a toggle: **Set the 1** is a one-shot action, and a capsule
  fill would claim a state it doesn't have. Tint follows the surface's existing selected-chip idiom
  where it has one (the waveform screen's is `active`, set by the speed bar's presets).
  **Both states must be the same size.** Padding is fixed and the font weight never varies, only
  fill/stroke/foreground: chips sit beside other controls, and one that grows on selection shoves its
  neighbour under the player's finger. (Same reasoning as the nav-bar width rule below, for the same
  reason: nothing that changes state may change layout.)
- **A growing text field follows the caret** (`KeyboardFollowingScroll` +
  `.scrollsIntoViewWhenFocused`). Every note field in the app is multi-line and grows as you type;
  iOS scrolls a newly *focused* field into view but does not follow it as it *grows*, so the first
  line break hides what you're writing behind the keyboard. Wrap the screen's scroll container and
  bind the field. The trigger is a height increase while focused — never a keystroke, which would
  make the view shiver.
- Numbers that respond to input (BPM, speed) update **live**.
- **Order that has to read without colour is drawn in shape, and numbered** (ADR 0234 D4). The naming
  neck fills the three notes before the current one and rings the three after it, fading with distance,
  and each carries its note number, so *Differentiate Without Color* holds and a lick that comes back to
  a fret still reads in order.
- **The editors' neck is a guitar's, and a name never has a line through it** (ADR 0336 D7). The three
  note editors draw the board, wires, inlays and strings (thicker towards the low one) in ink at an
  opacity, so the wood reads on both canvases. An empty spot is only its name, on a patch of the wood
  that hides the string under its letters; a placed note sits on a disc of it. The **Names** pill (*Names
  on* filled, *Names off* outlined, its state in words) is one switch for all three editors.
- **♯ | ♭ goes where names are picked and no key decides** (`AccidentalSwitch`, ADR 0433 D2, D3): the two signs in a
  `surfaceStandard` pill, the one in use in the area's colour on its card wash, 66 pt wide with a 44 pt touch, and a tap
  anywhere on it changes to the other. At the right of a top bar it goes without iOS 26's glass (`AccidentalToolbarItem`). It's
  Settings' own choice, so it's never put where a key names the notes.
- **A long structured thing on a feed folds to one line** (ADR 0234 D8): a Journal piece is *98 notes ·
  Guitar · Standard · 6 unnamed* until *See the notes*. Where it's the subject of the screen (*Saved on
  this loop*) it's drawn in full, as tab in rows that fit, never a line that scrolls sideways.
- **A control that changes a stored value shows the move, not just the destination** — `100 → 94`,
  the old value dimmed. A lone new number only means something to someone who remembers what it was,
  and on the post-run settle offer that is precisely what's being reconsidered.
- **Coined-term fields carry a tappable ⓘ** (`FieldInfoLabel`) with a one-line definition in a
  popover — Command tempo, Focus, loop Type (a loop's Mastery ⓘ went with its field, ADR 0359 D10;
  Song details' Progress says what the song's speed is in its footer, where there is room). The test is whether a
  musician can infer the meaning from the label alone: standard vocabulary (Key, Genre, BPM) gets
  none, because an ⓘ there is noise. Copy is centralised in `PracticeFieldInfo`.
- **List rows carry the same affordances everywhere** (`.pocketRowActions`): a long-press menu
  reading *item actions → Favourite → Delete*, a leading favourite swipe, a trailing delete swipe,
  and an Undo toast after every delete. Adopt the modifier rather than hand-rolling a row's actions;
  every parameter is optional, so a list declines what it doesn't own (loops have no Delete — a loop
  belongs to its song) instead of inventing a variation. Tint is the space's accent.
- **Navigation bars read leading = where you came from, trailing = what you can do here** (ADR 0126).
  A pushed list screen leaves the leading side to the back button alone; sort key, sort direction and
  filters collapse into one icon-only **⋯** menu (`LibraryOptionsMenu`) on the trailing side, ahead of
  the screen's primary action. **Nothing in a bar-button group may change width at runtime** — a
  control that spells out its state in text (`↑ Recently Added`) drags the inline title off-centre and
  makes it jump as the state changes. State shows as a filled icon variant, never as a wider one.

### 3.5 Voice & tone

The design system's copy half. These govern **every user-facing string in the app** —
FAQ answers, empty states, button labels, toasts, onboarding, the manual, the store
listing. The full argument behind them is `docs/positioning.md`; this is the part that
decides wording.

**1. Multiplier, never replacement.** We do not own the material or the method. Copy
never asks the player to move their learning here, and never implies that what they use
elsewhere is the problem. *"Keep the lesson you're following — put a link on the
exercise"*, not *"replace your scattered resources"*. Applies to the music too, which is
the narrower form `PROJECT.md:9` already states.

**That example stopped being hypothetical on 2026-08-17.** ADR 0167 shipped it: a
**Where you learned it** section on exercises, songs, loops and routines. Read the copy
there as the worked instance of this principle — the empty state says what the section is
*for* ("Nothing here yet — add the lesson, tab, course or photo this exercise came from"),
never what the player has failed to do; the count is never mentioned, let alone judged;
and the app opens the source **in its own app** rather than embedding it, because
embedding is a small step towards being the source. The section header is the musician's
phrasing (principle 4) over the productivity tool's *Resources*.

**Phase 2 (2026-08-31) added files, and with them the one place this section states a
limit.** Five per owner, and at the limit the footer's second sentence is **replaced**, not
extended: *"Files are capped at 5 — remove one to add another."* A footer that grows an
extra clause the moment you hit a cap reads as being told off, which is the failure mode
principle 2 is about. The limit disables the control and says the number; it does not count
what you have on the way there.

It is also where principle 1 stopped being about links alone. A reference can now be the
**PDF or the `.txt` the tab actually came as** — kept, not fetched, and shown in the form
it was written in. That is the multiplier read literally: the material stays the player's,
and the app's job is to have it to hand when they are deciding what to practise.

**2. No shame.** The app never grades your *playing* (ADR 0070) and never grades your
*habits* either. It does not congratulate you for consistency or note your absence.
Concretely, and enforced:

- **No streaks, no "this year", no heatmaps, no consistency scores.**
  `scripts/check-manual.py` C7 (`:423`, `:426`) fails the build if `streak` or `this
  year` appears on a published manual page. Treat that as the floor, not the ceiling —
  the same words are banned in-app by this principle, where no checker watches.
- **A time to beat is only ever for a round of puzzles, and only when the player asks for one** (ADR 0435). It's their
  own quickest at the same round. The clock counts up, and stops while an answer is read. A slower time is said plainly
  beside the quickest and gets no other word, and nothing reminds them of it.
- **No second person past tense about failure.** Never *"you haven't practised since
  Tuesday"*. A gap in the history is data the player can read for themselves; the app
  does not narrate it.
- **Jumping between resources is normal, not a symptom.** The competitor line is *"you
  are scattered, we will fix you"*. Ours is *"scattered is normal — here is what makes
  it add up."*
- Numbers may be **shown**; they may not be **judged**. A tempo, a run count and a date
  are facts. "On track", "behind", "your best week" are verdicts.

**3. Reveal by relevance, never by attainment.** The app carries the surface area of two
categories, so not everything can be on screen at once — but withholding must never read
as a lock or a reward. Never *"unlock"*, *"earn"*, *"level"*, *"you're ready for…"*.
Surface a feature when it becomes relevant to what the player just did, and let it be
found at any time by anyone looking. `hasEarnedAName`
(`Pocket/Features/Home/HomeView+ProfileMoment.swift:50-52`) is the one shipped example
of the good form: the invitation waits for a first exercise or loop, but nothing is
gated. (Its internal name predates this principle and reads more like attainment than
the behaviour it actually checks.)

**4. Musician's voice, not a productivity tool's.** The ethos in §1 applied to words:
unhurried, plain, specific to playing. *"Slow it right down, slower than feels
necessary"* — not *"optimise your practice efficiency"*. Rituals get real names; nothing
is a "task" or an "item" if it is a loop, a drill or a take. This is the principle
`docs/backlog.md:2650-2656` parked *"until acted on"*.

---

## 4. Screens & components

Designed in MVP priority order (matches the build phases). Design the whole
vision if useful, but know that **Phase 1** is what gets built first.

| Priority | Screen / component | Notes |
|---|---|---|
| **P1** | **Waveform practice screen** | The core. See §4.1 — design this first and most carefully. |
| **P1** | Loop creation sheet | Slides in below the transport when a loop is captured. |
| **P1** | Library / file browser | Pick local/iCloud files. **Text-forward song cards** (title, artist, loop/marker counts, collection chips, the song's speed — *slowest 70%* or *full speed*, under the rest at accessibility text sizes — and a speed-tier colour accent, no artwork) in one list with a **Group by** control: Speed · Recently Added · Title · Artist · Album · Genre. Collection filter chips above the list. ADR 0035/0036/0359. |
| P2 | Loops panel + Loop active panel | Active panel has speed, repeat, tempo automator, session notes. |
| P2 | Markers panel + Pin Marker popover | Single-point annotations; purple. |
| ~~P2~~ | ~~Song info / Repertoire panel~~ | **Removed (ADR 0042).** Key / mastery / collections now live only in the song-details sheet (hold the title); not duplicated in the practice scroll area. |
| **P1** | **Home hub** | The app's front door (ADR 0044). Header shows the "Red Moon" wordmark graphic (ADR 0063) in place of plain title text. Greeting · "Jump back in" resume card · **Practice card** · Metronome card · Song library strip · **Journal card** (→ the notes+takes practice-history space, ADR 0100, the 4th strip) · **Toolkit card** (→ the chords/theory reference hub, ADR 0096, now 5th/last) · Add a song. **Planner-free for V1** — see §4.2. |
| **P1** | **Metronome** | The plum tool (ADR 0043), a band since ADR 0353. **Stopped (layout A):** the beat row, the meter control, the typable tempo between − and +, the **tempo tape** under it (a drag ruler with the Italian markings on it, left for faster), then **THE BAND**: a tile per part that works, saying its setting in up to two lines, with a power button in its corner (on: `metronomeCardWash` fill, plum power disc; off: an outline and *Off*). Ramp, Drone, Chords (ADR 0358) and Groove (ADR 0361), two by two; no tile does nothing. TAP · Start · ● at the bottom. The Ramp tile opens the ramp's sheet (Start ramp pinned to its bottom edge); the Drone, Chords and Groove tiles open **The band** sheet, full height (ADR 0358 D8), with Mix · Click · Drone · Chords · Groove pages; Mix's faders hang from just under the page's line, 310 pt long (150 pt at least on a short page). The **Chords** page is the loop as a strip of bars, four to a row, each saying its chord, a split bar its two (*G | C*, ADR 0372), under a heading that counts them with *Listen* (a filled 44 pt pill, *Stop* while it plays, gone while the metronome does) and *Clear* at its end (ADR 0430); the bar being heard has a 3 pt ring; a bar opens the chord picker under the strip (*Split this bar*, or on a split bar a chip per half, *Second chord on* − +, *Join*; then roots, ♭♮♯, Common/More types, Previous · Done · Next), and *Start from* and Key open in the same place. The strip shows three rows (twelve bars) before it scrolls. *Play chords* carries an ⓘ beside its name. Under the strip: Bars, Start from, Key, then SOUND (Keys · Guitar, two chips across) and RHYTHM (ADR 0431): the one picked on a card like the Groove page's, its name in bold title 2, what it plays in a line, its picture, then *Listen* and *With Rock* (a filled pill and a washed one, *Stop* while they play). The picture is the bar in eighths for *Yours* and the strums (58 pt cells 3 pt apart, radius 9, eight across: an arrow on the guitar or a dot on the keys over its count, `surfaceSubtle` left out, `metronomeCardWash` played, plum louder), with *Every beat*, *3-3-2* and *Off the beat* in plum under Yours' in 4/4, and for the rest two bars of dots in up to four lanes, *Chord* over *Bass* or a lane a string. Under the card a chip for each rhythm that plays in the meter, three across: the guitar's under *Strum*, *Pick* and *Comp*, the keys' last two under *One note at a time*. The tile's symbol is `pianokeys` or `guitars`, after the sound. The **Groove** page (ADR 0430): *Play a groove* with an ⓘ, a line saying why when the groove picked rests (its meter, or a newer Red Moon's groove, ADR 0389), then the groove picked on a `surfaceRow` card, radius 22, one height whichever it is: its name in bold title 2 with *Fills*, an ⓘ and a switch at its end while it has a fill (ADR 0426), how it feels in a line, its beat drawn (three lanes named *Hi-hat*, *Snare*, *Kick* or whatever plays there, a hairline a beat, a dot a hit at 4, 7 or 10 pt for how hard; it doesn't move), then *Listen* and *Set to 100 BPM*, a filled pill and a washed one, the second words once the metronome is there and on an exercise. Under it the grooves that play in the meter, or all of them where none do, as tiles (100 pt wide at least, growing with the text: three across on a phone) under tracked family headings, each its name over its tempo, the chosen one filled plum with a small ■ while it's heard; the footer says which swing they take and where the click under the drums is set. The Ramp sheet, also full height, starts with a *Ramp the tempo* switch; By Bars / By Time shows once it's on. **Playing (layout C, ADR 0363):** paused is A, with Resume. With Chords on, the **chord card** leads: a `metronomeStage` panel (plum; in dark mode the plum's deep circle wash, since white on the plum fails there), radius 22, with *NOW* and *NEXT · IN 8* as 12 pt tracked lavender labels (`metronomeStageLabel`), the chord heard in 72 pt white Futura Bold shrinking to fit beside Next's 28 pt, then the strip: the line of four bars, 34 pt high, white at 10 % behind a name, the bar heard outlined in white and filling at 12 % beat by beat, an empty bar a dash in a dashed edge; then *Line 2 of 3*, with a 7 pt dot a line up to eight lines. Under it the beat row in 64 pt cells (accent 34, beat 24, ghost 14; unlit at 30 %) and the tempo at 72 pt between 52 pt steppers. With Chords off there is no card, and the row takes 80 pt cells (46 / 32 / 18) and the tempo 88 pt between 56 pt steppers; a meter too wide for a size takes the next one down before it scrolls. The line under the tempo (15 pt) says what a running ramp does next, in plum with the staircase symbol: *Counting in · 3*, *+2 in 3 bars, to 120*, *Reached 120*. The title has a 12 pt line under it: *Bar 5 of 12 · 4/4*, *Bar 7 · 4/4*, *Counting in · 4/4*, or *Paused*. Pinned above TAP · ■ · Pause: *THE BAND · Tap to turn on or off*, *Mix ›* in plum, and four 64 pt switches, Click · Drone · Chords · Groove: on, a `metronomeCardWash` fill with a plum symbol; off, a dashed outline with the name struck through. At the largest text sizes on a small phone, nothing is cut short: the switches' names shrink (to 40 %), the band's header drops its hint and then shrinks, and the card stops growing past the third accessibility size, where Next's label had left Now half a letter. **On an iPad** (ADR 0382 D4, Debug builds only until its D9) stopped and playing are one screen, and Start and Pause move nothing. On its side: the beat row in 80 pt cells, the meter control, the tempo at 120 pt between 72 pt steppers and its tape, in the middle of the left side over TAP · Start · ●, all at most 520 pt wide; on the right (360 to 420 pt) the chord card, *The band* with *Mix ›* over a 2 × 2 of tiles, Click · Drone · Chords · Groove, and the ramp's settings, open, with the staircase and *Start ramp* at the top. Upright: one 700 pt column in that order, the tiles four across, the buttons pinned under it. |
| **P1** | **Practice space** | A top-level destination (ADR 0046) in the terracotta `practice` accent. **Four shelves** (ADR 0257): **Start today's session**, the same filled `practiceCTA` button as Home's (16 pt corners, ADR 0354 D7), with a slim `practiceCardWash` row under it (14 pt corners) for the unsaved session, only when there is one; then **Routines** (210 pt cards: ▶, ★, name, blocks · length, next reminder or history; a dashed **New routine**), **Exercises** (168 × 64 category tiles, two rows, picker order, dashed **New exercise**) and **Loops** (song tiles in the library's teal). Each shelf is one sideways row inset 16 pt and bleeding right; **All N ›** opens the library. A category tile opens the library narrowed to that kind, under a card with its blurb and **New**. Tap a unit → its **training run** (own engine, `engine.run(ramp:)`). **On an iPad** (ADR 0382 D4, Debug builds only until its D9) a run's step chart keeps the iPhone's proportions, about 3.7 times as wide as its bars are tall, up to 30% of the screen's height and 300 pt, and only into room the screen has left above its transport, never under the phone's 96; the routine player's tune-up offer, a block's Done and the session's end stand in 0105's centred 700 pt column. **On its side** a run has two panes 24 pt apart: the drill at about 60%, its shape in a 20 pt `surfaceSubtle` card at one scale (about 1.4 on an 11-inch), the chart or a 116 pt tempo in the middle of the room under it, and the transport under that pane alone. The other pane is 360 to 420 pt of cards 14 pt apart, from the top to the transport's bottom edge: *Journal*, *Takes*, then Practice Settings and Backing in one card, or in a routine its blocks in rows of 82 pt (rests 60), the current one on `practiceCardWash`, over *Previous* and *Skip*. While a run plays the takes and the settings dim and lose their arrows; paused, **This run** takes their place, the chart with the step it's on. |
| **P1** | **Journal space** | A top-level **read-only** practice-history destination (ADR 0100), the fourth home tile in the warm-gold `journal` accent — *look back*, distinct from Practice's *author* and Toolkit's *explore*. One newest-first, day-grouped timeline merging journal **notes** and audio **takes** across loops + exercises, with an **All / Notes / Takes** filter, **search** (song / exercise / template / date), a **Newest ↔ Oldest** sort toggle, and gold owner-attribution captions; takes play in place. Authoring stays on the owner (`JournalSheet`). **On an iPad** (ADR 0382 D4, Debug builds only until its D9), in a window with room for the sidebar, the Practice log stands to its right behind a hairline: a 380 pt column headed *Practice log* with its ⋯, the timeline keeping its readable width in the rest. |
| **P1** | **Toolkit hub** | A top-level **reference** destination (ADR 0096), the fifth home tile (now after Journal) in the `toolkit` accent (pink since ADR 0312, indigo before) — *explore / keep*, distinct from Practice's *author*. A landing list of sections; **Slice 1**: **My chords** (the `SavedChord` library as a full grid; tap → large diagram + rename/delete; **+** builds via the placer in "Save" mode) and a searchable **Glossary** of chord/scale/theory terms; then the **Tuner** (ADR 0115) and **Help & FAQs** (ADR 0145). *Hear* / identifier / scales / ear-training are later slices, each its own ADR. Help lives here, beside the tuner, which is where a player looks for it. **My progressions** (ADR 0218) sits beside My chords as the management home for progressions the player writes, and **My tabs** (ADR 0235) after it, for tabs the player writes on the neck. |
| **P1** | **Use a progression** | ADR 0218 — the chord editor's second way in, beside *Add chord*, in the practice terracotta. A `Form` sheet: a segmented **Progressions / Two chords** control; twelve key chips (the chosen one kept scrolled into view); *Your progressions* then the built-in list, where the selected row opens into a horizontal strip of chord chips (numeral over the diagram, name and beats under — **yours** / **swapped** replace the numeral, with a terracotta outline); the Two chords tab's *Pick your own two* slots (dashed until filled) over a two-column grid of pair cards; a segmented **Hold each chord**; the *Use my chords* switch; and a full-width prominent **Add N chords** pinned to the bottom. Its builder, **New progression**, leads with chord **names** and puts numerals under them. |
| **P1** | **Help & FAQs** | The Toolkit's fourth tenant (ADR 0145), same Toolkit chrome as the Glossary. Area-grouped questions that **expand in place** on tap — light haptic, 0.2s ease, rotating chevron, borrowed from `CollapsibleLibrarySection` without reusing it (help opens closed every time, so nothing persists). `.searchable` matches **inside answers**, and a non-empty search **force-expands every match**. Also pushed from Settings ▸ Help & About. Carries the app's first support address, in plain selectable text as well as the **Contact Support** form row (ADR 0161 — a `mailto:` until it proved to fail silently without a Mail account). |
| **P1** | **My tabs · Write a tab** | ADR 0235 — in the Toolkit's colour, from the Toolkit's **My tabs** row (and, until ADR 0378 D7, the Home tile beside Toolkit). The list: title and when it last changed, then *30 notes · 3 sections · Guitar · Standard*; hold or swipe to rename or delete; **+** writes one. A tab opens **to read** (the tab drawn a section at a time, headings in ink, bar lines, no row captions once it has sections), with **Edit** into the writer: a title field; a strip of note chips with one **+** slot, which goes back to the end when another note is tapped; *Bar line* and *Section* (presets or the player's own name); Name the notes' neck with its accent set to the Toolkit's colour and the writing voice; ↶ ↷; and *The tab so far* under the neck. **Silent**, placed and never typed. |
| **P1** | **References · One source** | ADR 0264 — in the Toolkit's colour, `bookmark` (not the mockup's books: the Toolkit's own tile is `books.vertical.fill`), from the Toolkit's **References** row. The library: a search, then **Not filed** with its count, then **Everything**, newest first, in inset cards. A row: a 32 pt tile (a link glyph on the indigo wash, or the file's thumbnail), the title, *youtube.com · Today*, *On Triad climb · Slow Bend* with each name in its home's colour (Practice terracotta for drills and routines, Library teal for songs and loops), then the note's first line. **＋** alone on the bar: 0126's `ellipsis.circle` waits until there is an option to hold. A source's screen: a 56 pt tile with the title and *site · day*, **Open link** (or *Open PDF*), *What you took from it* only for a lone unfiled row, *Where it's used* (place in its colour, kind, its own note; *Kept for later*; *Not filed yet*; footer *Each place keeps its own note.*), and a destructive **Delete** / **Delete from both places…** that always confirms. **Edit** on the bar, a menu of places once there is more than one. |
| **P1** | **Puzzles** | ADR 0378, ADR 0379, ADR 0404, ADR 0417, ADR 0418, ADR 0422, ADR 0434, ADR 0435, ADR 0436 (the name since 2026-12-19; the code says *quiz*) — in the Toolkit's colour, from Home's tile beside Toolkit. **The list:** *Pick one, or turn on Mix for a few.*, then four titled groups (*Fretboard*, *Intervals*, *Scales*, *Progressions*) of rows: a small drawing of the puzzle, its name, its setting as the value line (0258), and an arrow to its settings sheet; the picked row wears the Toolkit's card wash and border. ***Mix*** (0417 D1), a word in the toolbar beside *Save as exercise*, is a capsule filled in `toolkitCTA` while it's on, with its word in `background`, and plain, in the system's colour, while it's off; on, the first line is *Tick a few to mix them.* and each row starts with a tick in a circle. Without the plan the fifteen paid rows draw the lock where the arrow was (D9). **Name the note's and Find the note's sheet** (0379 D1): Find the note's *Ask for* segments (*One string* · *Every place* · *Both*) first, then *Start from*, four presets in a two-column grid, each a name over its detail, the chosen one in the Toolkit's wash and border, under a small neck with the places a round can ask lit in pink, captioned *24 places on the neck*; then *Notes*, *Frets* and *Strings* rows, each its name and its value with a chevron, pushing a page of check rows (*In a key* adds the twelve keys as chips and the key's notes; *Your own range* adds *From fret* and *To fret* steppers; *Strings* has a row per string, high to low, then three quick picks as segments; *Notes* has ♯ | ♭ in its bar and, for Find the note, *Mix sharps and flats* where there are names to mix, ADR 0433); Name the note's ends with the *Slow answers come back* switch over its one-line explanation. A bar at the foot: *Questions* 10 · 15 · 20 as segments, then a stopwatch in a 44 pt `surfaceStandard` pill (0435 D1), lit as a chosen segment is while it's on and at 40% where a puzzle picked can't be timed; and a full-width **Start · 15 questions**, *…, mixed* past one tick and *…, timed*, in `toolkitCTA`, with *Quickest so far 1:12* or *Each miss adds 5 seconds.* in the secondary colour over it while the round's timed, and *Puzzles by ear and Numbers in a key can't be timed.* there when the stopwatch was left on and is greyed out. **What a puzzle asks about is chips** (0404 D4–D6): intervals three to a row, *Same note* first in Two notes; kinds of chord four to a row, each over its tones; scales two to a row; each on or off, under segments that pick a few at once, and the fewest it needs can't be turned off. **Triads** (0434 D1) has *Ask for* segments (*Both ways* · *Name it* · *Find it*), its two kinds of chord, and *Strings* as three chips on one line; **Stay in position** (0434 D3) has *Chords*, *Keys*, *Strings* as segments, and *Where* (*Anywhere* · *One spot*, which opens a *From fret* stepper over *Frets 3 to 7.*). A bass has one set of three strings, so neither asks it which. **Chords in the scale** (0436 D2) has *Ask for* as three chips in two lines each (*Find* the chord · *Name* the chord · *Fill in* the scale), each on or off, then *Numbers*, *Shapes* and *Labels* (*Note* · *Interval* · *Off*). **A round** is a full-screen cover: ✕, a progress bar, *3 / 15* and, on a phone, the *Full screen* arrows; each puzzle has its own page, a neck (D4: fret markers, the root a square, green the answer, pink the focus, grey a pick, struck through when wrong) or a big chord name and a play button, then answer chips; the answer card opens with a green ✓ (`confirmText`) or a red ✗ (`wrongMark`), then names the answer, green when it was picked and in ink when it wasn't, and explains it by showing, with *Hear it*, *Hear yours* and **Next**; Name the note's and Find the note's answers add the way to the place (0379 D2), its landmark outlined on the neck; **a neck that's answered on** (0404 D2) shows only the frets set, its rows 48 pt high, and lights where the answer can be: a 24 % toolkit wash with a 2.5 pt edge and 9 pt corners, its strings in the toolkit's colour, their names in filled tabs, and the rest faded; the fret under a finger fills at 62 %, its column at 18 %, with *Fret 7* in a filled bubble above the finger; once it's answered nothing is lit. **On its side** (0404 D7) the bar and the question share one 54 pt row, the bar's two buttons changing ends so the ✕ is never in the corner that turned the round, and beneath the page so a bubble covers it, a neck takes the whole width, and any other question has its answers beside it; **Find the note** is a tappable neck with a hint (*Tap a fret on the D string*), or on every place *Found 2 of 7* beside a *Show the rest* pill, a stray tap struck through; **Triads**, finding one (0434 D1 and D2), is the same neck on seven frets, 3 to 9 or either end, with its three strings lit and *Found 1 of 3*, each note found green with *R*, *3* or *5* in it, and a stray one struck through and marked the same way; **Stay in position** (0434 D4) is a row of numbered chords, a column beside the neck on its side, over a neck of five or six frets with three strings lit: the chord being looked for has a ring, one found fills in its number's colour, and the chord before it stays on the neck as grey outlines, which are still there as the answer plays through and the neck follows it; **Hear the gap** is a play button over its interval chips, which play once it's answered, each with a small ▶ in its corner (0417 D4); **Which chord?** is a play button over its kind chips (two to seven), each a name over its tones; **Which scale?** is the same over scale names, two to a row; **Make the mode** is a scale's shape with its notes named, the root a pink square, and the answer turns the names into numbers, the note that moves going green with a grey outline where it was; from Major (0422 D2) each note found moves there and then, over the *Found 1 of 3* row, and one that stays is struck through; **Finish the scale** is a shape with three notes missing, found green, outlined where *Show the rest* gave them, over the same *Found 1 of 3* row; either can mark its notes by interval, *R*, *2*, *♭3* (0422 D5); **Chords in the scale** (0436) is a major scale's shape with three strings lit: the chord's notes found green over *Found 1 of 3*, or three notes with a pink ring over the numbers' chips, or the chord alone, its other strings faded, with the scale filled in around it; every answer is the same picture, the chord in its place in the scale; **Numbers in a key** shows the number on its colour or the chord in a large rounded card, the chips under it, and after the answer the key's six chords as tiles; under Triads' and the chord-tone answers, the notes' tiles carry a small play mark and play the chord, then their note (a faded tile, a note the shape leaves out, stays quiet). The ✗ came after the phone: a wrong answer's headline was as green as a right one's, and read as right. **A timed round's clock** (0435 D2) is *1:04* in bold mono and `textPrimary` just before *8 / 15*, over it on its side and at the accessibility sizes; it counts up in whole seconds, stands still while an answer is read, and never changes colour. No buzz, no countdown: a slow answer (where the switch is on) adds one secondary line, *It took a while, so it comes back in a later round.* **The end:** the puzzle and its setting, or *Mixed, from 3 puzzles*; the count once, *12* over *of 15*; a timed round's time under it, with *Quickest so far*, or the one to beat, and *10 seconds of it is for 2 misses.* (0435 D3); *The ones you missed*, each with a play button; *These come back sooner in your next rounds.*, then *2 slow answers come back too.* and *One you looked at again comes back too.* (**Quick look**, 0439: *Show it*, 52 pt in `toolkitCTA` under a bare neck with the answers at 70%, then *Look again* in `surfaceStandard` in the same place) where there were any, *Red Moon keeps which questions you missed, not your score.*; with every answer right, a 148 pt ring and tick in `confirmText` in the middle, where the missed ones would be, drawn once (0419); then *Try these 4* (0417 D5), outlined in the Toolkit's colour, beside **Another round**, filled, and *Done*. **A guide** (0418), from an ⓘ at the top left of a puzzle's settings and at the top right of an answer's card, both in the Toolkit's colour with a 44 pt target (at the accessibility sizes an answer's mark and ⓘ share a line of their own, and the headline has the card's width under them): *How to work it out*, two to four cards, each a bold name over a couple of sentences, some with a two-column table or a play button; then a heading for what's there to try (*See every interval*, *Hear all twelve*) over choices that wear the chips' wash and outline and all play when tapped, with a small neck where there's one to see (rows 25 pt for the whole neck, 34 pt for a few frets) and under it a caption that keeps its height, so the choices don't move under a finger; then *Why it works* on one card. What's heard lights: a scale's degrees and notes in turn, a progression's chords. In *Which scale?* the degree that sets a scale apart is filled in the Toolkit's colour; in *Numbers in a key* the roots wear their chords' own colours, and the ring round the one tapped sits closer than a puzzle's, 2 pt off and 2 pt wide, so it stays clear of the next fret's. **At the accessibility sizes** the words get the room: a row drops its drawing and wraps its name, *Questions* moves to the foot of the list (its name over its pills) so only **Start** stays pinned, pills that don't fit side by side stack, the interval chips take two columns, *Hear it* and *Hear yours* stack where they don't fit beside each other, the end's buttons follow the missed questions rather than covering them, with *Try these 4* under *Another round*, the presets take one column, a row's value goes under its name, and the key's chord tiles go three to a row. **Saved puzzles (ADR 0380):** *Save as exercise* in the list's toolbar and under *Another round*. **New puzzles** is a form: *Name* (the suggestion, over *Suggested from its puzzles. Change it now, or later in Exercise details.*), *Puzzles* (each a name over its setting, then *Change puzzles*), *Questions* segments, a *Time the round* switch (0435 D1), *Works on* rows with their ⓘ (*From its puzzles, so it changes when they do.*), and *Create*. **The saved exercise** opens on *Each round · 15 questions, mixed*, its puzzles with their settings, *Edit puzzles*, *Works on* and **Start**. **Edit puzzles** is the list's rows over the exercise's round, *Questions*, and *Its name stays …* at the foot. **Add this exercise?** for a shared one shows *Puzzles* and *Each round* rows, and at the accessibility sizes each value goes under its name. |
| **P1** | **Map the song** | ADR 0232 — full screen from a *Map the song* row in Song details (library teal, `puzzlepiece`). The song left to right in rows (8 bars, or 16 s without a grid), each section headed by its marker's name with its bar range in mono. Per row: a ruler (bar numbers along the top, orange marker **pins** along the bottom pointing into the lanes), then a **Chords** lane in the Toolkit's colour over a **Notes** lane in Practice's, with a second lane only where pieces overlap. A loop is a rounded frame in its lane's colour: **dashed** with no piece, a 16% wash with a piece, a dot per tap along the bottom, the loop's name and the Journal's piece line in caption2, square corners where it carries on into the next row. **Tap** a loop → its tab sheet (medium/large: place in the lane colour, the piece line, `TabLine` in mono with the tuning, then a terracotta button per mode); **hold** → a context menu, *View tab* then the modes. **The two colours mark lanes, never a status** (no fill, badge or tint for "done"). A **Bars** `ToggleChip` (green `activeText`, the waveform's Grid chip) beside the song's facts. **Pieces | Tab**: a segmented picker pinned under the title. The **Tab** view has the board's sections in rows of 4 bars (8 s), bar numbers in mono caption2 over each row, then a line per lane: chord symbols in the Toolkit's colour, by-ear names in Practice's (mono caption semibold), tab on thin grey strings with fret numbers in `textPrimary` breaking the string behind them, string names in the left margin, and a slash for an unnamed tap. A row with nothing in it is an empty bar, a gap. A crowded row draws wider and scrolls sideways; nothing overprints. Tapping a row goes to the board, where its pieces are drawn heavier (3 pt stroke, 34% wash) for 2 s. With no grid, a green *Set the tempo and the 1 to see bars* link (`1.circle`, as the waveform's Set the 1). **Sections and repeats:** a loop that repeats to the end of its section draws a **band** after it in its lane: a 7% wash of the lane colour with a 40% hairline, square on the left where it meets the piece, and `repeat` + *×N* in caption2 at its start (no dots, no line: those are the piece's). A section that repeats another carries *↻ as Verse 1* in secondary subheadline after its name, tappable; in the Tab view the earlier section's bars are written out under it, drawn exactly as they are there. An empty stretch of a lane is tappable, with a grey `plus` (`textSecondary`) where it starts. A song with markers and no sections opens with a card (`surfaceSubtle`, 12 pt corners): *Use your markers as sections?* in headline, a footnote, then green *Choose sections* and grey *Not now*. In the Tab view a repeat is written out on every pass, as the piece is, with `repeat` + *×4* in the lane colour (mono caption semibold) in front of the first repeated tap. Names and the sign break the bar lines behind them, as fret numbers break strings. **Reach, copies and Undo (3b):** with later sections, the hold menu's repeat item becomes a *Repeats* submenu (`repeat`), a checkmark on the reach in force and *Doesn't repeat* first; a band crossing a section heading carries on in the next section's first row without its count. *Copy to…* (`square.on.square`, on the hold menu after the repeats and on the tab sheet under the modes) opens *Copy X*: the Choose sections tick list's rows (circle / green `checkmark.circle.fill`, name, mono bars on the right, *Already has …* in secondary footnote under a place with a piece on that lane), a *Bars* section with *Choose bars* and, once ticked, *From bar* / *Through bar* steppers, and a footer saying each place gets its own loop. A gap's confirmation lists *Copy X here* under *Make a piece here*. After either, the shared `UndoToastView` pill floats 12 pt above the map's bottom edge: *Made Chorus chords* / *Made 3 copies of Verse changes*, green *Undo*. **Versions (ADR 0233):** once a piece has an earlier version, its tab sheet, and the *Transcribe* card in Active listening (ADR 0374), gain a *Versions* row (`clock.arrow.circlepath` in practice terracotta, the count and a chevron in secondary on the right). It opens *Versions*: the piece in use under *In use · date*, then each earlier one in a section headed by its date (not capitalised), drawn as Saved on this loop draws it, with terracotta *Use this version* and red *Delete*, which asks first. **Put it together (slice 4):** the hold menu ends with *Put it together…* (`square.stack.3d.up`). While picking, each piece wide enough for words carries a 13 pt circle in its top-right corner (secondary `circle`, or `checkmark.circle.fill` in the lane colour, on a background disc), and a picked piece or band draws heavier (3 pt stroke and a 34% wash; a band 2 pt at full opacity and a 20% wash). Gaps and pins go inert. A panel sits above the bottom edge, held clear of the board (solid background, 16 pt corners, hairline border, shadow): *N picked* in semibold subheadline with grey *Cancel* opposite, a secondary footnote saying what the picks make or why they can't, then a full-width terracotta bordered-prominent *Put it together*. A missing command tempo is asked on a *Tempo* sheet (medium/large): *How fast can you play these now?* as the section header (not capitalised), a row per piece (name, then *Notes · Bars 9–10* in secondary caption, then the % in mono and a stepper in 5% steps), a footer, then for a backing with no command tempo a second section headed *How fast should the backing play?* with one row the same way, and *Cancel* / bold *Continue*. The routine then opens in the routine editor's review state. Of two loops that start together, the shorter takes the first lane, so a joined loop (dashed, no piece) sits under its parts. |
| **P1** | **Transcribe · Count the notes** | ADR 0374 — Active listening's last section, a card titled by the loop's type (*Transcribe this lick*, *this riff*, *these chords*…), in the practice terracotta. A row of steps heads it, *Count · Name · Tab* (two on a Chords loop), joined by hairlines that take up the row: done is a 22-pt circle filled `practiceCTA` with a `background` ✓, next is ringed in `practice` with its number bold, later is ringed in `surfaceBorder` and grey; one under the other when they don't fit. Before a piece: a blank tab in the tuner's strings with a *Your tab appears here* pill, a line saying what it becomes, the passes counted this visit in a caption, and a bordered *Count the notes*. With a piece: `PieceDrawing`, the green *✓ All N named* (`confirmText`) once every note has a name, the snags, a card-wide *Watch it on the neck*, *Name the notes* (bordered `practice`) beside *Count again* (bordered grey), and the Versions row. No dividers inside the card but the one above Versions. **The count sheet** is large, white: *Cancel* · *Count the notes* · *Save* in the bar; the loop's name with *tap once for every note you hear*; a 52-pt ▶ beside `LoopTempoControl` (28-pt glyphs, as Watch's row) and *Show beats*, which drops under them when the row doesn't fit; the 44-pt count; the pass rows; *Clear* and *Save keeps pass N*; and the dashed `TapPad`, pinned at the bottom on the sheet's background and filling the bottom 36% of the sheet, up to where the thumbs reach in a two-handed hold (268 pt on a 402 × 874 phone, never under 118). |
| **P1** | **Versions** | ADR 0375 — a large sheet on the page `background`, *Versions* inline with *Done*. A footnote line at the top, then one card per version on `surfaceStandard`, 16-pt continuous corners, 18 pt apart. The one in use comes first: a bold green *✓ In use* (`confirmText`) and a 2-pt `confirmText` edge at 75%, with a caption under the card saying the map, its tab and the Journal's Pieces show it. Then the rest, newest first, each headed by how it relates to the one in use in semibold (*Same notes, played another way*), its date in a caption beside or under it. Each card: `PieceDrawing`, with where it sits in a footnote under its line (*Frets 5–8 · G to B strings*) and the green *✓ All N named* once every note has a name; then *Name the notes* (bordered `practice`), *Play it another way* and *Watch it on the neck* (bordered grey), on one line while they fit, else the two naming buttons over Watch, else one under another. An earlier version adds a hairline, then *Use this version* in `textPrimary` and a red *Delete*, borderless. From the song map there are no naming buttons. |
| **P1** | **Watch it on the neck** | ADR 0254 — a large sheet in the practice terracotta, `eye`, from seven doors that show only once a tap is on the neck and the song's audio plays here: Edit loop's Practice, the Loops hold menu, the map's tab sheet, the Transcribe card (ADR 0374: the card's width, above *Name the notes*, bordered until every note is named, then bordered-prominent in `practiceCTA` with `background` ink), the Journal's piece row (a caption-styled link) and Name the notes' all-named banner (ADR 0373: a `confirmWash` panel under the strip's line, a green ✓, *All N named* over a footnote, and a bordered-prominent *Watch it on the neck* on its right, in `practiceCTA` with `background` ink), and each card in Versions (ADR 0375), which opens it on that card's version. On a loop with more than one version on the neck, a footnote line under the loop's name says which is shown (a green *✓ In use* in `confirmText`, or the relation in bold, then where it sits), over `ToggleChip` pills in a `FlowLayout` (*✓ Frets 5–8*, *Frets 10–13*) that switch it while it plays. Top to bottom: the loop's identity header, its tuning, the read-only neck (every spot the lick uses in ink, the heard tap solid with its marks and glow, the board moving only when the heard tap leaves the frets in view), *Note 3 of 11* over the heard tap in words, a read-only chip row with the heard chip ringed, then one row of a 52 pt play button, the status line and a smaller −/+ tempo. Compact on purpose: ear training's 108 pt button pushed the chips below the fold at 375 × 667. Only the recording sounds. |
| **P1** | **The plan's wall · Your plan** | ADR 0256 — the wall replaces a gated screen in place (pushed: the screen's own bar; a sheet: its own bar with *Not now*). Futura title headline (*Practising is part of the plan.*, or *Everything you made is still here.* for a returning player), one secondary sentence, then the offer: the promise in a `practiceCardWash` card, two full-width `practiceCTA` buttons (*Try it free for a week* or, once the week is used, *£1 a month* · *Pay once · £15*, prices and length from StoreKit), *Restore purchases*, the caption-size renewal disclosure, Terms · Privacy links. A gated door draws a small `lock.fill` in `textSecondary` (a Home tile's top-right corner, the session card's chevron slot). The Toolkit draws none: every row is free (ADR 0263). *Settings ▸ Your plan* reuses the offer under a status headline. During the monthly's free week, Home's first row is the countdown: `hourglass` in `practice`, *Your free week ends in 3 days* in `textPrimary`, *Manage* in `practice`, on a `practiceCardWash` card (corner 14). |
| **P1** | **Add this routine? · A routine you were sent** | ADR 0393 — the preview is a sheet headed by the routine's name and *5 blocks, about 7 minutes*, then its blocks as the routine's own rows (number, glyph, name, one line: a drill's *Target 74 BPM*, a loop's song), Songs, Notes, and the sender's name as their own word. Kept without the plan it opens on a page to read: *From Ade · added today*, the same rows with a chevron where there's something to look at and *add your recording* until a song has one, Progress, Delete, and a pinned panel (hairline on top) with one sentence and **Start** wearing a lock. No Edit. At the accessibility sizes the sentence moves into the list. In Practice, **Sent to you** cards (`practiceCardWash`) stand above the wall. **An exercise sent on its own** (ADR 0399) is the same page for one drill: *Sent to you · added today*, *70 → 77 BPM · 8ths*, its notes, what it plays drawn, Delete, and the same panel; its card says *Exercise · added today* |
| **P1** | **Home Screen widgets · Last song, Next reminder, Puzzle, Metronome, Tuner** | ADR 0396 — **Last song** is Home's *Jump back in* card with its waveform and its loops as coloured strips under it: small, and medium with the day and the speed line. **Metronome** (small) is the tempo at 42 pt over its marking and meter on the plum wash, with a 44 pt ▶ that's ■ while it clicks, and doesn't open the app (ADR 0405). **Tuner** (small) is its tuning, its pitch and the strings, on the Toolkit's wash. **Next reminder** (small and medium, ADR 0406) is on Practice's wash: *TODAY 07:30* in small capitals and a bell, both in `practice`, the routine's name, and its length. Medium adds its blocks as 24 pt discs and a 44 pt **Start** capsule in `practiceButton`. The bell is a lock without the plan, over *Practising is part of the plan*, and crossed out with notifications off. **Puzzle** (small and medium, ADR 0407) is on the Toolkit's wash: six frets of neck with the puzzles' own dots, or a numeral or a chord on a tile, and beside it four answers on 12 % ink, two to a row. The answer is a ✓ or a ✗ and its headline at `title3`, where it is, and a 44 pt **Next** in `toolkitButton`. Small has the neck over the question. They wear the moon theme and the phone's light or dark. Before a song is practised: a crescent and *Your last song shows up here*. Text stops growing at xxxLarge, because a widget can't |
| **P1** | **Add these loops? · Check they line up** | ADR 0395 — for a song somebody sends that you have. The sheet is headed by the song's name and *Jack Trader. You already have this song.*, then a card for each way to go (`surfaceStandard`, a ring that fills in the Library's colour, an outline on the picked one): *Put them on my Binta*, *Add as a separate song*. Under them the loops and markers as rows with a colour dot, a time in mono and a tick on the right; a quiet line under one that's here already. **Next** when the recordings differ in length. The second screen: one sentence with both lengths, a picture of the stretch round the loop being heard (the song player's bars, each sent loop a band with its name over it), **Earlier · +2.4 s · Later**, one filled **Play Chords**, and *On your Binta after this*, theirs marked *from Ade*. At the accessibility sizes the three controls stack and a row's time goes under its name |
| **P1** | **Then and now** | ADR 0397 — two takes of one thing, on two cards (`surfaceSubtle`, corner 14), the earlier above the later. Each has its play button, *Earlier* or *Later*, the take’s name with a chevron pair that opens the others, its date, and the take screen’s own strip. **Both from the start** under them. The way in is a row on a take’s own screen, under its transport, that names the take it will play. |
| **P1** | **Sound credits** | ADR 0357 D3, 0358 D9, 0425 D7 — Settings ▸ Help & About ▸ *Sound credits*, after Help & FAQs. A plain inset list: a line of thanks, then who wrote the grooves, then under *Instruments* a row per library the app ships sounds from (the instrument small and grey, the library, *By <maker>, from <collection>. Released under CC0.*), each a link with an ↗, and a footer saying none of them is connected with Red Moon or endorses it. Only shipped sounds are listed: the keys, the guitar and the drums. |
| **V2** | **Practice planner** | **Today's session** (ADR 0046 re-homes ADRs 0014–0016; ADR 0015/0072/0073; one question since ADR 0354). `PlannerView`: the Futura title *How long have you got?*, then three `practiceCardWash` cards (18 pt corners), each the minutes large in bold, *min* under them, the length's name, a **Your usual** capsule (`practice` fill) on the profile's one, the outline in secondary (*A warm-up, six blocks and a play-through*, a block being a row, as a routine card counts them) and a chevron. Tapping one builds a provisional `Routine` you review, then Start in the shipped player. *Away from your instrument* is a switch under them. Pinned to the bottom, a `surfaceStandard` card: **Shaped by** in bold secondary footnote, *Edit goals ›* in `practice`, the sentence in primary subheadline. **Goals** (`SessionGoalsSheet`): a segmented *Today · N / Long-term · N*, a `surfaceSubtle` *Use for this session* switch row with its line, then the tab's list (Today: rows with a borderless *Make long-term* in `practice`; Long-term: numbered rows, *Reorder* beside *Ranked*, *Met* below). `GoalEditorView`: template picker → name → priority (Low/Normal/High over the stored weight) → skill trim → optional target song → met toggle. Nothing in use ⇒ a due-based Quick session. AI decomposition remains deferred (Slice 5). |

### 4.1 Waveform practice screen — layout

Structured as a **fixed practice cockpit over a scrollable reference area** (see
`docs/decisions/0003-practice-screen-layout.md`).

**Fixed (pinned — never scrolls):**

1. Song strip — name, artist, duration, key
2. Speed / BPM bar (always visible)
3. Mode description line — replaced by the **edit toolbar** (▶ audition ·
   "New loop" / "Editing loop" · **Y/N**) while a loop is captured. Its **Loop
   controls** affordance: **tap** for the gesture cheatsheet popover, **hold** for the
   song player's own settings over the waveform (ADR 0163) — loop-control side,
   minimap, marker labels, pinch anchor — so a switch that changes this screen is
   flipped while watching it, in the row that already carries **Follow** and **Grid**.
   Tap and hold are gestures on a bare shape, never a `Button` with a long press added
   (ADR 0124 — that pairing fires both). No idle guard is needed: this line is already
   replaced while a span is live or the 1 is being placed.
4. Waveform (detail view) — **SoundCloud-style mirrored bars** (blue): top half
   full opacity, bottom half ~60% reflection. **Pinch to zoom** into a section (the
   view tracks the playhead). The annotation library draws on the **borders**, off
   the bars (ADR 0023): **markers as purple inverted triangles** along the top edge,
   **all saved loops as coloured lines** along the bottom edge. Each loop has its own
   colour (**identity**); overlapping/nested loops **stack into rows (lanes)** so
   overlap reads by position. Loop *state* is carried by weight — the **active loop**
   is heavier/full-strength (plus its translucent fill in its own hue), saved loops
   dimmed. Lanes are capped (deeper nesting clamps into the last lane); the bands sit
   within the fixed frame, so the waveform never changes height. ADR 0023
   (supersedes the colour-is-state rule of ADR 0018).
5. Time ruler — labels the **visible window** (follows the zoom)
6. Minimap (full song, compressed) — a **compressed whole-song silhouette** (the envelope
   through the same display gamma as the detail waveform, ADR 0055) so the strip maps the
   song's shape instead of a flat bar, with the active loop region (amber fill), **all saved
   loops** as thin underlines along the bottom (compressed, ≤2 lanes), fine selection
   (cyan), marker dots (purple), playhead, and the **viewport box** (the zoomed slice)
   when the detail waveform is zoomed. (Minimap not yet updated to per-loop colours /
   the triangle glyph — ADR 0023 deferred it.)
7. Transport bar — three zones (ADR 0030). **Left:** three identity controls, each a
   **glyph in a circle** (no captions) — **Loop** (green `repeat`, punch in/out),
   **Mark** (pink triangle, drop marker), **Fine** (blue calipers, precise-edit toggle);
   the active one's circle fills with its colour. **Centre:** a header (fixed height,
   matched font size so the states cross-fade without the row shifting) over a
   background-free **rewind · pause · forward** cluster — the header is the loop name +
   range when a loop is active, else **empty** (the idle playhead timecode was dropped as
   redundant — the live time already rides the playhead as a `TimeBubble` on the canvas,
   ADR 0075; the fixed height is kept so nothing shifts). Rewind: 1× restart, 2×
   previous loop; forward: next loop (cross-song deferred — forward/prev dim with no
   loop). **Right (loop active only):** a strip in the loop's **identity colour** with an
   ✕ deactivator — the "a loop is armed" signal. Click lives on the speed bar (ADR 0027).
   **Greys out and locks while a loop is being created/edited** — controls move up to the
   edit toolbar (item 3). A left-edge **swipe-back guard** keeps a scrub from popping the
   screen back to the library.

A hairline separates the cockpit from the scroll area below.

**First song only — the walkthrough card (ADR 0149, ADR 0220).** Pinned above the reference list,
outside the scroll, on the one visit that runs it: the three beats (*Loop it · Slow it down · Keep
it*) as numbered rows — the current one expanded with its instruction and a single Help link, done
ones ticked, later ones dimmed — with a ✕ that ends it for good. **No Next button, ever**: a beat
ticks on the player's action. The one ceremony (the first loop kept) takes the card's place once,
on the Practice card wash with the moon glyph. On the starter track the transport's Loop circle carries
a breathing ring while the song waits on a marker (still under Reduce Motion). Landscape shows the
current beat only, beside the waveform, and the card scrolls when it's taller (ADR 0437). Upright it does the same where
three don't fit: on an iPhone SE, and in larger text (ADR 0438).

**Hold tips (ADR 0244).** From the opening after the walkthrough's, one hidden hold at a time is pointed
out: the walkthrough's breathing ring (the waveform's terracotta, never hit-tested) round the control, and a tip
beside it — one Futura footnote line in the background ink on the Practice CTA fill, a caret to the control, a 32-pt
✕. Above the control when there is room (the holding hand comes from below), below it otherwise,
16 pt clear of both sides. Paused only; never beside the walkthrough card, in selection, range
editing or setting the 1. Six controls qualify (0244 D2): loop row, metronome, BPM, marker row, a
panel's name, the song's name. **A new hold earns a tip only by 0244 D1's test**, and otherwise gets a
caption where it lives or nothing.

**Scrollable (reference):**

8. Loops panel (collapsible) — each loop shows a **name** + time range, with the
   **"A"** automator (speed-ramp) control trailing. Tap a row to activate it; the
   active loop drives the waveform/minimap highlight and the transport loop range.
   **Press and hold** a row (haptic) to open the edit sheet — rename / adjust range /
   colour / delete. The colour row offers Auto (the automatic hue), the palette, and a
   custom colour wheel (low-contrast picks get an advisory hint), pinning a loop's
   colour everywhere it shows (ADR 0031). Speed and repeats live in the automator, not
   the row (ADR 0013 / 0028).
9. Markers panel (collapsible) — name + timecode; tap a row to edit
   (rename / delete).

**Upright, short of room** (ADR 0438) the waveform gives way first, from 140 pt to 96, and the loops always have 90 pt,
their name and the first row at the standard size. Text above the loops grows to xxxLarge, to xLarge with the display
zoomed, and as far as it goes on a full-screen iPad. The loops and the markers have no limit: they scroll. A phone's guide
stops at xxxLarge, and an iPad's where its rows do. Words go short as they do in landscape, below. While you move a loop's
ends, its name is over its times, and only the name can be cut.

In **landscape** (practice screen only, ADR 0042) the cockpit takes the full width
— a compact back · title · ☰ top bar replaces the song strip, the speed and transport
bars slim down, and the waveform flexes to fill the height — while the loops/markers
reference (items 8–9 above) becomes a **slide-in drawer** from the right, toggled by
the ☰ button and closed by default. **There's width to spare and no height** (ADR 0437): *Loop controls · Follow ·
Grid*, or the bar for A and B or the 1, sits in the top bar between the title and ☰. The top bar and the transport are
pinned, and only the waveform gives way. Short of width, *+2 semitones* becomes *+2*, *Loop controls* becomes its ⓘ, and
then the title loses its end. Placing the 1 and moving a loop's ends need the whole bar, so the title leaves until they're done.
An iPad's short window has the height, and keeps that line on a row of its own. Text grows to xxxLarge there, xLarge with the
display zoomed. **A new row in the player has to
be beside something on a phone on its side**: `SongPlayerRailTests` fails if it isn't. The song-info panel that used to sit at the bottom
of the scroll area was removed (ADR 0042) — its key / mastery / collections live in the
song-details sheet (hold the title).

**On an iPad** (ADR 0382 D4) the player's own width decides, and the
sidebar beside it takes 270 pt of it:

- **From 900 pt** it has **two columns**: the song strip across the top; the speed bar, mode line,
  waveform, ruler, overview and transport on the left; the loops on the right, about a third of the
  width (360 to 420 pt), behind a hairline. The transport sits **straight under the overview**, and
  **markers and snags stand side by side under it** (Tomisin, on the iPad, 2026-12-22: the mockup's
  transport pinned to the bottom left about 150 pt empty above it on an 11-inch). They take the rest of
  the column, at least 104 pt, a panel's name and one row. Each is open while it holds something and says
  *None* while it doesn't, and a first marker opens it. In a player under 670 pt tall they stay under the
  loops.
- **The song's tab stands under the loops** there (ADR 0386), in a panel of the same kind. The loops take their own
  height up to half the column and then scroll; the tab has the rest. The line being played is marked as a playing
  loop's row is, green down its leading edge, with a faint green wash. The tab holds still and turns like a page:
  it moves only when the line playing, or the next, isn't all on show, and in a loop whose lines fit it never does.
  A line too full for the column breaks at a bar line, since nobody can scroll sideways and play. A tap on a line
  goes there without starting or stopping the song. Folded it says *From 2 loops*. With no notes worked out it is
  one row, *Tab · None*, which opens on where they come from.
- **Narrower, from a 700 pt window,** it is the phone's stack, wider: an 11-inch iPad upright.
- **A phone-sized or short window** gets the phone's player, upright or the side rail. An iPad's player under 595 pt
  tall has the rail, whatever its window (ADR 0438).

The waveform **keeps its proportions** (Tomisin, 2026-12-20): about 2.76 times as wide as it is tall,
the first mockup's 262 pt for a 722 pt column, from the phone's 140 pt up to 300. It is
drawn as the phone draws it, at the same bar spacing, so a wider waveform has more bars, not wider ones.
It never stretches to fill spare height. Stacked, it takes at most 30% of the height, so the list keeps
room; in a column short of height it gives way, down to 96 pt (ADR 0438), before anything else is squeezed, markers
and snags' least height included: an iPad mini on its side gives about 9 pt.

While a loop is being created or its range adjusted, the cockpit enters **edit
mode**: the transport greys out and locks, and the mode line becomes the edit
toolbar (▶ audition · state label · Y/N). **Y** creates the loop **instantly** — it's
auto-named ("Loop 3") and made active, no naming sheet (or commits a range edit);
rename it later from its row. **N** discards. You leave edit mode via Y/N, not by
switching modes. Deleting a loop or marker raises a **"Deleted X · Undo"** toast at
the bottom of the cockpit (auto-dismiss ~4s) to reverse an accidental delete (ADR 0019). With VoiceOver on it is read
out and stays until it's used, closed or covered (ADR 0424).

**Interaction (ADR 0005 rounds 4–5):** one rule for touch — **tap = seek, drag =
scrub, hold-drag = select a loop, pinch = zoom** (the "Navigate" default). A still
**hold (~350 ms) then drag** paints a loop region directly on the waveform (a haptic
confirms the hold armed; release commits it to a confirmable draft) — the on-waveform
way to set a loop's *range*. Capturing **at the playhead** is done with the
**action-bar buttons**:
- **Mark** → drop a marker at the playhead (then name it).
- **Loop** → punch the loop in, then out, at the playhead (green region fills; the
  edit toolbar appears on the out-punch).
- **Fine** → toggle precise editing: two draggable blue handles define the loop
  bounds; the edit toolbar appears.

**Speed bar:** the speed readout (`0.90×`), the slider, the read-only BPM
display (`round(songBPM × speed)`), and the **Click** (metronome) toggle share
**one row** to stay compact in the pinned cockpit; presets 0.25/0.50/0.75 and
reset-to-1.0 sit beneath. The Click rides next to the BPM because it's a tempo
tool, in the song's terracotta so it never reads as a transport control (ADR 0027); it
greys out until the song has a tempo + the 1. The slider
uses an **asymmetric scale** (0.25–1.0 occupies ~54% of the track, so 1.0 sits
slightly left of centre — slow practice deserves more precision) — still to be
implemented; a linear slider stands in for now.

### 4.2 Home hub — layout

The app's front door (ADR 0044), in place of launching straight into the library.
**Dark-first**, a single scrolling column with one rule behind its order (ADR 0197):
**what changed since yesterday is above the map, and the map is at the bottom.**

1. **Greeting** — a quiet time-of-day lead-in ("Good evening", carrying the artist name
   once one is given, ADR 0113) over a fixed **"Ready to practice?"** headline.
2. **"A song to start on"** — the starter-track card, drawn only while the library holds no song
   of the player's own (ADR 0219; onboarding since ADR 0237).
3. **"Start today's session"** — the filled terracotta CTA and the primary action, pushing
   `PlannerView`; subtitled *Choose how long you have*. Practice draws the same view (ADR 0354 D7).
4. **"Jump back in"** card — the most-recently-practised **song, loop, routine or exercise**,
   whichever the player pinned (ADR 0193; the hold menu is on the card, ADR 0163), with a
   relative last-practised time and a readout: a song's speed, a loop's command, an exercise's
   mastery dots or a routine's block count (ADR 0359 D9), beside the title or, when it doesn't fit,
   under it. **Hidden until
   something has been practised.** Neutral chrome. A song resumes at its last-practiced
   tempo (ADR 0044).
5. **"This week"** — three numbers over the last seven days: minutes, days, notes
   (ADR 0196). One horizon, effort facts only, never a grade (ADR 0070). Hidden on a fresh
   install rather than showing three zeroes; not tappable — the payoff screen stays on
   `Practice log` in the Journal (ADR 0176).
6. **The map** — six tiles as a **2-up tile grid**, inside the three titled sections ADR
   0102 grouped them into: **Practice · Metronome**, then **Song library · Journal**, then
   **Toolkit · Puzzles** (ADR 0378 D7). A tile is a glyph in a washed circle
   over a centred name, in that destination's own hue — the hue family in §3.1 is what makes
   the grid a map rather than a list. Puzzles wears the Toolkit's colour and a question mark
   (`questionmark.app.fill`; the puzzle piece is Map the song's glyph): the Learn section's
   two doors, told apart by glyph and name. It has no lock, since the list opens for everyone
   (D9). It replaced the player's own tile (ADR 0235 D6), which opened a Toolkit tool they
   picked. The Red Moon Oracle's crimson tile isn't drawn while its door is closed
   (ADR 0211). **No subtitle and no chevron** (ADR 0197 reverses
   0102's tile-grid rejection, which was decided at four cards): the descriptions were true
   on day one and re-read every day after, and they cost the height this screen needed for
   items 4 and 5. They survive in the **accessibility labels**, which did not change.
7. ~~**"Recent routines"**~~ — retired by ADR 0257: the Practice hub's Routines shelf does its
   job, and Jump back in is Home's one "carry on" card.

**Add a song** lives in the toolbar's green **+** disc; the gear opposite it opens Settings.
While the library is empty the `Song library` tile carries the one line that points at that
button — an exception to the map's no-descriptions rule, and it goes as soon as it is
followed. (*Hold to change*, under the player's tile, was the other, ADR 0235; it went with the
tile, ADR 0378 D7.)

**Navigation:** the home hub is the **app root**; every other space is reached from it and
comes back to it. There is no tab bar on the phone (ADR 0102 deferred that decision). On an iPad
the same six are also a **sidebar**.

**On an iPad** (ADR 0382) the window's width decides, not the device:

- **From 1000 pt wide** the sidebar stands beside the screen. Home keeps its six tiles, with the map's
  three sections side by side in one row. Each tile is about 100 pt wide there, so its name goes one
  text step down; above the default text size the sections stack again.
- **700 to 999 pt** has no sidebar until its button is tapped. Then it lies over the screen, which dims
  behind it, and it closes on a pick or a tap outside. Home's bar has the sidebar button and **+**; the
  wordmark and Settings are in the sidebar.
- **Below 700 pt, or under 500 pt tall,** Home is the phone's.
- **At any of those widths** a list, a form or a page of text keeps its rows in one column of 700 pt at most, in the
  middle. The page behind the rows is the window's: its ground reaches the edges, and a drag that starts beside the rows
  scrolls them. A bar pinned over a list stands in the column too. A phone on its side, over the song player, keeps its
  own width.
- **A sheet** the player chooses, builds or practises in takes a page, and its lists and forms stand in that column.
  One that sets something stays the small form, so what it changes stays in view.

The sidebar is a rounded `surfaceStandard` panel, 270 pt wide, 10 pt in from the window's edges. From the
top: its own button and **+**, the wordmark, Home, the map's sections in the map's order, and Settings
pinned to the bottom. A row is the tile's glyph in its washed circle beside the name, 44 pt tall, and the
open place's row is filled with `surfaceStandard`. At the accessibility text sizes the panel is 340 pt and
the rows drop their glyphs. The song player and a run hide it to use the room. In a window, its header and
the song player's start after the close, minimise and full-screen buttons iPadOS draws in the corner.

### 4.3 Analytics consent — removed

There is no analytics in the app (ADR 0239), so there is no consent screen, no intake
footnote and no *Settings ▸ Privacy*. The one-time Home moments are the curation intake
and the earned-a-name invitation; the review ask after them draws nothing of ours.

---

## 5. What to deliver for every screen

A picture alone causes drift. For each screen, the deliverable is:

1. **All states**, not just the happy path:
   - default, **loading**, **empty** (no songs / no loops / no markers),
     **error**, and the **active/playing** state.
   - edge cases: very long song/artist names, a song with **no BPM set**, a loop
     spanning the whole song, 0 vs many loops/markers.
2. **Token references** — annotate which colour/type tokens each element uses.
3. **Measurements** that matter (spacing, touch-target sizes, panel heights).
4. **The implementable artifact** (see §6.4): SwiftUI for this project, or a
   tight annotated spec.

---

## 6. Working protocol — for seamless communication & implementation

This is the part that keeps design and code in lockstep. Follow it every session.

### 6.1 Establish the contract once
The design tokens (§3) are the shared vocabulary. Brief in token names. When a
design introduces a value that has no token, **name it** ("needs a new
`textTertiary` at white @ 40%") so it's added to `DesignTokens.swift` in the same
change — never let a raw hex value live only in a mockup.

### 6.2 Brief one screen at a time, with full context
Don't ask for "the whole app." Use the §7 template per screen. Paste this doc
(or §1–§3) as context first so the ethos and system are in scope. State the
device frame explicitly: **iPhone, portrait, dark**.

### 6.3 Iterate in tight, single-axis loops
- Change **one thing at a time** ("tighten the vertical rhythm in the transport
  bar" — not "make it better").
- Refer to elements by name (the names in §4.1), not by pointing.
- Always give the **why**, tied to the ethos ("the ring fill should feel
  unhurried — ~650ms, ease-out").
- Ask for variants side-by-side when comparing (A/B), then pick and move on.

### 6.4 Ask for an implementable deliverable
Because the target is SwiftUI/iOS, prefer in order:
1. **SwiftUI code** for the screen/component (most seamless — paste straight in,
   then wire to real data). Require it to use the token names from §3 and native
   components.
2. **An annotated spec + mockup** with token references and measurements, if code
   isn't practical for that artifact.

Avoid accepting raw images with no spec — they look done but aren't buildable.

### 6.5 Native-fidelity rules (state these in the brief)
- SF Symbols for icons; system sheets/navigation; respect safe areas.
- Dynamic Type, 44pt touch targets, VoiceOver labels on every control.
- Provide the **Reduce Motion** alternative for any custom animation.
- Don't invent controls where a native one exists (sliders, steppers, sheets).

### 6.6 Capture decisions so they aren't re-litigated
When a design choice is settled (e.g. "speed lives above the waveform, always
visible"), record it — a one-line note in this doc or a short ADR under
`docs/decisions/`. Future sessions read the decision instead of reopening it.

### 6.7 Close the loop in code
When a design is approved: implement behind the tokens, run the pre-push gate
(SwiftLint → build → test, per `AGENTS.md`), then **screenshot it in the iOS
Simulator** and compare against the design. Designs are "done" only when the
running app matches.

---

## 7. Per-screen request template (copy this)

```
SCREEN: <name, e.g. Waveform practice screen — Tap mode, loop captured>
FRAME: iPhone, portrait, dark (#0F0F0F)
CONTEXT: <paste §1–§3 of this doc, or link it>

GOAL: <one sentence on what this screen is for>

CONTENT / ELEMENTS:
- <list every element top→bottom, with the data it shows>

STATES TO COVER:
- default / loading / empty / error / active(playing)
- edge cases: <long titles, no BPM, 0 vs many loops, etc.>

INTERACTIONS:
- <taps, holds with timings, drags, what each produces>

CONSTRAINTS:
- Use tokens from §3 by name; flag any new token needed.
- Native iOS components; SF Symbols; Dynamic Type; 44pt targets; VoiceOver.
- Motion feels musical; include a Reduce Motion fallback.

DELIVERABLE: SwiftUI code using the named tokens  (preferred)
             OR annotated mockup + spec with token refs + measurements

NON-GOALS: <what NOT to design here, to keep scope tight>
```

---

## 8. Definition of done (check before accepting a design)

- [ ] Honours the ethos — musical, unhurried, intentional.
- [ ] Dark-first and legible at `#0F0F0F`; contrast checked.
- [ ] Colour is functional and uses the §3 semantics (green/amber/blue/purple/red).
- [ ] Monospace for every time/BPM value; Dynamic Type elsewhere.
- [ ] All states designed (default/loading/empty/error/active) + edge cases.
- [ ] Native components, SF Symbols, safe areas, 44pt targets.
- [ ] VoiceOver labels and a Reduce Motion fallback specified.
- [ ] Every value maps to a token (or a named new token to add).
- [ ] Delivered as SwiftUI or an annotated, measured spec — not a bare image.
- [ ] (After build) Simulator screenshot matches the design.