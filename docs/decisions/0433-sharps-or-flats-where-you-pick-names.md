# ADR 0433 — Sharps or flats, where you pick names

- **Status:** Accepted 2026-12-31. Tomisin, with a picture of a puzzle's *Notes* page: *"there should be a way to change the accidentals from
  flats or sharps without having to go into settings. Any suggestions?"* I offered three answers and they chose *Wherever you pick names*. They
  approved the plan that names the five screens (D2) and *Mix sharps and flats* (D4). The calls marked **mine** were made while building, for
  Tomisin to confirm or overturn. Built on `pocket-631-sharps-or-flats-in-place`.
- **Date:** 2026-12-31
- **Amends:** ADR 0123 — the preference can be changed on five screens as well as in Settings, and the tuner's readout takes it only while it's
  Chromatic. What it's for stands: a key names its own notes, and the preference decides only where no key does. · ADR 0379 — **D1**, **D4**:
  *Find the note*'s Notes page has *Mix sharps and flats*. · ADR 0337 — **D2**: *Guide* has a row to itself where its name is long, over *Names*.
- **Schema:** none. The puzzles' settings gain one key (`mixesNames`) and a missed *Find the note* question one (`spelling`). Without them they
  read as they did.

## Context

Red Moon names a note by its key. Where there's no key it goes by one preference, sharps or flats, and that was only in Settings ▸ Appearance.
The screens that lean on it are the ones where you're choosing names: which notes a puzzle asks, a chord's root, what a shape you've built is
called. To see D♭ there you had to leave, find Settings, and come back.

## Decision

### D1 — The same setting, not another

The switch writes the preference Settings has. Change it on one screen and it's changed on all of them, and in Settings. A setting for each
screen would mean a chord named D♭ in one place and C♯ in the next.

### D2 — On five screens

| Screen | Where on it |
|---|---|
| The *Notes* page of *Name the note* and *Find the note* | at the right of the top bar |
| The chord library (*Add a chord*) | at the right of the top bar |
| A custom chord | on the name's line, after *Display* |
| *Draw your own* | over the neck, after *Names* |
| The tuner, while it's Chromatic | beside *Tune settings* |

It isn't where it would change nothing:

- **A key names the notes:** a scale, an arpeggio, a progression, a song, and a puzzle about any of them.
- **A tuning names the strings:** the tuner while it's Guided. Open D's third string is F♯ for everyone (0123). The note it hears is named the
  same way (**mine**): with flats chosen, it used to say G♭ over a string marked F♯.

Two of the five were short of room (**mine**):

- ***Draw your own*** has *Guide* on the same row, and a guide says its key and its scale. Where *A Minor Pentatonic* leaves no room for the
  rest, *Names* and the switch go under it. The longest guides used to be drawn smaller to fit; at the usual text size each is now its full
  size.
- **A custom chord** has its name on the row, *New chord* until you give it one. That keeps to one line, and is a little smaller on a narrow
  phone. From the first text size above the usual, the controls go under the name. The page scrolls now when it's taller than the screen, as it
  is with the largest text, and on the smallest iPhone once the shape has names to offer.

The tab writer's neck follows the preference too. It wasn't one of the five, so it doesn't have the switch. It could.

### D3 — One control, and a tap anywhere on it (**mine**)

♯ and ♭ sit side by side in a pill with the one in use lit, in the colour of the part of the app you're in. It's one switch, not two buttons: a
tap anywhere on it changes to the other, so there's no aiming at half of something 66 points wide. VoiceOver reads *Sharps or flats, Sharps*, and
the names on screen change as you tap.

### D4 — *Find the note* can ask by both names

*Mix sharps and flats* is on *Find the note*'s Notes page, off until it's turned on. With it on, a note that has two names is asked by one and
then the other: C♯ one time and D♭ the next. The answer says the other name too, *C♯ and D♭ are the same note.*

- It shows only where there are names to mix: **All twelve**, or **Only sharps and flats**. In a key, the key names the note.
- **Each new note goes to whichever sign has come up less**, so ten questions are never ten sharps.
- **C♯ and D♭ are two questions while they're mixed** (**mine**). Finding one doesn't say you'd have found the other, so a missed D♭ stays on the
  list when you get C♯ right. It comes back as D♭. With the names no longer mixed, it's asked the way you've chosen, and once.

*Name the note* doesn't need it: its answers show both names already.

## Rejected

- **♯ / ♭ on every screen with a note's name on it.** Most have a key, and there it would do nothing, or say a key wrongly.
- **Two buttons, one for each.** Each would be half the size, and a tap on the one already lit would do nothing.
- **In the *Display* menu of a custom chord, or in *Tune settings*.** That's still going somewhere else to change it.

## Consequences

- A name you've typed or saved isn't changed, as before (0123): a chord saved as C♯5 stays C♯5.
- `AccidentalSwitch` is the control, and `AccidentalToolbarItem` puts it in a top bar. A new screen whose names have no key can take either.

## Verification

- **The switch on each of the five screens**, driven (`AccidentalSwitchUITests`): it's in reach, and a tap changes the names on the screen, except
  on the tuner, which has none to show until something's played. What the chord library was left on, a custom chord opens on. A Guided tuner has
  no switch. *Mix sharps and flats* is on *Find the note*'s page and never on *Name the note*'s. The custom chord and *Draw your own* were driven
  again on the smallest iPhone, at the usual text size and at two larger ones.
- **A custom chord's board still scrolls under a finger**, now that its page scrolls too, and a scroll that begins on a fret places nothing
  (`ChordSwapUITests`).
- **All of these on iOS 18.5 as well as 26.5.**
- **The names themselves:** `QuizMixedNamesTests` and `NoteSpellingTests` go through every choice of notes, frets and strings that has names to
  mix, on a guitar and a bass. `InstrumentTuningTests` holds what a Guided tuner calls a note to what it calls its strings.
- **Fourteen faults were put in one at a time** and each failed its own check: the switch taken off each screen, shown where it shouldn't be, the
  names not taking turns, a long guide squeezed beside *Names*, and the rest. One check couldn't have failed, the switch's absence from a Guided
  tuner, since it looked for a button and the switch is a switch. It does now.
- **Not tried:** a real device, and the tuner with a note played to it. What it would say was tested, not seen.
