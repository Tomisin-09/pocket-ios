# ADR 0373 — Name the notes repeats the note, and says when all are named

- **Status:** Accepted 2026-12-15. Drawn from the playable mockup Tomisin tried and accepted (*"I'm happy
  with the mock up, as well as the suggestions for the name the note repeats"*), and from their ask for
  *"a sign or signal when you've named all the notes you counted"*. The two calls the draft left open
  were answered the same day (*"yes to both, keep Repeat on and drop the neck line"*): Repeat stays on
  between visits (D1), and a Chords loop's line says nothing about the neck (D7). Some details are mine,
  each said where it's decided: D5's triggers beyond a name (taking the last unnamed note out, or ↷); in
  D1, that opening the sheet plays nothing and switching Repeat on stops the loop; and in D4, that ▶
  stays the loop while Repeat is on and Repeat is silent behind the instrument sheet and the lock screen.
  Built on `pocket-547-repeat-and-all-named`.
- **Date:** 2026-12-15
- **Amends:** ADR 0234 — **D3**: *only a chip tap plays* holds while Repeat is off. With Repeat on, the
  note being named plays round until it's switched off, and a move brings the next note's phrase after a
  short pause. The rest of D3 stands, placing moving on silently with Repeat off included.
- **Amends:** ADR 0254 — **D2**: a sixth door. The banner Name the notes shows the moment its last note
  is named opens Watch, behind the same gate, read over the names on the sheet, which it keeps first.
- **Relates to:** 0227 D2 (the strip: Repeat joins its top row, and at zero its *left to name* line
  becomes *✓ All N named*) · 0300 D2 (no cap on a phrase's length, which Repeat's gap follows) · 0305 D5
  (in another key nothing is kept) · 0370 (a chord's root doesn't move on, so Repeat keeps sounding the
  chord while its quality goes in) · 0070 (never grades) · 0050 and 0115 (the Haptics setting, and the
  success haptic the tuner already uses) · 0090 (sheets from the body root) · 0303 (the lock screen,
  which only the loop claims)
- **Schema:** none. Repeat's switch is an app setting beside *Hear N notes*, never stored on the piece.
- **Amended by:** ADR 0440 (2027-01-02) — D1: the green of *✓ All N named* (D5) darkens in light to `#1A622C`, and is now the green of every green word.

## Context

Naming a note means hearing it again and again. Each listen is a chip tap (0234 D3), then the hand goes
back to the neck, then back to the chip. Tomisin: *"I'm constantly having to press the note in question
over and over again."* The strip's top row has an empty space between the tempo's **+** and *Hear 4
notes*.

When the last note is named, nothing marks it: a small grey *All named* replaces *1 to name*, and the
sheet looks the same as before.

## Decision

| # | Decision |
|---|---|
| **D1** | **Repeat.** A loop-arrow toggle in the strip's top row, between the tempo and *Hear N notes*. While it's on, it plays exactly what a chip tap plays: the phrase that ends on the note being named, as many notes as *Hear N notes* says. Then it leaves a gap to play it back, then plays it again, until it's switched off. **The switch is kept between visits**, as *Hear N notes* is: an app setting, never stored on the piece. Switching it on plays at once, as a chip tap does, and stops the loop if it's playing. Opening the sheet with it on plays nothing until a chip is tapped or naming moves on. |
| **D2** | **The gap is the phrase's own length as it plays, and never under 1.4 s.** It grows with the phrase at a slower tempo. With *Up to the note* it can be long, and isn't capped (0300 D2). |
| **D3** | **Repeat follows the note being named.** Placing a note, a note's name by ear, *Muted* and *Next unnamed* all move on, and the next note's phrase starts 0.35 s later, so the finger is off the screen first. A chip tap plays at once, as now, and the cycle carries on from there. A chord's root by ear doesn't move on (0370), so Repeat keeps sounding that chord while its quality goes in. With Repeat off, nothing changes. |
| **D4** | **One sound at a time.** While the loop plays from the strip's ▶, or *Missed a note?* is listening, Repeat is silent. When they stop, it picks up on the note being named. A slice still never plays over the loop (0227 D2). While Repeat is on, the strip's ▶ is always the loop, never ■ for Repeat's phrase: the phrases come round by themselves, a ■ for each would flicker on and off, and switching Repeat off silences them. It is silent too while the instrument sheet is up, and while the app isn't in front, where no lock screen could stop it (a slice claims none, 0303). |
| **D5** | **The moment the last unnamed note goes**, whether it's named, placed, made *Muted*, taken out, or restored by ↷, and only at that moment (never on opening a piece that's already named): the success haptic, behind the Haptics setting; the caption becomes **✓ All 11 named**, green and bold; *Done* fills in; Repeat's cycle stops, though its switch stays as set and a chip tap starts it again; and a banner appears under the caption with one button. VoiceOver hears *All 11 named* once. |
| **D6** | **The banner's button.** When Watch can open on this piece (0254's door: at least one note on the neck, and its recording resolves), it's **Watch it on the neck**: it keeps the names, as *Done* does, then opens Watch on this piece. When every note was named by ear, it's **Play it through**, the strip's ▶, ringing each chip as it's heard. In another key nothing is kept (0305 D5), so it's *Play it through*, and the banner says the names aren't kept. |
| **D7** | **What it says.** On a lick, when some notes were named by ear: *All 11 named · 3 not on the neck yet*, and the banner adds that they won't light and the tab has gaps. **On a Chords loop it's just *All 10 named*, with nothing about the neck:** Chords opens on By ear, and a chord chart named by ear is a finished result there. After the banner goes, the caption keeps saying it, and *Done* stays filled, while every note is named. Never a verdict (0070): no sound, no confetti, no *well done*. It says what you did, not whether it's right. |
| **D8** | **Unnamed again.** If *Missed a note?* adds a note, or ↶ takes a name back, the caption goes back to *1 to name*, *Done* to plain, and the banner goes. The next time the last one is named, D5 happens again. |
| **D9** | **Small phones and large text.** The row stays one line where it fits. On a 375-point phone, where Repeat's 44 points leave it about 3 points short, and at the accessibility sizes, *Hear N notes* moves to a line under the controls. |

### Rejected

- **Playing the next note once after each placement, with Repeat off.** 0234 D3 took that out on
  purpose; Repeat makes it something you opt into.
- **A bigger *Hear it* button.** Still one tap per listen.
- **A countdown or a *Your turn* line in the gap.** The ring shows the phrase playing; the silence is the
  turn.
- **A sound or an animation on *All named*.** It's a fact, not a reward (0070).
- **Firing on opening a piece that's already named.** Nothing has just happened.
- **The neck clause on a Chords loop** (*· 10 not on the neck yet*). Every chord there is named by ear by
  default, so it would read as unfinished work on every progression (D7).

## What stays out

- A foot pedal or a key for Repeat: not decided here.
- Repeat anywhere else (the counting screen, Watch it on the neck).
- Any change to what a chip tap plays.

## Consequences

- **Pure, unit-tested:**
  - `NamingRepeat` (`Core/Theory`): the cycle's state, which plays, follows, rests and gives way
    (`play`, `moved(to:unnamedLeft:)`, `rest`, `giveWay`), and the gap (`playedLength`, `gap`).
    `NamingRepeatTests`.
  - `AllNamed` (`Core/Theory`): the moment (`change`, read as a change, so opening is never it), the
    strip's line (`caption`), and the banner's offer and line. `AllNamedTests`.
  - `HeardKey.namesNotKept`, the first sentence of the not-kept footer, which the banner says in another
    key. `KeyShiftTests`.
- **The sheet:**
  - `NameTheNotesSheet+Repeat.swift`: the switch and the cycle. A `.task(id:)` plays the phrase through
    the chip's own `hearSlice()`, waits on the player's `isSlicePlaying`, first to start and then to end,
    then sleeps the gap. It schedules no audio of its own. It reads the player rather than the slice's
    `then`, which never fires for a slice cut short.
  - `NameTheNotesSheet+AllNamed.swift`: the caption, Done's fill, the banner, and `keep(thenWatch:)`. A
    failed save offers *Try again* (ADR 0318), and Watch still opens after it (`FailedSave.doneThenWatch`).
    The green is a new token, `PocketColor.confirmText`. The mockup was dark, and in light the system green
    measured 2.22 : 1 on the white sheet, too faint for a caption. Light is that green's hue at 28 %
    lightness (`#1E7133`, 6.06 : 1), and dark keeps system green's `#30D158`. `BrandColorContrastTests`
    holds it to 4.5 : 1 on the sheet and on the app's cream. *Done*'s fill and the banner's button use
    the app's own recipe for a filled button: `practiceCTA` with `background` ink, 4.60 : 1 in light and
    8.79 : 1 in dark. A prominent button's own white on `practice` was 2.88 : 1 in dark.
  - `+Strip`: the row and the caption go under their neighbours through `ViewThatFits` when they don't
    fit beside them (D9).
  - The *Replace or keep* prompt moved, unchanged, from the sheet's file to `+ByEar` for the file's
    length.
- **The host:** `EarTrainingView` passes `onWatch`, which sets a flag; the naming sheet's `onDismiss`
  opens Watch, one sheet at a time, from the body root.
- **The setting:** `AppSettings.Key.namingRepeat`, off by default (`namingRepeatDefault`), cleared at
  launch under `-uiTesting` so a test that turns it on leaves the next one quiet.
- **UI tests** (`NameTheNotesUITests`):
  - `testNamingTheLastNoteSaysSoAndOpensWatch`: five notes on the neck and one by ear give *All 6 named
    · 1 not on the neck yet* and *Watch it on the neck*; ↶ and ↷ take it back and bring it again, and
    the banner opens Watch.
  - `testRepeatTurnsOnAndStaysOnWhenTheSheetOpensAgain`: the switch is wired to the setting.
- **Docs:** the manual's Name the notes paragraphs, Watch's doors in the manual and the design brief, and
  CHANGELOG. The *name-the-notes* figure gains Repeat; it goes in the reshoot notes for the one shoot at
  the end.
- **Owed:**
  - Tomisin's phone pass: is 1.4 s right by ear, and does the 0.35 s pause feel right?
  - VoiceOver.
  - A look at the strip on a phone at the accessibility sizes.
