# ADR 0440 — The app can be read, and used, by more people

- **Status:** Accepted 2027-01-02. Tomisin asked for an accessibility audit as the last work before 1.7 (*"if this is the last thing we
  might as well do everything we can to finish on a high"*), and answered the plan's five questions on 2027-01-02. It's built in steps, one
  branch each: `docs/plans/accessibility-for-1-7.md` has them, and this record gains a decision as each lands. **D1 to D4**, the colours,
  are on `pocket-645-colours-you-can-read`, and **D5 to D7**, the text, on `pocket-646-text-that-fits` and, in the rest of the app's screens, on
  `pocket-648-rows-that-fit`. **D8 and D9**, what's touched and heard, and what comes and goes, are on `pocket-650-room-to-touch`. The calls
  marked **mine** are for Tomisin to confirm or overturn.
- **Date:** 2027-01-02
- **Amends:** ADR 0062 — a word has to reach 4.5 : 1 on everything it's written on, and not only on the page (D1), and the system's green, red
  and orange no longer draw words (D2). · ADR 0292 — **D2**: light-mode Terracotta darkens again, from `#B0391B` to `#993117`. · ADR 0311 —
  **D4**: each family's light text value, and Pink's and Cold's dark ones. · ADR 0312 — **D5**: the same for Pink. · ADR 0081 — the Metronome's plum, in both
  looks. · ADR 0187 — **D16**: the same for the crimson, in light. · ADR 0373 — **D5**: the confirm green's light value. · ADR 0023 — a marker's
  purple is the app's own value, no longer the system's. · ADR 0061 — Futura is the font until the player says otherwise, and heavier while
  Bold Text is on (D5). · ADR 0110 — the titles' font is set again when that changes, on the bars already up (D5). · ADR 0197 — Home's tiles are two
  to a row until a name has a word that half the width would break (D7). · ADR 0424 — **D2**, **D4**: an Undo message stays ten seconds for
  everyone, and waits for Switch Control as it does for VoiceOver (D9). · ADR 0019 — its message goes after ten seconds, not four (D9). · ADR 0232 —
  **D17**: so does the song map's, which had six (D9) · ADR 0414 — **D6**: the required job's limit is 60 minutes (*Consequences*).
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
- **Nothing is iOS's blue**, which is 3.2 : 1 on the cream. Before iOS 26 a bar's buttons were, and they're in its title's colour now, as iOS 26
  has them. So were eight buttons and links in Settings, *Prepare a copy* and *Privacy Policy* among them, and two in a loop's sheet: they're
  terracotta.
- **With Smart Invert on, a photo, the app icons, and Red Moon's moon and name keep their own colours**, which read on dark as they do on cream.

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
  one to a row by themselves, and *Start today's session* lets go of its sparkles before it breaks a word.
- **A row's value goes under its title** at the accessibility text sizes, where the two don't fit side by side, and isn't cut. A hub's symbol is written into
  the title's line there, as iOS's own Settings has it, so a long name has the whole row.
- **A chip wider than its row wraps** in the row's width. It ran off the screen.
- **A setting's name in a switch's row asks for one line**, as a `Text` does (`LikesOneLine`). iOS 26 makes the row as tall as its name would like to
  be, and a measured one would like a line for each word: *Feel the song as you drag* had four empty lines under it.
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
- **The days behind *Jump to…* stop growing at twice their usual size**, where a seventh of a small iPhone still holds two figures, and the ring round a
  day grows with them as far as its column allows. At 312% every day from the 10th on was *…*. The sheet scrolls: a month of six weeks was cut at the
  bottom of an iPhone SE at the ordinary size too.
- **A sheet's title goes on two lines** where its two buttons leave too little room for one, `sheetTitle(_:)`. iOS cuts it: *Send this rout…* on an iPhone
  SE at the ordinary size, *Contact su…* at 235%, where iOS 26's buttons grow and a bar's title doesn't. So does the name of an exercise, a loop or a
  take at the top of its own page: *Strumming — Down-Up E…*.
- **A line held to one or two at the ordinary sizes has more in large text** (`lineLimitUntilLarge(_:then:)`), or none at all. Every limit and every
  fixed size in the app was read for it, 238 of them. What was still cut and isn't now: *Undo*'s message, which is a card there rather than a pill,
  a routine's list beside a run, a block's tempos once it's done, a session that isn't saved, a drill's chords, and the Metronome's time and feel.
  The song player's own wait for its layout.
- **A word wider than the whole line has a hyphen**, and only then. iOS writes one in its own font and in no other: in Futura a word was broken
  wherever the line ended, *My progression / s* at 312%. `WordBreaks` asks iOS for its own places (`CFStringGetHyphenationLocationBeforeIndex`) and
  writes them in as soft hyphens, in words of nine letters or more, once `WholeWords` finds that the longest word won't fit by itself. Written in
  any sooner, they'd break a word that fits whole on the next line.
- **A symbol in a circle or a tile stops growing with it**, at the largest of the ordinary text sizes. It says nothing the words beside it don't, and it
  was drawn over its edge and onto them.
- **Lint's `fixed_size_words`** fails on a word whose size is a bare number, which stays small however large the text is set. Six are let
  through, each with its reason: letters in a neck's picture or a technique's sign, a picture made to share, and a score larger than any text size.
- **The Practice hub's shelves stand in a column** on a phone at the accessibility text sizes, one card under the other, and the Journal's month and day
  scroll away with their entries there, and the Library's letters with their songs, where they used to be drawn over them (**mine**, both).

### D8 — Room for a finger, and a name for everything that's tapped

- **What's tapped is at least 44 points by 44**, Apple's own least, or as wide as the space to the button beside it. It's the place that's touched which
  grows, `roomToTouch()`: what's drawn is the size it was and nothing moves. An ⓘ beside a setting was 16 points across, and an arrow or a close 32.
  iOS's audit then found six that are thin and not small: *Loop controls*, *Set the 1*, the headings of *Loops* and *Markers*, a day in the Journal,
  and the name of what an entry is about.
- **A button that's only words has the same room**, and a line under it while iOS's Button Shapes is on, `wordsToTap()`. *Undo* was 16 points tall,
  and it's the one button that has to be hit before it goes. iOS draws a shape round a button in a style of its own, and nothing for a plain one.
- **A loop's eight colours share their row**, and take two rows of four where a colour would be narrower than a finger, on a phone with its display
  zoomed. The eighth was cut at the card's edge on a 375-point iPhone. Each says its colour's name.
- **A rating is one control**, *Mastery, 3 of 5*, which a swipe up or down changes. It was five dots, each *Set mastery to 1* or *to 2* and no more,
  which didn't say they could be pressed or which was set.
- **A row says its own name, and that it's a button.** Every block in a routine's editor was *Repeat, ×1*, and a snag was a bare *0:08* whose line
  and actions were on something VoiceOver never stops at.
- **VoiceOver's two-finger double tap does what the large button would**, `magicTapPlays()`, on the six screens that play: the song, a take, the
  metronome, an exercise, a loop and *Play along*. It's heard from anywhere on them but the bar at the top, so it goes on outside the buttons at the
  foot and an iPad's side pane. iOS's own answer, with none given, is to start whatever played last in any app.
- **Voice Control takes the words that are written.** *All 11*, *Write a note*, *Practice now* and *Play along* are spoken by longer names, and both work.
- **A symbol's name can be seen as well as heard.** In large text a symbol's circle doesn't grow with it (D7), so holding one shows it large in the
  middle of the screen with its name, as iOS's own bars do, `symbolButton`. Not where holding does something else: a skip, a loop's row.
- **A place in a song or a take is a time**, *1 minute, 5 seconds of 3 minutes, 20 seconds*, and a swipe up or down moves it by five seconds
  (**mine**). It was a percentage, and a swipe moved it by a twentieth: twelve seconds of a four-minute song.
- **A take is trimmed without a drag.** Each end is a control of its own: half a second at a time, or *Move to the playhead*.
- **A journal entry is four things to VoiceOver**, where it was six: its kind and time are one, and so are its rating and tempo.
- **A stepper says what it steps**, *Starts on fret, 5*. Seven in the editors were an arrow, a number and an arrow.
- **A switch keeps one name.** *Grid* was *Hide gridlines* while it was on, and a speed was *zero point five zero*: it's *Half speed*, and says when it's
  the one chosen.
- **An arrow or a sign is said as a word**, *90 to 120 BPM* for *90 → 120 BPM*, and *about 6 minutes* for *~6 min* (`SpokenWords`).
- **A picture that only decorates isn't read out.** The one over an empty page was read by its symbol's own name, *book.closed*.
- **The large words at the top of a page are a heading**, which VoiceOver can go to from anywhere on it.
- **VoiceOver stays inside *This song's audio is missing*** while that covers the player. It could reach the controls under it, which do nothing there.
- **A hint says what happens, not how to press.** iOS adds the gesture itself, and with Switch Control or Voice Control there isn't one.
- **The song's name opens its details**, as holding it does. VoiceOver called it a button, and pressing it did nothing.
- ***Take saved*, and *Saved* on a song's notes, are read out.** They're on the screen for two or three seconds.
- **iOS checks eight screens itself**, in the interface tests on `main` (`AccessibilityAuditUITests`): anything to touch that's too small, and anything
  with no name or the wrong one.

### D9 — What goes by itself, and what moves

- **An Undo message stays ten seconds, for everyone** (**mine**), where it had four, or six on the song's map. The app can't tell that somebody is using
  Voice Control or a keyboard, or reads slowly, so it can't wait for them alone. With VoiceOver or Switch Control on, which it can tell, the message
  waits until it's used, closed or covered (0424).
- **It can be sent away**, by swiping it down. And after its first four seconds it goes once anything is open over it, which is 0424 D4's rule for
  VoiceOver: what's been deleted is never still there on the next screen.
- **With Reduce Motion on, nothing slides in.** The message, the bar over a list while its rows are being picked, and rows that open under a button fade
  in instead, `.slides(from:)`.
- **A chip that's a switch has a tick while it's on**: *Follow*, *Grid*, *Bars* and *Click*. Its fill was all that said so, and in grey the two
  fills are close. The tick takes the symbol's place, so nothing beside it moves. Everything else that's chosen was looked at in grey, and is told by how
  light it is, its size, a word or a shape.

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
- **The tests that draw each screen are the unit tests' slowest.** They took GitHub's required job from 27 minutes to over 45, where it was stopped
  while passing. They no longer make a picture of each screen, which nobody looked at, and the largest draw where a layout is tightest, with all
  of it drawn when `EVERY_TEXT_SIZE` is set. The job's limit is 60 minutes, as the backstop it's meant to be.
- A test that names `Section` or `LabeledContent` has to say whose: both SwiftUI's and the app's are in reach there.
