# ADR 0343 — Leaving work that isn't saved asks first

- **Status:** Accepted. Decided with Tomisin on 2026-12-06, after ADR 0342 D2 gave the tab writer a *Leave
  without saving?* on Back: *"For the other custom fretboard screens"*, then *"let's add the warnings for areas
  where it might be generally good practice to add it"*. Which screens are in was left to the build and is
  listed here to be checked. Built on `pocket-517-leave-warnings`, stacked on `pocket-516-tab-rhythm`.
- **Date:** 2026-12-06
- **Relates to:** 0342 D2 (the tab writer's question, which this gives the rest of the app) · 0318 (a save the
  player asked for reports its failure; this is the other half, a leaving the player asked for checks first)
  · 0234 (Name the notes, whose swipe was already held while changed) · 0065 (Edit shape's edits held locally
  and committed on *Done*)
- **See also:** ADR 0387 (2026-12-24): a tapped practice reminder is a way out too, and asks this question.
- **Amended by:** ADR 0400 (2026-12-24) — **D1**: the screens that dropped typed words ask too, a routine's *Cancel* and *Name
  the notes*' snag line with them.
- **Schema:** none.

## Context

Most screens where the player makes something keep it only on *Done*, *Save*, *Create* or *Insert*: Name the
notes, Draw your own in New exercise, Edit shape, a custom chord, a progression, a quick note, a take's note.
Their Cancel, and the swipe down that closes a sheet, dropped that work without a word. Name the notes alone
held its swipe while changed, and its Cancel still closed at once. Edit shape had no Cancel at all: its swipe
was the way out, and it dropped the edit.

## Decision

| # | Decision |
|---|---|
| **D1** | **A screen that keeps work only when told asks before leaving drops it**: work the player made, notes or a shape placed, chords put in a progression, words written, or a form's fields changed. **Asks:** Name the notes; New exercise; Edit shape; Custom chord; Write a progression; Quick note; a take's note; a note at a moment in a take; a snag's line; Contact support; a reference link (not while naming a file, which is already kept: that button is *Skip*); a skill of your own; Edit song; Edit loop; a goal and a long-term goal. With the tab writer (0342 D2). **Doesn't:** screens whose content is a pick or a few settings: the chord and progression pickers, *Attach to*, *Copy to*, sections from markers, send sheets, *Build a session*, the tempo sheet, the automator, a marker's label, categories across loops. |
| **D2** | **The same question everywhere, and only when there's something to lose.** *Leave without saving?*, then what's lost: *This chord won't be kept.* for something new, *Your changes won't be kept.* for an edit, *What you've written won't be kept.* for words. Then *Leave* and *Keep editing* (on iOS 26 the dialog is a popover from the button, and a tap outside it stays). What counts is a difference from what the screen opened on, so a change undone back asks nothing, and opening and closing a screen never asks. A custom chord kept in My chords counts as kept. |
| **D3** | **The swipe that would drop it is held** while there's something to lose: a sheet won't swipe down, and a pushed screen's Back gives way to one that asks, which also turns off the swipe from the edge. With nothing to lose, both are as they were. |
| **D4** | **Edit shape gains Cancel**, beside *Done*: with its swipe held, it needs a way out that isn't keeping. |
| **D5** | **New exercise's work is what its editors make**: a drawing, a run, a scale, an arpeggio or triads, a strum pattern, chords, a strum sheet, a freeform block's words. Not the name, which follows the options (ADR 0334), and not the tempo, meter, songs or skills, which are settings. A mode switched with nothing drawn isn't work. Opened on its own template, Cancel asks; pushed from the template picker, Back asks, and *Leave* goes back to the picker. Edit shape counts a switched mode, since *Done* would keep the other mode's content. |

## Not chosen

- **A warning on every sheet with Cancel.** A pick or a setting is quicker to make again than to answer a
  question about.
- **Keep a draft instead of asking.** Every one of these screens means *Done* as the keeping; a draft nobody
  kept would need somewhere to be found again.
- **Ask on the swipe itself.** SwiftUI can hold a sheet's swipe but not ask on it, so the swipe is held and
  Cancel asks.
- **Ask in Edit shape only for Draw your own.** The other editors there are the player's work as much.

## Consequences

- `LeaveButton`, `leaveWarningBack`, `LeaveWarning` (the words) and `FormFields` (`Pocket/UI/LeaveWarning.swift`)
  are the question and the comparison, in one place. A screen holds `opened` (its fields as it appeared, or as
  it loaded, for the goal editors) and compares; a text screen compares its words with what it opened on.
  `ConfigureExerciseForm` takes `leavesByCancel` from `NewExerciseSheet` when it's opened on its own, and the
  sheet's own Cancel is the template picker's only.
- UI tests that leave a screen with work on it say *Leave* through `leave(by:in:)` (`UITestCase+Leaving`).
  `NameTheNotesUITests` checks Cancel doesn't ask with every change undone, and
  `DrawYourOwnLayoutUITests+Leaving` that a drawing holds the sheet's swipe, that Back asks and says the
  exercise won't be kept, and that *Leave* goes back to the picker.
- The manual says it once, in *Getting started*.

## As built

`pocket-517-leave-warnings`, on 88f626c. 13 UI test classes over the changed screens ran 31 tests on the iPhone
17 simulator (iOS 26.5). `ProgressionPickerUITests` failed twice, then passed once seven *Triads door*
progressions, left by `PracticeAsTriadsUITests` on earlier runs, were cleared from the simulator. They pushed
its rows off the screen. The rest passed. `FormFieldsTests` (4) pass, and three of them fail with `==` reading
only the count. The swipe check in `DrawYourOwnLayoutUITests+Leaving` first closes an empty sheet by the same
swipe: with that, it fails when the form's hold is broken, which it didn't before. Not driven: Edit shape's
new Cancel, and most of D1's text screens, whose wiring is the same two lines each.
