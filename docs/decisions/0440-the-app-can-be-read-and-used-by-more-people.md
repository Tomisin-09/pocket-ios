# ADR 0440 — The app can be read, and used, by more people

- **Status:** Accepted 2027-01-02. Tomisin asked for an accessibility audit as the last work before 1.7 (*"if this is the last thing we
  might as well do everything we can to finish on a high"*), and answered the plan's five questions on 2027-01-02. It's built in steps, one
  branch each: `docs/plans/accessibility-for-1-7.md` has them, and this record gains a decision as each lands. **D1 to D4**, the colours,
  are on `pocket-645-colours-you-can-read`, and **D5 to D7**, the text, on `pocket-646-text-that-fits` and, in the rest of the app's screens, on
  `pocket-648-rows-that-fit`. The calls marked **mine** are for Tomisin to confirm or overturn.
- **Date:** 2027-01-02
- **Amends:** ADR 0062 — a word has to reach 4.5 : 1 on everything it's written on, and not only on the page (D1), and the system's green, red
  and orange no longer draw words (D2). · ADR 0292 — **D2**: light-mode Terracotta darkens again, from `#B0391B` to `#993117`. · ADR 0311 —
  **D4**: each family's light text value, and Pink's and Cold's dark ones. · ADR 0312 — **D5**: the same for Pink. · ADR 0081 — the Metronome's plum, in both
  looks. · ADR 0187 — **D16**: the same for the crimson, in light. · ADR 0373 — **D5**: the confirm green's light value. · ADR 0023 — a marker's
  purple is the app's own value, no longer the system's. · ADR 0061 — Futura is the font until the player says otherwise, and heavier while
  Bold Text is on (D5). · ADR 0110 — the titles' font is set again when that changes, on the bars already up (D5). · ADR 0197 — Home's tiles are two
  to a row until a name has a word that half the width would break (D7).
- **Relates to:** 0213 (the accessibility walk, and what it left) · 0308 D7 (the chords' colours, which stand) · 0197 D9 (the washes, which stand)
- **Schema:** none.

## Context

The app was built mostly in dark mode, where the system's green, red and orange are bright on black and read well. In light mode the same
green is 1.76 : 1 on the cream, and it was drawing words: *Undo*, *Done*, *Save as loop*, *Set the 1*, *Clear filter*, and sixty more. The
spaces' own colours had been checked, but only on the page. On a chip, on a tint of themselves or on their own card they fell to between 2.8
and 4.1 : 1, and that's where most of them are.

WCAG asks 4.5 : 1 of a word, and 3 : 1 of a symbol, or of a line that has to be seen.

## Decision

### D1 — A word reads on everything it's written on

- Each colour used for words reaches **4.5 : 1** on the page, a chip, its own tint, its space's card, and a list's row and ground, in a sheet
  and out of one, in light and dark, and in all eight themes. A symbol in a space's circle reaches 3 : 1.
- **Light mode gets darker words.** Each keeps its hue and takes the smallest change that gets there:

| Family | Was | Is |
|---|---|---|
| Terracotta (Blood) | `#B0391B` | `#993117` |
| Teal (Blue) | `#2B6982` | `#24586E` |
| Jade | `#006F5F` | `#006052` |
| Corn | `#63660B` | `#545A09` |
| Silver | `#5D6269` | `#52575D` |
| Pink | `#9B3F85` | `#873774` |
| Harvest | `#8E5400` | `#7E4801` |
| Cold | `#2762AA` | `#225695` |
| Plum | `#603B9B` | `#523285` |
| Gold | `#9A7521` | `#6F510B` |
| Crimson | `#A33052` | `#972D4C` |

- **Dark mode's purple gets lighter:** Plum, `#9272CA` to `#A085D6`, for a sheet's rows. The others pass already.
- **No two colours on Home sit together**, 0311 D10's rule: 10 apart or more, as it measures. Darker words are nearer each other, and a lighter
  purple is nearer the pink and the blue, so six values are a hair off the smallest change. In dark that moves Pink (`#D37EBC` to `#D97DB9`)
  and Cold (`#659DE3` to `#60A2E6`), by about one on that scale, which nobody can see. The nearest pairs are now the Metronome's with the
  Toolkit and with Cold Moon's Practice, and Silver Moon's Practice with the Journal, each 10.1. Harvest Moon's Toolkit is still 8.6 from its
  orange, the one pair 0312 D5 accepts.
- Pages, cards, circles and filled buttons keep their colours.
- **The grey itself is a step stronger**, for the Metronome's card in light (`#494644` to `#464341`) and for a badge on a sheet's row in dark
  (`#9B9B9B` to `#AAAAAA`).
- Words drawn see-through to be quieter are now the ordinary grey: the days of the month without practice, a neck's fret numbers, an *off*
  phase, *Hold to place*, and a dozen more. There's no room for a third grey that can be read. What used the fade to say something says it
  another way: the answer you got wrong in a puzzle loses its colour and has a line through it, a note a shape leaves out is an outline, and
  a reminder that can't be delivered loses its colour.
- **Words go on a card's colour, never on a circle's**, which is made for a symbol and in dark mode is too light for most words: *Save
  changes*, a block's *×3*, *Take saved*, a puzzle's chosen chips.
- **A chip is drawn on the page's colour, wherever it stands.** Its tint was see-through, so in dark mode a chip in a sheet took the lighter
  grey of the row behind it.
- **A date in the Practice log's month** is dark or light, whichever reads better on its square, worked out for the theme and the look.

### D2 — Colours for filling, and colours for words

`active`, `confirm`, `danger` and `marker` are for fills: a wash, a playhead, a swipe's button. As words and symbols each has a twin,
`activeText`, `confirmText`, `dangerText` and `markerText`, darker in light mode and as bright as before in dark. So have four of the Journal's
kinds, which were the system's blue, orange, pink and purple.

- **The twin is also the fill under words in the page's colour**: the tempo sheet's selected pill, the **A** and **B** handles, the **+** on
  Home. Those were cream on bright green.
- **A delete button on a page** takes `deleteWords()` on its label. The role draws system red, and wins over a colour put on the button. Menus,
  alerts and swipes keep the system's.
- **White words on a colour become the page's colour**, as on every other filled control. White on dark mode's terracotta was 2.9 : 1, and
  iOS's filled button writes in white unless it's told not to: eleven did, *Add 4 chords* and My chords' *Hear* among them. They take `.filled`,
  which is iOS's button with the app's words.
- **The A and B handles have a rim of the page's colour**, as a loop's edges do: a green that reads as a word is as dark as the waveform's bars.
- **A loop's play button is as strong on every row.** It was faint unless its loop was the one playing, at 2 : 1 in light. The bar at the
  row's left says which that is, as it did.
- Lint's `fill_colour_as_words` fails on a fill's colour in `foregroundStyle`, and on the system's own hues and `.secondary` there.
  `white_words_on_a_fill` fails on iOS's filled button.

### D3 — What stays faint

The notes at rest on a neck, the played part of a waveform, its bar lines and a neck's wires are quiet on purpose (**mine**): what matters in
each is what stands out from them. They firm up with D4.

### D4 — Increase Contrast

With the setting on in iOS, which the app ignored until now, words go to **7 : 1** on the page, outlines and the lines of a neck or a tab to 3 : 1
or more, and the played bars and the bar lines are drawn stronger. It's the same colour a shade further on, and it changes what's on screen at once.
The tuner's disc stays as bright as it was: iOS darkens its own green and orange with this on, and the letter on them is black.

### D5 — Bold Text, and a plainer font

- **The app follows iOS's Bold Text.** iOS thickens its own font and no other, so to Futura it did nothing. With it on, every word is
  Futura-Bold, about 18% wider, and a heading is no heavier than the words under it: Futura has nothing above Bold.
- ***Plain font*** in Settings, under Appearance, draws every word in Apple's own font, at the sizes Futura has. Futura's round letters are alike
  (*a* and *o*, *I*, *l* and *1*), and some readers find them hard to tell apart. Off until it's turned on. Headings are semibold, and with Bold Text
  on everything is one step heavier.
- It's one switch for the app, the widgets and the share sheet. A tab's PDF and the logo keep what they have.
- One object holds the choice, `TextFace`, and `Font.futura` asks it every time. SwiftUI draws again whatever asked, so a screen that's up changes
  with the switch and no caller knows of it.
- A segmented control's labels stop growing at 14 points in bold, where they go on to 17 in medium: the same width, so none is cut that wasn't.

### D6 — What iOS draws in its own grey

A form's section titles and notes, and a row's value, take the app's grey, from 3.1 to 3.5 : 1 up to 7. No style reaches only those: one set on the list
reaches the rows as well. So the app has a `Section` and a `LabeledContent` of its own, by SwiftUI's names, and every list has them without asking.
VoiceOver says a name and its value together, *Size, 1.4 MB*, as it does in iOS's own lists. A name that explains itself with an ⓘ is still its own, so
that the button can be found.

What an empty field says stays iOS's (**mine**): any darker and it reads as something already typed. It gets darker with Increase Contrast.

### D7 — No word is broken

Tomisin's rule: where a word doesn't fit, its row goes to **one column**, and a word is never shrunk to fit.

- **It's measured, not set by a text size.** `WholeWords` is a text that says how wide its longest word is, and `EvenRow` how wide its widest is for
  all of them, so a `ViewThatFits` gives way at the size where a word would break on that screen, in that font.
- **Home's map goes together**: two to a row, then one to a row with the symbol beside the name, then the name alone. This week's three numbers go
  one to a row by themselves, and *Start today's session* lets go of its symbols before it breaks a word.
- **A row's value goes under its title** at the accessibility text sizes, where the two don't fit side by side, and isn't cut. A hub's symbol is written into
  the title's line there, as iOS's own Settings has it, so a long name has the whole row.
- **A chip wider than its row wraps** in the row's width. It ran off the screen.
- **A row that opens something has its arrow after its title**, and a row's other end (a time, a button, a count) goes under the first once both
  don't fit. A name or a note has the whole width at the accessibility text sizes, and as many lines as it takes: a column offers its first
  text half of its height, and SwiftUI cuts one that's given too little, so each asks for all of its own.
- **What a menu in a form chose is under the menu's name** there (`MenuRow`). iOS keeps the two to one line and cuts the choice, *N…t* for *Not
  set*.
- **Equal tiles** (a log's totals, a shape's choices, the band) go from four across to two to one, by the widest word in them. A tile for a kind of
  exercise is as wide as its name at every size: *Chords & Strum* had 90 points of the 108 it needs, and was cut at the ordinary one. The chord
  picker has as few shapes to a row as their words need, and a shape alone on its row has its words beside it.
- **The fret a chord's box starts at** is as large there as the room beside the box, and ends where the strings begin.
- **How long a built session will take has a line of its own**, at every size (**mine**). iOS's segmented control gives each choice a third of the
  row, and *Focused · ~26m* was cut before its number.
- **A word wider than the whole line has a hyphen**, and only then. iOS writes one in its own font and in no other: in Futura a word was broken
  wherever the line ended, *My progression / s* at 312%. `WordBreaks` asks iOS for its own places (`CFStringGetHyphenationLocationBeforeIndex`) and
  writes them in as soft hyphens, in words of nine letters or more, once `WholeWords` finds that the longest word won't fit by itself. Written in
  any sooner, they'd break a word that fits whole on the next line.
- **A symbol in a circle or a tile stops growing with it**, at the largest of the ordinary text sizes. It says nothing the words beside it don't, and it
  was drawn over its edge and onto them.
- **The Practice hub's shelves stand in a column** on a phone at the accessibility text sizes, one card under the other, and the Journal's month and day
  scroll away with their entries there, and the Library's letters with their songs, where they used to be drawn over them (**mine**, both).

## Rejected

- **Changing the page or the cards instead.** One change would have reached every word, and every picture and every screen with it.
- **Darkening the system's green everywhere.** A wash or a playhead in the darker green looks switched off.
- **An in-app switch for contrast.** iOS has one, and it's where somebody who needs it has already turned it on. The same goes for an in-app Bold
  Text. iOS has no switch for an app's font, which is why *Plain font* is here.
- **A font made for dyslexia.** The studies don't find that one is read faster or better than a plain one, and it would be a third font to fit
  every screen to.
- **Making each word smaller until it fits**, which ninety-odd places already do. It takes back the size somebody asked for.

## Consequences

- Any new colour for words goes in `ReadableColourTests`, which asks each for 4.5 : 1 in thirty-two looks.
- In light mode the brand's terracotta is a little further from the logo's `#C24A2C`, which the design brief already keeps apart.
- The printed tab keeps `#B0391B` (0311 D2): it's a fixed value on white paper, 6.09 : 1.
- **A font has to be asked for where it's drawn.** One kept in a `static let` stays as it was when the setting changes, and so does one drawn in a
  `Canvas` until something else redraws it.
- A test that names `Section` or `LabeledContent` has to say whose: both SwiftUI's and the app's are in reach there.
