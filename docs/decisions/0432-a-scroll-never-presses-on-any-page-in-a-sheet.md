# ADR 0432 — A scroll never presses a button, on any page in a sheet

- **Status:** Accepted 2026-12-30. Tomisin's yes, asked whether to fix the chord library's scrolling and check the app's other sheets for 1.7.
  The calls marked **mine** were made while building, for Tomisin to confirm or overturn. Built on `pocket-630-a-scroll-never-presses`.
- **Date:** 2026-12-30
- **Amends:** ADR 0430 — **D5**: what it did for the metronome's Groove and Chords pages is done on every page in a sheet whose buttons
  scroll, and for nine of the Chords page's own buttons that it had missed. And a list isn't free of the fault on iOS 18, as it said.
- **Relates to:** 0335 (the chord library is pages) · 0393 and 0399 (what you were sent opens to read) · 0382 (iPad sheets)
- **Schema:** none.

## Context

In a sheet, iOS presses a button as the finger that scrolled the page lifts: on iOS 18 whenever the scroll began on it, and on iOS 26 and 27
when the finger had rested there first. ADR 0430 cured the two pages where a stray press had just become something you hear, and left the
others. The one it tried had the fault, and it was a bad one: scrolling past a chord in the chord library put it in the drill and closed the
sheet. It named twelve more sheets that scroll, none of them tried. (One of the twelve, a question's answer in the app's help, holds only
words.)

What does it and what doesn't was measured first, in an app made for it with one button of each kind on a page:

| | iOS 18.5 | iOS 26.5 and 27.3 |
|---|---|---|
| A button in a sheet's page, whatever its style, and a link | pressed, at once or after a rest | pressed, after a rest |
| The same on a page pushed inside a sheet | the same | the same |
| The same in a row that scrolls sideways, when it's the page that moves | pressed, after a rest | the same |
| The same, when it's the row that moves | not pressed | not pressed |
| A `.plain` or `.borderless` button in a sheet's `Form` or `List` | pressed, after a rest | not pressed |
| A switch, a segmented picker, a stepper, anything with a tap gesture | not pressed | not pressed |
| Any of them outside a sheet, in a full-screen cover or in a pop-over | not pressed | not pressed |

A rest is 0.4 s here, and 0.2 s was enough where it was tried (0430). A menu opens under a finger held for that long wherever it is, in a
sheet or not. That's how iOS's menus work, and isn't this.

That's an iPhone. On an iPad the app fills, where a sheet stands in the middle of the screen, a scroll pressed none of them on any of the
three. An iPad gets the cure all the same, and there it has nothing to do.

## Decision

### D1 — Every page in a sheet whose buttons scroll

| Page | What iOS pressed when a scroll began on it |
|---|---|
| The chord library, its pages and its search | a chord, which went into the drill and closed the sheet |
| *Name the notes* | a note on the neck, a muted string |
| *Count the notes* | *Play*, slower and faster, another pass, *Clear* |
| *Versions* | *Name the notes*, *Play it another way*, *Watch it on the neck* |
| *Watch it on the neck* | *Play*, slower and faster |
| *Practice Settings*, and the metronome's ramp | which phase is open, the size of a step |
| *Tune settings* | the instrument, the tuning, how it listens |
| *Quick note* | what kind of note it is |
| A puzzle's settings, the pages behind them, its guide, and choosing puzzles for an exercise | what's asked, or a sound to hear |
| The plan's page | both ways to pay, *Restore purchases*, the links |
| *Check they line up*, and a chord you were sent | *Earlier*, *Later*, *Play*, *Hear* |
| A take, and *Then and now* | *Play*, *Add note here*, *Both from the start* |
| An exercise opened from *Song details*, one you were sent among them | *Practice settings*, *Backing*, *Takes*, *Record a take*, *Edit puzzles*, *Delete exercise* (which asks first) |
| The preview of a routine's block, opened there | *Practice settings*, *Hear command tempo* |
| The metronome itself, opened by holding the song player's tempo | a beat, the meter, a part's settings |
| The metronome's Chords page: *Clear*, *Undo*, and the + for bars | what each says |

The last row is what 0430 missed. It had cured the page and most of what's on it. Six more there have the cure now and weren't tried one by
one: the −, *Join*, *Previous*, *Next*, *Done*, and the one that closes a panel.

A page too short to scroll does it too. It gives a little under the finger and springs back, and to iOS that's a scroll. The song player's
automator is the exception: its page fits its sheet and is told not to give, and iOS pressed nothing there. It has the cure for the text sizes
at which it does scroll.

### D2 — Each of iOS's looks has a twin

The cure is 0430's, in two halves. The page's scroll view has `scrollsPastItsButtons()`. Each of its buttons, before it acts, asks the page
whether a finger is scrolling it or has only just let go.

`.plainInSheet` was the only style that asked. Now `.borderless`, `.bordered` and `.borderedProminent` have one too, and a look the app draws
itself is wrapped: `.inSheet(NeckSpotButtonStyle())` (`Pocket/UI/InSheetButtonStyle.swift`). A button that had no style wears
`.borderlessInSheet`, which is how iOS draws one in a scroll view. Each is iOS's own button inside, so it looks, dims, repeats, takes a long
press and answers a keyboard as it did. `InSheetButtonStyleTests` holds each to the same picture as the one it stands for, pixel for pixel.

Anywhere but a scroll view with the page's half, there's nobody to ask and nothing changes. So a button that's drawn in a sheet and
elsewhere needs no second version.

### D3 — Lint holds both halves

Neither half does anything without the other, and a button added later would look right and be wrong. So there are two rules, in
`.swiftlint.yml`:

- **`sheet_scroll_presses`**: in a file named for a sheet, an up-and-down scroll view has `scrollsPastItsButtons()`.
- **`bare_style_beside_an_in_sheet_one`**: in a file where one button has an in-sheet style, they all do.

The second found the nine on the Chords page. Neither sees a page that gets into a sheet from a file named something else, nor a button with
no style at all. Those are for the reader. For this change the reader was a script that followed every sheet in the app to each view it can
show, and it found what a list made by hand had missed: the metronome is in a sheet too, when you open it by holding the song player's tempo.

### D4 — What's left as it is

- **Forms and lists on iOS 18** (**mine**). A `.plain` or `.borderless` button in one is pressed there after a rest, and not on iOS 26 or 27.
  That's about forty-five files, for a fault that iOS has mended and that needs a finger held still on a button before a scroll. The cure
  works in a form as it is. In a list it can't: iOS 18.5 never says that a finger is scrolling one, so there's nothing for the button to ask.
  It's in `docs/backlog.md`.
- **The song player inside *Song details*** (**mine**). You get there by opening a song's details, then an exercise from them, then that
  exercise's details, then its song. Its loops and markers are rows that take a tap, which no scroll presses. What's left is folding a panel.

## Rejected

- **One new style for every button in the app.** There are 292 with `.plain` alone. Most are never in a sheet, and wrapping a link in a list or
  the label of a menu could change how it answers.
- **Setting the style once, on the page.** It would reach the buttons of the menus and the questions the page asks as well.
- **Not letting the page's buttons be touched while it scrolls.** On iOS 18 the press still comes.
- **Turning the page off while it scrolls.** On iOS 18 it then stops scrolling.
- **Calling the touch off when the scroll begins**, by switching the page's gestures off and on again. On iOS 26 the press still comes.
- **A tap gesture, or a drag of our own,** in place of the button: 0430 tried both.

## Verification

- **What iOS does** was measured in an app made for it, on simulators for 18.5, 26.5 and 27.3: each kind of button, dragged from at once and
  after 0.4 s at rest, in every setting the table in *Context* names. In a page and in a form the press comes in the same millisecond as the
  finger's lift, while the page still counts as held, so the cure isn't in a race with it.
- **The app's pages**, by a sweep that was taken out again. On each page it dragged slowly from several buttons, and the app wrote down each
  press that iOS sent. On 18.5 that was 202 drags on 35 pages and 151 presses, on 26.5 184 on 32 and 122, and on 27.3 175 on 34 and 115.
  Every press was kept out.
- **Four tests stay.** A scroll begun on a chord adds nothing (`ChordSwapUITests`), begun on the neck places nothing
  (`NameTheNotesUITests`), begun on a groove picks nothing (`MetronomeGrooveUITests`), and begun on the + for bars adds none
  (`MetronomeChordsUITests`). In the first three a tap still does. Each was seen to fail with the cure switched off, on 18.5 and on 26.5, at
  the line that says what the scroll pressed.
- **How they look:** `InSheetButtonStyleTests`, and it fails if two styles that differ are taken for the same.
- **What it costs:** on a neck of 150 buttons, nothing that could be measured. It took about 62 ms to make and 5 to 6 ms to change, with the
  cure and without.
- **Every sheet in the app was followed by a script** to the scroll views it can show and the buttons on them. What it finds without the cure
  now holds only words, or is the song player of D4.
- **Not tried:** the preview of a loop's block that has no ramp, an iPad window as narrow as an iPhone, where a sheet is an iPhone's, and a
  finger on a real device.
