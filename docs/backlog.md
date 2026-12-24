# Backlog

Deferred work that's intentionally parked — known, but not scheduled. Each item
notes enough context to pick it up cold. Promote to a branch (and an ADR if it
closes off an alternative) when it's time to act.

## The player's screen re-lays out thousands of times when the device is slow (found 2026-12-20, on main)

Opening a song while the simulator is starved of CPU can make UIKit log *Observation tracking feedback loop detected! …
Object receiving repeated [layout] invalidations: NavigationStackHostingController<AnyView> HostingView (402 × 874)*,
thousands of times over some seconds, then stop on its own. **It's on main** (`8e1ee0fe`).

**What a line means** (read from the iOS 26.5 simulator's UIKitCore on 2026-12-24; Apple doesn't document it): one view was
laid out again more than 40 times **within a single frame**, because something it was watching kept changing. In the run
that was timed each of those layouts took under 0.2 ms, so none of our screens' bodies ran in them. This entry used to
suspect a model property written once a frame, which can't do that, and reading the player's code found none that is.

**Where it's been seen:** only on the **iOS 27.3** simulator, which the first version of this entry didn't say. On 12-20
nine loaded runs of `StarterTrackUITests.testTheStarterTrackArrivesSignposted`, three each on main and on pocket-562 with
and without its window-size reader, logged it over 5,000 times in six (up to 11,419), and one run in ten did without the
load. On 12-24 iOS 26.5 never did, in two runs under four burners. Nor did the one run on 27.3 that finished, but UIKit was
asked to name what changed while the song opened, and 14 of its 20 lines named `ScrollPocketCollectorModel`: UIKit's own
state for the edge a list fades under a bar. Nothing of ours was named.

**What it cost:** an app that busy takes a tap late. The Binta test folded Loops, then tapped Markers while Markers was
still sliding up, and the tap opened Snags (the run's video shows it). The test now waits for the header to stop moving
(`UITestCase.settled`), but a player on a slow or hot phone would feel the same delay.

**It isn't the audio engines** the Library made for every row. ADR 0388 ended those, and an engine takes about a hundred
times as long as one of these layouts.

**What to try first:** the song player hides its navigation bar and has a list under it, which is what that UIKit state is
about. Turn the list's edge effect off (`scrollEdgeEffectHidden(true)`, iOS 26 and later, gated as `HomeView+Places.swift`
does) and count **how many of three loaded runs loop**, with it and without, on the same night. Keep it only if fewer do.

**To measure:** on the iOS 27.3 simulator, with nothing else running on the Mac,
`xcrun simctl spawn <sim> defaults write click.decooperations.pocket UIObservationTrackingLoggingEnabled -bool YES`, then
that test with eight `yes > /dev/null` burners going, then `xcrun simctl spawn <sim> log show --predicate 'process ==
"Pocket" AND subsystem == "com.apple.UIKit" AND category == "ObservationTracking"'`. On a Mac short of memory eight burners
stop the app launching at all: four are enough to slow it. Then Instruments on the phone, before calling it a device problem.

## The metronome's screens still make their engine early (found 2026-12-24, on main)

ADR 0388 stopped the song player and eleven loop and song screens making an audio engine every time SwiftUI made their
view. Five more do it with a `StandaloneMetronomeEngine`: `ExerciseRunView`, `FreeformRunView`, two previews in
`RoutineBlockPreview.swift`, and `MetronomeView`. They're in no list, so it's one or two at a time and not one a row, but an
iPad's sidebar makes a Metronome again each time Home redraws while it's open. The first four are one word each (`@State` to
`@MadeOnce`); `MetronomeView` sets its tempo in `init`, which has to move inside what it makes. `EnginesMadeOnOpeningTests`
lists its screens by name, so add them there, and a new screen isn't caught until it's added.

## Links: switch on (2026-12-24, ADR 0392)

Sending a practice as a link is built and on in Debug builds only (`PracticeLinkSending.isOn`). What comes first, in order:

1. **Two real phones.** Send a long link (one near 1,800 characters) through Messages, WhatsApp, Mail and whatever players
   use. Is the whole address still one link, and does it arrive ending in the same eight characters? Nothing on a Mac can say.
2. **Say yes to the long link**, and to keeping the routine's own id in it (D3), which can't be added to links already sent.
3. **The website**, in one PR into `site`: the pages `/r`, `/e`, `/s`, `/c`, `/p` and `/t` (a routine, an exercise, a song, a
   chord, a progression and a tab), `practice-link-1.txt` byte for byte, the association
   file at `/.well-known/apple-app-site-association` with no redirect, and the privacy words. No canonical address and nothing
   from anyone else on those pages: some apps swap a link for the canonical one, and any script there could read the practice.
4. **Apple's portal:** tick Associated Domains on `click.decooperations.pocket`, then remake the App Store profile.
5. **The entitlement** in `project.yml`, `applinks:www.redmoonpracticestudio.co.uk`. **Not before 4**: `run-device.sh` signs
   automatically and would change the portal by itself, a release build would stop signing, and CI would show neither.
6. Try it on a phone: Red Moon shut, open, and with a sheet up. Then turn it on in Release, with the manual, both privacy texts
   and an amendment to 0392.

**One thing on the site doesn't wait for links.** Sending a chord, a progression or a tab as a file goes out with the first
release that has ADR 0394, and its privacy page (`app/privacy/` on `site`) must say by then that the three can be sent and
carry your artist name, as `docs/privacy-policy.md` does.

`practice-link-1.txt` was remade with a chord, a progression and a tab in it (ADR 0394). Anything else a link should carry goes in **before**
the first release that sends any. After it, never.

## What tempo should an exercise you're sent start at? (logged 2026-12-24, ADR 0393)

**One line, and it needs Tomisin's yes.** An exercise is made with a tempo you've measured and a warm-up about 15% below it.
Sending leaves the measured tempo out (ADR 0188 D5), and the phone that gets it takes the warm-up for the tempo. So every
exercise arrives one warm-up slower: *Pop Changes* is 70 → 77 BPM on the sender's phone and 59 → 65 on the other. The new
preview prints what lands, so nothing is untrue, but a teacher's *77* is a student's *65*.

The change: in `SharedPracticeBuilder.shareable(_ exercise:)`, send `record.currentTempo = exercise.command`, the tempo to
practise it at, as a starting point. It amends 0188 D5 and 0209 D2, moves three test values, and can't reach files already sent.
The tempo a teacher chose is part of the drill, and the tempo they can play isn't. Today they are one number.

## An exercise sent on its own still needs the plan to open (logged 2026-12-24, ADR 0393)

A routine somebody sends can be read and kept without the plan. An exercise on its own can't: its preview is still behind the
wall. The same rule would free it. It needs a marker of its own (`Exercise.receivedFrom`, with its archive, restore and
sending lines), the look-only page in front of `ExerciseRunScreen`'s wall, and its row under **Sent to you**. Most of the
rest is built.

## Four places still drop what you've typed when you close them yourself (found 2026-12-24, on main)

Found checking what a tapped reminder would lose (ADR 0387, which now asks about all four). Their own way out doesn't
ask, and ADR 0343 D1 doesn't list them on either side:

- **Exercise details:** a new name or description is kept on *Done*. Swiping the sheet down drops it. Holding the
  swipe, as 0343 D3 does, would need a *Cancel* beside *Done* first, as Edit shape got (0343 D4).
- **Song details:** notes being edited go on *Done* or a swipe, unless *Update* was tapped.
- **A journal entry being edited:** Back drops the change.
- **A journal note half written,** on a unit's Journal, a jam, active listening or a routine's finish screen: closing
  the screen drops it.

To decide: whether all four ask, as the rest of the app does. Each is a line or two with what's there now.

## The keyboard's ✓ covers *Update* on a song's notes (found 2026-12-23, on main)

While you type a song's notes in *Song details*, *Cancel* and *Update* sit just above the keyboard, and the
floating ✓ (ADR 0223 D1) lies over the right half of *Update*. A tap there only puts the keyboard away, so it
takes a second one to save. Seen on the iPhone 17 at the usual text size; it has been like this since the ✓ came
in. `scrollsIntoViewWhenFocused` lifts the field clear of the keyboard, but not the row under it.
`SongNotesUITests` puts the keyboard away first. Other forms with a button beside the ✓ haven't been checked.

## What else breaks at the largest text size (logged 2026-12-14, from ADR 0367's shots)

ADR 0367's shots at the largest text size (AX5, the iPhone 17 simulator, dark) found faults older than
it. Three were fixed on its branch:
- the run editors broke words in two: their menus, their steppers, the Movement and Advanced headers,
  and the Watch and Display bar. The triads editor's Frets row did it at the standard size too, on a
  375-point phone;
- Practice Settings cut its values to *…*;
- an ⓘ's popover was cut off.

`LabeledControlRow` now puts a control under its name at the accessibility sizes, and wherever a wide
control doesn't fit beside it. A disclosure header puts its summary under its title, and an ⓘ opens a
sheet. The same shots showed five more faults, also older. Each wants a look at AX5 on the SE too:
Futura scales with Dynamic Type, so the smallest phone is the tightest case.

- **The run screen's fretboard card breaks its title mid-word** (*Fretbo/ard*, *Edit shap/e*), and the
  string letters down its side crowd together. The editors' boards crowd their string letters the same
  way.
- **The staircase's phase labels truncate** to *re… b…*.
- **The Practice Settings row sits under the floating Start training bar** on the run screen. A UI
  test's tap on the row failed until the screen was swiped up.
- **The picking-run editor's finger pattern runs its digits together.** Its numbered circles stay 26
  points while the digits grow. Bigger circles alone won't do: four of them at AX5 are wider than the
  line they share with reverse and delete, so the pattern wants to wrap or take a line of its own.
- **The editors' stepper chevrons outgrow their 30-point frames**, so the triads editor's frets read
  *‹ 3 ›to‹ 7 ›*, with no gap either side of *to*. They still work; it is the spacing that goes.
- **A tab with a time signature piles its strings up** (added 2026-12-24, from ADR 0394's shots). The numbers and the
  string letters grow and the space between two strings doesn't (`TabStaffView`). It's the same on the tab's own page, in
  its editor and in the preview of one you're sent.

ADR 0368's shots found two more, on the band sheet the metronome and an exercise share, and its
branch fixed both: Mix cut its two lines short to keep the faders' room, and the part names under the
faders and the Drone page's flats (*D♭* over two lines) broke. Mix now scrolls at the accessibility
sizes, and the names and keys shrink to fit. Seen on the iPhone 17 only; the SE is the tighter case.

ADR 0373's shots at AX5 on the SE (2026-12-15) found **the song player wider than the screen.** Its
title, the BPM, the speed chips, the Follow row and the time labels run off both edges, and a loop row
measured 544 points wide on 375, starting at x −138.5. A UI test's tap on *Play Verse riff* failed
there, so nothing reached from the player could be tested at that size. Older than 0373, and not fixed
on its branch: the player wants a pass of its own at the accessibility sizes.

**Name the notes is wider than the screen at AX5 on the SE too,** from rows older than 0373. On By ear,
the six-column note grid and the rows of chord qualities (*m sus4 sus2 dim*, *7 maj7 6 m6 add9*) are
fixed buttons far wider than 375 points. On Fret & string, the *Into it* picker (*Picked Hammer-on
Pull-off Slide*) and the Bend row beside *~ Vibrato* run off, the fret numbers break (*10* as *1* over
*0*), and *Higher / Same / Lower* cuts to *↑ H… = S…*. Widest of all is *Tab so far*: its lines
(*e|----------------|*) can't wrap, and at AX5 they are 517 points, so the column is 586 points on a
375-point screen and every row is cut at both edges. 0373's rows aren't the cause: measured in that
run, the strip's controls take 298.5 points, and the caption and the banner wrap to the width given.

ADR 0375's shots at AX5 on the SE (2026-12-15) found **the tab `PieceDrawing` draws unreadable at AX5.**
Its string names (*e B G D A E*) grow with the text and the staff's line spacing doesn't, so the six
letters pile on top of each other beside each row, and the fret numbers (*8b10*) stand taller than the
gap between two strings. The same drawing is on the *Transcribe* card, in Versions, on the map's piece
sheet and in the Journal's Pieces, so it's older than 0375 and wants a pass of its own: either the staff
grows with the text, or its names and digits stop growing past a size, as the count sheet's pad does.

ADR 0371's shots at AX5 on the SE (2026-12-16) found **the playing tempo's caption and line wrap behind
Pause and Stop.** While a run plays, the tempo sits under the board at the metronome's size (0371 D5, as
amended), and at AX5 on the SE its caption and the line each wrap to two rows. The line's second row and
the step marks (D7) then sit behind Pause and Stop until the screen is scrolled. The board and the tempo
fit, nothing moves on Pause, and the loop run screen fits whole. Tomisin accepted it after the phone pass
(*"accept the SE wrap, log it in the backlog"*), so 0371 merges with it. A later pass could cap the
caption's and the line's text size, as ADR 0363 capped the chord card's.

ADR 0378's shots at AX5 on the SE (2026-12-19) found **a word wider than its column breaks in two.**
Home's tiles do it: *Journ/al*, *Toolki/t*, and now *Quizz/es* (since renamed *Puzzles*), which took the
player's tile beside Toolkit with the same tile, so the fault is older than 0378. On the list *Which progressi/on?*
does it: at AX5, *progression?* is wider than any row on the SE, even with the row's picture gone (the
slice-3 branch drops it at the accessibility sizes). Giving the words more room can't mend this, so the
choice is the type: cap it past a size, as ADR 0363 capped the chord card's, or let a long word shrink.
One decision for the app, not each screen. Slice 3 fixed what it brought otherwise: the list's bar, the
round's counter, the rows, the pills, the interval chips, the answer card and the end screen.

**The empty Library may cut off at AX5** (seen 2026-12-21, building ADR 0383; **not checked on a real
screen**). A hosted render of `LibraryEmptyState`, 402 × 640 pt, cut *No songs yet*, its line and
*Import a song* to *No songs…*, *Import an audio…* and *Import…*. The empty state isn't in a scroll
view. That window is shorter than the screen the Library gets, so look at full height on the iPhone 17
and the SE before changing anything. *Try the demo* and its spinner fit.

## The band behind another app (logged 2026-12-13, from ADR 0362's phone passes)

With Red Moon behind another app (Photos), in Low Power Mode, the scheduler's fills were held up (the
click's part of a fill took 83 ms, the band's 62 ms, and a fill waited 76 ms for the lock), and a strum
came in 20 ms late on the 100 ms the look-ahead is awake (ADR 0362, Not decided here). Tomisin, the
same day: a follow-up, after the guitar's branch.

- **The change:** look as far ahead as asleep (`MetronomeScheduler.asleepWait`, 768 ms at 44.1 kHz)
  whenever the app isn't the active one, and keep it 3 s after it is again, as `LookAheadSlice` does
  after waking. Nobody can change the band from another app, so it costs nothing there.
- **It may also catch the moment the phone falls asleep**, 0358 D7's one late strike (36 to 84 ms on
  the passes): if iOS says the app has left the front before the audio takes 85 ms slices, the
  look-ahead is long before the slice grows. Only a phone pass says.
- **To check it:** give the Debug probe's late lines each fill's own work time, so a strike placed late
  by a fill held up partway shows as one. Pass it in Low Power Mode with a busy app in front, and lock
  the phone a few times.

## Today's session, after ADR 0354 (built 2026-12-10)

ADR 0354 made Today's session one question and put the goals on one sheet. Left open, for Tomisin:

- **Review the details decided in the build** (marked so in the ADR): the review screen kept as it
  was, with no *About N min* header; the away switch's ⓘ and long caption dropped; *Reorder* moved
  to the head of the ranked list.
- **A single unsaved *focus* pick in place of today's goals.** Raised on 2026-12-09 as an
  alternative and not decided. Worth counting first how many short-term goals the phone's store
  holds, and how many sessions are saved against left temporary.
- **Owed:** a device pass, and the manual's figures: `sessions/planner`, `sessions/goals`,
  `sessions/goal-editor`, `sessions/review`, `reference/practice-hub`, `reference/long-term-goals`,
  and `getting-started/goals-card` (its subtitle now names *Today's session ▸ Edit goals*).

## From the 12-05 phone notes (decided 2026-12-05)

Tomisin's notes after using ADR 0336–0338, with a pivot exercise (*2b 3+2+1*) whose last bar is
♩ ♪♪ ♪♪ ♩ with a tie, and a screenshot of an exercise's details sheet. Mockup, five boards:
https://claude.ai/artifact/JuhSp5ahjyUyRj4Vd4z3ab. Build order, each on its own branch: rename, the
Techniques button, rhythm and ties, chords.

### Built

- **Rename an exercise.** **ADR 0339**, on `pocket-513-exercise-rename`. The name is About's first row
  on the ⓘ sheet, kept on Done; the bar says *Exercise details*, centred, Share on the left. Tomisin
  left the title's form to "whatever's easiest", which was the mockup's (board 3).
- **Techniques behind a button in Draw your own.** **ADR 0340**, on the same branch (Tomisin, 12-05:
  the rename and this go out together). *Into it*, *Bend* and *Vibrato* fold under one **Techniques**
  row that says what's on the note (*None on this note*); shut, and open in a Legato drill. The row is
  Generate's *Advanced* header rather than the mockup's filled button, so both halves of the editor
  fold alike.
- **A length per note, and ties, in Draw your own.** **ADR 0341**, slice 1, on `pocket-515-rhythm-and-ties`
  (from `pocket-513`, #501). *Length* (♩ ♪ 3 ♬) under the row with *All notes*, *Tie* beside *Rest*, the
  rhythm drawn under the chips, bar lines where the lengths add up. Stored as `FretboardDrill.lengths`
  (twelfths, a list beside the notes since a rest has a length too) and `FretNote.tied`. 0121's *Keep
  note speed / Re-measure* question for one faster note: kept as it is (Tomisin, 12-06).
- **Rhythm in Write a tab, optional per tab.** **ADR 0341 D9**, slice 2, on `pocket-516-tab-rhythm`
  (stacked on slice 1, #502). Board 5. A **Rhythm** row under the title and its sheet (**None** or a
  preset, *The first note falls on* for a pickup); with a time signature *Length*, *Rest* and *Tie* in
  place of *| Bar line*, the header's *bar 4, beat 4* and a tally, and the reading view, *The tab so far*
  and the PDF spaced by length (`PieceStaff.staff`, `TabStaffView`). Plain text stays in order. Stored as
  optional `lengths`, `ties` and `meter` on `WrittenTabPayload`. A meter change partway through a tab
  is still not in this pass.
- **The writer's techniques behind one row, and no stutter on a tap.** **ADR 0342**, on the same branch
  (Tomisin, 12-06, from slice 2's phone pass). *Techniques* under the neck and *Chords*, shut as it opens.
  A tap no longer saves: the tab is kept on *Done*, and *Back* with work unkept asks *Leave without
  saving?* (D2, revised from a save 0.6 s after the taps pause, which still lagged on the phone), so My tabs
  underneath never redraws while you write. Name the notes keeps its marks open (not decided here).
- **Leaving unsaved work asks first, app-wide.** **ADR 0343**, `pocket-517-leave-warnings`, stacked on
  pocket-516 (Tomisin, 12-06: *"add the warnings where it might be generally good practice"*). Cancel or
  Back asks *Leave without saving?* on every screen that keeps work only on Done/Save/Create, when
  something has changed; the swipe is held meanwhile. Edit shape gains Cancel. Pickers and settings
  sheets don't ask; the list is in D1, to check on the phone.

### Agreed, not built

- **Chords in Draw your own, with muted strings** (Tomisin, 12-05: "add the muted strings, probably
  doesn't cost too much"). The *Chords* switch and its caption as on Name the notes' *Fret & string*
  sheet, ✕ mutes included. Board 2. Amends ADR 0336 D1, which turned chords, mutes and lead-ins off for
  drawing (`NeckEditorParts.drawing`). The run board already lights several notes at once
  (`companions`, ADR 0313 D8), but those are made on the fly; storing a chord on a drill note is the new
  part, and what a muted string does on the run board and in Hear is owed to the ADR.

### Found while building

- **The editors' board piles its string names at AX5** (found 2026-12-20 on `pocket-560`, in ADR 0381's
  shots on the iPhone 17). Beside the walking board (`FretboardGrid`), *e B G D A E* grow with the text and
  the strings' spacing doesn't, so at the largest sizes the six letters stack into one dark column at the
  board's left edge. Older than 0381, which doesn't touch the board: the tab staff's names do the same (see
  ADR 0375's AX5 shots above), and one pass could fix both.
- **A slide into the first note, and a hammer-on from nowhere, in Draw your own** (Tomisin, 12-05,
  on the phone with #501: "even on the first note there's still a chance you can slide into it, it
  shouldn't be none right?"). **Decided 12-06, below.** Two things are tangled in that question:
  - *None on note 1* says what **is** on the note, not what's allowed: a bend or vibrato can still go
    on note 1, and the row then says so. If it reads as "nothing possible", a rewording (*Nothing on
    note 1 yet*) is a one-line change to `NeckTechniques`.
  - **The real gap:** on the first note, *Into it ▸ Slide* is greyed out (*The first note has nothing
    before it*). A drill stores a slide as "slid here from the note before", so note 1 has nothing to
    slide from; and Name the notes' slide in **from nowhere** (`LeadIn.Start.below` / `.above`, tab
    `/7`, `\7`) is one of the lead-ins ADR 0336 D1 turned off for drawing (`parts.leadIns`). Adding
    it: *Into it ▸ Slide* on any note with nothing before it, offering *From below* and *From above*;
    stored as a **new optional key** on the drill's note (an older build ignores it and plays the note
    picked), not a new `FretTechnique` case, which would fail the whole drill's decode on an older
    build; written in the row as tab writes it, and drawn on the run board as Name the notes already
    draws a lead-in. Needs an ADR amending 0336 D1.
  - **A hammer-on from nowhere** (the note sounded by the fretting hand alone, no pick) goes with it in
    legato playing. Unlike the slide it is **new to Name the notes too**: `LeadIn.direction(into:)`
    returns `nil` for a legato start from `.below` or `.above` on purpose, since a lead-in moves from
    one pitch to another and a hammer-on from nowhere has no first pitch. So it needs its own call,
    most likely a mark on the note (as `tied` will be) rather than a lead-in.
  **Decided (Tomisin, 12-06): reword the shut line, and build both**, the slide in from below or above
  and the hammer-on from nowhere. Its own branch and ADR (amending 0336 D1), after Write a tab's rhythm
  (ADR 0341 slice 2).

### Parked

- **A full-screen fretboard for the interactive neck screens** (Tomisin, 12-05: "we'd need to plan out
  how the other elements would come into it though"). Draw your own, Name the notes' *Fret & string*
  and Write a tab all put `NeckNoteEditor` in a scrolling form beside the row, the controls and the
  preview, so the neck gets the width of a phone and a few frets at a time. A full-screen mode (likely
  landscape, as the song player rotates, ADR 0042) would show more of the neck at a usable size. The
  open question is the rest of the screen: where the row of notes, ↶ ↷, Length, Rest/Tie, Chords and
  Techniques go when the neck has the screen, and how you get back. Needs a mockup before an ADR.
  Don't start before the rhythm and chords work above has landed, since both add controls the
  full-screen layout would have to hold.

## From the 12-02 phone notes (decided 2026-12-03)

Tomisin's notes from using the app, reviewed against the code on 2026-12-02 and decided on 12-03. Zoom
and the PDF fix were built straight away (ADR 0331). **The tempo note is built too, as ADR 0332:** the
warm-up follows command in proportion wherever command moves, and the reach step goes by note speed
(10% at a note a second or slower, easing to 6% by two a second). Tomisin chose that as the rule, not
a setting. **ADR 0333 followed the same day:** loops take both rules (the reach by the song's beat),
and the Done screen's card sets the warm-up and the reach beside command. The rest is below.

### Agreed, not built

- **One neck editor for Draw your own, Name the notes and Write a tab, on a redesigned neck.**
  **Decided: ADR 0336** (2026-12-04, on `pocket-506`), in three slices: Draw your own on the shared
  editor, then Bend and Vibrato, then the guitar neck. Tomisin chose: a new subdivision keeps the notes;
  Legato's automatic joins stay and a drawn one overrides; when Hear returns (ADR 0253), it plays a bent
  note where it lands (it does: ADR 0381 D2). Open: how a part-full last bar plays (built as a whole bar, to confirm); whether
  Draw your own wants the release join between two taps (left out: see 0336 D6); the Names switch's
  default and scope (built as proposed, one switch on by default, to confirm). **Slice 1 built** on
  `pocket-506` (PR #494); **slice 2 built** on `pocket-507`; **slice 3 built** on `pocket-508`. Name the
  notes and the tab writer already share `NeckNoteEditor` (ADR 0235 D3). Draw your own
  (`FretboardDrillEditor`) moves onto it and gains its row: one line that keeps the current note in the
  middle, the 3 notes before and after numbered on the neck (`NeckNeighbours`), and a + at the end, so
  the 8-bar cap (`maxBars`) goes. Techniques (Into it, Bend, Vibrato) come too. The neck becomes a
  guitar neck for all three (11-19's look, reopened), with note names as a switch. **The guide stays as
  it is: every note of the chosen scale or arpeggio across the neck, not a position box** (Tomisin,
  12-03). Mockup: https://claude.ai/artifact/XqpL8uPYqC3T1QR5jpU6ZU. Owed to the ADR: does changing the
  subdivision keep the notes or the timing; do drawn joins replace the Legato template's automatic
  ones (ADR 0251); techniques are new stored data on `FretboardDrill`, and the run screen and Hear
  have to show and play them (Hear: ADR 0381 D2). Found while reviewing: Tomisin was copying a five-bar tab of eighths
  into Draw your own as Quarters, which is about 40 notes, more than the 32 that 8 bars of quarters
  holds.
- **The chord picker as pages.** **Built: ADR 0335** (12-03, on `pocket-504`). One page per set (My
  chords, Movable, Triads, Shells, Open, Sus & 6ths, Jazz & altered; on bass My chords and Bass
  shapes), changed by swiping, by a row of named tabs or by arrows. Search shows one list grouped by
  page. Swap opens on the page of the chord it replaces; *Add* on the page last picked from (Tomisin,
  12-03); an empty page stays and says why (Tomisin, 12-03). The folded sections are gone. Owed: a
  device pass, and the ADR 0293 stutter, still its own branch. Mockup:
  https://claude.ai/artifact/8LcBH6yokHifY1iyT416bR.
- **Suggested exercise names.** **Built: ADR 0334** (12-03, on `pocket-503`). The name fills itself
  from the options (*A minor pentatonic · fret 5 · in 3rds*) and follows them until the player types
  over it; templates with nothing to read keep a required field. Still open, with its own ADR: a key
  finder from Name the notes, offering a loop's key and never applying it, since ADR 0225 keeps every
  label the player's.
- **Quizzes.** Agreed 12-03 as interval and chord-progression ear training, and parked for more
  thought and our own recorded sounds. Both are now met, and on 12-18 the fretboard joined them.
  **Decided: ADR 0378** (2026-12-18, on `pocket-554`): eight quizzes in three groups, mixed into rounds of
  10, 15 or 20; recorded guitar only; a door in Home's Learn section in place of the tile beside
  Toolkit; Name the note free and the other seven on the plan (Tomisin, 12-18); a saved quiz is an
  exercise. It amends ADR 0094 T2c, T3 and T6 and ADR 0263 D2 and D4, not ADR 0070, which is about
  playing only. Change the site's *"The app will never tell you you're wrong"* when the feature ships,
  not before. Mockup (private): https://claude.ai/artifact/SvXJcvdG8RCajEwRWPH7Vn.
  **Slice 1, the guitar player, built** on `pocket-555-quiz-guitar-player` (2026-12-18), heard on the
  phone on Settings ▸ Developer ▸ *Quiz guitar* that day and kept as it was. **Slice 2, the quiz
  engine, built** on `pocket-556-quiz-engine` and committed as `a8f0e88f` (2026-12-19): pure,
  unit-tested, nothing on screen. Slice 1 was *"simply testing"* (Tomisin, 12-18), so the two go to
  `main` in one pull request. **Slice 3** (the Learn door, the Quizzes list, rounds, and missed
  questions in the store and the backup) built on `pocket-557-quiz-learn-door` (2026-12-19), on top
  of slice 2, with its manual page. After Tomisin played it on the phone (2026-12-19) the app calls
  them **Puzzles** (the code keeps *quiz*), a wrong answer has a red ✗, a note rings 1.5 to 2.5 s, and
  the notes' tiles under Triads' and the chord-tone answers play. **Decided 2026-12-19 by ADR 0379,
  after the design canvas was approved:** Name the note's options (notes, frets and strings, with four
  presets), the way to a place from a landmark rather than counting from the nut, opt-in *Slow answers
  come back* (no clock, no score; Tomisin's speed bonus would be a score), and three more puzzles on the
  plan: Find the note, Which chord? and Numbers in a key, built on `pocket-558-new-puzzles`. Still open:
  whether the eight earlier puzzles' choices play after the answer (ADR 0378, Open). The
  full UI suite runs on the branch before it merges, and the listing's *Nobody is marking you* and the
  site's lines are owed with the release. **Slice 4, save as exercise, built** on `pocket-559-save-puzzles-as-exercise` (2026-12-19) and decided by **ADR 0380**: New puzzles, *Edit puzzles*, rounds as runs, a block that waits for its Start, away sessions, the planner's rounds and the goal fix. Open there: 12 s a question, the away outline's *listening work*, and the block Done screen's *How clean did that feel?*. **Bass, decided 2026-12-19 (ADR 0378 D12, Tomisin's pick):** a bass player sees four
  strings and hears them on the guitar's bottom four at the same fret, an octave above a bass, so no
  new sound. A real bass would need a recording of its own: Karoryfer Growlybass is listed as CC0, not
  yet checked.

### Parked

- **A click or pop when a routine starts**, just before the tune-up question. No audio code runs on
  that path. The Start button's medium haptic is the suspect. Test with System Haptics off first.
- **Combining chord and scale practice**: a chord, then 2–3 notes of its scale, then the next chord.
  It grew out of "finish on a chord after a scale shape" and needs thinking through.
- **Seeing the next note while playing an exercise** (Tomisin, 12-03; parked the same day). On the
  run screen the neck would ring the next note or two, on or off per exercise. Mocked up as the
  RunNext artboard in the neck-editor mockup. Parked because it helps at slow tempos and is not
  needed as the tempo rises, because making mistakes without it is part of learning, and because the
  app's own recorded sounds, when they arrive, will be feedback enough. Unsolved if it returns: a
  repeated note (the same string and fret twice) has nowhere to put its ring, since the ring would
  sit on the lit dot.
- **Making an exercise from a photo of a tab** (Tomisin, 12-03), if the Oracle returns. Not decided
  here. Notes in this session's review: a Claude vision model reads typeset tab, and a PDF can be sent
  as a PDF. The result would open in Draw your own for the player to check, which reverses ADR 0235
  D1's "never detected" for that path. Pictures and PDFs would leave the device, which needs ADR 0092
  and the privacy texts.

## 1.7: the metronome becomes a band, and new scales to play over it (planned 2026-11-28 to 30)

Planned with Tomisin over three sessions. Each slice gets its own ADR. **Slice 1 is built: ADR 0325**
(the click queued off the main thread; the beat row stored apart from the meter), on
`pocket-494-engine-timing-meter-storage`. **Slice 2 is built: ADR 0326** (the beat dots edit the row;
patterns, grouping, swing; *Time & feel*), on `pocket-495-beat-row`, for the metronome only. **Slice
3's first half is built: ADR 0328** (seven scales and seven arpeggios on three new box families), on
`pocket-497-scale-generator`; **its second half is built: ADR 0329** (the nine chord types as curated
grips), on `pocket-498-chord-types`; **shells, which followed it, are built: ADR 0330**, on
`pocket-499-chord-shells`. Slices 4–6 are not. **The
audition path is built: ADR 0327** (the recording session's files heard in time on the
metronome's clock, on a Debug-only screen), on `pocket-496-sample-audition`: slice 5's voice, built
early for the test batch.
Mockup (private): `https://claude.ai/artifact/NosRVuD9zQaBGYXC2FY85T`, ten artboards: the metronome
stopped and playing; the Time & feel, Drone, Groove and Chords sheets; an exercise's Backing section; a
beat-row spec; and two screens of *Write a progression*. The recording brief for the collaborator is a
Claude Doc, private until shared: `https://claude.ai/artifact/Qtq2U4NwgKw6HEq7CSJZek`.

**Where it came from.** Tomisin's list of 2026-11-28, and a web metronome they liked
(`metronome-app-eta.vercel.app`). The rule for what to take from it, which Tomisin asked to have
stated: a feature gets in if a guitarist uses it while practising a part, Red Moon doesn't already have
it under another name, and it doesn't grade (ADR 0070). Out by that rule: textures, loop effects,
probability and "human feel", polyrhythm layers, and the web app's time-feel score.

### Decided

1. **A new scale and arpeggio generator.** Diminished, half-diminished, altered, melodic minor and
   harmonic minor, as scales and as arpeggios. None of them sits inside a major scale.
   `ArpeggioRun.relativeMajorSemitones` borrows a major box, which is why ADR 0085 put off the
   diminished scales. Three parent scales hold the whole list:
   - melodic minor: altered and Locrian ♮2 among its modes; m(maj7), m7♭5, 7♯5 and 7♭5;
   - harmonic minor: Phrygian dominant among its modes; 7♭9 and dim7;
   - the symmetric diminished scales: half-whole and whole-half; dim7, 7♭9 and 7♯9.

   **Positions (decided 2026-11-30):** the same five hand positions (E, D, C, A, G) as every scale
   today, so a player can change scale without moving. Harmonic minor is the relative-major box with
   the minor's 7th one fret up; all five boxes stay within five frets. Melodic minor is the major box
   with the 3rd one fret down, and a moved note that would leave the box goes to the neighbouring
   string, which keeps four boxes within five frets; the fifth's one stray sits below the lowest root,
   where a run that starts on the root drops it. Their modes borrow the parent box from a new tonic
   (ADR 0085 S1). Diminished fills each position's four-fret window with the scale's notes (two or three
   a string, no stretch); positions 2 and 3, and 4 and 5, are the same shape three frets apart, which is
   the scale. Arpeggios keep the parent box's chord tones. The seven-note scales get three-per-string
   free; diminished stays box-only. Checked with a script over the `CAGEDShape` boxes in A.
   **Built: ADR 0328, with two corrections** found by re-running the check over all twelve keys and
   also asking whether a run skips a scale note: the diminished window is **five** frets (four left the
   semitone between strings a 4th apart uncovered, so every run skipped two or three notes), and
   melodic minor's low-E stray is **left out** of the box (in C it would sit at fret −1). Diminished 7,
   7♭9 and 7♯9 all take the diminished box; the half-diminished takes the major box (D6).
2. **Nine new chord types** from the same vocabulary: ø7, °7, m(maj7), m6, 13, 7♭9, 7♯9, 7♯5 and
   7alt. Each needs `ChordGrip` shapes (with the M7 property oracle), a `numeralSuffix`, an
   `isMinorFamily` case and a display name. An older build reads an unknown type as major
   (ADR 0218 D2), and ADR 0313's guard stops an older editor saving over it. **7alt (decided
   2026-11-30):** voiced as 7♯5♯9, R 3 ♭7 ♯9 ♯5 (in C, x-3-2-3-4-4), named "7alt" with "♯5 ♯9" shown.
   Every note is in the altered scale, and the ♯5 keeps it apart from 7♯9. The ♭9 and ♭5 versions can
   come later as their own types.
   **Built: ADR 0329.** Named as `ChordNamer` already names these notes (Tomisin, 2026-12-01): m7♭5,
   dim7 and mMaj7 rather than ø7, °7 and m(maj7), so a placed shape and its caption agree. Sixteen
   chart shapes, 7♯9 and 7alt on the A string only, in their own collapsed *Jazz & altered* section.
   Building it found three more places a type has to be taught: what counts as the chord in a
   progression (a ♯9 is a minor third's pitch), the triad it plays in Triads, and its bass shape.
   **Then shells, built: ADR 0330** (asked for by Tomisin on 2026-12-01 as "the missing piece"). Not
   new types: the maj7, 7 and m7 as root, 3rd and 7th, rooted on the low E, the A and (from Tomisin's
   chart) the D string two ways, in their own *Shells* section and kept out of the shapes a progression
   places. Playing a progression as shells, each
   nearest the last, is still to decide.
3. **The beat row.**
   - **The beat dots become the editor.** A tap cycles Accent → Beat → Ghost → Off. The dots are
     22, 16 and 9 pt filled, plus a 16 pt dashed ring; shape carries the state, not colour.
   - **A pattern fills the row** rather than being a second setting: All, 2 & 4, Downbeat, Offbeats.
     An edited row reads *Custom*.
   - **Grouping** for 5/4 and 7/8. **7/8 keeps 4+3 as its default** (today's `accentBeats: [0, 4]`;
     Tomisin, 2026-11-30), with 2+2+3, 3+2+2 and 2+3+2 offered.
   - **Swing:** Straight, Light, Medium or Hard (50 : 50 up to 67 : 33). Only with Eighths or Sixteenths.
   - **The meter sheet is renamed Time & feel.**
   - **A meter wider than the row becomes a single rolling lane.** 12/8 needs twelve 44 pt targets,
     528 pt against about 342.
4. **A drone** in a key, or in the exercise's key, voiced as Root, Root + 5th or + Octave, with a level.
   It fills the `AccompanimentStyle.drone` slot in `ExerciseAudio.swift` that ADR 0077 §5 kept. It's
   synthesised first, and a recording replaces it only if the synth sounds cheap.
5. **Drum grooves**, picked rather than edited, with the click under them set to Full, Downbeat or
   Off. Built from single recorded hits on the metronome's clock, with the patterns stored as data, so
   tempo, swing, grouping and withdrawal all reach the drums. **The drum lanes are not animated.**
   Which meters get grooves, in order:
   - 4/4: six grooves.
   - 12/8: two. A groove written on a triplet grid also serves a hard-swung 4/4.
   - 6/8: one or two.
   - 3/4: one.
   - 2/4, 5/4 and 7/8 come later and show *none yet*.

   **Built: ADR 0361** (2026-12-12), on `pocket-537-grooves`: two stand-ins, Rock and Jazz in 4/4,
   until the producer's grooves join them as more tables; any other meter shows *None in 3/4 yet*.
   **Ready for the producer's files: ADR 0390** (2026-12-24, Proposed): sixteenths, two bars, a clap, a shaker, an open
   hi-hat and a ride bell, a groove's own swing, 12/8 grooves in 4/4, and a script that turns their MIDI into tables. When
   they arrive, put them in `~/Documents/redmoon-sound-sources/grooves/`, fill in `scripts/grooves.json`, run
   `python3 -I scripts/grooves-from-midi.py ~/Documents/redmoon-sound-sources/grooves`, and listen.
   No click setting of their own (0361 D6, Tomisin): the Mix page's click fader and the beat row's
   *Downbeat* already do it, and the Groove page says so.
6. **Chord loops**: a progression from My progressions, in a key or the exercise's key, with a rhythm,
   a sound and a level. **The chord strip is the one thing animated while playing.**
   - **Rhythm:** Comp (On 1, Two-feel, Charleston or Push, 4/4 first) or Strum (the existing patterns).
   - **Sound:** guitar, or keys if they're recorded.

   **Built:** the keys in ADR 0358, merged 2026-12-12, and the guitar beside them in ADR 0362, on
   `pocket-538-guitar-chords`: the comps as down-strums and three of the app's strum patterns, in the
   app's own chord shapes, from 13 of the cut's notes. Boom-chick and Syncopated mute, built on the
   muted strum, wait for one that sounds right (0362 D7). Two chords in a bar: ADR 0372, on
   `pocket-548-playing-line-and-chords`. Not built yet: the chords in *Write a progression*, and chords
   in the Exercises' Backing section (its drone and drums are ADR 0368).
   - **In *Write a progression*:** a bar strip shows where each chord falls, and the chord-type menu
     becomes a visible grid of all 23 types. `ProgressionStep.bars` **stays in bars** (ADR 0372 D6): it
     shipped in 1.6.1, and a chord shorter than a bar is a split made on the band's strip.
7. **Where it lives.**
   - **Metronome:** a Backing card with Drone, Groove and Chords. Tapping a row opens its sheet; the
     switch turns it on. The automator folds to one line while it's Off, to make room.
   - **Exercises:** a Backing section, edited in the library and played as saved in a routine
     (ADR 0077). **Begun:** ADR 0365, on `pocket-541-subdivisions-in-exercises`, puts the section on
     the run screen with its one row, **Click**, opening *Time & feel* for the drill, subdivision and
     swing included. **Drone and Groove: ADR 0368**, on `pocket-544-exercise-backing`: the section
     becomes one row, **Backing**, opening the band sheet on its Click page beside Mix · Drone ·
     Groove, the drone following the drill's key. Chords follow in an ADR of their own (0368 D1).
   - **While a drill runs:** the exercise shows only the current chord, as *Watch it on the neck*
     does, in ADR 0308 D7's colours.
8. **Free.** Drone, grooves and chords are free; saving settings stays the Pro limit it is today.
9. **Withdrawal thins only the click and drums**; the chords and drone play on. The count-in is the
   click and drums, with the chords and drone coming in on bar 1 (confirmed by Tomisin, 2026-11-30).
   **Built:** the drone and the chords wait out the count-in in ADR 0360 D1; the drums play it, and
   thin with the click, in ADR 0361 D3 and D4.
10. **Recording a take with backing on turns the backing down.** ADR 0287's mic-only take stands.
    **Built: ADR 0360 D2**, for the drone and the chords. The drums keep their level, as the click
    does (Tomisin, 2026-12-12; ADR 0361 D5).
11. **Engineering, agreed with Tomisin:**
    - **The scheduler moves off the main thread.** Today it's a 20 ms `Timer` on the main run loop
      (`StandaloneMetronomeEngine+Driver.swift:26`). It looks only a short way ahead and never stops a
      player node to apply a change: `AVAudioPlayerNode` can't cancel one scheduled buffer, only all
      of them, which would cut off a ringing cymbal or chord. `StandaloneMetronomeEngine.swift` is at
      398 of 400 lines, so new voices go in their own files.
    - **The meter is stored apart from its accents.** `Exercise.accentBeats` only records accented or
      not; ghost and off need a new field. (Correction, found building ADR 0325: `forStored` matches on
      beats and note value only and returns the *preset's* accents, so an edited row would have been
      discarded rather than cost the meter its name. Same conclusion.) **Built: ADR 0325 D5–D8.**

12. **One stored value** (agreed 2026-11-30). The setup is one optional `Codable` value on `Exercise`,
    with every field `decodeIfPresent`: `MetronomeSetup`, built in ADR 0325 D7, which also keeps keys
    a build doesn't know when it writes.
13. **When changes land** (agreed 2026-11-30). A beat tap applies at once. A new meter, grouping, groove
    or progression waits for the next downbeat. ADR 0325 D3 adds tempo (spliced at once) and
    subdivision (the next downbeat) as readings of the same rule.
14. **A preset saves the whole band** (agreed 2026-12-09): a metronome preset keeps every band
    setting, not only the tempo and the bar, which widens ADR 0346. The screen's ADR records it.
    **Decided and built in ADR 0364** (2026-12-13, on `pocket-540-presets-save-the-band`): every part's
    switch, settings and level, the click's switch included, with the subdivision and the swing; loading
    asks before it replaces chords no preset holds; *Make exercise…* still copies the tempo and bar alone.

### Proposed, not yet agreed

- **Turn the backing down only when sound comes out of the speaker.** With headphones in, the mic
  can't hear it.
- **The metronome remembers its last setup for everyone**, free users included. Named saving stays Pro.
- **One shared pattern format**, stored as data, for grooves, comp rhythms and strums.
- **Sounds:**
  - **Decided: lossless for drums (ADR 0361 D8).** 26 hits as Apple Lossless are 0.94 MB, 0.17 MB
    more than AAC, so the drums play exactly the cut Tomisin approved. The note that led here:
  - Lossless compression for drums, because AAC adds about 50 ms of silence at the start. Check that a
    converted hit lands on the beat. **Checked (ADR 0327, 2026-11-30):** a hit converted by `afconvert`
    (2 112 priming frames recorded in the file) starts at 0.0 ms once `AVAudioFile` decodes it, on the
    simulator, and again on the iPhone the same day, so the priming is not a reason to avoid AAC for
    drums. The phone also showed the AAC copy peaking 0.4 dB above the WAV (−5.6 against −6.0), so an
    AAC drum needs a little headroom below full scale. Still to hear: whether AAC smears a hit's
    attack.
  - AAC for held sounds, trimmed: guitar notes to about 2.5 s, the drone to an 8 s loop.
  - About 68 MB as WAV becomes about 7 MB.
  - Load on demand: the drone one key at a time (about 3 MB with its fifth), keys only when chosen. A
    session with drums, guitar chords and a drone holds about 31 MB.
- **Slices**, with the recordings gating only the last two:
  1. Engine timing and meter storage. **Built: ADR 0325.**
  2. The beat row. **Built: ADR 0326**, on the metronome; an exercise's Click row moves to slice 4.
  3. The generator and chord types. **Built: ADR 0328** (the generator) **and ADR 0329** (the chord
     types), as two PRs, then shells (**ADR 0330**) as a third.
  4. A synthesised drone. **Started: ADR 0352** (2026-12-09), the synth and its schedule, heard first
     on a Debug-only screen. **Accepted 2026-12-09:** all three sounds, voicings and registers ship (D9);
     the metronome screen redesign builds on it. **Built: ADR 0353** slice 1, the drone in the metronome
     with its own page in the band sheet. **Built: ADR 0363**, the playing view (its slice 2),
     accepted 2026-12-13 on `pocket-539-playing-view`.
  5. Grooves. **Built: ADR 0361**, two stand-ins on `pocket-537-grooves`, stacked on ADR 0360's
     branch.
  6. Chord loops.

### Recordings

**Replaced on 2026-12-11 (ADR 0357).** The kit, keys and guitar come from five CC0 sample libraries,
chosen by ear from comparison files and cut by `scripts/cut-sounds.py` into the brief's names: 84 kit
hits with two kicks (`kick` for the rock side, `kick_jazz` for the jazz side), 51 keys notes with a
gentle lo-fi tone built in, and 42 guitar notes. Every source is credited in the app, which needs a
credits screen in the change that first ships one. Still to record: the four muted strums, which the
guitar's two muting strums wait for, or for a mute made another way (ADR 0362 D7). The
producer's part is the groove patterns; their keys may be tested against these later. The drone is
synthesised (ADR 0352). What follows is the original plan.

Tomisin may record drums and guitar with a collaborator. The brief above holds the list:

- **Drums, 50 files:** nine pieces, three loudness levels, alternate takes.
- **Guitar, 46 files:** 14 notes a minor third apart from E2 to G5, each soft, normal and hard, plus
  four muted strums. That's the 2026-08-20 bank in *Real guitar audio for chords and strums*, plus a
  soft pass.
- **Keys, 51 files:** optional.
- **Drone, 12 files:** optional.

A five-file test batch goes first, listened to in the app on a phone: Settings ▸ Developer ▸ *Audition
recordings* (ADR 0327) in a Debug build. `scripts/make-audition-standins.py` makes stand-ins with known
answers to rehearse it with. **Decided 2026-11-30:** the batch is the session's first half hour, with
Tomisin there to check it, and its snare is `snare_h_1` (the gain is set for the loudest hits). A
written agreement comes before the session: ownership or licence, use on any platform and in
marketing, the performer's consent, credit and fee.

**The instruments (2026-11-30).** The artist probably has only keys and an electric guitar: no drum
kit, no acoustic. The guitar is recorded **electric, through a clean amp simulator** (decided). The
drums are open: acoustic, or an electronic kit after a talk with the producer. An electronic kit, a
keyboard or a plug-in plays its maker's recorded sounds, so their licence has to allow shipping them
in an app before any are recorded. The same goes for the keys if they're digital. These are proposed
in the brief, which now also shows three mockup screens. Placeholders still to fill: the drum kit,
the drone instrument, dates, fee and credit.

### Owed when it's built

- **Slice 4 inherits from ADR 0326 (agreed 2026-11-30):** the exercise's **Click** row in its Backing
  section, opening *Time & feel* for that exercise. That includes subdivision and swing on an exercise's
  click, which has none today (ADR 0121), so it is a decision about the drill's rhythm too. **Decided
  and built in ADR 0365** (2026-12-13): the subdivision is the click's, never taken from the drill's
  Rhythm, and changing it leaves the drill and its command alone.

- **The manual.** The Time & feel rename is in the prose (ADR 0326); the folded automator will change
  backticked names that `check-manual.py` C9 holds. Reshoot the metronome figures once, after every
  slice: `metronome/screen`, `metronome/settings-sheet`, `reference/metronome` and
  `reference/metronome-settings` show the old dots and the old sheet now.
- **UI tests and shoots.** Any that tap *By Bars* directly.
- **Contrast.** Check the beat states (the ghost dot at 3 : 1, the halo, the lanes) in all sixteen
  theme and appearance looks. The mockup is Blood Moon dark only.
- **A device timing pass.** Time a groove, chords and the automator together on the oldest supported
  phone before polishing.
- **iPhone SE (375 × 667).** The Backing card scrolls under a pinned transport. Accepted as a con, but
  it must scroll.
- **A decision on the song player's own click** (ADR 0026): does it get patterns and accents too?

### Not in 1.7

- **The looper**: record bars in time, loop them, play over them. Tomisin liked it. Its core passes the
  rule and its effects don't. It also fills the backing-track gap ADR 0135 left: a beginner with no
  suitable section. It gets its own ADR.
- **Takes with the backing mixed in.** That needs an input tap plus latency compensation, which was
  turned down for 1.4.

## The A-shape box skips its top 4th (found 2026-11-30, building ADR 0328; shipped this way)

Position 4's major box (`CAGEDShape.position4`, the A shape) leaves out the major's 4th at the top: in
A, the high e has E and F♯ and the B string B and C♯, so the D between them is in neither. Reaching it
means fret 10 on the high e or 15 on the B, a stretch past the box. So every seven-note scale in
position 4, and the dominant 7 arpeggio there, plays one gap near the top: in all twelve keys, the
major, its modes, and every box ADR 0328 built on it (harmonic and melodic minor and their modes, the
half-diminished and 7♭5 arpeggios). `BoxFamilyTests.testMinorBoxesSkipOnlyWhatTheirMajorBoxSkips` holds the
new boxes to exactly this gap and no other. Not changed in 0328 because it would change shipped runs.
**Options, none chosen:** add the note at the stretch, or leave it and say so in the manual. Tomisin's
call.

## A bass arpeggio's Octaves row does nothing (found 2026-12-04, building ADR 0338)

`ArpeggioRunEditor` shows **Octaves** on a bass drill, but `ArpeggioRun.bassSequence` plays the two-octave
`BassNeckLayout` box whatever it says (ADR 0116 folded octaves into the box), so 1 and 2 play the same.
ADR 0338 left it alone and kept *Which octave* off bass arpeggios for the same reason. **Options, none
chosen:** hide Octaves on a bass arpeggio, or make it trim the box as a bass scale's does (which would
change saved bass arpeggios set to 1). Tomisin's call.

## A strum drill's run screen is cut off at the largest text size (found 2026-12-13, building ADR 0365)

At the largest accessibility text size on the iPhone 17, a strum drill's run screen is wider than the
phone and cut off on both sides. *Strum pattern*, *Practice Settings* and the Backing row each lose their
first letters. Alternate Picking's screen, with the same sections and no strum lane, fits. So the
likeliest cause is the lane's row of arrows, which can't shrink, setting the width. ADR 0365 didn't touch
`StrumPatternPreview`, so it was there before. **Likely fix, not yet tried:** let the arrows shrink, or
cap their text size as ADR 0363 capped the chord card's, then check the SE at that size. It needs a
small branch of its own.

## iPhone Duo, iPad and sync (raised 2026-11-28, not scheduled)

- **iPhone Duo** is Apple's foldable, announced in September 2026, with a 5.4-inch outer display and a
  7.6-inch inner one ([Apple](https://www.apple.com/newsroom/2026/09/apple-unveils-iphone-duo/)).
  - Red Moon is iPhone-only (`TARGETED_DEVICE_FAMILY: "1"`), so it already runs there. Built with the
    iOS 26 SDK, it draws iPhone-shaped on the inner display.
  - The iOS 27 SDK fills most of the inner display; iOS 27.1 runs edge to edge. The inner display is
    regular in both size classes and ignores supported orientations
    ([Preparing your app for iPhone Duo](https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo)).
  - So the Duo's inner screen is **the same layout work as iPad**, building on ADR 0105's groundwork.
    The SDK move it needs is owed anyway: from April 2027, uploads must be built with the iOS 27 SDK.
  - Nothing reads `UIScreen.main`, which Apple says it will deprecate. Nine idiom, orientation or
    size-class checks need reviewing.
- **The Duo needs no sync.** It's one device with a big screen. An iPad without sync opens an empty
  library. So the Duo is the cheaper road to a large-screen Red Moon, and CloudKit stays tied to iPad.
- **CloudKit's value**, as weighed on 2026-11-28: about what a second device is worth, plus insurance
  against delete-and-reinstall. The costs are permanent: song, take and reference files live outside
  SwiftData (ADR 0148), and a production CloudKit schema can only grow. App Store Connect's device split
  after launch would size the iPad demand. Not decided.
- **2026-12-20: the iPad is taken up as ADR 0382 (Proposed).** Layout follows the window's size, and the
  iPad is built behind Debug until Tomisin gives the go to switch it on. Sync waits. The backup is the
  way to a second device, without song audio (Tomisin: *"I think a restore is good enough at this
  point"*). The Duo's inner display gets the same layouts. *2026-12-21:* slices 1 and 2 are built, the
  layouts and the sidebar. The song player is next.
- **A reference beside the exercise** (an image or PDF while playing) would reverse ADR 0167's "not on
  run screens". That ADR's second reason, leaving the app, doesn't apply to an in-app image. It suits the
  Duo's inner display or an iPad. Not decided.
- **Android: not before 2028** (Tomisin, 2026-11-28). `docs/directions-2026-09.md` §4 holds the
  analysis; re-evaluate Skip Fuse then.

## What a freeform block's time should be (parked 2026-11-26, from ADR 0321 and ADR 0324)

A freeform block (*Your own practice*: sight-reading, a teacher's assignment) logs from opening the block
to **Done**, wall clock (`FreeformRunView.startedAt`). So the app left in the background mid-block logs
the time away when Done is tapped, and in a routine the planned length runs out while away and logs it on
return. The same hole ADR 0321 closed for Active listening and Improvise, and ADR 0324 for the play-along.
**No evidence of it yet:** none of the phone's 471 rows (2026-11-26) is an inflated freeform run.

It has no audio, so the loop modes' answer (the time it sounded) doesn't apply. Tomisin, 2026-11-26:
*"this one is a bit tricky because I guess it doesn't factor in the screen timing out… let's leave it
as-is for now but put a note in the backlog"*. The options weighed:

- **Time with the app in front** (pause while Red Moon is in the background or the phone locked; the
  elapsed readout shows the same). With the screen held awake (ADR 0050, the default) a phone left on
  the stand still counts. With it off, the screen locking mid-sight-read cuts the count while the player
  is still playing: Tomisin's objection.
- **In front, or its click sounding.** As above, plus a locked phone while the block's own click plays.
  Helps only blocks with a click.
- **Capped at the planned length** in a routine. Standalone keeps the hole.

Whichever is chosen needs an ADR amending 0136 F4 (the clock starts on appearance) and 0117, and the
elapsed readout should show what will be logged.

## Moon themes, for 1.6 (decided 2026-11-22, ADR 0311)

Eight themes picked in Settings → Appearance: Blood Moon (still the default and the brand), Blue,
Jade, Corn, Silver, Pink, Harvest and Cold. A theme sets the colour Practice and the song player wear,
and moves a space's colour only where it would sit near the theme's. ADR 0311 holds the values, the
space palettes, the Theme screen and the build notes. **Built on `pocket-462-moon-themes-build`**, with
ADR 0312 settling three of D11's questions (2026-11-22): the themes are part of the plan, Blood Moon free;
the wordmark, logo and App Icon follow the theme; Silver ships once seen on a phone. Still owed:
- **A phone pass**: sixteen looks (eight themes, light and dark), the eight icons on a real Home Screen,
  Silver's grey art and Pause button.
- **The Metronome and Toolkit near-pair**: settled 2026-11-23, the Toolkit goes pink (0312 D5, Harvest
  Moon's corn Toolkit the one accepted near-pair). It changes Blood Moon's look, so **the manual's figures
  and App Store screenshots showing the Toolkit or Home's Learn tiles are owed a reshoot** with 1.6.
- **What the plan covers, outside the repo**: the App Store description, and the site and its FAQ (a
  `site` PR).
- Not decided: whether the Now Playing artwork follows the theme (0312 D3).

## Triads on three strings, a mode of Arpeggios (accepted 2026-11-23, ADR 0313)

From Tomisin's guitar lesson on 2026-11-23. Arpeggios gains a Triads mode beside the CAGED box: pick a
key, three strings and a range of frets, then the chords (one chord, the key's seven, or a progression
from the built-ins or My progressions), and the app finds each chord's shape that fits, taking the
nearest move from the one before. Played Broken or Together. My progressions gains *Practice as
triads*. **Not scheduled.** Four slices, and the first (diminished and augmented, vii° in the builder,
and a guard so an older editor can't overwrite a recipe it can't read) is worth shipping alone. Every
call is decided (0313's *Decided*). Mockup: `https://claude.ai/artifact/NFrDaPL1oE5XAT3hyk8PkB`
(private).

**Slice 1 built 2026-11-23** (`pocket-464-dim-aug-vii`): diminished and augmented in the picker and the
builder, vii° in the in-key row, and the overwrite guard. **Slice 2 built 2026-11-23**
(`pocket-465-triad-finder`): the finder, the recipe, and the Triads rows, played Broken, with the range
shaded on the board, and the chord being played named, coloured and followed over it (0313's *What the
phone showed*). **Slice 3 built 2026-11-23** (`pocket-466-triads-together`): *Play as* Together, the
dashed rings where the fingers just were, and the chips under the editor's board. **Slice 4 built
2026-11-23** (`pocket-467-practice-as-triads`): *Practice as triads* on a progression's screen and in its
row's hold menu, opening the New exercise form filled in. All four are built; the 0313 reshoot is owed.

## 1.5: what it holds (decided 2026-11-17)

Tomisin chose these for 1.5 on 2026-11-17, the day 1.4.1 (11) was submitted. Each item points at the
entry that holds its detail; this list only says what 1.5 is. Everything else in this file stays
parked, and not being on the list is not a decision against it.

**When:** not set. November is still the marketing month, and its guard holds: no build session in a
week until that week's marketing piece is cut (before day 1) or posted (after).

**The list.** One branch and one PR per item, as in 1.4. Item numbers are names, not the build order.
S is about a day, M a few days, L a week or more; the sizes are estimates.

1. **Another key** (ADR 0305). The first bullet under *After the freeze* below.
   - **1a. Slice 1, the engine and Active listening** (S–M). **Built 2026-11-18 on `pocket-449`; D7
     passed the same day** (Tomisin's phone listening check: it works as expected). No schema. D7 was
     the gate before it merged: on the phone, a guitar loop at 0, −6 and +6, each at 100% and at 25%,
     passes if Tomisin would practise to it.
   - **1b. Slice 2, the song's shift** (M–L). **Built 2026-11-19 on `pocket-451-song-shift`**, D8
     included; the ADR's *Build notes, slice 2* hold what the build settled. **The store upgrade passed on
     the simulator** the same day: main's app (6412967) made a store with two songs, and the branch app
     installed over it opened the same file (born 16:40:00, first transaction 16:40:07, both before the
     install at 16:40:43), added `ZPITCHSHIFT`, and read both songs as 0. **And on the phone's real store**
     (`run-device.sh`, launched 16:53:34): 24 songs and 99 loops before and after, the same first history
     transaction (2026-07-15 17:15:52), one new one at launch, and every song read 0. **Tomisin looked on
     the phone the same day and is happy with it.** Saved names (D5) were the hard part.
2. **The four that are ready to build.**
   - **2a. Home's *This week* strip reads only the week** (S). **✅ Built 2026-11-18 on `pocket-445`:** 60 →
     32 ms on the phone's store, 135 → about 35 ms at four times its history, same numbers. `HomeStatsStrip` queries every
     `PracticeRun` and every `JournalEntry` to count one week: about 100 ms now, 350 ms at four times
     the history (*What else grows with use*, under *After the freeze*). Both dates (`startedAt`,
     `createdAt`) are non-optional, so a date predicate isn't the optional-predicate freeze. Measure
     before and after on the copied phone store, as the audit did.
   - **2b. A bass 10th draws its 10th** (S). **✅ Fixed 2026-11-18 on `pocket-446`;** the shell
     *root · ♭7 · 10* had the same fault, and is fixed with it. The entry *A bass 10th draws without its 10th* below.
     Check that the guitar diagrams don't move.
   - **2c. A bent note's number clears its arc** (S). **✅ Fixed 2026-11-18 on `pocket-447`;** vibrato's wave,
     which ran into the number too, is moved with it. Device look owed. The *After the freeze* bullet *A bent note's
     number covers its arc*. Wants a look on the device.
   - **2d. The Scales and Arpeggios editors as rows** (M). The entry *Split the Scales and Arpeggios
     editors into rows* below. Tomisin confirmed the stutter on the phone (2026-11-20); **built
     2026-11-20** on `pocket-455-scale-arpeggio-rows`, rows only. Whether their contents regroup is not
     decided.
3. **Watch what you pick** (L, ADR 0308; it was *Watch the section, rethought*). **Decided 2026-11-19**
   against a canvas mockup (https://claude.ai/artifact/FnmVT9uSJF4o5jwYiQV9Jx, private), and the ADR holds
   the detail. Picking on the map has two ends, **Watch** and **Put it together**; a section's name picks
   all of it; only what's picked lights; and the notes take the colour of the chord the song is on, by its
   Roman numeral in the song's key. The retry on the device with the flag flipped didn't happen. The code
   shows the section door starting at the section, and the door anyone would see, the toolbar eye, starts
   at 0:00, which fits what Tomisin saw. Open in the ADR: whether a loop's own sheet takes the colours too.
   Two ideas from the same mockup are parked below as entries of their own, not in 1.5: *Watch it on the
   neck as a guitar neck* and *A shape for a chord named by ear*.
   **Built in two slices.** **3a, picking and the bar (D1–D3, D8): built 2026-11-20** on
   `pocket-453-pick-and-watch`. **3b, chords colour the notes (D4–D7): built 2026-11-20** on
   `pocket-454-chord-colours`. D4's first point (under notes, a chord never lights) went in with 3a, since it
   decides what's dark. Owed on the device: the bar's height while picking, a section watched from its
   name, and the palette in both appearances (D7's light values haven't been seen on the phone).
4. **Review the unfinished slices** (a decision, not a build). **✅ Decided 2026-11-18: all three stay
   parked.** Tomisin took the recommendation for 4a and 4b and has no list yet for 4c. None is in 1.5,
   and none is closed. For each one: build it in 1.5, keep it
   parked, or close it. Checked against the ADRs on 2026-11-17, two of the five this file listed as
   unfinished were done in August: 0140 slice 3 (Apple's high-quality stretcher, adopted 2026-08-04)
   and 0139 slice 2 (a freeform block can be away from your instrument, #211). Their entries are
   corrected. Three are left:
   - **4a. The click withdrawal, slice 2** (ADR 0132): a per-exercise override. It can't be built as
     written, because withdrawal only runs on the metronome tool. The question before it is whether
     withdrawal belongs in exercise runs at all, and 0132 says to revisit that on user feedback.
   - **4b. Command moves both ways, slice 2** (ADR 0134): settling mid-run, which drops a live run to
     its backoff and keeps playing. It needs its own ADR, and it's audio-engine work.
   - **4c. Improvise, a fine-tuning pass.** Its entry asks for Tomisin's list of refinements before
     anything starts.
5. **A take is numbered where it was recorded** (M, ADR 0307, added 2026-11-18). **Built 2026-11-20 on
   `pocket-452-take-numbers`;** the ADR's *Build notes* say what's checked and what's owed. The ADR holds the
   detail. An unnamed take reads *Take 3*, counted on its loop or exercise, with the unit on the line
   beside it as now. Renaming stays, and clearing a name brings the number back. One additive
   `Recording` attribute, so the store upgrade check on the simulator and the device, proved by
   timestamps, and a backfill that numbers the takes already on the phone in recorded order. The
   wording was settled against a mockup on 2026-11-18: *Take 3*, the recommended row of
   https://claude.ai/artifact/9sDFnr8fVXdNrjk2hamAPu (D3).

**Order: proposed, not decided.** 2a, 2b and 2c first (small, a branch each), then 4, which is a
conversation and may add items. Then 1a and 1b, then 5, then 2d, and 3 last because it's the most open.

## The last feature push before 1.4, then a freeze (decided 2026-11-02)

1.4 was taken **off review** on 2026-11-02. Setting the tempo (the tap UI, finding the 1, drift) isn't
good enough to ask people to pay for. The list below gets built, 1.4 goes back to review, and then
**features freeze**: bug fixes only.

The list is the release's definition of done. Anything new that turns up while building it and isn't a
bug goes under **After the freeze** at the end of this entry, not into 1.4.

**Features froze on 2026-11-04**, after the device check (Tomisin: *"this is a good place to stop for
1.4, anything else will come after"*). Every feature item is merged except 16 (deprioritised) and 18
(held back, ADR 0291). What's left is Phase 4's release work, and bug fixes.

**Decided with Tomisin:**
- **No TestFlight beta.** Each piece is tested on Tomisin's device as it lands. The next archive is the
  submission.
- **The version stays 1.4**, build 10 or later.
- **Order:** small things first, then the beat map, then the remaining features. **Changed later the
  same day:** after items 3 and 4, the beat map goes **first**, ahead of items 5–7, and it takes in
  *counting the bar* from the proposal (item 11 widened, item 11b added). Then 5–7, then Phase 3.
- **The beat map gets no spike.** Build it, then try it. The proposal is the artifact
  https://claude.ai/artifact/B36SDYybPBQgP9CksnxJrL.
- **iPad** stays parked ("practice workbench"). *(Taken up 2026-12-20 as ADR 0382.)*
- **The beat map is cut for 1.4** (2026-11-02, Tomisin: *"Could we soley do b4 + ui interface
  settings? We'll add a warning that it only works well with tracks with a steady tempo"*). 1.4 takes
  B1, B2, B3a, then B4 with the tempo sheet's layout (hear the click inside the sheet) and a
  steady-tempo warning, all in ADR 0283. **B3, B4b, B5 and B6 come after 1.4.** *Tap through the
  song* stays as the way to handle a song that moves. Phase 3 stays in 1.4.
- **Defaults the ADRs will propose, unless Tomisin objects there:** *Find the beats* opens from the top
  of the tempo editor (hold the metronome). The metronome takes the loop's local tempo when a loop is
  armed, and the song's median otherwise. An odd-length bar is handled by an ADR 0154 correction for
  now.
- **A date (2026-11-03).** 1.4 is **submitted on Sunday 8 Nov**. After that, Red Moon time goes to
  marketing for the rest of November, away from development. **Feature merges stop on Saturday 7 Nov
  at 12:00**, so the release work (items 19–23) has Saturday afternoon and Sunday. An item not merged
  by then keeps its branch and moves under *After the freeze*. A half-built item never merges.
  - **Order to the cutoff:** 7, 6, then **7b** (the Journal thread, new), 5a (the three polish
    fixes), then Phase 3 as 14, 17, 18, 15, and last 5b (the dialog sweep). Tomisin: *"I'm feeling
    ambitious, lets try all 5... if it's not done by Sunday, we freeze the other items to after
    1.4"*. **Item 16 was deprioritised the same day** (*"lets deprioritise turn a take into a
    song"*) and moved under *After the freeze*.
  - ***Tap through the song* stays** as #394 lists it, for a song that moves. Reconfirmed with
    Tomisin.
  - The `uk-site` half of item 20 (the privacy page, site PR #78) belongs to availability ON, so it can
    land in the marketing weeks. The in-repo half is done before the archive.

**The list.** One branch and one PR per item, merged once CI is green. S is about a day, M a few days,
L a week or more. Item numbers are stable names, not the build order (see *Order* above). A branch
takes the next free `pocket-` number when its item starts.

*Phase 0: housekeeping*
1. Merge #387, the founding window (ADR 0280). **Done 2026-11-02.**
2. `pocket-395`: this entry.

*Phase 1: small things*

3. `pocket-396` **Stop recording when you leave the app** (S–M). The entry *A take keeps the mic on
   after you leave the app* below. One shared modifier finishes the take on `.background` and on an
   audio-session interruption, on all six recording screens. **Built 2026-11-02**; the device check
   is still owed.
4. `pocket-397` **Welcome back on a new Apple Account** (S). The entry *A new Apple Account can be
   welcomed back* below. **Built 2026-11-02**; the sandbox account switch on the device is still owed.
5. **Polish** (S, after the beat map): an opaque import card that names the file in progress, a taller notes
   field, the delete-version pop-up attached to its button, and a sweep of the other
   `.confirmationDialog`s, each screenshotted open. Split in two on 2026-11-03: **5a** is the three
   fixes, **5b** the sweep, which is the slow part and goes last. **5a built 2026-11-03**
   (`pocket-407`). Owed on the device: an import of several files, and the delete-version pop-up
   pointing at its own Delete (a headless render can't open a dialog). **5b built 2026-11-04**
   (`pocket-412-dialog-anchors`): eight dialogs moved onto the button or row that asks; *Make a piece
   here* on the map left (no arrow, floats over the gap). Shot open on iOS 26.5: replace audio, clear
   goals, delete chord, delete skill, the map. Only iOS 26 shows anchoring; iOS 18.5 is a bottom sheet.
6. `pocket-405` **A tempo control inside Name the notes** (S, after the beat map): `LoopTempoControl` beside
   the play button, as in Watch on the neck. **Built 2026-11-03**; the note count moved to a line under
   it. Owed on the device: slow a run down and name it.
7. `pocket-404` **Swipe to delete in the Journal** (S, ADR 0285 amends 0100, after the beat map): trailing,
   no full swipe, undo toast kept, no multi-select. A plain button tinted danger, **not**
   `role: .destructive`, which plays a fake removal under the deferred delete. **Built 2026-11-03**;
   a unit's Takes list stays hold-only. Owed on the device: swipe, Delete, Undo.

    **7b. `pocket-406` The Journal thread** (S–M, ADR 0286 amends 0190, added 2026-11-03). **Built
    2026-11-03**; owed on the device: a real unit's thread, and the count beside a long caption. Each Journal row is one
    moment, and nothing on it says the same exercise or loop has more. The mockup is
    https://claude.ai/artifact/XHW8kNppGcJ8GbSiVHJvYC. When a unit has two or more rows, the caption
    line ends with a count, *6 entries*, that follows the scope picker. The count, and *Show all 6 for
    …* in the hold menu, push a screen holding that unit's notes, takes and piece by day, without
    captions, under a header with the first-to-latest line (*80 → 96 BPM since 12 Oct*). The caption
    still opens the unit (ADR 0142 J5 stands). Nothing is persisted. **No Write button** in the thread.
    No count on an orphan, a Just me row, Metronome or a session note.

*Phase 2: the beat map (now built first)*

8. `pocket-398` **B1, hear new notes** (M): a spectral-flux onset envelope in place of the RMS one, so
   the BPM estimate works on songs without drums. Ships on its own. **Merged 2026-11-02 (#391).** On *Binta*
   the estimate now reads 83.9 BPM with the 1 at 0.03 s (measured: 83 and 0.027 s); the old envelope
   read 110.9 BPM. The 0.9 left over was `TempoEstimator` timing one beat, which B3a fixes (ADR 0282).
   Owed on the device: Tomisin's own songs without drums.
9. `pocket-399` **B2, the song stores its beats** (L, ADR 0281): an additive `beatTimes` on
   `Song`, the archive field optional, and tapping through a song. Amends 0022 and 0154
   and replaces the entry *A song whose tempo changes at a section* further down. **Built
   2026-11-02.** *Tap through the song* is a screen pushed from the tempo editor's Tap mode, kept
   apart from the tap pad (ADR 0281 D5). A typed or tapped tempo replaces a map, undoably. The upgrade
   over an existing store was checked on the simulator, and over the real library on the device. On
   the device, Tomisin found tapping through a whole song "isn't tolerable at all, this is better
   suited towards sections" (B5). Where the row goes is for B3 to settle.

    **9b. `pocket-400` B3a, an exact tempo for a steady song** (S, ADR 0282). Added 2026-11-02 ahead
    of B3, because Tomisin ranked steady click songs above songs that move. *Binta*'s "drift" was its
    estimate, 83.9 against a steady 83. *Estimate from audio* now times many beats, not one (83.00),
    and Done keeps the estimate exact instead of the whole number the field shows. **Built
    2026-11-02**, and on the device it holds on Tomisin's steady songs. Two guitar songs read at
    double time, so **Half** and **Double** were added (D5). **Open:** whether the estimate says so
    when a song's tempo moves (*Let's Ride* moves 119.6–122.0 BPM); Tomisin leans to being upfront
    about it rather than solving it.
10. **B3, the beat finder** (L, **after 1.4**): a pure `BeatTracker` with a confidence score per bar,
    and the *Find the beats* and *Check the beat* screens. Never auto-commits (ADR 0004).
11. `pocket-401` **B4, count the bar by choosing** (M, ADR 0283): two questions, each answered by
    ear with the beat accented. How many beats in a bar, 3 or 4? Then which beat is the 1? Writes
    `Song.beatsPerBar` (it already exists, ADR 0051, so no new field) and `downbeatSeconds` moved by
    whole beats of the grid. **Built 2026-11-03** with the tempo sheet's new layout: Play and a
    Click switch pinned at the top, the click playing the sheet's values before Done, and the
    steady-tempo warning. 5, 6 and 7 sit behind *More…*. **Still open:** whether a 6/8 song counts in
    6 or in 2 (it still clicks six to the bar).

    **11c. `pocket-402` The tempo sheet leads with Find the tempo** (M, ADR 0284). Added 2026-11-03,
    after B4 on the device: the sheet *"feels very reminiscent of the early days of the app before we
    had a theme"*, and *"there seems to be an emphasis on the tapping, making it seem like the default
    method."* Agreed from the design canvas https://claude.ai/artifact/7rX1wRafACX5cHE98eaJ4U (its
    Redesign row). Find the tempo first, then the tempo with its source and Half / Double, then the 1,
    then Tap along (a page), Type a tempo and Tap through the song. A tempo turns the click on, and
    the strip says what the click needs. In the player's look. B4's logic is unchanged.

    **11b. B4b, Red Moon counts the bar** (M, its own branch, **after 1.4**): step 4 of the proposal. Each beat
    is scored for how hard it is hit, how much low end is on it, and how much the harmony changes
    there (chroma either side of the beat). Red Moon then tests whether those scores repeat every 3
    beats or every 4. The best cycle is the meter, and its strong beat is the 1. Both are
    pre-selected on item 11's screen and never committed (ADR 0004). A second check between the
    beats tells a straight feel from a triplet one (3/4 from 6/8). 2/4 is treated as 4. Detection
    never offers 5/4 or 7/8; the player chooses those.
12. **B5, fix a stretch** (M, **after 1.4**): loop a few bars and tap along, or drag one beat.
13. **B6, the tempo lane** (M, **after 1.4**): a lane under the waveform, "BPM here" on loop rows, and
    the metronome carry (ADR 0170).

*Phase 3: the remaining features* (four tried before the Saturday cutoff, in the order 14, 17, 18,
15; 16 was deprioritised on 2026-11-03; see *A date* above)

14. **The metronome records a take** (M, ADR amends 0069). The next entry below. **Built
    2026-11-03** as ADR 0287 (`pocket-408-metronome-takes`); the upgrade check over an existing store
    and the device takes (speaker, headphones, Start ramp, leaving the app) are in its PR.
15. **An import loading screen** (M, ADR amends 0011): a sheet showing each file's state,
    where any imported song can be opened. **Built 2026-11-04** as ADR 0290
    (`pocket-411-import-sheet`), relating to 0011 rather than amending it (0011 never described the
    card or the alert). One file keeps the card; share-in keeps it too. Device check owed: several
    files with one that won't read, and open one from the sheet.
16. ~~**Make a song from this take**~~ (M, short ADR). **Deprioritised 2026-11-03, after 1.4**: see
    *After the freeze*.
17. **Pre-bends** (M, ADR amends 0227): all four shapes (bend, bend and release,
    pre-bend, pre-bend and release). A note is named by the fret it lands on, as with lead-ins. The
    new field on `FrettedNote` is optional, because a Codable default doesn't survive a missing key.
    **Built 2026-11-04** as ADR 0288 (`pocket-409-pre-bends`): two switches under *Bend*, a release
    stored under its own key so an older build names it by its fret. Device check owed: name each
    shape, play the strip, read the tab.
18. **Watch the section** on the neck (M, ADR amends 0254): straight through with gaps.
    Where loops overlap, the one that starts later shows. **Built 2026-11-04** as ADR 0289
    (`pocket-410-watch-the-section`): a section heading's hold menu and the map's toolbar eye; repeats
    light on every pass; one tuning per sheet. **Held back from 1.4 on 2026-11-04** (ADR 0291) after
    Tomisin's device check: its doors are closed and it's under *After the freeze*.

*Phase 4: release, then freeze*

19. What was owed for 1.4.1: the iOS 27 header and search asset, and the FAQ wording.
20. The stale "free" text: the site and privacy policy (`uk-site` `app/privacy/page.tsx`),
    `docs/privacy-policy.md`, the CHANGELOG line "Red Moon is free.", and the listing doc's StoreKit
    line. The `uk-site` part goes with availability ON, not with the archive. **In-repo half done 2026-11-04**
    (`pocket-413-stale-free-text`): the policy's intro and *Purchases*, the CHANGELOG entry (now *Red
    Moon Pro is gone*), the listing's StoreKit line. The `uk-site` privacy page and site copy remain.
21. Manual reference pages for controls that were renamed or added. Then **one** reshoot of every
    stale figure, and a check that the ADR 0279 App Store screenshots don't show the old grid or tempo
    sheet. **Shot 2026-11-04/05** on `pocket-417`: all 11 passes, 104 figures driven, after four shoot
    tests were brought up to ADR 0258's layouts. The 25 figures that moved were looked at beside the
    old ones; three crop rects (`terms/*`) and four alt texts were corrected. Not reshot: the three
    phone figures (`reference/tuner`, `toolkit/tuner`, `song-player/landscape`, 28 Aug), and two
    `references/library` and `references/source` figures have no shoot test yet. Built into
    `shots/figures-1.4-final/`, not yet on `uk-site`. **App Store frames: all ten still match the app**
    (the check is in the listing doc's resubmission list).
22. `/ready-to-ship`, including `scripts/main-ui-green.sh`. **Run 2026-11-04** on 39194ef: lint, the
    build, 4,422 unit tests and main's UI job all green. It found one gap: the privacy manifest didn't
    declare the file creation date that clearing old exports reads (a required-reason API, missing
    since ADR 0236). `pocket-417-release-1-4-prep` declares it, sets build 10, cuts `[1.4]` in the
    CHANGELOG and adds this week's work to *What's New* (Tomisin approved the wording; the description
    stays as approved on 10-27).
23. Archive 1.4 (build 10 or later) by hand in Organizer and submit. On approval: availability on,
    release, update `uk-site`, tag `v1.4`. The steps are in `docs/app-store-listing-copy.md` ▸
    *1.4 (10), the resubmission*.
24. **Freeze.** Bug fixes only.

**Checks on top of the usual ones.** Any `@Model` change (items 9 and 14) gets an upgrade check over an
existing store, on the simulator and on the device, proved by timestamps rather than counts
(`docs/swiftdata-gotchas.md`). Pure logic (items 8–13, 11b and 17) gets unit tests, each watched failing once
against a deliberate mutant. On the device: item 3, the mic indicator goes off and the take is saved;
item 4, the sandbox account switch; items 8–13 and 11b, Tomisin's own drifting and drum-less songs, and for 11b, did it pick 3 or 4
correctly; item 14, the
click through the speaker and through headphones.

### After the freeze

- **Another key: pitch in Active listening, and a song raised to meet your tuning.** **In 1.5, item
  1.** Logged
  2026-11-17 as **ADR 0305, accepted the same day** for **1.5**. Tomisin's idea: play a stolen lick in other keys so it
  becomes your own. In another key the fingering stops matching the sound, so the lick gets rebuilt
  from its intervals. Agreed in the conversation: **±6 semitones in whole steps** (all twelve keys),
  because **sound quality comes first**. 0305 adds a second use: a saved shift on a song, so a record
  tuned a half step down plays along in standard without a retune. The engine already has the control
  (`TimeStretcher`, pitch held at 0 by ADR 0140), so slice 1 is small and needs no schema. Slice 2
  adds one `Song` attribute. The hard part is **saved names** (0305 D5). A piece always describes the
  recording: named at a song's shift, it keeps its frets and records the open strings moved the other
  way (*Standard* at +1 saves as *Half step down*). Named at an Active listening shift, it isn't saved.
  All five open questions were decided as recommended (0305 *Decided*): the song's shift is free; a
  pass named at a shift isn't kept; no reveal of moved names; no shift in a routine block; and an older
  piece offers to move its frets. **Before slice 1 merges:** D7's phone listening check at ±6 and 25%
  speed. Its own branch, after day 1. Tomisin approved the design against a canvas mockup on
  2026-11-17. The song player's mark sits with the song's facts, not on the speed bar.
  **Bug, D8:** Edit song's key picker wraps *D♯* and *G♯* onto two lines (chips grow into circles).
  It's fixed in slice 2, or sooner as a real bug.

- ~~**"Prepare a set": a long-term goal that holds several songs.**~~ **DONE 2026-11-15**
  (`pocket-429`, ADR 0299, all three of its open questions decided as recommended). The entry below
  is the case as it was made. Raised by the 2026-11-13 store check, where October and November went on
  open-mic covers no goal named. Four options were weighed: a goal holding several songs (**A, chosen**),
  a bundle of song goals, a routine as the set, and a third tier between session and long-term. Tomisin's
  answers settled it:
  - **Not time-bound.** That removes the old blocker, *a performance has a date, so it can't be a goal*
    (ADR 0171 D1). The name can carry the occasion (*Symposium set*) without the app counting anything down.
  - **Running order doesn't matter** while preparing. A set is a group of songs, unordered. No routine bridge.
  - **Done or reused depends on the gig.** Both already work: *Mark as met* for a one-off gig, or leave it
    open and swap songs to reuse it. A met set reopens by turning *Mark as met* off. No new controls.
  - Why it feels "neither long nor short": the tiers are split by scope, not length (ADR 0171). The label
    *Long-term* says duration, so it reads wrong even though the definition fits. A rename was considered
    and not proposed (0171 D9, the manual).

  For its ADR: the goal stores its songs as a list of `Song.sourceID`s, like `skillIDs`, rather than a
  to-many relationship. It is an additive attribute, but still the first schema change after 1.4, so it
  needs the store upgrade check on the simulator. The planner's repertoire path takes one song today and
  would rotate across the set. By goal would count every song in the set whole and open onto the songs.
  Its own branch, after `pocket-428` merges. Related: Note 11 (bandmate sharing of a set list).
- ~~**Two goals both titled *Play a specific song*.**~~ **DONE 2026-11-15** (`pocket-428`, ADR 0298
  D1): a song-template goal reads *Play* and its song everywhere a goal is named.
- ~~**Pre-bends in the FAQ.**~~ **DONE 2026-11-13** (`pocket-425`). From the device check on 2026-11-04
  (Tomisin: *"pre-bends are fine though we could include a FAQ aspect later"*). Help & FAQs gained a
  group, *Naming notes & tabs*: how many taps a hammer-on, slide or bend takes, a release tapped as its
  own note, and the tab's letters (pinned to `TabLine.cell` in `FAQEntryTests`). The Glossary gained the
  technique words around them.
- ~~**A held bend tied across taps.**~~ **DONE 2026-11-13** (`pocket-426`, ADR 0296): *Release* under
  *Into it*, after a bent note, written `10b11r10` across the two columns rather than the tied note
  proposed below, so the tab reads the same however it was tapped (0230 D5). The release tap counts,
  and an older build reads it as picked. The rest of this entry is the case as it was made.
  (Raised 2026-11-13, while Tomisin named a
  solo with a half-step bend, a release and a pull-off). ADR 0288 D7 kept it out. The case for it: it is
  the one move where the app breaks ADR 0230 D1, *two notes heard, two taps*. A hammer-on, pull-off or
  slide can be one tap (a lead-in) or two (a join), but a bend can only be one, so a bend held and then
  let down, heard as two, means taking out a tap the player heard: the rewrite 0230 refused (*it rewrites
  what was heard to fit the tab*). The tap pad asks for *once for every note you hear*, so every player
  who names a held bend will meet it. Tomisin's first pass tapped one as two bends, `10b11` then
  `10b11r10`. Until then, the FAQ's *I tapped a bend and its release as two notes* gives the workaround.
  The shape, if it goes ahead: a **release as a join** from the tap before, on the same string and fret
  as a bend held there, written the way printed tab writes a tied note, `10b11 (11)r10`, and read as the
  fret it lands on (0288 D2). For the ADR to settle: whether a release tap counts in *N notes*; what a
  build without it reads from a `Join` value it doesn't know (an unknown raw value must not break the
  whole piece's decode); the glow, which would glide down at the release's own tap; and whether My tabs,
  which is order only, offers it at all. Amends 0288 D7, and 0227 D5 and 0230 for the join. **Decided
  2026-11-13**, the same day, pulled forward from after the freeze (Tomisin: *"let's build it then...
  we'll release it with 1.4.1"*). It goes on its own branch once `pocket-425` merges, and its ADR
  settles the questions above before any code.
- **A bent note's number covers its arc.** **In 1.5, item 2c. ✅ Fixed 2026-11-18 on `pocket-447`:** when the
  marked note carries its number (`NeckCursor.marksNoteIsNumbered`), every bend lifts its start by
  `NeckMarksLayer.numberLift`, the 6 pt ADR 0296's release already used; vibrato over an unbent note
  moves left to end short of the number, which it also ran into. The note being named, unnumbered,
  draws as before. Checked in a hosted render; the device look is still owed. (Found 2026-11-13 on `pocket-426`, from Tomisin's screenshot of
  the tab writer). Once the editor moves past a note, the note carries its number at its top right
  (`NeighbourNumber`, ADR 0234 D3), which is where every bend arc meets the note (`NeckMarksLayer.drawBend`,
  ADR 0288 D4). For a bend, the arc's start is hidden; for a bend and release or a pre-bend let down, the
  arrowhead at the note is, and that's the part saying the pitch came back. ADR 0296's release lifts its
  arrowhead clear (`lift`); the four 0288 shapes don't, since changing them wants its own look on the
  device. Small: pass the same `lift` for the shapes with an arrowhead at the note, or draw the number
  under the marks.
- **The import sheet's design.** From the same check (Tomisin: *"I feel like we could improve upon the
  design of the importing screen"*). It works as ADR 0290 built it; what to change is open. Needs
  Tomisin's direction before any build, and a short ADR amending 0290 if it changes what the sheet says
  or when it shows.
- **Scrolling a long Journal.** #406 made opening and filtering quick (the feed was rebuilt 277 times on
  opening). Scrolling wasn't part of that and costs the same: 5.6 s of main-thread time to scroll the whole
  feed of the phone's own Journal (85 notes, about 40 days; Debug, simulator). It's in drawing the rows,
  not undiagnosed further: Time Profiler recorded nothing on the simulator or the Mac. Tomisin, the same
  day: *"the journal feels a lot smoother now even without the scrolling fix"*. Profile it on the device
  first, in Instruments.
- **What else grows with use: audited 2026-11-04, nothing else runs away.** Asked after the Journal fix
  (Tomisin: *"are there any other features like this … so we can be more proactive"*). Eight screens were
  opened on a copy of the phone's store, at its own history (285 runs, 85 notes, 20 takes) and at four
  times it (each copied 95, 190 and 285 days back: about a year at this pace), in a throwaway hosted test
  (main-thread CPU, Debug, simulator).
  - **No second Journal.** Opening the Journal stayed flat (622 → 580 ms). The Practice log, Songs, Loops,
    Exercises and Routines didn't grow. Their per-render work is a filter or a single map over each query.
  - **Home's *This week* strip grows in step with practice.** **In 1.5, item 2a; built 2026-11-18 (`pocket-445`), it
    now fetches from the week's start only.** It queries every run and every note to show
    one week: about 100 ms at today's history and about 350 ms at four times it. It's linear, so it isn't
    urgent, but Home is the most-opened screen. Fetch only this week's runs (a plain `Date` predicate on
    `PracticeRun.startedAt`, which isn't the optional-predicate freeze in `docs/swiftdata-gotchas.md`).
  - **Two backfills run on every launch, on the main actor:** `PieceDateBackfill` (decodes every piece,
    49 ms) and `MasteryStaleBackfill` (69 ms). They grow with the library, not with history. They run
    every launch on purpose, for restored archives, so running them only after a restore would recover it.
  - **Not measured:** Practice and *Today's session* drew the plan wall in the harness, so only their code
    was read. Each maps the runs once per render (about 40 ms for 1,140 runs). Disk use from takes and
    imported songs wasn't looked at.
  - **Method, for next time:** pull the store with `devicectl`, open it in a hosted-window test with
    `ModelConfiguration(url:)`, and time each screen before and after multiplying the history. The first
    draw after a bulk insert pays a one-off cost (2.6 s here), so draw each screen twice and read the second.
- **Watch the section, rethought** (item 18, ADR 0289, held back by ADR 0291). **In 1.5, item 3.** Built and merged (#402),
  then held back after Tomisin's device check of 2026-11-04: *"I feel like it could be better thought
  out. let's drop it then put it in the post 1.4 backlog"*. The lag felt that day was most likely the
  Journal's (#406). `SongMapView.opensSectionWatch` closes both doors; the code, `SectionWatchTests` and
  the skipped whole-song UI test stay. What it becomes was **decided on 2026-11-19 in ADR 0308**, *Watch
  what you pick*. It isn't a flag flip: see 1.5's item 3.
- **Make a song from this take** (item 16, M, short ADR), in the take's hold menu. Needs 9 and 14.
  Planned for 1.4, deprioritised on 2026-11-03 (Tomisin: *"lets deprioritise turn a take into a
  song"*), before any of it was built.
- **Estimate the tempo at import? Open, not decided** (raised 2026-11-03, Tomisin: *"maybe we should
  make estimating the bpm part of the import process?"*, then *"we'll put the estimating at import as
  a decision to come back to, we won't make the final decision today"*). The idea is that a song
  arrives with ADR 0284's tempo card already showing, so the first visit to the sheet is a check
  rather than a search. The shape proposed, if it goes ahead: run the estimate in the background
  after import, store it as a **suggestion** in new optional fields, and leave `preciseBPM` empty
  until Done. Committing at import would break ADR 0004's *never auto-commits*, and a half or double
  reading would then show as fact on the speed bar, in the grid and in the click. What it costs:
  - **A decode per song.** Import already decodes the whole file for the waveform
    (`SongImporter.prepare` → `WaveformExtractor.extract`). The estimate decodes it again
    (`extractOnsetEnvelope`) unless the two passes are merged.
  - **A schema change.** New optional `Song` fields mean an upgrade check over an existing store,
    on the simulator and on the device, proved by timestamps (`docs/swiftdata-gotchas.md`).
  - **Load on a bulk import.** A song shared in from another app is only dropped in an inbox by the
    share extension, which never touches SwiftData; the app imports it when it next opens, so its
    estimate would run then.
  - **Older songs** keep needing *Find the tempo* in the sheet, which stays either way.

  Needs its own ADR, amending 0004's rung 2 and 0011's import if it goes ahead. **Not decided.**

## A loop's repeats keep to the bar — **BUILT as ADR 0315** (2026-11-24, `pocket-470`, for 1.6)

Logged 2026-11-21 while building ADR 0310; Tomisin asked to revisit it before 1.6 shipped and chose to
build it then. ADR 0315 amends 0232 D14 and D18, and 0308 D2. Seen right on the phone the same day.

- **What happened.** In *Sunday Morning guitar cover*, Tomisin set the intro's *Chords* to repeat to the end
  of the song, and the chord changes slid off the record as the song went on. A repeat steps by the loop's
  length as drawn: `SongTabLayout.sounds` and `SectionWatch.entries` both use `end - start`, and
  `SongMapLayout.repeats` counts passes the same way. *Chords* is 10.837 s where four bars at 88.25 BPM are
  10.878 s, so each pass came 41 ms early: about a beat out by the Solo, and a beat and a half by the end.
  It wasn't the song's tempo. A copy into the Solo (0310 D3) kept time to the last bar.
- **The idea.** With bars, a repeat steps by the loop's length to the nearest whole bar, as a copy's pass
  already does (`SongMapCopy.period`), and each tap keeps its place in the bar, read through
  `SongMapBars` as 0310 D3 does. Without bars, it stays as drawn.
- **Where it shows.** The board's band and its *×N*, the Tab view's written-out passes, and what Watch
  lights for a repeat. The loop's own audio is unchanged: it still plays the region drawn on the waveform.
- **Until then:** a loop drawn to exactly a whole number of bars repeats in time.

## Watch it on the neck: strings that move (logged 2026-11-19, from ADR 0308's mockup)

**The look is built** (ADR 0337 D4, 2026-12-04): Watch draws the editors' guitar neck, empty spots bare.
What's left is the strings that move. When is not decided here. It needs its own ADR, extending 0234 D5.

- **The look (built).** The board, fret wires, strings that thicken towards the low E, and the inlays on
  the wood. Tomisin, 2026-11-19: *"the as-is looks better for naming but the to-be looks better for
  showing"*; ADR 0336 D7 then gave the editors the same neck, with names as a switch, and ADR 0337 D4 gave
  it to Watch with the empty spots bare. All share `FretNeckBoard` and `NeckGeometry`, so the strings below
  can be drawn in the board's own coordinates.
- **Strings that move.** A bend bows the string at the fret and the note rides it: thin strings pushed
  towards the thick ones, the low strings pulled the other way, a whole step most of the way to the next
  string. Vibrato shakes the string while the note sounds. Both run on the clock the glow already keeps
  (`HaloMotion`, 0234 D5). With Reduce Motion the string stays still, as the glow does. Releases and
  pre-bends (0288) weren't mocked.
- **The mockup:** the first row's sheet, and *Name the notes on a guitar neck · not taken*, in
  https://claude.ai/artifact/FnmVT9uSJF4o5jwYiQV9Jx (private).

## A shape for a chord named by ear (logged 2026-11-19, from ADR 0308's mockup)

Not in 1.5; when is not decided here. It needs its own ADR, because it touches Name the notes and the
chords lane, and 0225's rule that a label is always the player's word.

- **Why.** A chord named by ear (`PieceLabel.chord(root:suffix:)`) has no shape. Under notes it still
  colours them (0308 D4), but watched on its own it shows only its name and colour (0308 D5).
- **The idea, Tomisin's (2026-11-19).** Show a common shape for it, labelled as one (*"A common shape for
  Am, not necessarily the one played"*) and never saved. **Pick a shape** opens the chord exercises'
  picker (`ChordPickerSheet`, 0103 and 0297) on the chord's root, because *"it's easier to select the
  shape than it is to draw it out"*. The pick is saved as the tap's shape, so it's the player's word.
  `ChordVoicing` is highest string first, as `FrettedNote` is, so it converts directly. It could offer the
  same shape for every tap of that chord in the piece.
- **Not decided:** which shape counts as the common one. The starting suggestion is the open shape where
  there is one, else a barre at the root.

## A bass 10th draws without its 10th (logged 2026-11-14, found building ADR 0297) — in 1.5, item 2b

**✅ Fixed 2026-11-18 on `pocket-446`.** The window now stretches to the shape's reach, at least four
frets and at most seven (`ChordVoicing.displayFretWindow`). Under the old window 50 bass voicings lost a
dot: 16 major 10ths, 18 minor 10ths and **16 shells *root · ♭7 · 10*.** The shell was affected too: its
10th is on the D string, six frets up, the same as the dyad's (the note below said otherwise). Every
guitar shape, the library plus every grip and triad at all twelve roots, still gets four frets
(`ChordDiagramWindowTests`).

**Seen while checking it, not fixed (pre-existing):** at the live size (up to 190 pt wide), a high
shape whose lowest fret is on the leftmost string covers the end of its *n fr.* caption with that
dot. It did with the four-fret window too, and the guitar A barre at 5 fr. does it as well. Moving the
caption would move every high guitar diagram, so it wants its own look.

**As logged:**

`BassChordShape.majorTenth` and `.minorTenth` put the 10th six frets above the root: C on the low E at
fret 8, its E on the D string at fret 14. `ChordDiagramView` draws a four-fret window from the lowest
fret (`ChordVoicing.displayBaseFret`), so only the root dot appears. This happens on every surface that
draws one: the picker's chip, its fret-5 browse picture, and the row of an inserted 10th in the editor.
It is not new with 0297, which only made the chip easier to see under a chosen root. The shell
*root · ♭7 · 10* is fine, because its 10th is on the G string, closer in. A fix probably widens the
window to the shape's span (capped) rather than special-casing bass. Check the guitar diagrams don't
shift when it lands, since none of them span more than four frets today.

## Split the Scales and Arpeggios editors into rows (logged 2026-11-11, follows ADR 0293) — in 1.5, item 2d

**Built 2026-11-20** on `pocket-455-scale-arpeggio-rows`, after Tomisin confirmed on the phone that both
stuttered. It is the rows-only version: Advanced reads as before, and the regroup below stays not
decided. ADR 0293's open item carries the note. What follows is the plan as it was logged.

**Was: ready to pick up.** ADR 0293 (#412) fixed the lag in the Warm-up / Picking / Legato editor by making
it Form rows. The Scales and Arpeggios editors have the same structure that caused that lag, so they
very likely stutter the same way when Advanced opens.

**Why it's worth doing.** Each editor is one `VStack` that
`ConfigureExerciseForm.scaleSection` / `arpeggioSection` and `ExerciseShapeSheet` host as a **single**
Form row. That row holds the `FretboardDrillPreview`, which is a `TimelineView(.animation)` and redraws
every frame. Opening `EditorDisclosure` ("Advanced") resizes that whole cell while it keeps redrawing.
Splitting the picking editor into rows was the fix there: on an iPhone 16 Pro (iOS 26.6, 2026-11-11)
Tomisin found Movement "much smoother". That is by feel, not profiled. Nobody has opened Scales or
Arpeggios Advanced on a device since, so check that they stutter before starting, to be sure the work
is needed.

**What's in them today:**
- **Scales** (`ScaleRunEditor`). The main face has the preview, title, Scale, Root, Layout (guitar
  only, when there is more than one) and Position (when there is more than one). Advanced has Rhythm,
  Octaves (layouts that use octaves), Sequence, Up and back, and "Start from the lowest root note"
  (box only).
- **Arpeggios** (`ArpeggioRunEditor`). The main face has the preview, title, Arpeggio, Root and
  Position. Advanced has Rhythm, Octaves, Up and back and "Start from the lowest root note".
  Arpeggios have no Sequence.

**Decided: the structural move is 0293's D1.**
- Make each body a `Group` of rows with `.listRowBackground(Color.clear)` and
  `.listRowSeparator(.hidden)` inside the editor, as `FretboardRunEditor` does.
- Replace `EditorDisclosure` with `EditorDisclosureHeader`, with its rows as siblings behind
  `if showsAdvanced`.
- Wrap the `#Preview`s in `Form { Section { … } }`, so the canvas shows the rows.
- Once neither editor uses `EditorDisclosure`, delete it from `FretboardEditorChrome`; nothing else
  calls it.

**Not decided: whether the contents regroup the way 0293 did** (Rhythm as a plain row, Up and back
under a path-led header). The rows-only version can keep "Advanced" exactly as it reads now. A regroup
is a separate design call: mock it first, as with 0293's canvas, and if it happens it needs its own ADR
amending 0065 and 0293.

**Checks** (the same as #412):
- Hosted-window snapshots on iOS 26.5 and 18.5, light and dark, Advanced open and closed. Do this for
  Scales on a box layout and on a neck-spanning one, because Octaves and the start-note toggle come and
  go with the layout.
- A throwaway UI test on New Scales and New Arpeggios that opens Advanced and finds its rows. Mind the
  lazy List: swipe until the row exists and is hittable.
- The rendered `ExerciseShapeSheet`, because it hosts both editors too.
- A device check before calling the stutter gone.

**Docs.** Add a CHANGELOG entry. If the regroup is decided, write the new ADR with its back edges.
Figures showing either editor go on the reshoot list.

## A run-editor follow-up ADR 0293 left open (logged 2026-11-11)

- **A small board docked under the title once the full preview scrolls away.** It was in the approved
  mockup, so the run stays in view while you adjust Movement. It needs scroll-position tracking, which on
  the iOS 17 floor means measuring the preview's frame by hand. **Not decided.**

## The metronome records a take (logged 2026-10-30, extends ADR 0069) — in 1.4, item 14 of the final push

Planned on 2026-10-28, not built. The metronome is the one practice screen with a click and no
recorder, and recording yourself playing to a click is the obvious thing to want there. Takes already
ship (ADR 0069 and its follow-ons), and exercise runs already pair a `StandaloneMetronomeEngine` with
a `RecordingController`, so most of this is reuse. It needs its own ADR that **amends 0069**, with
the back edge written into 0069's header in the same commit (C16).

**Decided with Tomisin:**
- **Mic only.** ADR 0069 D1 stands. Through the speaker the mic hears the click, which is the timing
  reference and is wanted here; with headphones the take is just the playing. Mixing the click into
  the file was turned down for 1.4: it needs a new pipeline (an input tap plus latency compensation)
  and amends 0069 D1.
- **Arm, then Start.** A `RecordArmToggle` beside Start, as on exercise runs. The take begins with the
  click, from Start *or* the automator's Start ramp, runs through Pause, and ends at ■ or on leaving
  the screen. Recording mid-click was turned down: the session would have to sit in `.playAndRecord`
  whenever the metronome is open, for everyone, whether they record or not.
- **Leaving the app ends and saves the take.** The click plays on through the lock screen, as it does
  now. On `.background` only, not `.inactive` (Control Center, a banner).
- **Free**, like every take (ADR 0112, 0263).

**How, in outline:**
- `Recording` gets `isMetronome: Bool?`, which partitions with `isStandalone` (never both true), and
  snapshot columns for tempo, meter, subdivision and withdrawal. All optional primitives with no
  declaration default: the shape `JournalEntry` used for ADR 0160's metronome note. Then
  `OwnerKind.metronome` and `RecordingOwner.metronome(MetronomeJournalContext)`, with the snapshot
  taken at take start from the engine's `journalContext`, which has had no caller since ADR 0260.
- Writing `ownerLabelAtTake = "Metronome"` at capture means the Journal caption, `TakeDetailView`
  and the export file name all read it through their existing fallback, with no new branch.
- The Journal's Metronome filter already exists for notes; `bucket(forTake:)` maps the new kind to
  it. The take row shows the snapshot's `summary` ("96 BPM · 4/4"). The archive's `RecordingRecord`
  gets the same fields, as optionals.
- **The take must begin before the click does.** Otherwise the session flips category under a running
  click, the glitch 0069's arm grammar exists to avoid. So Start and Start ramp both go through one
  function that calls `beginArmedTake()` first; `.onChange(of: transport)` fires too late.
- `MetronomeView.swift` is at 395 of 400 lines. Transport and recording move into `+Transport` and
  `+Recording` files, as `ExerciseRunView` did.
- Copy written for other screens reads wrong here: `RecordingRoute.nudge` warns that "the backing
  track in the room is captured too", and `RecordArmToggle`'s hint says "when you start training".
  On the speaker, say the click will be in the take.
- `TakesSheet` lists metronome takes from a `@Query` filtered in memory, not a `#Predicate` on the
  optional (`docs/swiftdata-gotchas.md`).

**When it ships:** the manual's `metronome/screen` figure goes stale. Run `ManualMetronomeShots`
after touching the body. (The earlier gate, "don't merge until 1.4 is approved", went when 1.4 came off
review on 2026-11-02.)

## A take keeps the mic on after you leave the app (logged 2026-10-30) — in 1.4, item 3 of the final push, confirmed on device — **FIXED 2026-11-02** (`pocket-396`)

**Reversed in part, 2026-11-17 (ADR 0304, `pocket-437`):** the screen sleeping counts as `.background`,
so long takes were cut off when the phone locked itself. Leaving the app no longer ends a take; an
interruption still does. The modifier is now `endsTakeOnInterruption`, and the manual's privacy page
says the mic stays live while a take you started records. What follows is the entry as fixed.

**Fixed by** `endsTakeOnLeavingApp` (`RecordControls.swift`), on all six recording screens. On
`.background` (not `.inactive`), and when an audio interruption *begins*, it runs the screen's own
finish, so the take is saved up to that moment. Only the take ends. A freeform block's held
`.playAndRecord` session stays held, because its click plays on and releasing would flip the category
under it. If the mic indicator stays lit after leaving a freeform block mid-take, that hold is the
next thing to release.

**The open question, answered from Apple's documentation rather than the device:** an app with
`UIBackgroundModes: audio` and an active record-capable session keeps an `AVAudioRecorder` capturing
in the background, so the take most likely kept recording audio the whole time. Nobody played one
back after a minute away to confirm it, and after this fix it no longer matters.

**Owed, on the device:** start a take on a loop run, leave the app, and check the indicator goes off
and the take is in the Journal. Then the same on a freeform block with its click on, and a call
arriving mid-take.

What follows is the entry as logged.

Found by reading the code while planning metronome takes, then **confirmed on the device by Tomisin
the same day**: with a take running, leaving Red Moon leaves the mic indicator lit. The manual's
privacy page (`docs/manual/privacy.md`) says Red Moon releases the microphone "as soon as you leave
the screen or send the app to the background", so **that sentence is false in 1.4**. The tuner keeps
the promise: `TunerView.swift:75` stops on `scenePhase`. No take surface reads `scenePhase`, and
nothing in the app observes `AVAudioSession.interruptionNotification`. With `UIBackgroundModes: audio`
and a `.playAndRecord` session, the `AVAudioRecorder` carries on in the background.

- **Not yet checked:** whether the take's file keeps capturing audio the whole time it is in the
  background, or only holds the mic open. Play the take back after a minute away to find out. The fix
  is the same either way.
- **Surfaces:** loop run, exercise run, freeform block, ear training, improvise, and the Journal's
  *Record a take*. Each makes its own `RecordingController`.
- **Fix, not decided here:** finish the take on `.background` on each screen, or once inside
  `RecordingController`. The metronome entry above does it for the metronome. The FAQ makes no
  background claim, so only the privacy page depends on this.

## A new Apple Account can be welcomed back (logged 2026-10-27, ADR 0256 D4) — in 1.4, item 4 of the final push — **FIXED 2026-11-02** (`pocket-397`)

**Fixed:** `PlanStore.refresh()` now walks `Transaction.all` on every refresh that finds nothing owned,
never latching. **There is no automated test.** An `SKTestSession` test was written (buy, refund, clear
the transactions, which is what a new account looks like to the app, then refresh). It never reached the
code: with `RedMoon.storekit` in the test bundle, `xcodebuild test` on the iOS 26.5 simulator logged
`[SKTestSession] Error saving configuration file: SKInternalErrorDomain Code=3` and every
`buyProduct` threw `notEntitled`. It was dropped rather than debugged, because a test red locally and
green on CI's iOS 18.5 would be worse than none. The change is one condition of StoreKit I/O with no pure
rule to pull out. **Owed:** the real account switch on the device (`run-device.sh -s`).

What follows is the entry as logged.

Seen in the 1.4 sandbox pass, on the device: after one sandbox account had bought and lapsed, a fresh
one, signed in without quitting the app, got the wall's welcome-back headline (*"Everything you made
is still here."*) beside its own free week. The free week was right; the headline wasn't.

- **Cause:** `PlanStore.hasBoughtBefore` latches. `refresh()` sets it to `true` and only ever asks
  `Transaction.all` again while it is `false`, so it never goes back when the Apple Account changes.
  It lives in memory, so quitting the app clears it.
- **Who sees it:** someone who changes the App Store account while Red Moon is open, after an account
  that bought. Rare. App Review starts from a fresh launch.
- **Fix, not decided here:** ask `Transaction.all` on every refresh while the plan is off, one walk
  of a short history, instead of only until it first says yes. Not `Storefront.updates`: the two
  sandbox accounts were both in the UK, so no storefront changed. A test has to sign one account out
  and another in; `PlanStore` reads StoreKit directly, so this may need a StoreKit-testing session
  rather than a unit test.

## Chord flourishes past one note (parked 2026-10-04, ADR 0252)

ADR 0252 lets a hammer-on or pull-off in a chord move one note, the one on the string tapped, with the
rest held, and *The whole chord moved?* moves them all. Tomisin asked for *"back to basics, cheapest
but most effective"* after a first mockup that did more. Parked, **not decided against**:

- **Several notes, each with its own start** (keep tapping, then Done). The most complicated part of
  the first mockup; one note covers the chords Tomisin plays. The rule already allows several moving
  notes that share a join and a direction (`NeckJoin.leadInsFit`); only the gesture is missing.
- **Trill.** Most of the cost is a new stored key, a tab mark, a drawing, a glow and a gesture. The
  first mockup's frets were wrong too: a chord trill runs between the barre and the chord note. Until
  then, write it as a hammer-on, then pull-offs and hammer-ons on single notes.
- **One note sliding inside a held chord.** A slide moves the whole chord (*"a hand slides the shape,
  a finger hammers"*). The rule would keep one that was stored; nothing makes one.
- **Working out a start from the barre** instead of tapping it. It gets the minor-to-major hammer (a D
  shape barred at 5, its B going 6→7) and the m7's middle finger (Dm7 from the A string, B 6h8 / 8p6)
  wrong. Don't propose it without an answer for both.
- **Joins from a chord to a single note** were already out under 0227 D10.

## The Legato template needs a review (parked 2026-10-04, ADR 0251)

Tomisin, after trying ADR 0251 on the device: *"I feel like this template will need a review at some
point but for now, this is good enough."* No specific complaint was named, so a review starts by
asking what felt off, not by building.

What 0251 settled, so a review doesn't reopen it by accident: the joins are **worked out** from the
frets by Name the notes' rule (`NeckJoin.direction`), keyed off the template and never stored; they
draw only on the step being played; the starter figure is 1-2-4-2 at the 5th fret, restated, **in
quarters**, because sixteenths went by too fast to follow.

What 0251 left out, **not decided against**, and the likeliest places to look:
- a **tab line** under the run (`5h6h8p6 …`), so the joins read without watching it walk;
- the **heard-note glow** that moves the way a note was played (`HaloMotion`, ADR 0234);
- the joins **at rest**: today a still board (animation off, Reduce Motion) shows none, and only
  VoiceOver reads them;
- whether Legato should keep sharing the warm-up family's run editor at all, or get controls of its
  own (trills, one-string figures, three notes a string);
- the draw-your-own slot strip, which shows no joins because its width budget can't fit them.

## Put received loops onto a song you already have (logged 2026-12-10, ADR 0355) — **BUILT as ADR 0395**

What it left, in the order it's worth doing:

1. **Songs inside a routine.** A song that comes with a routine still lands as a separate one, so the routine's loop blocks
   ask for a recording the student may already have. For a song that's surely theirs and the same length, a line on **Add
   this routine?** could say *Uses your Binta*, on, with only the loops the blocks play going on it, and the blocks would play
   at once. It amends 0236 D6, which never binds a block to anything in the receiver's library.
2. **Choosing the song by hand**, from **Add this song?**, for one the match doesn't notice. The two screens after it exist.
3. **The sender's tempo and 1**, offered when the player's song has none.
4. **A recording at another speed.** It would need two points lined up instead of one.

## A *Receive a song…* door in the song library (parked 2026-10-01, ADR 0236)

A song someone sends arrives as a `.redmoonpractice` (a `.redmoonpack` before ADR 0355). Tapping it
wherever it landed opens Red Moon, but
there is no in-app way in from the **song library**: the only file picker is **Receive a routine…** /
**Receive an exercise…** under Practice, which takes any Red Moon file (the host reads the kind and
says where it went). So a song sitting in Files is fetched from the Routines screen — it works, and
it's an odd place to look.

What it would take: one item in the library's options menu calling the existing
`practiceFileImporter` (`RoutineLibraryView+Receive.swift`) and `\.receivePracticeFile`, the same as
the other two doors. No new reading path. The owner chose to leave it off for now (2026-10-01).

## `uk-site` needs a route for `/redmoon/manual/references` — **DONE 2026-09-11** (logged 2026-08-17)

> **Closed by uk-site #74 (`e51ece1`, ADR 0217), noticed 2026-10-07.** The site now renders every manual
> page from its markdown through one `[...slug]` route, so `references` has had a page since then.
> It's listed in `content/manual/index.json`, which `export-manual.py` writes from the spine, so the
> nav isn't a hand-kept list either. The site build fails on a broken link, so the four pages that
> link to it can't 404 quietly again. The entry below is kept as it was logged.

**One page of the user manual currently has no way to be read.** ADR 0167 added
`docs/manual/references.md` ("Where you learned it"), and this repo is the canonical author of the
manual while the `.co.uk` site is only a rendering target — **one markdown file, one route, no
exceptions** (`docs/manual/README.md`). The route half of that contract lives in the *other* repo
and was not added, because it cannot be: it is a separate codebase.

Until it exists, four manual pages (`exercises`, `songs`, `looping`, `routines`) plus three
reference-wing pages link to a page that 404s. Nothing in this repo can detect that —
`check-manual.py` validates markers, citations and quoted source, and has no opinion about whether
the site renders a file.

What's needed:

- A route at `/redmoon/manual/references` rendering `docs/manual/references.md`, alongside the
  nineteen that already exist.
- The manual's **index/nav** on the site updated. Worth checking whether it mirrors the spine order,
  which changed in the same commit: the pages are now grouped under **the audio half** / **the
  session half** / **around both halves** / **the rest**, with `references` deliberately in neither
  half. If the site's nav is a hand-kept list, it is a second place that ordering lives and will
  drift.
- ⚠ `uk-site` **auto-deploys to prod on every push** — see the `redmoon-marketing-site` note. There
  is no staging step, so the route and the nav change want to land together.

Not blocking the app: nothing in the build reads this. It blocks *the manual being complete*, which
is the deliverable ADR 0165 defines.

## The song map — a whole song as a jigsaw of its loops (parked 2026-09-27, ADR 0225)

**Taken up 2026-09-28 as ADR 0232, *Map the song*, building on `pocket-339-map-the-song`.** The entry
below is kept as it was parked.

Each transcribed loop is a solved piece; the player's own chart of the song is the finished picture,
drawn from the pieces and never edited apart from them. Parked on purpose as a future update for
existing players. **The design note is `docs/plans/song-map.md`**: what's decided, what's open (where
it lives, the unprepared song, section repeats, export vs hosting, the name), and the one schema
addition it needs (a `Starts a section` switch on `Marker`). Mockup:
https://claude.ai/artifact/B9cjgdgZDxNfy6J2R5uqPU

Cheap to pick up because ADR 0225 already stores what the map reads: every piece a player saves
from 0225 onward is on the map the day it ships.

## Three doors ADR 0218 left closed (parked 2026-09-15)

*Use a progression* shipped with progressions written in the builder. Three follow-ons came up while it
was designed and were deliberately left out:

- **Save a drill as a progression.** A drill whose chords are all standard shapes could be turned into
  steps in a key from its editor. The conversion needs a tonic the drill doesn't store (ADR 0086 removed
  the key), so it would have to ask for one — and a drill holding custom voicings has no exact answer.
  The builder already covers writing the same chords by name, which is why this waited.
- **Transpose a drill in place.** The sheet moves a *progression* exactly because it is steps; a drill is
  shapes. Moving one means re-fitting each chord, and the 2026-09-12 design pass showed that a re-fit
  custom voicing is a guess the player has to audit. If it comes back, reuse `ProgressionResolver` for
  the standard chords and say plainly which ones it couldn't move.
- **A capo.** Keeps every shape — custom voicings included — and changes the key, which is the one move
  that is exact for a drill. Needs a capo concept the app doesn't have: the diagrams, the run screen and
  *Hear* would all have to know the neck is shortened.

## Merging two custom skills (logged 2026-09-11, ADR 0216 D7)

A player can make *Live looping* on Monday and *Looper* on Friday, mark drills with both, and have
no way to say they are one skill. Today the answer is to delete one — the delete confirmation says
how many goals, drills and loops it's on — and re-mark those by hand. Case-folded name uniqueness
(`Labels.canonical`) stops the exact-duplicate case at write, and restore already folds a same-named
skill onto the existing row, so the mechanism a merge needs exists: `CustomSkillStore.delete` is a
strip over every holder, and a merge is the same pass writing the survivor's id instead of removing
the loser's. What isn't decided is the surface (a *Merge into…* swipe action beside Edit and Delete?)
and whose description survives. Not started because nobody has hit it yet.

## The manual has no page for the Oracle (logged 2026-09-05, ADR 0187 S1) — now **correctly** absent

> **Superseded in its urgency by ADR 0211 (2026-09-10), not closed.** The Oracle's door is shut, so
> a manual with no page for it is now *accurate* rather than incomplete — ADR 0165's rule is that
> the manual says what the app says, and the app currently says nothing about the Oracle. The page
> is owed again on the day the door reopens, and it should be written **then**, against whatever
> register lands: a page written now would document prose that is going to be replaced, and its
> figures would be shot from a screen no player can open. The half already done was undone in the
> same change — `reference/home-and-library.md` now names `Learn` as holding `Toolkit` alone.

ADR 0187 S1 shipped a new screen and a new Home section, so the manual's spine wants an `oracle`
page — *what a reading is, what it will never tell you, and why there is one a week*. The half that
could be done without figures **has** been: `docs/manual/reference/home-and-library.md` now names
the **Learn** section and both its cards, so the reference wing is not lying about Home.

The page itself is deliberately deferred rather than forgotten, for two reasons that are both about
not repeating a mistake already in this file:

- **A page is not ported until its figures are current** (`docs/manual/README.md`), and the Oracle's
  figures need a shoot — at minimum the Learn section, the gate stating a next-reading date, and a
  drawn reading with a quoted note in it. `PocketShootUITests` is the harness; the reading's content
  depends on seeded practice history, so the states are not free.
- **The site route problem above is unresolved.** Adding an eighth page that links to a `.co.uk`
  route nobody has written would widen the very gap the BLOCKING item describes.

Worth doing together with that item, and with a shoot run, rather than as a prose-only page.

## The Oracle's register is unsettled — the mechanism is built, the voice is not (parked 2026-09-10, ADR 0187 S1a)

> **⛔ The door is now closed (ADR 0211, 2026-09-10).** The Oracle's tile is drawn `.hidden()` on
> Home, so no player can reach any of this; the code, the guards and the nine test files all stay in
> the tree and `OracleUITests` still walks the screen through a launch argument. **This item is what
> reopens it** — when a drawn reading sounds like something a person would say, `learnRow` loses one
> condition and `PocketLaunchUITests.testTheOracleIsNotReachableWithoutItsDoor` is deleted. Nothing
> else has to be rebuilt. Do not reopen the door as a side effect of some other Home change.

**S1a is shipped and the prose it produces was rejected on reading it.** D22's shape mirror, D23's
`OracleFocusGuard`, the span/sitting/step-down derivations and their tests are all in. What came out
reads like an engineer describing a data structure:

> The week of 29 Aug to 5 Sep. You worked on Bend study, Chorus turnaround and Chromatic warm-up.
> Chorus turnaround: 4 runs at 34 seconds, then on 31 Aug you took it to 6 seconds, and 9 runs since.

Every sentence passes D12, D22 and D23. The register is the defect, and no guard has an opinion about
register — the guards say what may not be said, never how it should sound. **Do not tune this by ear
in another pass**; that is what produced the above. The parked question is what a guitar teacher
actually says to these facts, and it wants research before it wants code.

Three things any pass at it inherits:

- **The two variables are already collected and deliberately unreadable.** `Profile` carries
  `ArtistExperience` (*justStarting / fewChords / comfortable / aWhile*) and `MusicGenre` from
  intake, and `OracleContextSource+Store.swift` fetches `Profile` **not at all** — D6 R3, *the way
  to keep a field from crossing is to not read it*. So "vary the register by level and genre" is an
  ADR-level decision, not an implementation detail. The shape that keeps R3 intact: the payload
  stays structural, and **the client picks the words** from a register table.
- **Teachers grade; this app never does.** ADR 0070, D12, and directions §1 (*the Oracle may explain
  the app; it may not teach the instrument*). Any corpus of real teaching talk is mostly diagnosis
  and prescription — the two things this feature has closed off — so a collected corpus needs a
  filter before it yields anything usable.
- **The stimulus nobody has ever had to respond to.** A teacher in a lesson is answering *sound*;
  the Oracle is answering a week of structured facts with no audio. Eliciting sentences from
  teachers against the app's own observations is likelier to produce the register than gathering
  lesson material, and carries no copyright surface. Run `third-party-reference-ingestion` first if
  any third-party material is collected at all.

Deliverable when it resumes: a register spec in `docs/research/`, whose sentences become fixtures the
existing guards run against — **not** a report. D17's eval fixtures are still blocked on this, and
they must be recorded against whatever register lands, not this one.

## ~~The beta grant needs a structural guard~~ — **CLOSED by deletion** (logged 2026-08-23, closed 2026-09-10)

**The guard is moot: there is no longer a grant to guard.** The whole closed-beta entitlement path
came out ahead of the 1.3 submission — the receipt probe, `confirmBetaGrantIfNeeded()`,
`betaDiagnostic`, its footer row in `ProSettingsView`, and `betaGrant` as an input to `resolveIsPro`.
`pocket-273-beta-grant-unconditional`, the branch this item was really about, is deleted local and
origin. See `docs/plans/beta-testing-plan.md` for the exit note.

⚠ **The correction this item carried is worth keeping, because the mistake it records was mine.** As
originally written the heading said the grant was a `main` risk, and it was not: on `main` the grant
was sandbox-gated, so a production receipt got nothing and a release cut from `main` was always safe.
The unconditional form — true in every non-Debug build, with a `TODO(beta)` comment as the only thing
in the way — existed **only on that branch**, from which build 6 was cut. A backlog item that names a
branch risk in `main`'s voice reads as a release blocker for weeks and stops nothing. **Check ancestry
before writing a risk down**, and say which ref it lives on.

The CI check this item asked for — fail the build when an entitlement path is reachable under a
Release configuration — is **not** being written, and that is the deliberate answer rather than an
omission. It would have exactly one thing to catch, and that thing is deleted. If a
Release-only entitlement shortcut is ever added again, the rule from the beta plan is the one that
applies: a Release-only code path needs a Debug-testable decision and a way to see it from the
outside. A lint rule is the third-best version of that.

## ~~`Song+Sample.swift:9` still ships "Little Wing" / "Jimi Hendrix"~~ — **FIXED** (logged 2026-08-23, verified closed 2026-09-10)

~~Two lines, and the one site the rename missed. The seeded songs were renamed to `(Cover)` titles by
Jack Trader; `Song.sample()` was not, and it has **no `#if DEBUG`**, so ADR 0158 puts a real artist's
real song title into every fresh install.~~

**Verified closed against the source 2026-09-10, during the ADR 0211 release pass.** `Song.sample()`
reads `title: "Slow Bend"`, `artist: "Jack Trader"`, `album: "Demos"`, and the collections are
*Slow blues* / *Bends & vibrato*. What survives is only the **doc comment above it**, which narrates
the old state in the past tense on purpose — *"It used to be 'Little Wing' by Jimi Hendrix…"* — so a
grep for the artist's name still hits this file and reads like an open bug. It is not one; the
comment is the record of why the fields say what they say. ⚠ A backlog item can go stale in the
direction of *already fixed* as easily as the other way, and this one sat open for eighteen days
while reading as a legal risk. Check the source before promoting an item like this to a blocker.

## Accessibility has never been walked (logged 2026-08-23) — **the mechanism is built, ADR 0213**

114 of 478 files carry an `accessibilityLabel`, so the coverage is deliberate rather than accidental
— but there is no evidence anyone has run VoiceOver or AX-size Dynamic Type against the transport,
which is the screen where a mislabelled control costs the most.

Cheap relative to building it: the shoot harness already drives every screen and can dump the
accessibility tree, so the audit is mostly reading what it produces.

> **The guess above was right, and the count in it was already stale — it is 166 of 613 for any
> `.accessibility*` modifier.** `POCKET_SHOOT_AX=1` on the shoot plus `scripts/ax-audit.py` is
> exactly the "mostly reading what it produces" this describes. **Pass A is built and Passes B and
> C are owed** — see below. The item stays open until a person has held the phone.

### What the first real run taught, kept because the script now depends on it

Three screens produced **93 findings**, and almost none were defects. Two rules had to be narrowed
before the report was worth reading, and the narrowing is the interesting part:

- **A checker that reports everything reports nothing.** Read literally — a target under 44pt in
  *either* axis — A3 returned 77 hits across three screens: disclosure chevrons, the `Red Moon`
  wordmark, segmented-control segments, the Back button. Nobody scrolls past 70 non-defects to
  reach the six real ones. It now takes **both** axes and no images.
- **Geometry is not parentage, and the difference is where screens layer.** XCUITest exposes the
  glyph inside a button as its own element, so suppressing anything drawn inside a labelled control
  removed that noise — and also removed **two of the automator's three unlabelled number fields**,
  because the metronome is presented over Home and those fields fall inside the rectangle of
  `JUMP BACK IN, …`, which is still in the tree behind it. A report showing one of three reads as
  complete. Suppression is now limited to **decoration** (`image`, `staticText`); a same-type escape
  hatch for "the same control exposed twice" was tried and reintroduced the same bug for buttons.

### Owed

- **Pass B — VoiceOver on a real device.** Nothing automated can hear focus order, swipe order, or
  whether a label reads like a sentence (ADR 0213 D3). Order: `RoutinePlayerView` /
  `RoutineSessionPlayer` first, then the run screens, then the song player, then Home. (The paywall
  was on this list until ADR 0237 removed it.)
- **Pass C — the AX-size sweep. RUN 2026-09-10, and the run is the finding.** All **8 of 8 passes
  failed** and **nothing was filed**, against 4 of 8 at the default size. The evidence came from the
  11 screenshots XCUITest captures at the moment of a failed tap, still inside
  `shots-ax-size/runs/*.xcresult` — `xcresulttool export attachments` gets them out. **Read the
  pictures before believing the logs**: messages like *"in the tree but never became hittable"* read
  as layout collapse and are mostly the harness's ten-swipe budget against a screen fitting two rows.

  What the pictures actually show: **Settings and the metronome scale correctly** — rows grow, text
  wraps, `Appear-ance` hyphenates, nothing overlaps. `DesignTokens.futura(_:relativeTo:)` is doing
  its job, and that is why the failures are isolated rather than systemic. Three real defects:
  the metronome's **TAP buttons truncated to a bare `…`** (`.frame(width: 56)` — **fixed**, ADR 0213
  D6's width twin); **chord names truncate** (`Fmaj7 (no bar…`, which loses the distinguishing part);
  and **chord cards clip** their grid once the name takes three lines.

  **Owed before Pass C can be re-run usefully:** raise the scroll budget when
  `POCKET_SHOOT_CONTENT_SIZE` is set. Ten swipes is tuned for ~6 rows a screen; at AX-XXXL it is
  about two, so a reachable row reads as absent and the pass files nothing.

  ⚠️ **The sweep left the simulator at `accessibility-extra-extra-extra-large`, and the next
  `PocketAll` run failed 10 UI tests because of it** — *"Exercises library row missing"*, *"Practice
  row missing from the Settings hub"*. Nothing in that output mentions text size; it reads exactly
  like the change under test broke navigation, and it cost a full re-run to find. `shoot-manual.sh`
  now sets `content_size` **unconditionally** (defaulting to `large`) and restores it on a `trap …
  EXIT`. **A device-wide setting a script raises is a setting that script owns.**
- **A full-app Pass A — ~half done, 2026-09-10.** 20 screens now carry a dump (the song player,
  loops, sessions, goals, the empty and missing-audio states, the bare first run) where three did.
  **The other half is blocked on the shoot, not on the audit:** four of eight passes — `base`,
  `library`, `exercises`, `routines` — failed on a full cold run, and a failed pass files nothing.
  The failures are four unrelated navigation and state problems (*"tapped 'Exercise details' and the
  detail sheet never appeared"*, *"nothing in the frame had a label beginning 'File, WAV'"*, *"never
  brought 'the Add a collection row' into the frame in 10 slow swipes"*, *"no matches for 'Skip to
  next block' IN identifiers"*). **Whether the tree dump itself perturbs the timing is not yet
  known** — it walks up to 800 elements per capture and these tests race timed subjects. The
  diagnostic is one failed pass re-run without `POCKET_SHOOT_AX=1`, then the same on `main`.
  Until that runs, this is also an open question about the **manual's** figures, not only the audit's.

### What the full-app run returned, and why the number is not the finding

**120 findings, 5 defects.** All five were unlabelled text fields — three name fields and the routine
description — plus one decorative glyph read aloud as `1.circle`. All are fixed; the name-field fix
went into `ClearableTextField` itself, so it covers every use rather than the two the run happened
to see.

The other 115 are the three over-report classes now written into **ADR 0213 D9**: children of a
`.combine`d row, `Toggle`'s separately-rendered title, and the screen left in the tree behind a
presented sheet. **None can be told from a real defect by geometry**, which is why the report stays
noisy and A1 findings now print the labelled text beside them — enough to recognise a `Toggle` without
opening Xcode.

**Do not read the count as a score.** A tool that over-reports by 20:1 measures where to look, not
how the app is doing.

### Advisory findings not acted on, with the reason

- **Nine controls under 44pt in both axes**, all on the metronome: the six 32×32 automator nudges,
  the 36×36 save-as-exercise bookmark, and the toolbar's 39×36 `Settings` and 41×36 journal buttons.
  Growing them is a **layout change** — the nudges flank a fixed-width field, and the toolbar pair
  is laid out by the system, whose own hit area is larger than the glyph frame the dump measures.
  Wants eyes on the screen, which is Pass B.
- **Dynamic Type, from source and not yet seen failing:** 16 hard-coded `.font(.system(size:))`
  sites and 33 remaining fixed `.frame(height:)` sites. The sub-10pt glyph text in the fretboard and
  strum editors (`size: 5`–`size: 9`) is a **design question** — it is already near-illegible and
  scaling it would break the boards it sits on — not a mechanical fix. `PracticeRunStyle`'s shared
  run-screen pill was fixed (0213 D6); the rest waits for Pass C to say which actually clip.

## Relink dead ends — `LoopRunView` and `SongPlayAlongView` (logged 2026-08-23, ADR 0182 §6)

**Becomes blocking if the backup exclusion ever ships as a default.** Not before.

When a song's audio can't be found, the waveform screen offers *Find the file* and `SongDetailsSheet`
offers a replace. The other two practice surfaces offer nothing: `LoopRunView` shows a disabled
button and `SongPlayAlongView` a caption, both dead ends with no repair path from where the player
actually is.

ADR 0182 D3 ships *Keep songs in backup* **defaulting on**, so a missing copy stays rare and this is
liveable. The moment that default flips — which ADR 0148's own reasoning says should not happen
lightly — a restored device is full of songs needing a relink, and two of the four places a player
meets one have no way to do it. Widen the door first.

## An importer to close the export loop (logged 2026-08-23, ADR 0181)

Export shipped without import, which is half a loop, and the manual says so plainly. A merge-vs-replace
importer with id collisions and cross-version schemas is its own ADR. `schemaVersion` in
`practice.json` is the seam that keeps it possible; nothing reads it yet.

Worth pairing with a reconsideration of the **schema freeze** (2026-08-07). The freeze exists because
a bad migration is unrecoverable — which stops being true for anyone holding an archive.

**Sharpened 2026-08-31: this is only half of "import".** What is described above is *restore your
own archive*. The other job is **receive someone else's** — a teacher's routine, a friend's
exercise — written up under *Practice support — five ideas with no home yet* (item 2). It is
one-unit, always additive and never destructive, which makes it the **easier** of the two despite
being thought of second, and it shares an encoder with *A routine cannot be given away* (Routines
item 4). Deciding which of the two ships first is now an open question this entry cannot answer
alone.

**Answered 2026-09-03: receive shipped first** (ADR 0188 S2), for the reason above — it needed no
zip reader, no merge rules and no destructive path, so it could be built and tested against a file
S1 already wrote.

**CLOSED 2026-09-03 by ADR 0188 S3.** `Settings ▸ Your data ▸ Restore` reads an archive back in. The
zip reader is ours (D8), stored and deflate only, refusing encryption, spanning and ZIP64 by name,
and tested against archives the real exporter wrote rather than a fixture — because the export's zip
method is now part of the file format. The merge is uid-skip and additive (D1, D6), which makes a
restore idempotent. `schemaVersion` has a reader: `SchemaVersionGate`, shared by both doors.

Two things the entry above got wrong, kept here because the reasoning is the useful part:

- **The attachment leaf-name rewrite never happened, and should not have.** D7 assumes a minted uid;
  a restore preserves uids, so `<uid>.<ext>` is unchanged and a colliding name would mean a colliding
  uid — which the owner's skip has already handled. The rewrite belongs to the *receive* door, which
  does not carry attachments today. D7's other half (row before file, or the orphan sweep collects
  it) applied in full and is what `RestoreCoordinator` is ordered around.
- **Song audio was never in the loop to close.** An archive carries take audio and reference
  pictures, not song files — they are the player's own imported media (`SongRecord.audioFileName`).
  So a restored song comes back with its loops, markers and grid and needs relinking (ADR 0152), and
  the preview says so before the restore rather than leaving it to be found on play.

**The schema freeze reconsideration is now ADR 0189** (proposed 2026-09-04), which replaces the
freeze with criteria rather than lifting it: a destructive change must argue that additive cannot do
the job, ship a migration tested against a store the *previous* build wrote, and be verified on a
device. Writing it turned up that ADR 0188's argument was stronger than the code supports — the
restore door is unreachable after a failed migration, because `.modelContainer(for:)` traps, so the
recovery path is delete-and-reinstall rather than opening Settings. **This entry is closed;** 0189
carries what is left.

## A folders door on Home (parked 2026-09-09, ADR 0210)

Folders (0210 S1) are reached through **Practice ▸ Exercises** or **Practice ▸ Routines** — three
taps from Home to a folder you use daily. A rail or a tile on Home would be one.

**Parked deliberately, twice over.** ADR 0197 has just cut Home to six tiles precisely so that what
*changes* is not competing with a fixed menu, and a folder rail is more of what changes. The larger
cost is hidden in D3: folders are **one namespace across two libraries**, so a folder tapped on Home
has to open the exercises in it, the routines in it, or a combined folder-first view — and no slice
of 0210 builds that third thing. A door is therefore not a small addition; it is a screen.

Revisit after living with S1. If the three taps do grate, the likely answer is a rail that appears
only once a couple of folders exist — the progressive disclosure the instrument filter already uses
— and the third screen is the decision to make first, not the rail.

**What would tell us:** `folder_created`'s `depth` (0210 D13). If nobody nests, the walk is cheap and
a flat rail is easy; if people do nest, a Home door needs to answer "which level" as well as "which
library", and is more expensive than it looks.

## The analytics sample list should live next to the enum — **DONE 2026-09-10** (logged 2026-09-09, ADR 0210)

`AnalyticsEventTests.everyEvent` is a hand-maintained list standing in for the exhaustiveness
`AnalyticsEvent` cannot have (it has associated values, so it is not `CaseIterable`). Its own header
says the failure mode plainly — the three assertions can catch a case being *removed from the list*
and can never catch one being *added to the enum and never listed* — and ends: *"If this happens a
third time, the fix is to move the sample list next to the enum it samples."*

**It has now happened a third time.** ADR 0209's `exercise_received` was added to the enum and never
listed, and it was still unlisted when 0210 came to add `folder_created` — found the same way, by
counting. Both are pinned now, and the count assertion reads 18.

The fix its own header asks for: move the sample array into `AnalyticsEvent.swift` as a
`static let everyEvent`, so adding a case and forgetting the sample are one edit in one file rather
than two edits in two targets. A `#if DEBUG` guard keeps it out of a release binary if that matters.
Cheap, and the next miss is otherwise silent for however long it takes somebody to count again.

> **Done, on `pocket-315-analytics-sample-list`.** `AnalyticsEvent.everyEvent` is now a `static let`
> three lines below the cases it samples. **No `#if DEBUG`** — eighteen enum values carrying no
> strings cost nothing in a release binary, and `RecordingSink` next door already declines the same
> guard for the same reason: a conditional is one more way for two things to disagree.
>
> **A fourth instance was found while fixing the third, in the same file.**
> `testTextValuesAreOnlyEnumRawValues` enumerated `PaywallTrigger`'s reporting names as **six string
> literals**; `reportingName` returns **nine**. `received_exercise`, `home` and `launch` were
> missing, and `.launch` is genuinely emitted by `PaywallHost` on every locked cold launch. Nothing
> failed, because the event samples exercise only two triggers — so seven of the nine had never had
> their payload inspected by any test at all. Now `PaywallTrigger.everyTrigger` sits beside *its*
> cases, the permitted set is read from it, and `testEveryPaywallTriggerEmitsOnlyPermittedText`
> builds both paywall events from every trigger. That is the assertion whose absence hid this.
>
> The generalisation, since this is four for four: **a list of literals describing an enum drifts,
> wherever it is kept.** Keeping it in the same file as the enum does not make it correct — it makes
> the miss visible to whoever is already editing.

## A restore door that survives a failed migration (logged 2026-09-04, ADR 0189)

`PocketApp` builds its store with `.modelContainer(for:)`, the SwiftUI convenience, which **traps**
if the container cannot be created. So a migration that fails is not an error the app reports — it
fails to launch, every launch, and *Settings ▸ Your data ▸ Restore* is unreachable at exactly the
moment it exists for. The recovery path today is delete the app, reinstall, restore into the empty
library (ADR 0188 D6's two deliberate steps, arrived at the hard way).

Build the container by hand with `do`/`catch` and, on failure, boot a bare screen offering *Restore
from a copy* into a fresh store. That converts delete-reinstall into one tap.

**This is the change that would justify lifting the schema freeze outright** rather than replacing it
with ADR 0189's criteria. Not scheduled: it touches app startup, wants its own ADR, and should be
weighed against how often the state occurs — which, so far, is never.

## An archive the player did not have to remember to make (logged 2026-09-04, ADR 0189)

Every recovery story ADR 0181 and ADR 0188 built rests on the player having exported, which is manual
and opt-in. The players a bad migration would hurt most are the ones who never did.

A periodic reminder, or an automatic archive on version change, would close it. Neither is small:
storage (an archive is as large as the library), iCloud, and the privacy questions that come with
writing a full copy somewhere the player did not choose. `archive_exported` (ADR 0188 S3) is the
first evidence about whether this matters — if exports are common, this is a nice-to-have; if they
are rare, ADR 0189's D5 precondition is not really met and the freeze arguably should come back.

## An automatic orphan sweep (logged 2026-08-23, ADR 0182)

ADR 0182 ships *Reclaim space* as a manual action deliberately: a delete the player did not ask for
and cannot see is the wrong first version, especially while the referenced set is only as good as the
fetch that feeds it. Once the manual sweep has been observed doing the right thing on real devices,
running it on launch or in the background is the obvious follow-up.

## Practice support — five ideas with no home yet (logged 2026-08-31)

Came out of a *"what else could we add that supports practice?"* pass over
`docs/backlog.md`, `docs/positioning.md` and the journal code. Seven directions surfaced; three
already had entries here and were amplified in place rather than duplicated (see the pointer lines
on *An importer to close the export loop*, *A filter on the list screens*, *A song whose tempo
changes at a section*, and Routines item 4). These five were recorded nowhere.

**None of this is scheduled.** Each is written to be pickable cold: the gap, the file that proves
it, and the decision that would break it.

Two invariants every one of these is bound by, stated here once rather than five times:

- **ADR 0070 / no-shame** (`docs/positioning.md` §3) — the app never grades the player *or their
  habits*. No streak, no consistency score, no "on track". `scripts/check-manual.py` C7 has been
  enforcing this on the manual for months.
- **The multiplier thesis** (`docs/positioning.md` §1) — we own what happens between opening a
  resource and being able to play the thing, and never ask the player to move their material or
  their learning here.

**Not on this list, and no longer pending: image attachments.** They were Phase 2 of an Accepted ADR
whose Phase 1 had shipped, and they **shipped 2026-08-31**. See the *Image attachments*
entry further down for what was decided.

### 1. The journal is written but not reviewed — **ACCEPTED as ADR 0190** (2026-09-04)

**Decided 2026-09-04** (branch `pocket-295-a-journal-you-can-review`), once the matcher gate below
opened. `docs/decisions/0190-a-journal-you-can-review.md` takes findings 1–3 and answers them: a
**pin** on both notes and takes (a pin, not a favourite — the entries worth keeping are often records
of a bad week), an **owner-kind** filter, and a **jump to a date** that scrolls rather than filters.
Three things this entry assumed were settled the other way:

- **The heatmap is rejected**, not reused (D9). It would mean *minutes practised* one screen away and
  *entries written* here, and shading a month by how often you wrote grades a habit the app asked for.
- **An entry-kind filter is deferred** (D5), because `EntryKind.default` is `.note` — a filter over it
  would mostly separate "picked a chip" from "didn't".
- **An orphan cannot be filtered by kind at all** (D6), and this is a finding: ADR 0151 keeps
  `ownerLabelAtEntry` but nothing records *which* of loop/exercise the entry had been, so `ownerKind`
  returns `.orphan` for both. An `ownerKindAtEntry` snapshot would fix it for future entries only —
  **logged here, not built** (see below).

ADR 0190 also answers this file's standing **persistence** question for one screen: a filter may
persist exactly when the screen shows, unopened, that it is in force (D8).

Original note follows.

*Highest value of the five, and the cheapest: several small additive changes over a model that
already holds the data.*

Authoring is thoroughly covered — ADRs 0038 · 0058 · 0100 · 0143 · 0155 · 0160 · 0175. **Reviewing
is not.** Four findings:

- **A `JournalEntry` cannot be pinned.** `Exercise.isFavorite`
  (`Pocket/Core/Models/Exercise.swift:273`), `Loop.isFavorite` (`Loop.swift:97`) and
  `Routine.isFavorite` (`Routine.swift:40`) are each `Bool = false` — the additive-with-default
  shape the **schema freeze permits**. After a year the two entries that mattered are buried under
  the routine ones and the player has no way to mark them. **0070-safe by construction**: the
  player marks it, the app never does. A *Pinned* scope falls out of it for free.
- **The scope picker is blind to five-sixths of the model.** `JournalTimeline.Scope` is
  `all, notes, takes` (`Pocket/Core/Models/JournalTimeline.swift:39-40`) while
  `JournalEntryOwnerKind` carries **six** cases — exercise, loop, session, standalone, metronome,
  orphan (`JournalEntry.swift:8-24`) — and `kindRaw` / `EntryKind` (`:85-97`) is a **second,
  independent** axis that is also uncaptured. *"Just my session notes"* is unaskable.
  ⚠ Note the trap before reading precedent into it: `searchHaystack` folds "metronome" in as a
  typeable term (`JournalTimeline.swift:92`), so exactly one kind is filterable **by accident**.
  That is not an affordance.
- **There is no way to jump to a date.** The timeline is day-grouped and ordered `newest` or
  `oldest`, nothing else (`Pocket/Features/Journal/JournalTabView.swift:38`). `MonthHeatmap`
  (`Pocket/Features/PracticeLog/MonthHeatmap.swift`) is the obvious jump control and is **already
  built** — currently reachable only from the Practice log.
- ⚠ **Do not start with new filter UI.** Journal search is one of the four matchers documented
  under *A filter on the list screens* below. *Corrected 2026-09-27:* this bullet said
  `JournalTimeline.filter(_:query:)` was the only one that is **not** diacritic-insensitive. There
  were two such outliers, not one — `AddRoutineUnitSheet+Search.matches` was the other — and the
  first step of that entry's order is done: all four matchers have called `TextMatch` since
  2026-09-04 (`pocket-294-one-matcher`). The rest of the order still governs here: decide whether
  filters persist (ADR 0190 D8 answers that for the Journal), then design the affordance.

**The shape of the space, so a future reader does not fight it.** ADR 0100 makes the Journal
read-only for *owned* entries on purpose — authoring stays where the snapshot is honest — and ADR
0155 §3 narrows that to standalone notes rather than overturning it. **A pin and a scope are
review verbs and sit inside that rule.** Anything that edits an owned entry from the timeline does
not, and is a different decision.

### 1b. Two things ADR 0190 left unbuilt (logged 2026-09-04)

Both are deliberate deferrals from `docs/decisions/0190-a-journal-you-can-review.md`, recorded here so
they are not re-derived as fresh findings.

- **`JournalEntry.ownerKindAtEntry`** — an additive `String?` snapshot beside `ownerLabelAtEntry`, so a
  note that outlives its unit still knows whether it was a loop's or an exercise's. Today `ownerKind`
  returns `.orphan` for both and the owner filter cannot offer an orphan any bucket but *All* (ADR 0190
  D6). Migration-exempt, so this is ordinary work under ADR 0189. **The reason it was not built with
  0190:** it only ever helps entries written *after* it ships, and 0190 exists for the year of entries
  already in the store. Worth doing the next time `JournalEntry` is opened for another reason.
- **An entry-kind filter** — the second uncaptured axis (`kindRaw` / `EntryKind`, seven cases). Blocked
  on a data question, not a design one: `EntryKind.default` is `.note` and the composer offers the kind
  rather than requiring it, so an unknown share of entries are `.note` by omission. A filter over that
  separates "the player picked a chip" from "the player didn't" while looking like it partitions the
  journal. **What would unblock it:** evidence the field is populated deliberately — either from
  analytics (ADR 0120, opt-in) or from making the chip a required choice in the composer, which is its
  own decision.

- **Entry counts per day in Jump to…** (logged 2026-09-04, from device use). The picker offers every
  day in the journal's span, and most of them have nothing — the at-or-before rule only tells you
  that *after* you have picked. Showing what a day holds before you commit is the obvious fix.
  **The data is free**: `JournalTabView.sections` already carries each day's items, so a
  `[Date: Int]` is one `mapValues(\.count)` away. **The control is not.** SwiftUI's graphical
  `DatePicker` exposes no per-day decoration hook on iOS 17 or 18 — badging a day means hand-building
  a month grid, which is `MonthHeatmap`-shaped, which is what ADR 0190 D9 rejected. So this needs an
  ADR, and it has to answer one question: **a count is a fact, but a month grid shaded by counts
  grades a habit** (ADR 0070). The distinction is real — a section header saying "3 entries" is
  navigation, a calendar that goes darker the more you wrote is a compliance chart — but it is thin
  enough that building toward it by eye would cross it without anyone deciding to.
  **Cheaper first step, worth trying before the grid:** leave the `DatePicker` alone and put a live
  line under it — *"Nearest: 26 Aug · 3 entries"* — updating as the player scrolls the months. That
  answers the same question, needs no custom control, and stays clear of the shading question
  entirely. It also makes the at-or-before rule visible instead of merely stated, which is the
  footnote that line currently has to do in prose.

### 2. Import is two different jobs wearing one word — ~~open~~ **SHIPPED as ADR 0188 S2**

**Closed 2026-09-03** (branch `pocket-294-receive-a-routine`). Both doors ship: tapping a
`.redmoonpractice` file anywhere in the system opens Red Moon (`CFBundleDocumentTypes` + the app's
first `.onOpenURL`), and *Routines ▸ options ▸ Receive a routine…* picks one from Files. Nothing is
written until the player has seen what is in the file (D9), every received row **mints a new uid**
rather than resolving against the library (D1), and there is no "replace" anywhere (D6). The trust
asymmetry this entry identified is the ADR's D1 table, and the "easier of the two" prediction held:
the receiving door needed no zip reader and no merge rules.

**What is still open is the *other* job** — restore your own archive, ADR 0188's S3, the zip reader
and the uid-skip merge. See *An importer to close the export loop*, which S2 does not close.

**The one thing S2 first left on the table is now done too.** A block whose loop or song could not
cross arrived as a skipped block reading *Unit removed*, with the sender's label ("Chorus — Slow
Bend") shown in the preview and then discarded. `RoutineItem.orphanLabel: String?` — additive,
optional, migration-exempt, which is what the schema freeze permits — keeps it, so the row says what
the block was and its caption says *why* it will not run (not on this device, versus a unit you
deleted). It is carried in `RoutineItemRecord` too, so an archive backs it up and S3 has a label
source, and `SharedPracticeBuilder` forwards it, so passing a routine on does not lose the names one
hop at a time. ADR 0188's "Schema: none" header was amended rather than quietly broken.

Original note follows.

The importer logged above is **restore your own archive**. The second job is **receive someone
else's** — a teacher's routine, a friend's exercise — and it is not the same work. Under the
multiplier thesis a teacher handing over a session is the purest form of the product working
(`docs/positioning.md` §5), and it is the receiving end of *A routine cannot be given away*
(Routines item 4).

- **Different trust models.** Your own archive is trusted. A stranger's file is not: id collisions
  against units you already own, referenced audio you do not have, a routine whose blocks name
  exercises that do not exist here.
- **Different granularity.** Restore is whole-library and merge-vs-replace. Receiving is one unit,
  always additive, never destructive — which makes it the **easier** of the two, and possibly the
  one worth shipping first even though it was thought of second.
- `schemaVersion` in `practice.json` is the seam for both, and nothing reads it yet (ADR 0181).

### 3. Your hands are on the instrument

**The one physical constraint of practice, and neither competitor cohort addresses it**
(`docs/positioning.md` §2). The seam already exists and is deliberately shut:
`Pocket/Core/Audio/NowPlayingController.swift:42-47` registers play / pause / toggle and explicitly
**disables** `nextTrackCommand`, `previousTrackCommand`, `seekForward`/`Backward`,
`skipForward`/`Backward` and `changePlaybackPositionCommand` *"so the system doesn't surface dead
buttons"*. Enabling one is a decision about what it should mean, not new plumbing. Consumers today:
`WaveformPracticeModel`, `StandaloneMetronomeEngine`, `RecordingPlayer`.

- Candidate meanings: next → **the next routine block**; skip-forward → **re-trigger the loop**;
  and the valuable one, a hands-free **mark a moment** (ADR 0175) — the gesture you most want
  mid-run and can least reach for.
- ⚠ **Decide the moment interaction first — it is the open question, not a free win.** ADR 0175
  forbids putting a live timecode on *Add note here*, and a pedal-fired moment gets no chance to be
  adjusted before it lands.
- **BLE page-turner pedals (AirTurn / PageFlip) are a second, separate mechanism.** They present as
  HID keyboards and arrive as key presses, not remote commands. Do not plan them as one job.
- The command centre is process-global, and `teardown` removes exactly what it registered. Any new
  command inherits that contract.

### 4. Hear yourself then vs now

ADRs 0174 / 0175 gave a take scrub, trim and timestamped notes. **A take still cannot sit next to
an older take of the same loop.**

This is the only form of progress the app is permitted to show, and it is 0070-safe *by
construction* rather than by restraint: the app plays two files and says nothing, the player's ears
do the judging. It is the story page's creed — *"there's no score here… because you're the one
listening"* — as a feature.

- ⚠ **ADR 0151**: a take outlives its loop (cascade → nullify), so "takes of the same loop" cannot
  assume the loop still exists. The grouping key is the first thing to decide.
- ⚠ **ADR 0175**: a trim **drops** the moments it cuts, so a trimmed take and its older self are
  two different spans of time. Whatever is shown has to be honest about that.

### 5. A reason to come back that isn't a streak

**Promoted to [ADR 0186](decisions/0186-a-reason-to-come-back.md) (2026-09-01). The reminder half
shipped 2026-09-02 (`2267881`, #283); the widget half is parked — see *The widget half of ADR 0186*
below.** The warning below turned out to be the entire design rather than a caveat on it, so it is
a decision now: the only legal trigger is a date the player chose, and the widget reads a bounded
snapshot rather than moving the SwiftData store. Original note preserved.

There is no entry anywhere in this file for notifications, widgets or App Intents. Two facts make
this cheaper than it looks, and one makes it dangerous:

- **The notification permission is already exercised** — by the practice reminders,
  `Pocket/Core/Notifications/PracticeReminder.swift` (ADR 0186; the trial reminder that first used it
  went with the paywall, ADR 0237) — so this adds no new permission class (AGENTS.md: never add a permission the app doesn't use).
- **There is no WidgetKit or App Intents target.** `project.yml` has `Pocket`, `PocketTests`,
  `PocketUITests`, `PocketShootUITests`. A widget is a new target, not a new file.
- ⚠ **The no-shame line is the entire design problem.** A nudge that counts days missed is exactly
  what `docs/positioning.md` §3 rejects and what AxeLog ships. Facts only — what is next, never how
  you are doing.

## The widget half of ADR 0186 (parked 2026-09-03)

**The design is not here.** [ADR 0186](decisions/0186-a-reason-to-come-back.md) D8–D11 hold what the
widget is and why — pull rather than push, a bounded JSON snapshot rather than a relocated SwiftData
store, and a Pro wall it has to draw itself. That does not need restating and must not be copied.
**The Pro wall is moot since ADR 0237** (Red Moon is free): a widget draws no locked state, so
D10's locked case and the paywall landing in item 5 below are gone from the cost.

This entry holds what the ADR does **not**: what a second target costs in this repo. It was scoped
on 2026-09-03 and deferred, and everything below was verified against the source that day. Without
it, all of it gets re-derived.

### Three things decided before deferring

- **What it shows: the next reminder if one is set, otherwise the most recent material.** D11 says
  the widget "says what Home already says" — and Home says three different things. This settles it.
- **`systemSmall` + `systemMedium` only.** No lock-screen accessories in a first slice.
- The reminder half's **device pass is still owed** (ADR 0186's closing section) and is *not* a
  blocker for this.

### Six things that will bite

> **Since ADR 0264 slice 4 (2026-10-21), the share extension has paid most of these.** The App
> Group `group.click.decooperations.pocket` exists on the app, so a widget joins it rather than
> making one (1, still needing its own bundle id and profile). The extension's sources sit under
> `Pocket/ShareExtension/`, the pattern for 2. It is embedded as a dependency, the pattern for 3.
> The colours are their own `Colors.xcassets`, which a widget includes as the extension does (4).
> The snapshot store takes its folder injected, the pattern for 6. And one more that bit:
> SwiftData's default moves the store into the group (`PocketStore`, `docs/swiftdata-gotchas.md`),
> now pinned. The notes below are as written in 2026-09.

1. **The signing wall — the reason this is parked, and the only part that cannot be done in code.**
   `fastlane/Matchfile:7` and `fastlane/Appfile:2` each pin the single id
   `click.decooperations.pocket`, and `fastlane/Fastfile:29` is
   `match(type: "appstore", readonly: true)`. A widget is a second bundle id with no profile in the
   match repo, and `readonly: true` means the lane **fails rather than provisions**. Before any
   device build: register the App Group, create the second app id, regenerate both profiles,
   repopulate the match repo. CI is unaffected — `ci.yml:127` and both pre-push tiers pass
   `CODE_SIGNING_ALLOWED=NO`.
2. ⚠ **The Red Moon lint rule would not cover the widget.** `.swiftlint.yml`'s
   `internal_name_in_user_copy` is scoped `included: ".*/Pocket/.*\.swift"` — a path component
   *exactly* `Pocket`. A `PocketWidget/` directory does not match, so widget copy would be unguarded
   by the rule that exists precisely because that bug shipped twice, invisibly to every other check.
   Widen the regex or put the sources under `Pocket/`. `scripts/check-manual.py` has the same shape:
   `SOURCE` is `<repo>/Pocket` (`:54`) and `source_files()` walks it only (`:150-153`), so widget
   literals are invisible to C9.
3. **An unattached target is compiled by nothing.** The scheme is `build: targets: {Pocket: all}`
   (`project.yml:172-176`), so neither CI nor the pre-push hook builds anything outside the `Pocket`
   target's dependency graph — the widget must be an embedded dependency or it silently isn't built
   at all. Related: `SWIFT_TREAT_WARNINGS_AS_ERRORS: YES` sits on the **Pocket target's Debug
   config** (`project.yml:100`) rather than the command line, so a second target does not inherit
   it. SwiftLint is the opposite — `.swiftlint.yml` has no `included:` key, so a new directory is
   linted automatically, and the default 400-line file-length warning is an error under `--strict`.
4. **`PocketColor` is 33 asset-catalog named colours** (`Pocket/UI/DesignTokens.swift` —
   `Color("Teal")`, `Color("Background")`, …), and an asset catalog does not cross a target
   boundary. They are already grouped under `Assets.xcassets/Colors/`, so splitting them into their
   own catalog included by both targets is the cheap route; a second definition of Teal is exactly
   the drift this repo keeps writing ADRs against. **`Font.futura` costs nothing** — it is
   `.custom("Futura-Medium")` and Futura ships with iOS, so there is no font file to embed.
5. **The deep link is new plumbing.** There is **no `CFBundleURLTypes` in
   `Pocket/Resources/Info.plist`**. The app's one `onOpenURL` is `PracticeReceiveHost`'s, whose `arrive(_:)` takes files
   and practice links and leaves any other address alone (ADR 0392).
   A widget's `widgetURL(_:)` needs a scheme to open, and D10's locked case needs one that lands on
   the paywall rather than Home. `NotificationRouter`
   (`Pocket/Core/Notifications/NotificationRouter.swift` — *"a mailbox, not a state"*) is the
   landing pattern, already carrying the reminder's tap.
6. **The obvious test seam does not reach an App Group.**
   `PocketTests/TempContainerFileManager.swift:19-25` overrides
   `url(for:in:appropriateFor:create:)` to redirect `.applicationSupportDirectory` — how every
   existing file store is tested. An App Group container comes from
   `containerURL(forSecurityApplicationGroupIdentifier:)`, which that override does **not**
   intercept. Either add a second override or give the snapshot store an injected directory.

### One thing already built

`HomeFeed.mostRecentlyPracticed` / `recentlyPracticed` (`Pocket/Core/Models/HomeFeed.swift:56-80`)
are pure, Foundation-only and already compute "what Home shows", including the tie-break. The
snapshot builder should call them rather than reimplement the sort.

## Real guitar audio for chords and strums (parked 2026-08-20)

**Overtaken, mostly (2026-12-20).** The band plays Meta Steel Guitar's recorded notes (ADRs 0357, 0362),
the puzzles play them a note or a chord at a time (ADR 0378 D6), and so does Hear: in the exercise editors
and on a guitar chord, through `HearPlayer` rather than a SoundFont behind `ToneEngine` (ADR 0381). The
tuner's reference and a bass chord still sound the built-in tone. The design below is the one from before
the recordings, kept for its strumming notes.

**The app ships zero audio bytes.** Every sound is synthesised at runtime — the click from
`ClickTimbre`, every pitch from an `AVAudioUnitSampler` with **no sound bank loaded**. That was
deliberate ([ADR 0097](decisions/0097-hear-synthesized-tone-preview.md) D4.2 — an unloaded sampler is
"a good, honest **pitch reference**", it "ships tiny, and carries zero licensing") and it is fine for
checking *which notes* a voicing contains. It does not sound like a guitar, and two things follow
from that.

1. **Chords sound as a block.** ADR 0097 D4.4 prototyped a strummed stagger and dropped it — "too
   subtle to justify at chord scale". True of a synthetic tone. Not true of real samples, where the
   stagger is most of what makes a strum read as a strum.
2. **Strum data never meets pitch.** `StrumPattern` carries direction, accent, a slot grid and
   `activeSlotIndex(atBeat:)`, but `StandaloneMetronomeEngine+Strum.swift` renders all of it as
   *clicks* — its own header says the click voice conveys "when and how hard you strum, not the
   chord tone". A `.strumChords` run is click-only.

Designed but **not scheduled**. Chord & strum is the exercise kind that gains most; plain chord
changes are fine as blocks.

**Name the notes waits on it too** ([ADR 0227](decisions/0227-name-the-notes-on-the-neck.md) D8).
*Hear it, then mine*, and the sound when an answer is picked, were withdrawn on 2026-09-28: next to a
real recording the synth doesn't sound close enough for the player to judge a match. They come back
with this, not before.

**The exercise editors' Hear came back on the recorded guitar** ([ADR 0381](decisions/0381-hear-comes-back-on-the-recorded-guitar.md),
2026-12-20), not as the revert [ADR 0253](decisions/0253-hear-comes-out-of-the-exercise-editors.md)
expected: the recordings play through the band's renderer, so it is new code over `QuizGuitar`. Bass
exercises have no Hear until there are bass recordings.

### Recording: ~32 WAVs, not every note

Recording every note is hundreds of takes and `AVAudioUnitSampler` **cannot use most of them** — it
is keyed by MIDI pitch and cannot tell an open E4 from a fretted E4. You cover a *pitch range* once,
not each string.

The range is MIDI 40–79 (`ChordVoicing.openMidi` plus ~15 frets). A sampler pitch-shifts ±1 semitone
transparently, so **3-semitone spacing** is the widest gap with no audible stretching — 14 zones.
Space them further and the in-between notes go rubbery. Three semitones is a minor third, so the run
is a **dim7 arpeggio** cycling every octave:

| # | Pitch | Position | # | Pitch | Position |
|---|---|---|---|---|---|
| 1 | E2 | 6th string, open | 8 | C#4 | 2nd, fret 2 |
| 2 | G2 | 6th, fret 3 | 9 | E4 | 1st, open |
| 3 | Bb2 | 6th, fret 6 | 10 | G4 | 1st, fret 3 |
| 4 | C#3 | 5th, fret 4 | 11 | Bb4 | 1st, fret 6 |
| 5 | E3 | 4th, fret 2 | 12 | C#5 | 1st, fret 9 |
| 6 | G3 | 3rd, open | 13 | E5 | 1st, fret 12 |
| 7 | Bb3 | 3rd, fret 3 | 14 | G5 | 1st, fret 15 |

Three passes: that run normally, the same run harder (the accent layer, which drives
`StrumSlot.accented`), then ~4 muted chunks for `StrumDirection.mute`. **14 × 2 + 4 ≈ 32 files.** An
afternoon.

**Record our own rather than sourcing a bank — a deliberate deviation from D4.3.** ADR 0097 D4.3
already sanctions this upgrade path, but names a **"redistributable (CC0 / public-domain)
SoundFont"** as the route (repeated at `ToneEngine.swift:18`). Recording our own satisfies the same
redistributability requirement with no licence audit at all, and is worth the afternoon: most sample
licences are written for *making music*, and putting samples inside an app is redistribution — in a
file a user could extract — so a licence permitting the first does not automatically permit the
second. Many free SF2s carry no clear licence, and this is a paid app. Own recordings also sound like
*our* guitar, which for a practice app is arguably a feature. If the recording session falls through,
D4.3's CC0 route is still open and still correct.

**Export:** WAV · 44.1 kHz (matches `TakeRecorder.settings`) · **16-bit** (SF2 stores uncompressed
PCM, so this halves the bundle) · **mono** · ~3 s (chord sustain is 1.8 s) · **dry, no reverb** — it
stacks up ugly when six strings sound at once.

Four things decide whether it sounds real, and none of them is the playing:

- **Consistency across the 32.** One sitting, don't move the mic. Uneven brightness between
  neighbouring zones is what makes a sample bank sound fake as you move up the neck.
- **Name each file by pitch** (`E2.wav`, `Bb3.wav`). Every sample needs a **root key** — the pitch it
  was actually played at — and a wrong one puts that entire zone out of tune with the rest.
- **Do not normalise per file.** It flattens the soft and hard layers into each other, which is
  exactly the difference the two passes exist to capture, and makes quiet high notes as loud as
  booming low ones. Same gain across the set, or none.
- **No loop points.** A plucked note decays; badly placed loop points sound worse than none.

Trim tight to the attack — leading silence becomes lag when you tap Hear — and fade the last ~100 ms
rather than hard-cutting, or every note ends in a click.

### Stage 1 — the sample bank (no code at all)

`ToneEngine.loadSoundFontIfPresent()` (`Pocket/Core/Audio/ToneEngine.swift:96`) **already looks for a
file called `HearGuitar.sf2`**, at GM program 24 (nylon guitar), bank MSB `0x79`. The hook is dormant
only because no such file exists. Build the SF2 in Polyphone, drop it in `Pocket/Resources/`
(`project.yml`'s `- path: Pocket` already covers it), `xcodegen generate`.

Every Hear surface improves at once with **no Swift changes** — `ChordHearButton` and the tuner.
(`FretboardHearButton` was the third until ADR 0253; it came back on the recorded guitar, ADR 0381, and so
did a guitar chord's Hear.) Check the tuner deliberately: `TunerView:375` shares the engine
for its reference pitch, and a nylon-guitar reference tone is a different proposition from a neutral
one.

Before committing to SF2 authoring, `AVAudioUnitSampler.loadAudioFiles(at:)` maps raw WAVs directly.
Rougher, but it says within minutes whether the recordings are worth building a bank from.

**Stop here and listen on a device.** A mediocre bank can sound *worse* than what's there now: a
neutral tone reads as "this is a reference pitch", an unconvincing guitar reads as a cheap guitar and
draws attention to itself. Be genuinely willing to bin it. Everything below is only worth doing if
stage 1 sounds good.

### Stage 2 — per-string strum stagger

The scheduling maths is nearly there already. `HearPlan.events(notes:stride:duration:)`
(`Pocket/Core/Audio/HearPlan.swift:23`) takes a **stride between successive onsets** — a strum is
that stride with the notes ordered low→high. `stride: 0` is today's block chord. One line blocks it:

```swift
static func isMonophonic(stride: TimeInterval) -> Bool { stride > 0 }   // HearPlan.swift:35
```

This conflates *spaced* with *monophonic*, so any stride > 0 silences the previous note
(`ToneEngine.swift:149`) and a strum would sound as a fast one-voice arpeggio. Split the two
concepts: a melodic run stays monophonic, a strum is **staggered and polyphonic**.

1. **`ChordVoicing`** — add a string-aware accessor beside `midiNotes` (`ChordVoicing.swift:68`),
   which currently collapses a voicing to `[Int]` and discards string, fret and finger. **That
   collapse, not the samples, is what blocks strumming.** Keep `midiNotes` for existing callers.
2. **`HearPlan`** — strum planning: order by string, apply the stagger, and encode the rules a real
   strum follows (an up-stroke usually catches only the treble strings; `.mute` is a short damped
   chunk; `.rest` is silence; `accented` selects the upper velocity layer). Pure Foundation, and
   AGENTS.md **requires** tests for logic like this.
3. **`ToneEngine`** — a `strum(_ voicing:direction:spread:velocity:)` entry point and a staggered
   polyphonic mode in `HearSequencer`.
4. **Tune `spread` on device.** ~10–15 ms per string is the usual ballpark and a slow ballad strum is
   wider. This is an ear judgement, not a spec.

**Carry the string index through from day one**, even though a single shared bank ignores it. If
per-string banks ever prove necessary — six samplers for true open-vs-fretted timbre, and 6× the
recording — that becomes a backend swap with no call-site changes, the same discipline
`ExerciseAudioEngine` already applies. Once `strum(...)` exists, giving plain chord-change exercises
a stagger too is a one-line call-site change.

### Stage 3 — opt-in chord audio during a run

Fill in the seam that was declared for exactly this. `Pocket/Core/Audio/ExerciseAudio.swift` already
ships `protocol ExerciseAudioEngine`, `AccompanimentSettings` (`Codable` — "persistable so a
per-exercise choice can be stored the day audio ships"), `AccompanimentStyle.chords` and a
`SilentExerciseAudio` default behind an environment key. It has no UI consumer. Give it one.

Sound the chord **at each change**, via `ChordProgression.activeIndex(atBeat:)`. Default **off**,
following the `AppSettings.strumClickFollowsPattern` precedent (`AppSettings.swift:193`) — and bind
the default to **one constant**, since an `@AppStorage` literal does not mirror its accessor.

**The hazard is clock drift.** `ToneEngine` has its own `AVAudioEngine` and its own dispatch queue;
a run's timeline is `StandaloneMetronomeEngine`. Scheduling chord audio off a separate queue *will*
drift against the click. Join at the existing tick path — `scheduledLevel(forTick:ticksPerBeat:)`,
`StandaloneMetronomeEngine+Strum.swift:47` — and account for two engines' differing latency. Do
**not** drive it from a SwiftUI body: reading the playhead in a body invalidates at 120 Hz (ADR
0153).

`AudioPlumbing`'s reference-counted session lease already handles engines coexisting, and
`ToneEngine.start()` correctly declines to downgrade a `.playAndRecord` session, so this composes
with recording a take.

### Stage 4 — per-stroke playback (optional, maybe not)

Sound **every stroke slot** rather than only chord changes, joining `StrumPattern.clickIntensities`
with the progression's active chord. Note the tension with stage 3: against a busy strum pattern,
chords that sound only at changes may read as oddly sparse. If that is how it lands on device, stage
4 stops being optional.

### What an ADR will have to decide

Less than it first looks, and the distinction matters — **only one clause is actually being
reversed**:

- **Stage 1 fulfils ADR 0097 D4.3, it does not overturn it.** D4.3 is titled "Guitar timbre is a
  documented upgrade path, not v1 scope" and prescribes bundling an `.sf2` selecting a nylon program
  — precisely what `loadSoundFontIfPresent()` implements. So the sample bank needs no new decision,
  only a note that the deferred path was taken (and that own recordings replaced D4.3's CC0 route).
  D4.2 is *conditional* on there being no bank, so it retires rather than being contradicted.
- **Stage 2 genuinely reverses ADR 0097 D4.4** — the strummed stagger was prototyped and dropped as
  "too subtle to justify at chord scale". That was measured against a **synthetic tone**. Say that
  out loud in the ADR, or the next reader re-litigates it from the same starting point and reaches
  the same answer.
- **Stage 3 is the one that needs real argument** — an app that plays audio *during* a run is a new
  posture, not an upgrade to an existing one. That, not the samples, is the ADR's substance.
- **ADR 0070 is untouched** — this demonstrates, it does not grade.

The other genuinely new thing is architectural: **the first audio bytes the app has ever shipped**
(~7 MB), so `docs/architecture.md` gains a resource that until now did not exist in any form.

Files it will touch: `Pocket/Resources/HearGuitar.sf2` (new), `Core/Audio/HearPlan.swift`,
`Core/Models/ChordVoicing.swift`, `Core/Audio/ToneEngine.swift`, `Core/Audio/ExerciseAudio.swift`,
`Core/Audio/StandaloneMetronomeEngine+Strum.swift`, `App/AppSettings.swift`,
`PocketTests/HearPlanTests.swift`. Docs on shipping: `CHANGELOG.md`, `PROJECT.md`,
`docs/architecture.md`, and `docs/manual/` for the new setting.

## Where to pick up (2026-08-02)

Three things are parked, in the order they'd sensibly resume:

1. **ADR 0140 slice 3** — the `'tmpt'` A/B, detailed just below. The reason it's worth doing is now a
   heard observation, not a spec sheet: with slice 1's curve in, quality is much better overall but
   **0.25× is still rough**, which says the ceiling at a 4× stretch is the AU itself.
2. **The improvise fine-tuning pass** — its own section further down. Needs the player's list of
   refinements captured first; it isn't actionable without them.
3. **ADR 0139 slice 2** — deferred, and blocked on Track B (ADR 0136) regardless.

Slices 1 and 2 of ADR 0140 are **on main** — squash `e9688ff`, PR #209, merged 2026-08-02 after a
device pass and a green CI run. Nothing from that work is outstanding except slice 3.

## Instruments beyond guitar and 4-string bass (parked 2026-08-12, after ADR 0164 bass chords)

**5-string bass and ukulele sit in the same category: out of scope until we understand what the
instrument actually needs.** Neither is blocked on effort — both are blocked on knowledge. Revisit
when there's a real sense of the requirements rather than a wish to support more instruments.

What makes each non-trivial, so the reasons don't have to be rediscovered:

- **Ukulele** — reentrant gCEA tuning is *non-monotonic*, which breaks two things at once: ADR 0116's
  `Tuning.engineOpenMidi` reversal adapter (valid only for monotonic tunings) and CAGED box
  generation. ADR 0116 already decided that when it lands it is **chords + custom drills only**, no
  generated scale boxes.
- **5-string bass** — collides with the rule that made ADR 0164's bass chords migration-free:
  `ChordVoicing.openMidi` is derived from `frets.count` (4 ⇒ bass, else guitar). A five-slot shape has
  nowhere to go under that rule. Supporting it means giving a voicing a real instrument axis — which
  is a stored field, and therefore a migration — or a different discriminator entirely. Note this is
  a *chord-layer* constraint; `FretboardDrill` already carries its own `stringCount`, so the drill
  side is less exposed.
- Both would also want their own curated vocabulary. ADR 0164's dyads/shells are 4-string bass
  shapes; ADR 0116's `BassNeckLayout` is a 4-string box. Neither generalises by widening an array.

Alternate *tunings* (drop D, half-step down) are a separate parked question: generation uses standard
tuning throughout (ADR 0116 S3, ADR 0164), and the tuner already models the tunings themselves.

**Not doing:** retroactively correcting exercises stored against the wrong instrument by the ADR 0116
S7 bug. Decided 2026-08-12 — the fix stops new drills being wrong, the affected set is tiny
(pre-fix, pre-launch), and rewriting stored drills on a player's behalf is a bigger risk than a
handful of drills on the wrong neck that can be recreated in seconds.

## ADR numbering collision — two ADRs are numbered 0163 (logged 2026-08-12)

`0163-settings-where-you-are-using-them.md` (PR #243) and `0164-a-chord-a-bassist-would-play.md`
(PR #244) were authored in parallel sessions and merged within an hour of each other, both claiming
0163. The chord one should become **0164** (it merged second).

**Corrected** — the chord ADR is now `0164-a-chord-a-bassist-would-play.md`, renamed with every
reference in the Swift doc comments and the docs (PR #246). Kept here because the reason it wasn't
bundled into #244 is worth keeping: every reference lives in Swift doc comments (`BassChordShape`,
`ChordVoicing`, `ChordDiagramView`, `ChordBoardEditor`, `ChordPickerSheet`, `CustomChordSheet`,
`ChordProgressionEditor`, `MyChordsView`, `ExerciseTemplate`, and three test files), so a correct
renumber touches `.swift` and pays a full ~12-minute CI run for what is only a comment change.

Renaming the file alone would be worse than leaving it as is: the comments would then say "ADR 0163"
and land a reader on the settings ADR. It's the whole rename or none of it.

## A rest that breathes (parked 2026-08-11, device-testing note)

**The note**, marked low priority by the player who wrote it: *"Could add a rest animation here."*

**What's there now.** `RoutinePlayerView.restView` is a countdown number, "Breathe — next block starts
automatically", and an UP NEXT card. The only motion on the entire screen is
`.contentTransition(.numericText())` on the number itself. The countdown is driven by a plain 1 s
repeating `Timer` in `RoutineSessionPlayer` (`beginRest` → `tickRest`), so there is a clean integer
tick to animate from and no continuous progress value — anything smoother than one-second steps needs
its own `TimelineView` or an animation keyed off `restRemaining`, not a new engine.

**Two precedents to copy from rather than inventing a third idiom.** `RoutineCountInOverlay`
(`RoutineRunContext.swift`) already does a `withAnimation` 3-2-1 with haptics — the closest relative,
and the one whose grammar a rest countdown should probably *not* duplicate exactly, since a count-in
means "starting now" and a rest means "not yet" (ADR 0131's alternatives rejected reusing count-in
grammar for a mid-run event for precisely this reason). `BeatIndicator` has a `.scaleEffect` pulse on
a 0.07 s ease-out.

**The constraint.** It must respect `accessibilityReduceMotion` — 11 sites already do. Note that
after ADR 0157 the `exerciseAnimates` preference defaults *on*, so if a rest animation is gated on it
at all, "off by default" is no longer a reason to avoid motion here. Whether a rest animation should
read that preference is itself open: the preference is documented as being about *exercise* walking
highlights, and a breathing rest is not an exercise.

**Why it's genuinely low priority:** the screen already tells the player everything it needs to, and
a rest is the one moment in a session where looking at the phone is the wrong instinct.

## A filter on the list screens (parked 2026-08-11, device-testing note)

**The note:** *"For our list screens, is there a way we can add a filter? What are our options here,
this might not be an immediate feature."*

Recorded with its findings, because the reason this isn't small is not the UI.

**Three incompatible filter idioms are already live.**

1. **`LibraryOptionsMenu`** (`Pocket/UI/LibraryOptionsMenu.swift`) — one fixed-width
   `ellipsis.circle` trailing item holding actions, sort and boolean filters, shared by Exercises,
   Loops and Routines. It already models three filter *shapes* — `favoritesOnly`, `widenFilter`
   (Loops' "show all"), `narrowFilter` (Loops' "backing only") — fills its glyph when any filter is
   active, and composes an accessibility label from them. **This is the closest thing to a canonical
   home** and the sensible place to converge.
2. **Screen-local toolbar menus** — the Songs library has its own `filterMenu` as a *second*
   toolbar item deliberately outside `LibraryOptionsMenu`; Exercises has a *third* surface again, the
   `InstrumentFilterBar` chip strip in a top `safeAreaInset`.
3. **An in-content segmented control** — the Journal's All / Notes / Takes scope picker, the only one
   of its kind.

**Four search implementations disagree** — **collapsed onto one rule 2026-09-04, see below.**

| Matcher | Behaviour |
|---|---|
| `PickerSearch` (`Pocket/UI/PickerItem.swift`) | case **and diacritic**-insensitive, searches the context line |
| `JournalTimeline.filter(_:query:)` | whitespace-tokenised AND, case-folded only |
| `PracticeLibrarySort.exerciseMatches` / `loopMatches` / `routineMatches` | case **and diacritic**-insensitive contains |
| `AddRoutineUnitSheet+Search.matches` | case-insensitive contains, name + song title only, **empty query matches nothing** |

**Corrected 2026-09-04.** The table above said "only the first is diacritic-insensitive", and that
was wrong: `PracticeLibrarySort` carried its own private `contains` with **exactly** `PickerSearch`'s
options (`PracticeLibrarySort.swift:374-376`) — two copies of the identical rule, which is its own
problem but not this one. The real outliers were **two, not three**:
`JournalTimeline.filter(_:query:)` and `AddRoutineUnitSheet+Search.matches`. A player searching
"Andalusian" for "Andalusían" got a different answer on those two screens only.

**SHIPPED 2026-09-04 — branch `pocket-294-one-matcher`.** `TextMatch`
(`Pocket/Core/Models/TextMatch.swift`) now states the substring rule once — case- and
diacritic-insensitive containment, plus the token-AND helper the Journal needs — and all four
matchers call it. Two behaviours were deliberately **preserved, not unified**, because they are
semantics rather than divergence: `JournalTimeline`'s token-AND (a second word narrows the feed),
and `AddRoutineUnitSheet`'s empty-query-is-false (its `searchResults` renders "No matches." when
every bucket is empty, so an empty query matching everything would flatten the sheet the moment its
field was focused). What remains open below — whether filters persist, and what a consistent filter
affordance looks like — is untouched.

**Persistence is inconsistent too.** Sort keys and collapsed-section state use `@AppStorage`; *every*
filter — favourites, instrument, backing-only, show-all, journal scope — is transient `@State` and
resets on every visit.

**Where to start when it's time.** Not with new filter UI. Collapse the four matchers onto
`PickerSearch` first (it is already the most correct) — *done 2026-09-04, as `TextMatch` above* —
then decide whether filters persist, and only then work out what a consistent filter affordance
looks like. Doing it in the other order builds a
uniform-looking control over four different behaviours.

Also worth settling in the same pass: Routines has no search at all and no sort (fixed newest-first),
and My chords, Takes and Glossary have neither. Those absences may be right — but they should be
decided, not inherited.

**2026-09-04 — the persistence question now has an answer, for one screen.** ADR 0190 D8 persists the
Journal's sort, scope, pinned-only and owner filter, on a rule the other screens can adopt: **a filter
may persist exactly when the screen shows, unopened, that it is in force.** A segmented control shows
itself; a menu shows itself through the filled glyph `LibraryOptionsMenu.isFiltered` already renders.
A persisted filter with no visible active state is how a player opens a screen, sees three rows out of
four hundred, and concludes the app lost their data. Exercises, Loops, Routines and Songs are
**untouched** — they keep their transient filters until someone decides for them, and the glyph that
would make persistence safe is already there when they do.

**2026-08-31 — this entry gated the journal-review work; the gate is now open (2026-09-04).**
*Practice support — five ideas with no home yet* (item 1) wants an owner-kind scope on the Journal
timeline, and it was explicitly blocked on the order stated above: **matchers first**.
`JournalTimeline.filter(_:query:)` was one of the two matchers that was not diacritic-insensitive, so
a scope picker built over it would have been a uniform-looking control over inconsistent behaviour —
the exact failure this entry warns about. `TextMatch` discharged that, so the journal-review work is
unblocked. Read the "Routines / My chords / Takes / Glossary have neither" list alongside it: the
Journal's missing scope is the same absence one screen further on.

## Filtering by two collections returns nothing — **SHIPPED as ADR 0159** (2026-08-12)

**Done on branch `pocket-252`.** `Labels.matches(_:anyOf:)` added, `LibraryView` switched to it,
both strings fixed, `collectionSessionBar`'s `count == 1` gate re-read and left correct. The two
`allOf` tests were **renamed and kept**, not deleted — intersection didn't become wrong, the library
filter just stopped using it. The rule the wider filter project inherits: **OR within a facet, AND
across facets.** Original note preserved below.


**The note:** *"When you try and filter by collection, I think it filters on an AND basis rather than
an OR."* Correct, and reproduced from a screenshot: **Covers** ✓ + **Ocean's Trilogy** ✓ →
*"No songs in this collection"*.

Related to the filter section above, but **more prevalent** — that one is a consistency project, this
is a control that returns the wrong answer today, on the app's most-used list screen.

**It is AND, and it was decided.** `LibraryView.swift:174` calls
`Labels.matches($0.collections, allOf: Array(selectedCollections))`, and `Labels.swift:75` is
`allSatisfy`. ADR 0033 states it outright: *"Selecting collections narrows the song list by
**intersection (AND)** — a song matches if it contains **all** selected collections."*

**But read the justification it gives:** *"the common single-select case is AND-of-one (tap a
collection → its songs, playlist-like)."* That is the entire argument, and it is about the one case
where **AND and OR are identical**. The multi-select behaviour was never actually argued — it fell
out of `allSatisfy`, and the ADR's own framing ("playlist-like") points the other way. A player
ticking two playlists means "show me both", not "show me songs filed in both".

**The proper mechanism is faceted search: OR within a facet, AND across facets.** Every list UI a
player has priors from works this way — Finder tags, Photos albums, Music playlists, every e-commerce
sidebar. Collections are **one** facet, so multi-select inside it is a **union**. AND only earns its
place across *different* axes (collection AND instrument AND favourite), which is the shape the
filter section above will have to design for anyway. Intersecting within one facet is close to
useless in a personal library: a song is deliberately in one collection, so the answer is almost
always empty — which is exactly what the screenshot shows.

**What to correct:**

- **`Labels.matches(_:anyOf:)`** — a union counterpart. Keep `allOf`; it is still right for a
  cross-facet filter later, and `CollectionSessionBuilder.swift:87` uses `allOf: [collection]`
  (AND-of-one), which is unaffected either way.
- **`LibraryView.swift:174`** switches to `anyOf`, and its doc comment on `:170` ("narrowed by the
  active collection filter (AND)") with it.
- **The empty state** (`LibraryView.swift:303`) is singular — *"No songs in this collection"* — and
  reads as a bug once two are ticked. Under OR an empty result also becomes much rarer, so this is
  mostly a wording fix.
- **The accessibility label** (`:256`) already says "Filtering by N collection(s)"; it should say
  which relation it means once N can exceed 1.
- **`collectionSessionBar` (`:140`) stays as-is** — it gates on `selectedCollections.count == 1`
  because ADR 0118's generated session needs a single collection in focus, and that is still true
  under OR. Worth re-reading rather than assuming, since it is the one caller that cares about the
  size of the selection.
- **Two existing tests assert the old semantics** and must flip, not be deleted:
  `LabelsTests.swift:126` (`["Blues","Jazz","Rock"]` matches `allOf: ["Blues","Jazz"]`) and `:127`
  (`["Blues"]` does not). The `allOf` ones stay valid *as `allOf` tests*; the union needs its own.

**Needs an ADR** — it reverses a clause of ADR 0033 that was explicitly decided, even if the reasoning
only ever covered the degenerate case. Small, pure, unit-testable, and the predicate is already
isolated in `Labels`.

## The click drifts on an unquantised beat — **SHIPPED as ADR 0154** (2026-08-09)

**The observation.** On a J Dilla production the metronome phases in and out of alignment with
the music — locked for a while, sliding away, then sliding back. Setting the BPM more carefully
doesn't fix it.

**The cause is structural, and the click engine is innocent.** A song's entire rhythmic model is
two scalars — `Song.preciseBPM` and `Song.downbeatSeconds` — and `BeatGrid.swift:52` is a
straight line through them:

```swift
let time = downbeat + Double(beatIndex) * interval   // interval = 60.0 / bpm
```

Phase error therefore accumulates as ∫(actual tempo − stored tempo)·dt from the single anchor.
Against hand-played, unquantised drums whose pulse genuinely wanders, the mean is right and the
local fit is not — which is exactly "locked, then out, then back". `PracticeAudioEngine
+Metronome` re-derives from the heard playhead every 30 ms and re-anchors on every transport
discontinuity (ADR 0026); it is faithfully rendering a wrong grid. `Loop` carries no tempo or
phase fields at all, so a loop start never becomes "the 1".

ADR 0004 §15 names rubato as an *estimator* failure. Nothing in `docs/` covers a grid that is
right on average and wrong locally.

**Shipped: multiple downbeat anchors (ADR 0154).** One BPM per song, but a song may carry
several "the 1" anchors — `Song.extraDownbeatSeconds` beside the primary `downbeatSeconds`, read
together as `downbeatAnchors`. `BeatGrid.beats(bpm:duration:anchors:beatsPerBar:)` runs beats
forward from each anchor to the next and **restarts the bar count at each one**; the single-anchor
entry point delegates to it byte-identically. One invariant keeps it total: no two beats may be
*closer* than half an interval — so a beat crowding the next anchor is dropped (no double-click at
the seam) and near-duplicate anchors collapse. The same rule decides what a drop means in the UI:
within half a beat of an existing anchor it nudges that anchor, beyond it becomes a new correction.
✓ corrects from the drop and leaves the original 1 alone; **Move the 1** replaces the original and
leaves corrections alone. Corrections draw as dashed ticks while placing, and Clear removes them
all, undoably.

**Still true, and said out loud in the BPM sheet and Help:** this does not make one BPM per song
correct. It stops error accumulating past the section being worked on; a track that genuinely
accelerates still needs marking every so often.

**Rejected: a full tempo map** — a list of (time, BPM) with interpolation. Genuinely correct for
continuously moving tempo, but it touches `BeatGrid`, `TempoEstimator`, the schema and needs an
authoring UI, for material most users don't have. Anchors compose with it later rather than
blocking it.

**A trailing window for tap tempo — SHIPPED as ADR 0166** (2026-08-14).
`TempoMath.bpm(fromTapTimes:)` averaged *all* inter-tap gaps with no window and no outlier
rejection, and neither caller trimmed its `taps`. Forty taps across a drifting song therefore
collapsed to one number that fitted nowhere in particular — anchors fix the *phase* that number
produces, not the number itself.

**Shipped:** the reading is taken from the last `tapWindow = 12` gaps, with gaps further than
`tapOutlierTolerance = 0.15` from that window's median dropped (`AudioMath.percentile(_:0.5)`
does the median; below `minGapsForOutlierRejection = 4` gaps everything is kept). The window and
the rejection are one decision — shortening to twelve gaps makes each gap worth ~1/12 rather than
~1/40th, so windowing *alone* would have amplified a fumbled tap. Both surfaces get it through
the shared pure function (`WaveformBPMSheet`, `MetronomeView`); the metronome's 2-second
`tapResetGap` stays, since it marks a new measurement rather than a rolling window. `window: 0`
keeps the old all-gaps mean expressible.

**The stated cost:** fractionally noisier on genuinely steady material, where more samples was
the better estimator. Named in the ADR's consequences and in the BPM sheet's tap footer.

**Both constants moved on device testing** (ADR 0166 §Revision), in opposite directions, and the
reasoning is worth keeping: a mistimed tap is a **paired** error — early by 0.06 s shortens one
gap and lengthens the next by 0.06 — so the halves cancel in the mean *only while both are inside
the window*, which is the real argument for widening 8 → 12. And the tolerance had to **tighten**
(0.3 → 0.15), which inverts the intuition: a wider band keeps *more* bad gaps, so raising it makes
a fumble matter more, not less.

**What it unblocks:** a per-section tempo map is authored by tapping *through* a section and
reading that section's tempo — which is what a trailing window produces and an all-taps mean
cannot. See the next entry.

## Bars instead of time on the song player's ruler (parked 2026-09-07, §3 step 1)

**Decided, not scheduled.** `docs/directions-2026-09.md` §3 step 1 asked for "a bar ruler you can
seek from" and §6 ranked it the last Tier 3 item. Three shapes were drawn against the real cockpit
on 2026-09-07 and **the cheapest one was chosen, made switchable**. This entry holds the decision
and what it costs; it is not a priority, and it is deliberately smaller than what §3 asked for.

### The decision

**`TimeRuler` keeps its six evenly-spaced slots and prints a bar number in each, behind a setting.**
The other two shapes are closed off:

- **A ruler with ticks on the bar lines, time surviving as the viewport ends.** Rejected as more
  than the value is worth right now, not as wrong — it is the shape to revisit if this is ever
  promoted past a readout.
- **A 44-pt tappable strip above the waveform** (what §3 literally described, and what a DAW does).
  Rejected on height: `PracticeCockpit` is already squeezed for landscape by ADR 0042, and the
  strip does not replace the ruler below it, so time would have to go to pay for it.

### What this does and does not deliver

**It delivers reading, not control.** §3's underlying ask was *"control the position from the
tab"* — tap and drag to seek by bar. Six text labels are not a hit target, so **the seek is not in
this**. Anyone picking this up should not record §3 step 1 as done: the readout is done, the
gesture is a separate, later thing that would want one of the rejected shapes.

**The labels do not line up with the bar lines.** The slots are sixths of the viewport; the bar
lines are wherever `BeatGrid` puts them. So a label reads *"the bar playing at this point"*, not
*"a bar line is here"* — which is honest for a readout and is exactly why this shape does not scale
into a ruler. Do not add ticks to it as a compromise; that is the rejected middle shape, arrived at
by accident.

### Four things that will bite

1. **The grid is already drawn; the numbers are the only new thing.** `WaveformDownbeat`
   `drawBeatGrid` (ADR 0022, restyled 0051) draws a line at every downbeat and 0051 deliberately
   dropped sub-beat lines for crowding. Nothing about the drawing changes here — resist "while we
   are in there".
2. **A song can have no bar number at all.** The grid needs a tempo *and* a placed 1
   (`model.needsDownbeat`, `gridAvailable`). With either missing there is no bar to print, so the
   setting cannot be a formatter swap: **it must degrade to timecode per song**, and the setting
   then reads as a preference the song silently overrides. Decide whether the ruler says so.
3. **The last slot overruns the song.** 85 bars over six slots is one label every ~17 bars, and
   the sixth slot sits at the viewport end — which at whole-song zoom is bar 85.6, printing 86 for
   a song with 85 bars. Round toward the song, or the ruler names a bar that does not exist.
4. **A settings row is not free in this repo.** The natural home is the first `Section` of
   `SongPlayerSettingsView` — the same section as `Loop control on left`, which is the transport
   precedent — reachable both from the Settings hub (ADR 0162) and by holding `Loop controls` on
   the player (ADR 0163). That means: a new `AppSettings.Key`, a new `SettingsInfo` entry, and
   `scripts/check-manual.py` C5 rising from 19 quoted explanations to 20, plus a manual update for
   a control the song-player reference page does not currently list. C9 will hold any backticked
   name in the manual to the real string literal.

### Where the drawings are

Three shapes, the zoom-density study, and the full cockpit at 390×844, drawn against the real
tokens and dimensions: <https://claude.ai/code/artifact/45c5b4bb-962e-4c87-8150-d813fef51e32>.
Option A is the chosen one. The artboards are mockups, not source.

## A song whose tempo changes at a section — REPLACED by ADR 0281 (2026-11-02)

This entry proposed a tempo per anchor (a `TempoAnchor` entity, piecewise-constant). ADR 0281 stores
the beats themselves instead (`Song.beatTimes`). A song that slows for its bridge is then a beat map
whose gaps widen there, and a band that drifts is covered too, which a tempo per anchor was not. See
0281's *Alternatives considered*. Its findings were carried over: everything after `BeatGrid` takes
beat times, `GridKey` must include the map, and "tempo" already names playback speed in
`SongTempoTransition`. Still open from it, and now B3 and B6 of the beat map: detection that proposes
and never commits (it needs a per-song prior and hysteresis, or one window flipping to double time
reads as a section), and ADR 0131's warning before the tempo changes, which a map makes nearly free.
Naming a section is the song map's (ADR 0232).

## The transport lights up with nothing scheduled — ✅ FIXED 2026-08-12 (re-diagnosed first)

Kept for the re-diagnosis, which is the useful part: the entry sat here for three days describing a
trigger that could not happen, and the fix that shipped is not the one it prescribed.
`primeSchedule` now claims `scheduled` only when something was really queued, `play()` rewinds when
it finds nothing left, and `PracticeAudioEngineTests` pins both (they fail against the old engine
with the playhead stuck at `duration`). The "out of range" loop state was **not** built — see why
below. `SongRelinker.Outcome`'s doc comment and ADR 0152 §4 were corrected in the same change.

**What was originally claimed:** that a **shorter** replacement file (ADR 0152 §4, "may no longer
line up") could strand a loop entirely past the new end, so both ends clamp to `totalFrames`,
`frameCount` becomes 0, and nothing plays.

**Why that can't happen.** `Loop.start`/`.end` are **fractions of the song (0...1)**, not seconds —
and every path that turns them into seconds divides by a duration read from *the file that is
actually open*:

- `SongRelinker.apply` writes `song.duration = prepared.duration`, taken from `WaveformExtractor`,
  which computes it as `totalFrames / sampleRate` of the new file. Both relink entry points (the
  library's `SongDetailsSheet` and the practice screen's `relinkAudio`) go through it.
- `WaveformPracticeModel.duration` prefers `engine.duration` — the open `AVAudioFile` — over the
  stored one, and `LoopRunModel` multiplies by `engine.duration` directly.

So a fraction times a live duration is inside the file **by construction**. A shorter replacement
file doesn't strand loops past the end; it **rescales every one of them proportionally**. That is
the first bullet of the old entry (the loop now covers different audio — a musical problem, not a
silent one), and it is what happens to *all* loops, not to some. The "straddling" and "entirely
past" cases don't exist. `SongRelinker.Outcome`'s doc comment ("loops beyond the new end won't
play", `SongRelinker.swift:52`) and ADR 0152 §4 both need this correction.

**The trigger that does reach it: a playhead parked at the very end, with no loop.**
`seek` clamps to `duration`, and `framesToSeconds(totalFrames)` → `secondsToFrames` round-trips
exactly, so `seekFrame == totalFrames`. Then `primeSchedule` takes the straight-through branch and
calls `scheduleSegment(file, fromFrame: totalFrames, toFrame: totalFrames)` — `count == 0`, an
early `return`, nothing scheduled, no completion callback — while `primeSchedule` sets
`scheduled = true` regardless. The transport lights up, the playhead runs, **nothing sounds**, and
nothing detects it. Reachable two ways, neither of them exotic:

- `seekToFraction(1.0)` — scrub or tap the waveform at its far right edge.
- `TransportSkip.target` clamps to `duration`, so skipping forward inside the last increment lands
  on it too.

**Not new, and not about ADR 0152 at all** — this is as old as the straight-through scheduler.

**Shape of the fix:** `primeSchedule` should only claim `scheduled` when something was actually
scheduled (return a `Bool` from both branches), and `play()` should not enter the playing state —
lit transport, running timer — when nothing was. Then decide what a play at the very end *should*
do: almost certainly rewind to 0 and play, matching `handleReachedEnd`, rather than refusing.
**The "out of range" loop state for the loops list is no longer needed** — no loop can be out of
range. Unit-testable off `primeSchedule`'s return plus the `seekFrame == totalFrames` case; the
`AudioMath.loopSegment` clamping the old entry pointed at is not where the bug lives.

## ADR 0140, slowed-audio quality — COMPLETE: slices 1–2 SHIPPED (#209), slice 3 adopted 2026-08-04 (#211)

> **Corrected 2026-11-17:** this heading said slice 3 was deferred for three months after it shipped.
> The A/B ran on 2026-08-04 (`pocket-226`), `'tmpt'` won, and `pocket-228` made it the default with no
> toggle (ADR 0140's status, `TimeStretcher.Kind`). The rest is the entry as it stood on 2026-08-02.

**Was the priority ahead of the queue below, and is now largely discharged.** Track A/B are new
features; this was the oldest feature in the app sounding worse than it needed to, on the surface that
gets used every session. Independent of everything in the 0135–0139 order — different subsystem
(`Core/Audio`), zero file overlap — so slice 3 can still run in parallel rather than displacing them.

Three slices, in [ADR 0140](decisions/0140-slowing-down-shouldnt-cost-the-sound.md):

1. ~~**Smoothness + the `TimeStretcher` seam.**~~ **✅ SHIPPED 2026-08-02** (#209).
   `TimeStretcher` owns the AU, its clamped rate and its latency; the metronome reads `stretcher.rate`
   instead of the unit. Smoothness now climbs linearly in the **stretch factor** — 4.0 at and above 1×,
   8.67 at 0.5× (past Apple's 8.0 default), 18.0 at 0.25× — frozen in the pure `StretchQuality` with 8
   tests. Note `overlap` turned out **not** to be deprecated at the Swift level; the rename is at the
   AudioToolbox constant only, and the SDK header states the "higher = fewer artifacts" semantics
   outright. Device verdict: overall quality much better, **0.25× still rough** — which is what makes
   slice 3 worth doing.
2. **Latency compensation — the actual defect. ✅ SHIPPED + DEVICE-CONFIRMED 2026-08-02 (#209).** The click
   bypassed the stretcher by design, but the stretcher has **93 ms latency at 1×, 139 ms at 0.5×**, and
   nothing compensated, so the click led the song by a rate-dependent flam (a 16th note at 120 BPM is
   125 ms) — the visual playhead too. `currentTime` is now published in *heard* time via the pure
   `AudioMath.heardPlayhead`, which corrects the click and the cursor in one subtraction and leaves
   `MetronomeSchedule` alone. A/B'd on the iPhone at 0.25×: **"on is definitely tighter"** — so the
   flam was real and `AVAudioEngine` does not compensate node latency internally. The Debug toggle is
   kept as the rig for slice 3.
3. **The `'tmpt'` A/B. ⏸ DEFERRED 2026-08-02** — pick up here. Apple's *high quality* stretcher is verified present on iOS, instantiates,
   renders, covers `0.25…1.5` exactly, and measured **lower** latency than what we use (79 ms vs
   139 ms). Adopt only on the ADR's four-part device rule; delete the toggle otherwise. **Slice 1's
   device pass strengthened the case:** with the smoothness curve fixed, the overall quality is much
   better but **0.25× is still rough** — at a 4× stretch the ceiling is the AU, not the setting.

**Watch items** (the first three are now settled by the build; kept as the record of *how*):
- ~~Slice 2 touches `updateCurrentTime`'s loop-wrap maths. Offsetting reported time near the seam can
  push `loopIteration` early, which would advance the ADR-0013 ramp a beat early **every pass**.~~ ✅
  handled — `loopIteration` deliberately stays on the **rendered** clock, so only the reported time
  moves. The correction is **`latency × rate`** (latency is real output seconds, a playhead is source
  seconds); inverting it over-corrects by `1/rate`.
- ~~`PracticeAudioEngine+Metronome.swift:54` is the only reader of `timePitch.rate`.~~ ✅ done in
  slice 1 — it reads `stretcher.rate`, and nothing else in the tree names the AU.
- ~~**Slice 2 is one offset, not two**~~ (ADR build note 4) — ✅ confirmed in the build: `refreshMetronome`
  derives its delay from `currentTime`, so redefining `currentTime` as *what you hear now* fixed the
  click and the cursor together and left `MetronomeSchedule` untouched. Clamped at 0 — the playhead
  would otherwise read negative for the first ~93 ms.
- **Hand-tapped beat grids already contained the offset** (ADR build note 5), and this **shipped**, so
  it's live: `WaveformBPMSheet` captures tap-tempo and the downbeat from `currentTime` and you tap to
  what you *hear*, so a tapped grid self-cancelled the flam at 1× and stopped cancelling as you slowed
  down. Grids tapped from now on land where you meant them; **tempos tapped before #209 now sit ~93 ms
  late — re-tap them, don't read it as a regression.** Noted in `CHANGELOG.md`.
- Do §5's output trim **before** the slice-3 listening test. Clipping sounds like stretch artifacts and
  would be credited to the wrong thing.
- Simulator lies about all of this. Every claim here except the two pure functions is device-only.

## Build order — ADRs 0135–0139 (decided 2026-08-01; all shipped, 0139 slice 2 last, #211)

Five ADRs landed as **decisions only, no Swift**: 0135–0138 on main (squash `0187282`, PR #203) and
0139 on `pocket-217-off-guitar-session`. Each ADR carries its own slices; this is the sequence
*across* them, which lives nowhere else. Two tracks that barely touch — Track A is loops/planner,
Track B is the freeform block.

**A0 — verify ADR 0117's write path on device. ✅ DONE 2026-08-01.** All three seams exercised on the
iPhone and the store read directly (`devicectl … --domain-type appDataContainer`, then SQL over
`ZPRACTICERUN`): `.exercise`, `.loop` and `.earLoop` rows all present, every `unitUID` resolving to a
real named exercise or loop, `routineUID` set for routine blocks, tempo fields populated per kind. No
seam silently fails to log. One thing surfaced that ADR 0138 should decide: **standalone ear training
(`EarTrainingSheet`) writes no row at all** — ADR 0117 rules it open-ended — so only ear blocks *inside
a routine* contribute dueness.

1. **ADR 0137 — dueness from the log. ✅ BUILT 2026-08-01** (`pocket-218-dueness-from-the-log`).
   `PracticeLog.lastPracticedByUnit` + tests, a defaulted `lastPracticed:` param on
   `PracticePlanner.library` and `planGoalSession`, and **one** call site querying the log — not two:
   `RoutineLibraryView` and the goal-less fallback both use `planQuickSession`, which is
   exercises-only and never projects a loop. No UI, no schema, no migration.
2. **ADR 0138 — per-mode gates (ear arm). ✅ BUILT 2026-08-02** (`pocket-219-per-mode-gates`).
   Preconditions extracted to a pure `LoopModeAccess` (trainer + ear arms; **improvise deliberately
   absent** until `isBackingTrack` exists — its `switch` has no `default`, so step 3 won't compile
   until it states the third gate). Ear bucket ungated, all-loops filter added to `LibraryOptionsMenu`
   as an optional *widening* filter, per-mode row affordances, empty state rewritten.
   **Device-verified 2026-08-02** — the flagged noise risk did not materialise: Ear reads 46 against
   Loops' 38 on a real library, 8 rows longer rather than the "several times" the ADR feared.
3. **ADR 0135 slice 1. ✅ BUILT 2026-08-02** (`pocket-220-backing-track-loops`). `Loop.isBackingTrack`
   (+ `LoopEditSnapshot` staging and the settings-sheet toggle with its guidance footer),
   `ImproviseSheet`/`ImproviseView`, `EntryKind.improvise` 🎸, `PracticeRunKind.improvise`, the
   Loops-library **Backing tracks only** filter and per-row **Improv** button, and the improvise arm
   of step 2's gate. `LoopRunMode.improvise` landed **here** rather than in step 4 — `LoopModeAccess`'s
   `switch` has no `default`, so the gate can't be stated without the case. Two boundaries moved,
   both recorded in the ADR's build notes: the **Improvise bucket went to step 4** (a bucket authors a
   routine block, which is all of slice 2 — shipped alone it would author blocks that fall back to the
   trainer), and the shelf filter **replaces** the trainer gate instead of composing with it (composing
   hides the unmeasured flagged loops B9 exists to admit). **Device-verified 2026-08-02**, including
   the two-button row (Ear + Improv side by side), both filters, and the unmeasured-flagged case the
   shelf-vs-gate decision exists for.
4. **ADR 0135 slice 2 + ADR 0141 slice 1. ✅ BUILT 2026-08-02**
   (`pocket-223-improvise-block-and-lengths`, stacked on `pocket-220`). Improvise is a real routine
   block (stage, pick, run view, bucket, previews), and both ramp-less block types now carry a planned
   length. **Device-verified 2026-08-02** — the countdown, the loop-boundary end and "No time limit"
   all confirmed on the iPhone. ADR 0141 was written for this: `docs/decisions/0141-…`. Note `AddRoutineUnitSheet` split its search layer into
   `AddRoutineUnitSheet+Search.swift` as planned below.
5. **ADR 0135 slice 3 + ADR 0139 slice 1. ✅ BUILT 2026-08-02**
   (`pocket-224-improvise-planner-and-off-guitar`, PR #208). The shared structural change landed as
   `PlannerCandidate.runMode` → `SessionBlock.focus/play(…, mode:)` → `RoutineItem.loopRunMode`, set by
   the materialiser on loop blocks only and deliberately kept out of `PlannerUnitRef` (the dedup key).
   `improv.vocabulary` resolves without a target song and plans as the trailing `play` block;
   `ear.*` reaches loops by capability via `LoopModeAccess`; `SessionConstraint.offGuitar` is a
   defaulted parameter that **pins** surviving loops to `.ear` rather than filtering, surfaced as the
   unpersisted **Away from your instrument** toggle. Device-verified 2026-08-02.

**Track A is paused here.** The remaining Track A work — ADR 0139 slice 2 — is deferred (below), and
**ADR 0140 slices 1–2 have since shipped** (#209), so what's left is **ADR 0140 slice 3** (a different
subsystem, `Core/Audio`, zero file overlap with anything in this order) or **Track B / ADR 0136**,
which is what unblocks 0139 slice 2.

**Track B — ADR 0136 (freeform blocks), independent of all of the above.** Touches
`ExerciseTemplate`, `NewExerciseSheet`, a run screen and two planner assertions; near-zero overlap
with Track A, so it can run in parallel or go first if a visible feature is wanted sooner.

**ADR 0139 slice 2 — DEFERRED 2026-08-02.** Freeform blocks declaring themselves off-guitar is
blocked on Track B in any case (there are no freeform blocks to declare anything yet), and slice 1
already delivers the headline case — *"fifteen minutes and no guitar"* builds a real session from ear
work. Slice 2 widens the *material* an off-guitar session can draw on (transcription, note names,
songwriting); it does not make the session type exist. Pick it up **with or after ADR 0136**, not
before: building it first would mean inventing a freeform block to hang the flag on. Nothing decays
in the meantime — the `constraint` parameter and the pin-not-filter rule are shipped and tested, and
slice 2 only adds a second source of off-guitar-eligible units to a pool that already has one.

**Watch items to carry into the branches:**
- ~~`AddRoutineUnitSheet.swift` needs its search layer split out before the Improvise bucket.~~ ✅
  **DONE 2026-08-02** — `AddRoutineUnitSheet+Search.swift`, sheet back to 271 lines. Note the split
  forced several `private` members to internal: Swift has no cross-file-private for one type, the
  same tax `LoopEditSheet+Fields` already pays.
- ~~Standalone sheets log no `PracticeRun` row — undecided.~~ **DECIDED by ADR 0141 §L7**: they stay
  unlogged *by rule*, because a routine block has a planned length and therefore an honest duration
  while an open sheet does not. No longer an open question.
- `UnitDuplication`, the preset seeder and bulk import must carry `Exercise.notes` once ADR 0136 makes
  it mean something. A duplicate that drops the instructions drops the exercise.
- Two **silent-break** claims in ADR 0136: `SkillFamilyMap` omitting `.freeform`, and
  `PracticePlanner.library` *not* extending its `.warmup` exclusion to it. Nothing crashes if either is
  wrong; the planner just quietly misbehaves. Unit tests, not manual checks.
- ADR 0139 §O2b: dedup stays keyed on the unit, **not** unit-plus-mode, or one loop lands in a session
  twice — once to train, once to sing back.
- Per branch as usual: `swiftlint --strict`, the generic-simulator build, `-testPlan PocketAll`,
  `CHANGELOG.md` for the user-visible ones, and device verification before calling anything done.

## Improvise — a fine-tuning pass (parked 2026-08-02, after ADR 0140) — in 1.5's review, item 4c

**Reviewed for 1.5 on 2026-11-18: stays parked.** There's no list of refinements yet; gather it from use.

The improvise surfaces shipped across ADR 0135 slices 1–3 (`ImproviseSheet`, `ImproviseLoopRunView`,
the Improvise bucket, the `improv.vocabulary` resolution and the trailing `play` block) are **a good
first version, not the finished thing** — flagged at PR #208 and deliberately left for its own change
rather than widened into the planner branch.

**Sequenced deliberately after ADR 0140**: the sound-quality work comes first, and improv is the mode
that most depends on the sound being right — it is playing *over* a backing track at whatever speed
you chose, so a flamming click and a smeared stretch are felt harder here than anywhere else. Tuning
the experience on top of audio we already know is wrong would mean tuning it twice.

The specific refinements are the player's, gathered from use — **capture them before starting**, since
"fine-tuning" without the list is not actionable cold.

## ADR 0129 device-test findings — ALL FIVE FIXED (2026-07-31, branch `pocket-209-session-block-model`)

Device-tested on the iPhone 16 Pro after ADR 0129 landed (5 commits, `5b1dc10`…`19aca0d`).
**Confirmed working:** the store migrated with the library intact, Quick and Focused both generated as
expected (Quick = warm-up + 3 focus items, no rests, "~15m"; block model correct). Five problems and
one feature request came out of it; the five are **fixed on this branch**, ADR 0129 amended in place.
Kept here as the record of what was found and how it was resolved — **not** outstanding work.

1. **An exercise didn't start after a Skip.** Cause found by inspection and **pre-existing on `main`,
   not an ADR 0129 regression**: `StandaloneMetronomeEngine.stop()` ended with a process-global
   `AVAudioSession.setActive(false)`. SwiftUI starts the incoming block's engine *before* tearing down
   the outgoing one, so the outgoing `stop()` deactivated the session the new run had just activated —
   its player node never rendered, `renderSampleTime()` stayed `nil`, `tick()` bailed before advancing
   the beat, and the count-in froze at 4 with a live UI and a silent click. Fixed by reference-counting
   the session (`AudioSessionLease` / `AudioSessionClaim` in `AudioPlumbing`): last producer out
   deactivates. **Not device-verified yet** — the diagnosis is from the code, so confirm on the phone.
2. **The fit overrode the authored dwell (and the preview disagreed with the run).** Settled as a
   design decision with the user: **bound the fit and let the estimate give way.** `clampedDwell` holds
   the fit to 0.5…2.5× the authored dwell, and `effectiveMinutes` prices the ramp that will actually
   play, so a slot the fit can't reach reads as what it really takes. The block preview now carries
   `plannedMinutes` and draws the fitted staircase. Rejected: block-follows-authored-length (preset
   minutes stop being predictable), opt-in fit (the model's promise off by default).
3. **Loops were left out of the block model.** Both gaps closed — `Loop.rampFloor` mirrors
   `Exercise.rampFloor` in `×` units (the run screen now reads it rather than re-deriving its own), and
   the new `LoopEstimate` fits a loop block by its dwell (passes at command) with the same clamp. Ear
   blocks have no ramp and keep region × repeats.
4. **One goal crowded out the others.** `PlannerCandidate.goalUID` + `SessionBuilder.roundRobin` —
   goals take turns, most-due goal leads and takes the odd slot, an exhausted goal is skipped rather
   than holding a place.
5. **Staircase labels overlapped.** `RoutineStairs` captions are now bounded by their own group's
   width (scaling down, or dropping below `minCaptionWidth`) instead of being free-sized, so they can
   abut but never collide — independent of how lopsided the ramp is.

**Warn before the tempo changes — visual half BUILT, audible half deferred.**
**[ADR 0131](decisions/0131-warn-before-the-tempo-changes.md)**, branch
`pocket-211-tempo-change-warning`. Shipped: a pure `pendingChange(…)` on both ramps, a one-bar window
clamped to half a plateau, `Settings ▸ Tempo changes` (Off/Show), and three visual carriers — the run
caption, the staircase pre-light, and a static edge on the drill surface. Not device-tested yet.

**Device-verified 2026-07-31** on an untemplated exercise: all three carriers fire together and the
caption reads clearly ("Backing off to 75", staircase `reach` lit with `back off` pre-lit).

**Parked — visual redesign.** Functionally right, but the presentation wants another pass. Two things
seen on device, neither critical:

- **The edge around the beat dots is the weak spot — probably the wrong idea there, not just the
  wrong styling.** On an exercise with no template the drill surface *is* `BeatIndicator`, so the
  outline draws as a pill around four small dots and reads as a selected segmented control. Don't
  start from "tune the stroke": ask what would actually indicate an imminent tempo change on a
  *dots-only* screen, where the dots themselves are already the beat. ADR 0131 §3a reasoned the
  static-edge decision about a **board**, and may be right there and wrong here — in which case the
  fix is a per-surface treatment, and the "one modifier on `ExerciseTemplateSurface` covers all five
  configurations" argument (§3a's second bullet) is the thing that has to give.
- **Only 1 of 5 run configurations has been seen.** Fretboard, strumming, chords and strum-chords all
  route through the same modifier but have very different bounds; the edge's geometry (12pt radius,
  2pt stroke) is unverified against any of them.

Revisit as a design task, not a bug. The teal-vs-plum question from ADR 0131 §3a is still open and
should be settled in the same pass.

Still open, in the ADR and deliberately unbuilt:

- **The `sound` mode** (§3) and what it needs — §5's scheduled-beat boundary (new engine state, plus a
  stale-origin path on mid-run signature changes) and §6's `scheduledLevel` precedence change, which
  costs a strum drill its pattern for a bar. All audio-path work needing device verification. Worth
  revisiting after practising with the visual half: it exists for the plain metronome exercise and
  loop practice, where the eyes are on the hands rather than the screen.
  **§5 is now ADR 0132's to build** — the click withdrawal needs the identical captured origin, so
  whichever ships first pays for it and `sound` is left holding only §6.
- **§7's loop warning.** Currently quiet rather than broken (a one-pass plateau's clamped window can't
  be reached by an integer rep count). Needs a fractional rep position on `LoopRunModel`.

## The click withdrawal (ADR 0132 — **slice 1 SHIPPED**, slice 2 out of v2) — in 1.5's review, item 4a

**Reviewed for 1.5 on 2026-11-18: stays parked.** Still waiting on what users say, as below; not closed.

Silent bars: the click thins to the downbeat and then out on a fixed eight-bar cycle, so the player
carries the pulse and hears their own drift when it returns.

**Slice 1 shipped** 2026-08-05 (PR #213, `d694c2d`), device-verified — but **§4 narrowed on the
device**: withdrawal is now the free-play metronome tool only, and only while the click is steady. A
withdrawing click during a climbing ramp is two demands at once, and the reference leaves exactly as
the thing you're measuring against changes.

**Slice 2 (the per-exercise override) is out of v2 — parked 2026-08-05, door left open.**
`Exercise.clickWithdrawalRaw: String?`, `nil` = inherit (never collapse into `off`, or the global
setting silently becomes a new-exercises-only preference), plus its `ConfigureExerciseForm` row. The
pure resolver **already takes its `exercise:` argument**, so what remains is the model field and the
form row.

It is parked rather than scheduled because **the narrowing made it unbuildable as written**: a
per-*exercise* override for a metronome-only feature configures a value `resolve` cannot read
(`onMetronomeTool` is false on every exercise run). The prior question is whether withdrawal belongs
in exercise runs at all — one guard in `ClickWithdrawal.resolve` — and that was parked pending device
evidence. **Revisit on user feedback**, not on another pass from the same two hands: a scope call
made from one device's worth of practice shouldn't be reversed from the same device.

Two other costs of the narrowing, recoverable by the same guard: §3's emergent warm-up/dwell
distribution is now unreachable, and §7a's plain untemplated metronome *exercise* loses the feature.

Open question the ADR names rather than settles: on fretboard/chord drills the content advances on
the beat, so the eyes keep a pulse the ear has lost and the withdrawal is partial there by
construction (§7a). Whether that is worth a further answer is a device-testing question — and it only
comes back into scope if the guard above is relaxed.

## Command moves both ways (ADR 0134 — **slice 1 SHIPPED**, slice 2 parked) — in 1.5's review, item 4b

**Reviewed for 1.5 on 2026-11-18: stays parked.** Settling after the run (slice 1) covers a run that fell
apart; mid-run settling still needs its own ADR before any build.

The post-run offer can only ever raise `command`, so a run that fell apart still lands on a Done
screen reading "you summited it — bump the drill up". The ramp completes on a timer (the app never
listens), so a bad run reaches that screen exactly as a good one does. - **Slice 1 — the symmetric offer. BUILT 2026-08-01.** `PromoteOffer` → `CommandOffer` with a
  direction chosen by the mastery tap already on that screen (1–2 settle · 3 nothing · 4–5 / unrated
  raise, so the unrated path is unchanged). Settle defaults to the backoff the run just played and
  ranges down to the instrument's floor. The working-floor pull-down and the backoff-pin clear are
  pure `CommandOffer` helpers with two callers each — the model setters *and* the run screens' local
  `@State`, because `persist()` would clobber a direct model write (ADR 0134 §10). Adds a derived
  `Loop.backoffPercent`. No stored field, no migration. **Not yet device-tested.**
- **Slice 2 — mid-run settling, needs its own ADR.** A transport action that drops the live run to
  its backoff plateau and keeps playing, instead of forcing a stop. Touches `CommandRamp` in flight,
  re-anchors the grid, and owes ADR 0131 a warning (a settle *is* a tempo change). Audio-engine work,
  not completion-screen work.

The copy is load-bearing and named as such in §5 — the settle row has to read as technique, not
concession, and the mastery caption is the only place the player learns that rating honestly buys
them anything. Not decoration to trim at build time.

## A loop can be a backing track (ADR 0135 — SHIPPED, all three slices; #207/#208)

> Slices 1–3 are built and device-verified. The section below is the **original decision record**, kept
> for its reasoning and rejected alternatives; the build notes live in the numbered order above. The
> improvise surfaces still want a fine-tuning pass — its own section further down.


Looping a chord section of a song and playing over it already works; the app just doesn't know it's
happening. The section is indistinguishable from the four-bar lick being ground at 60%, so it can't
be found later, run in a mode that suits it, or reached by the planner. The answer is ADR 0104's
shape again — a mode on a loop the player already owns, playing the real audio (0104 E5), notes into
the Journal — plus one thing ear training didn't need: a **flag**, because any loop can be sung back
but not every loop is jammable.

- **Slice 1 — the flag, the surface, the shelf.** `Loop.isBackingTrack` (a `Bool` with a declaration
  default, `isFavorite`'s pattern exactly) staged through `LoopEditSnapshot`; a toggle whose caption
  is guidance the app does not verify — *whole number of bars, no vocal*, aimed at the **musical**
  seam, since `PracticeAudioEngine` already crossfades the audio one. `ImproviseSheet` off the loop
  edit sheet: continuous playback, live percent (`setAuditionPercent`, no ramp), Journal note under a
  new `EntryKind.improvise`. Backing filter beside Favourites in the loops library — in-memory, not a
  `#Predicate`.
  The run follows `EarLoopRunView`'s shape: clock starts on appearance, an explicit **Done** is a
  genuine completion, no `RoutineBlockDoneView` (nothing to grade), logs a new
  `PracticeRunKind.improvise` with no tempo.
- **Slice 2 — the routine block.** `LoopRunMode.improvise` + `ImproviseLoopRunView`, mirroring ADR
  0104 Slice 2's `.ear` wiring. Access points decided (§B8/B8a): a fifth `bucketRow` in
  `AddRoutineUnitSheet`, and a per-row button in `LoopLibraryView` beside Ear but **only on flagged
  rows** — the Improvise count diverging from Ear's is the flag explaining itself.
- **Blocker on both access points (§B9):** `LoopLibraryView.visibleLoops` and
  `AddRoutineUnitSheet.trainableLoops` both gate on `commandTempo != nil`, and a backing track has
  none by design — so a flagged, unmeasured loop is invisible on the two screens the flag exists to
  populate. Gate becomes `commandTempo != nil || isBackingTrack`; the "no measured loops yet" copy
  has to admit the second route. The same tension already exists for ear-training blocks and stays
  unresolved (§B9a).
- **Slice 3 — the planner.** Closes a hole worth naming on its own: `improv.vocabulary` is
  `.repertoire` mode, `repertoireCandidates` returns `[]` without a target song, and the "Improvise in
  a style" goal template sets `requiresTargetSong: false` — so that goal's improv-specific skill
  produces **zero candidates today** and has since it shipped. It looks fine because its two scale
  skills still resolve. Backing loops become that skill's unit, planned as `play` blocks (unbudgeted,
  ADR 0014 R1). Needs `SessionBlock` to carry a `LoopRunMode`, which it doesn't today — the only
  non-mechanical piece.

**Loop dueness is inert — found while tracing §B6, not caused by it. Now ADR 0137 (below).** `Loop`
has no `lastPracticed` field, and `PracticePlanner.library` hard-codes `lastPracticed: nil` for every
loop, which `DueScore.dueness` reads as *max-due*. So `goalWeight × dueness × (1 − mastery/5)`
collapses to mastery alone for **every** loop candidate.

Rejected on the way (ADR 0135): synthesising a bed from a `ChordProgression` through the Hear engine
(re-loses ADR 0104 E5 — the point is real music, and the sampler tone isn't a bed); overloading
`LoopType.chords` or a free-text tag rather than a typed flag; retyping `improv.vocabulary` to
`.loopDrill` (wider blast radius than the hole). Parked: a scale/box overlay driven by `Song.key`,
bulk-flagging via ADR 0125's multi-select, and exposure surfacing on the Practice log.

## Practice you can do without your instrument (ADR 0139 — slice 1 SHIPPED #208, slice 2 SHIPPED #211)

> **Corrected 2026-11-17:** slice 2 was built on 2026-08-04 (`pocket-227-freeform-blocks`, #211),
> straight after ADR 0136 unblocked it; ADR 0139's status says so. The next line is how it stood before.
>
> Slice 1 shipped; **slice 2 is the outstanding half** and is blocked on ADR 0136. Original decision
> record below.


Closes ADR 0138 §G6, both halves. Two facts that had never been introduced: the three `ear.*` skills
map to `ExerciseTemplate.earTraining`, which isn't in `creatable`, so they resolve to **zero
candidates** permanently — the mode shipped and the planner was never told. And `SkillMode.offGuitar`
sits on eight skills (`ear.*`, `know.*`, songwriting) with nothing branching on it. Between them is
*"I have fifteen minutes and no guitar"* — a real, frequent situation no practice app answers,
because they all assume the instrument is in your hands.

- **Slice 1 — ear becomes plannable, and the session type exists.** Off-guitar is a property of the
  **mode**, not the material (ADR 0138 §G1 again): `LoopRunMode.ear` is off-guitar, `.trainer` and
  `.improvise` aren't, and no flag lands on `Loop`. Audible loops serve the `ear.*` skills **by
  capability** — no tag — which makes three routes now deliberate: by tag (ADR 0074), by flag (0135),
  by capability (here). The session type is a `constraint` parameter on the existing entry points,
  defaulted to none; same weighting, dueness and packing, smaller pool. Sizing already works —
  `estimatedMinutes(for:mode:plannedMinutes:)` opens with `guard mode != .ear`, written mode-aware and
  never yet exercised.
- **Slice 2 — freeform blocks (ADR 0136) may declare themselves off-guitar.** Player-declared, never
  inferred (§F8 holds). This is what makes the session more than three ear blocks, and it's the
  general route for transcription / note-names / songwriting.

**Shares its one structural change with ADR 0135 §B6a:** `PlannerCandidate` and `SessionBlock` carry
no `LoopRunMode`, so an ear-resolved loop would build as a trainer block and hand the player a ramp
they can't run. Whichever ADR is built first owns it. Dedup must stay keyed on the unit, not
unit-plus-mode, or one loop appears twice in a session (once to train, once to sing back).

Decided too: user-facing name is **"Away from your instrument"**, never "off-guitar" — ADR 0116 made
this multi-instrument and a bassist shouldn't be offered a guitar-named session; the taxonomy case
keeps its name in code. §O7: `know.*` and `create.songwriting` had the same zero-candidate hole.
**Closed for the planner by ADR 0216 slice 2** — a Freeform block can state any skill, and the goal
editor offers *Write your own practice for it* for exactly these. A theory surface (ADR 0094 T1) is
still deferred: the block is the player's, not a mode the app runs.
Honest limitation: the session is only as good as the loop library, so it lands better for
established users than new ones, and the empty state has to say something useful.

## Each mode gates on what it needs (ADR 0138 — SHIPPED, device-verified 2026-08-02)

> Built as `LoopModeAccess` + the all-loops filter; the feared noise didn't materialise (Ear reads 46
> against Loops' 38 on a real library). Original decision record below.


Closes ADR 0135 §B9a and refines §B9. `LoopLibraryView.visibleLoops` and
`AddRoutineUnitSheet.trainableLoops` both test `commandTempo != nil`, and the add-sheet applies it to
**two** buckets — which is why Loops and Ear training show the same count. The rule is real for the
trainer (the command tempo anchors the ramp) and irrelevant to every other mode.

For ear training it's worse than irrelevant, it's inverted: `commandTempo` is *"the fastest tempo the
player owns this loop at"* — a measurement you can only make by playing the passage. Ear training is
the one mode that needs no instrument in hand, and it's the mode gated behind having already played
the thing. The one practice available when you can't practise is hidden until you have.

**Decided: the gate moves from the loop to the mode.** Trainer keeps `commandTempo != nil`; ear needs
only resolvable audio (the shape `playableSongs` already uses for the Songs bucket — that precedent
exists, loops just never got it); improvise needs `isBackingTrack`. The Ear bucket's count will exceed
the Loops count, and that's the message rather than a defect. `LoopLibraryView`'s default list stays
trainer-gated (admitting every scratch region would drown the practice library) and gains an all-loops
filter in ADR 0126's trailing menu, with per-row affordances gated per mode. Empty-state copy has to
admit all three routes.

Explicitly out of scope (§G5): no new destination, no Home card, no session type — ADR 0094 T1's
dedicated ear space stays deferred where ADR 0104 E1 left it. Named but **not** fixed (§G6), both
planner-side and neither a gate: the three `ear.*` skills map to `ExerciseTemplate.earTraining`, which
isn't in `creatable`, so they resolve to **zero candidates** permanently (mirror of the
`improv.vocabulary` hole); and `SkillMode.offGuitar` sits on eight skills with **nothing branching on
it** — the vocabulary for "practice without your instrument" exists with no consumer.

## Dueness comes from the log (ADR 0137 — SHIPPED 2026-08-01)

> Built as `PracticeLog.lastPracticedByUnit` + a defaulted `lastPracticed:` on the planner. Original
> decision record below; its §D7 watch item (a completion seam that fails to log makes its unit read
> *max due*) still stands, and A0's device pass exercised all three seams.


Closes ADR 0135 §B10. `DueScore` is `goalWeight × dueness(lastPracticed) × (1 − mastery/5)`, but
`Loop` has no `lastPracticed` and `PracticePlanner.library` hard-codes `nil`, which `dueness` reads as
*max-due*. Every loop candidate therefore ranks on mastery alone, forever — a loop practised this
morning sits level with one untouched for a year. Cosmetic until loops started resolving goals; ADR
0135 §B6 and ADR 0104's ear blocks both make it load-bearing.

**Decided: derive it from the practice log, don't store it.** A pure
`PracticeLog.lastPracticedByUnit([SessionRecord]) -> [UUID: Date]` (group by `unitUID`, max
`startedAt`) feeding a defaulted `lastPracticed:` parameter on `PracticePlanner.library`; the two call
sites (`PlannerView`, `RoutineLibraryView`) `@Query` the log and pass the map. `SessionRecord` already
carries both fields, and `PracticeLog` is already the pure SwiftData-free aggregation layer, so it
lands where the unit tests can reach it. No field, no migration, and **retroactive** — existing
`.loop`/`.earLoop` rows give real dueness on day one. Every future mode counts for free, since
everything goes through the one `PracticeLogWriter` seam.

Two things it changes rather than merely fixes. Derived means **completed**, not started — unlike
`Exercise.lastPracticed`, which `markPracticed()` stamps from `commitAndStart()`. A hand-stopped run
logs nothing, so it doesn't reset dueness, which is the intended reading (opening a drill and bailing
isn't practice). And **exercises are deliberately not switched over** (§D5): they work today, and
moving them started→completed is a live ranking change for existing installs that deserves its own
argument. Until then the two axes answer slightly different questions — documented, not invisible.

Watch item (§D7): a completion seam that fails to log now makes its unit read *max due*, so ADR 0117's
write path — still not store-verified end-to-end — is a ranking concern as well as a stats one. The
failure direction is fail-safe (surfaces more, not less), but silent.

## A block for the practice we don't model (ADR 0136 — **SHIPPED #211**, 2026-08-04)

Pocket can't model every exercise a guitarist will ever do, and trying is a content treadmill. The
practice done *outside* the app is still practice, so the log and the mastery picture are both
quietly incomplete — and the more serious the player, the bigger the missing fraction. A freeform
block is the container for it.

✅ **Both slices shipped in #211 (2026-08-04)** — `FreeformRunView` / `FreeformBlockPreview` /
`FreeformSettingsSections` in `Features/Practice/`, and the watch item landed too: `UnitDuplication`
carries `notes`. The slice descriptions below are kept as the record of *why* it was built this way,
not as open work. Follow-on: ADR 0139 slice 2 lets a freeform block declare itself off-guitar.

Cheap because the progress spine is already content-agnostic: `PracticeRun` never asks what a unit
renders, `mastery` is pure player input, `Exercise.lastPracticed` + `markPracticed()` supply dueness.
And the payload field already exists — `Exercise.notes` (`String = ""`) is on the model and surfaced
**nowhere**: no editor, no reader, dead storage since it was added. So there is no migration.

- **Slice 1 — the template, its payload, its run.** A new `ExerciseTemplate.freeform` case — *not*
  ADR 0104's mode pattern (a mode needs existing material to re-run; a freeform block has none), and
  *not* `.basic` (which is click-first and doubles as the unknown-template fallback). `notes` becomes
  the instructions field with its own `BespokeEditor` branch. No tempo, no ramp. The run copies
  `EarLoopRunView` — clock on appearance, explicit Done as a genuine completion — **plus** the
  `RoutineBlockDoneView` ear blocks skip, because the rating is the whole tracking payoff. Logs
  `PracticeRunKind.exercise` with `tempoBPM: nil`; no new kind.
- **Slice 2 — routine and planner, mostly verification.** Goal-invisible falls out of the existing
  rule (`SkillFamilyMap.skillsByTemplate` omits a template ⇒ it never resolves a technique goal, as
  `.basic`/`.warmup` already do). Due-scored needs only that `.freeform` is **not** added to
  `PracticePlanner.library`'s `.filter { $0.template != .warmup }` exclusion. Both are silent-break
  claims, so they want unit tests.

The line the ADR rings off (§F1b): a **closed case with a free-text payload** is not a reopened
taxonomy. Free prose *inside* one curated case is not the old free-text `category` axis, and pressure
to let players name their own templates is a different ADR this one doesn't license. Also decided:
Pro (authoring, ADR 0112); user-facing name is "freeform", never "empty" — a block labelled empty
reads as broken, and it's about to hold the most personal practice the player has.

Watch items: `UnitDuplication` / presets / bulk import must carry `notes` now that it means
something (a duplicate that drops the instructions drops the exercise); and the library section can
grow unboundedly, since freeform blocks are cheap to make and invisible to goal resolution.

## Device-testing pass — plan of attack (2026-07-28)

Several days of on-device testing produced ~34 notes across four annotated screenshot sheets,
reviewed against the code and triaged 2026-07-28. **v1.0 is already approved and ready for
distribution — none of this chases that submission; all of it is 1.0.1 / v2 fast-follow.**
Sequenced cheapest-and-safest first so each slice is device-testable on its own.

**Decisions taken at triage — settled, don't re-litigate:**

- **Transport when loops are off** — the two sheets contradicted each other (−10/+10 seconds vs.
  jump-between-markers). **Resolved: seconds only.** Marker navigation is dropped; moving freely
  *within* the waveform matters more than one-tap restart, so rewind's single-tap "restart" is
  deliberately sacrificed.
- **"Advanced" means one thing** — a single Advanced disclosure holding **Rhythm** (the renamed
  quarters/eighths/triplets/sixteenths control, now a dropdown), Octaves, Sequence, Up-and-back and
  Start-from-lowest-root. Scale · Root · Layout · Position stay visible above the fold.
- **Enharmonics** — spell by key wherever a tonal centre exists (F major always reads B♭); the user's
  sharp/flat preference is a **tiebreaker only** where there is no key context (custom chords, the
  tuner, rootless drills). Not a global override.
- **"Start from the lowest root note"** — applies to **new runs only**, default on. There are no
  users yet, so no migration is owed, but the flag must not be read at render time or every saved
  run silently changes its note order.
- **Collection generated routines** — an **entry point to the generator** surfaced in Practice, not a
  second list of routines. Generated routines already save as ordinary routines; a parallel list
  would double them.
- **Fret range → 24, not 22.** The models already allow 24 (`ScaleLayout`, `FretboardRun`,
  `BassNeckLayout`); only the editors cap at 15. 24 also lets the octave double-inlay at fret 12 have
  its partner. Confirmed: **this does not create new scale/arpeggio shapes** — positions come from the
  shape catalogue and repeat at the 12th fret; a longer neck just reaches them higher up.

**Scrapped at triage (recorded so they don't come back):**

- **5-song import cap on free.** The slow-downer is the strongest acquisition hook, and there is
  currently no song axis in `AccessPolicy` at all — songs, loops and the slow-downer are entirely
  free. Adding a cap would have amended ADR 0112 to weaken the funnel. Dropped.
- **Two-line numbered dots on the picking board.** Loses to the 24-fret neck (they compete for the
  same pixels). Replaced by the slot-strip linkage in Slice 1.
- **Marker navigation on the transport** — see above.

**Slice 1 — fretboard authoring polish — DONE (branch `pocket-199-fretboard-authoring-polish`,
2026-07-28).** No ADR; all nine items landed. Notes worth carrying forward:

- **Start-from-lowest-root is a *trim*, not a rotation.** The run drops the box notes below the lowest
  root, so it still climbs strictly (the invariant the generator is built and property-tested on) and a
  one-octave run spans a true root-to-root octave. The alternative — rotating the sub-root notes to the
  end — would have kept every note on the board at the cost of a downward leap mid-run. **If the trim
  reads wrong on device, that rotation is the other option; the flag and its plumbing don't change.**
- **The flag is stored on the recipe with split defaults** — `true` from `init` (new runs), `false`
  from `decodeIfPresent` (saved runs) — so nothing already authored reorders itself.
- `ScaleRun.positionNotes` was split out for this: the position label and anchor fret describe the
  shape the **hand** covers, so the run's starting note can move without renaming the box.
- **"Enlarge the Movement/Advanced row labels" was really a *colour* difference** — the fonts were
  already identical (`.futura(.subheadline, .semibold)`); the hand-rolled disclosure titles just
  weren't setting `textPrimary`. Both now use `EditorFieldLabel` via the shared `EditorDisclosure`.
- The chevrons and the Futura position label land in **all four** fretboard editors, as flagged — the
  stepper is shared and the change was accepted everywhere rather than gated.
- `FretboardDrillEditor` was split (`+Board.swift`) to stay under the 400-line ceiling.
- **Renaming the control surfaced a model gap: Rhythm is editable after creation, and the command
  tempo it was earned at isn't recorded anywhere.** Not a Slice 1 regression — it predates the rename —
  but the Rhythm dropdown is now the most reachable way to trigger it. See *A command tempo is
  meaningless without its note rate* under **Near-term**.

**Slice 2 — small player fixes — DONE (branch `pocket-200-slice2-player-fixes`, 2026-07-29).** All
three items landed; no ADR. Notes worth carrying forward:

- **Train your ear pauses the waveform** via a new `onOpenEarTraining` callback on `LoopEditSheet` →
  `model.pauseForNestedAudio()` — the same double-audio guard `launchPendingPractice` already applies
  for "Practice now" (ADR 0082), since `EarTrainingPlayer` wraps its own `LoopRunModel` engine. Pause,
  not stop, is what makes the transport read **Play** on return.
- **The "Follow" toggle** (zoom anchors to the playhead vs. the pinch, ADR 0098) sits on
  `ModeDescriptionLine` between the ⓘ and Grid, reading/writing the *same* `AppStorage` key as the
  Settings toggle — no new setting, no plumbing, since `setZoom` already reads `AppSettings` at gesture
  time. The ⓘ popover gained a line explaining it.
- **Open on create** — a created exercise pushes `ExerciseRunView` from the create sheet's
  `onDismiss` (pushing *into* a dismissing sheet drops the push, hence the two-state stage-then-promote),
  and a **single clean** import pushes the song's waveform from both Home and Library. Both use
  Bool-bound `navigationDestination`, not `item:` — a just-inserted model's `persistentModelID` flips on
  the first autosave and pops an item-based destination (ADR 0090). The predicate lives on
  `SongImportSummary.isSingleCleanImport` (pure, unit-tested); auto-opening also consumes the
  "Imported 1 song." alert, since the screen *is* the confirmation.
- **Device pass found a pre-existing gap: a BPM with no 1 reads as a broken grid.** `commitTempo`
  won't guess the phase (ADR 0022), so a BPM-only commit leaves `beatGrid` empty — no gridlines *and*
  no Grid toggle, unexplained. The toggle's slot now shows **Set the 1** (`model.needsDownbeat` →
  `beginSetDownbeat()`). Related to, but smaller than, Slice 5's "keep a visible affordance while the
  tempo is unknown" — that one is about discovering *Set BPM* on a fresh import; this is about the
  half-set state after it.
- **Deliberately not included:** the metronome automator's "Save as exercise" seam still just saves. It
  fires mid-climb inside a full-screen cover with no stack to push onto, and yanking the user out of a
  running metronome session is the opposite of what that seam is for.
- `HomeView` was split (`HomeView+Actions.swift`) to stay under the 400-line ceiling.

**Slice 3 — list-component uniformity — DONE (branch `pocket-201-slice3-row-actions`, 2026-07-29).**
The `.pocketRowActions(...)` modifier landed as planned (long-press menu → swipes → undo toast),
adopted by exercises, routines, loops and songs, with duplicate folded in. No ADR. Notes worth
carrying forward:

- **Undo is a *deferred delete*, not delete-then-restore.** The waveform's ADR 0019 toast rebuilds a
  loop from a snapshot, which works because a loop is a handful of scalars with one owner. It does
  not generalise: restoring an `Exercise` or `Song` would have to rebuild routine-block links, song
  links, journal entries and takes that the real delete has already nullified or cascaded away. So
  `RowDeletionCoordinator` hides the row and defers `context.delete` until the window closes — on
  timer expiry, a second delete, `onDisappear`, or leaving the foreground. Nothing is ever lost by a
  missed commit; the worst case is a delete that didn't happen.
- **The consequence is that every list must filter its own pending rows** — the modifier can't do it.
  Each screen reads `isPending` itself and projects a `presentExercises` / `presentRoutines` /
  `presentSongs`, which then feeds the **empty state and the filter menus too**, not just the rows.
  Miss that and deleting your last item reads as "nothing matches your search".
- **The screen must therefore *own* the coordinator** (`@State`), passed into
  `.pocketRowUndoHost(_:)`. The first cut had the modifier own it and publish it via the environment,
  which fails silently: **a modifier applied inside a view's `body` publishes to that view's
  descendants only** — the screen's own `@Environment` resolves from its *parent*. The rows saw the
  real coordinator, the screen saw the default no-op seam, and every filter did nothing. The
  environment seam is still how the **rows** reach it; only the screen half needs the direct handle.
- **A destructive swipe button lies about deletion.** `Button(role: .destructive)` inside
  `.swipeActions` plays SwiftUI's own row-removal animation the moment it's tapped, whatever the data
  does. Under a *deferred* delete that made the row look deleted — which is why the broken filter
  above went unnoticed until Undo failed to bring it back (device pass, 2026-07-29). The swipe uses a
  plain `PocketColor.danger`-tinted button so the row's disappearance is driven **only** by the
  pending-row filter. The context-menu Delete keeps the role, where it just colours the label.
- Guarded by `RowUndoUITests` — delete a row, tap Undo, assert it's back **without navigating**. Both
  causes were wiring, not logic, so no unit test could have caught either.
- **That guard then raced its own subject and turned `main` red (2026-07-29, CI run 30441349304 — the
  post-merge build of PR #188, which touched nothing in this path).** The toast lives for
  `RowDeletionCoordinator.window` counted from the Delete tap, and the test spent up to five seconds
  waiting for the row to *vanish* before it went looking for Undo: `waitForExistence` passed, then
  `tap()` reported "No matches found". **The general lesson: when a UI test's subject is on a timer,
  every wait placed in front of it is spent out of that timer.** Fixed twice over — the wait order is
  inverted (grab the timed thing first), and `window` stretches under `-uiTesting`, because the
  four-second figure is a product decision this test was never asserting. It also mimics a regression
  perfectly: the first local sighting was a *different* step of the same test under a concurrent
  device build, which passed in isolation — see [[ui-test-isolation-confound-cold-sim]].
- **The seam is closures in the environment, not the coordinator object** (the `PaywallTrigger`
  pattern), so a row outside a `.pocketRowUndoHost()` — a preview, a test — deletes immediately
  instead of trapping on a missing `@Observable`.
- **Optional parameters are what make adoption honest.** `LoopLibraryView` passes no delete (a loop
  belongs to its song; the library is a read-through) and the song library passes no favourite
  (`Song` has no pin). Declining an affordance is the uniformity working, not a gap in it.
- **A fork drops `presetSlug`**, which is what stops duplicate becoming a paywall bypass: the copy is
  judged by its template alone, so a free player's fork of a Pro-template freebie is locked. Same
  reasoning for routines — a copy of the free demo is a user-authored routine, not a second freebie.
- **`ExerciseLibraryView` went over the type-length budget**; the split extracted `InstrumentFilterBar`
  as a real component rather than an `+Rows` extension. Extensions in a second file can't see the
  screen's `private` state, so a row-half split would have meant loosening five declarations to
  internal — the wrong trade for a length limit.

**Slices 3a & 3b — command tempo × note rate (inserted 2026-07-29).** The full write-up is *A command
tempo is meaningless without its note rate* under **Near-term**; this is only its placement in the
sequence, and the reasoning for it.

- **3a — display + derived notes-per-minute — DONE (branch `pocket-202-slice3a-command-tempo-note-rate`,
  2026-07-29).** No ADR, no migration, as planned. Notes worth carrying forward:
  - **The rate is `nil` when nothing declares one, and that's the whole discipline.** `NoteRate` is
    resolved content-first (`Exercise.noteRate`: the content's `notesPerBeat` → the metronome
    `subdivision` → `nil`), and every surface shows a rhythm **only** when it's non-`nil` — a label
    present means "stated", never "assumed quarters". *Chord Changes* (chords template, `.none`) shows
    no rhythm; *Spider Walk* (metronome-rendered warm-up whose `.sixteenths` click is its only stated
    rhythm) shows one. Comparison still counts an undeclared rate as 1, so nothing drops out of the sort.
  - **"Planner emphasis breaks too" was wrong** — the planner reads mastery and `lastPracticed`
    (`DueScore`), never a tempo, so there was nothing to route through npm. The library's Command key
    was the *only* cross-exercise read. Don't go looking for the planner half again.
  - **The journal was deliberately left alone.** `commandTempoAtEntry` is a snapshot with no rhythm
    stored beside it, so labelling an old entry with today's rhythm would state a fact we don't have.
    That gap is exactly what 3b's `commandNotesPerBeat` closes; until then an unlabelled historical
    BPM is the honest rendering.
  - `RoutineStairs`' BPM signpost was also left alone: every plateau on one staircase is one
    exercise at one rhythm, so nothing is being compared there — it was listed as breaking, but it
    isn't a cross-exercise surface.
  - **Four hand-built `"Command \(command) → \(reachTempo) BPM"` strings collapsed into
    `Exercise.commandProgressLabel`** (library row, `AddRoutineUnitSheet`, `RoutineItemRow`,
    `RoutinePlayerView`'s up-next). Adding the rhythm meant touching all four — the same
    write-it-once pressure Slice 3 applied to the actions, now applied to the row's *content*.
  - `FretboardSubdivisions` now delegates its table and labels to `NoteRate`, so the Rhythm dropdown,
    the rows and the detail sheet can't drift into three vocabularies. Its old "anything unknown reads
    Eighths" fallback is gone — an out-of-table rate describes itself ("6 per beat") rather than
    claiming to be one of the four.
  - The detail sheet's **Feel** section shows **Rhythm** *and* **Subdivision** as two rows on purpose.
    They are separate axes that can legitimately disagree today; collapsing them into one would hide
    the disagreement rather than resolve it (3b's job).
  - `ExerciseRunView` was at 396 lines, so the live readout's caption lives in
    `ExerciseRunView+Actions.swift` — the file-length ceiling decides where a two-line computed
    property goes.
- **3b — `commandNotesPerBeat` + unifying the two note-rate axes — DONE (ADR 0121, branch
  `pocket-203-slice3b-command-note-rate-binding`, 2026-07-29).** Built as one unit as planned, on the
  no-users window. Notes worth carrying forward:
  - **`Exercise.subdivision` was never wired to anything.** `setSubdivision` is called only from the
    standalone metronome screen, so an exercise's subdivision never reached the click — it stated a
    rhythm the drill didn't play, which is *why* the two axes could disagree with nothing noticing.
    That turned "unify the axes" from a merge into a **retirement**: the attribute stays in the
    schema (dropping one isn't additive), nothing writes it, and only the one-time backfill reads it.
    **The strumming exception is real** — the run arms `engine.setStrumPattern`, so those slots do
    sound; don't "tidy" that away.
  - **The user chose retirement over wiring the click up.** Making a sixteenth-note drill actually
    click sixteenths is 480 clicks/min at a command of 120, and would need its own on/off + volume
    control — a metronome feature, not this one. Recorded in the ADR as the rejected alternative.
  - **`nil` means "not stated", and that discipline is what makes every label honest.** The backfill
    deliberately leaves `.none` unstated rather than minting a defaulted "quarters" that every
    surface would then start claiming. Same reason the journal back-stamps nothing.
  - **No new authoring control, deliberately.** Rhythm stays editable exactly where it already was
    (the content editors' dropdown), which is also what keeps the change event to **one interception
    point** — `ExerciseShapeSheet.done()`. Giving Basic/Chords their own Rhythm control is a small
    follow-up if wanted; it would let a drill state a rhythm it renders nothing for.
  - **The Slice 10 collision never happened** — `ConfigureExerciseForm` / `NewExerciseSheet` were not
    touched, because creation states no rhythm and there is nothing to revalue before a command
    exists. Slice 10 is clean.
  - **`keepNoteSpeed` has to move the drill's own rate too, not just the binding** — otherwise a
    content-less drill ends up with a rescaled command bound to a rhythm its `noteRate` doesn't
    report. Caught by a test asserting notes-per-minute held, not by the build.
  - **Both answers rescale the working floor.** A warm-up floor left at the old rhythm is the wrong
    speed to warm up at even when you chose to re-measure the command.
  - `Exercise.swift` crossed 400 lines; the tempo model moved to `Exercise+Tempo.swift`.
  - **Follow-up the same day: the authoring default moved from eighths to quarters** (user call). The
    curated starters (`ScaleRun.aMinorPentatonic`, `ArpeggioRun.aMinorSeventh`, …) **follow** the
    default rather than being pinned — they *are* what a fresh drill opens on, so pinning them would
    have made the change cosmetic. Content that states its rhythm explicitly (`FretboardRun
    .chromaticWarmup`, `FretboardDrill.spiderWalk`, every `PracticePresets` `noteRate`) keeps it:
    **a default becomes quarters, authored content keeps what it declared.** Nothing failed when the
    default was flipped — the old value was asserted nowhere — so a test now pins it.
  - **Two device-pass fixes fell out of the quarters default** (2026-07-29): the slot strip's 12pt
    beat gap missed fitting two bars of quarters on one row **by a single cell**, and the placement
    cursor wrapped to slot 1 at the end of a run, silently overwriting the notes just tapped. The
    strip now draws **bar lines** between bars at a 4pt gap (beat groups stay the wrapping unit — a
    bar of sixteenths is 16 cells and would overflow as one unsplittable item), and filling the last
    slot **appends a bar** (`DrillPlacement`, pure + tested). Growth is the recoverable direction: a
    spare empty bar is visible and one stepper tap away, an overwritten note is gone. Placement and
    growth share one `mutate`, so undo takes back both.
- **No interaction with the rest.** Slices 2, 4, 5, 6, 8 and 9 are clean. In particular Slice 5's speed
  cap (0.25–1.5) is a *song playback multiplier*, not exercise BPM — a different axis, easily confused.
  (Shipped as ADR 0124, and it does reach loop-practice **percent** — still a playback multiplier, still
  not BPM.)

**The no-users window is deliberate, and it applies to every model change in this plan (2026-07-29).**
v1.0 is approved but **distribution is being held on purpose**, so the window closes when the user
decides to release, not on Apple's clock. Two consequences worth acting on:

- **No `@Model` change in the remaining slices owes a migration.** Additive-optional gymnastics, split
  decode defaults and nil-means-legacy states are all unnecessary while this holds — backfill and move
  on. This covers 3b and **Slice 10's "universally applicable" flag**, which is another new `Exercise`
  field riding the same window; batch the schema thinking across both rather than designing each in
  isolation. Contrast Slice 1's `startsFromLowestRoot`, which took the split-defaults route
  (`true` from `init`, `false` from `decodeIfPresent`) — under a held release that ceremony buys
  nothing and should not be copied by reflex.
- **This is the one thing to re-check before distributing.** Once v1.0 ships, every open model change in
  this plan reverts to the additive-optional shape described in the Near-term entry and gets materially
  more expensive. **Confirm the schema is where you want it before hitting release** — and record here
  the date it goes live, so the next reader knows the window shut.

✅ **The window shut, and the re-check was done — 2026-08-07/08. Verdict: land nothing.**
1.0 went live 2026-08-07 with **zero downloads** and was removed from sale the same day; 1.1 (3) is in
review. Every parked item implying a stored field was walked. Conclusion, which narrows the warning
above: **only retypes, renames and removals are now-or-never — plain additions stay lightweight
forever** (this file's own rule, and `docs/plans/planner-build-plan.md:126`). The one genuinely
now-or-never item was consolidating `Song.bpm`/`preciseBPM` (`Int`→`Double`), which **ADR 0036 already
rejected on merit** and which stays rejected. `Exercise.isUniversallyApplicable` and `Loop.chords` were
judged cheap-but-optional and deliberately **not** landed — they can be added later at the same safety.
So 1.1 was **not** withdrawn. Do not re-open this as a deadline; the deadline only ever applied to a
change that was already declined.

**Slice 4 — chord content — DONE (branch `pocket-203-slice4-chord-content`, 2026-07-29).** All three
items landed, under **two** ADRs rather than the one amendment planned: 0122 for the chord vocabulary,
0123 for note spelling — the spelling half turned out to close off a real alternative (a global
sharp/flat override) and deserved its own record. Notes worth carrying forward:

- **The A-shape's muted high e was argued from two premises, and both were weak.** ADR 0084's reason
  was "barring under the high e is awkward, and it only doubles a tone already sounding". But the
  string sits on the **root fret** — the fret the index finger is already barring, no extra stretch —
  and it sounds the **5th**, the printed top note of every A-shape chart. `ChordVoicing.bMinorBarre`
  had to move with the grips: ADR 0084 M5 makes `aShapeMinor` reproduce it byte-for-byte, so fixing
  one without the other would have broken the invariant that equivalence exists to protect.
- **Deliberately narrow: A-shape sus2/sus4 keep their 4-string form.** Their standard barres would
  take the same treatment on the same argument, but they're Tier 2 (Build-only) and the device note
  named five shapes. `testAShapeSuspensionsAndPowerChordsStayNarrow` pins that, so widening them later
  is an edit to a named test rather than a silent drift. **If they read as inconsistent on device,
  they're the obvious next change.**
- **`insertMovableGrips` is now an *identity* with `ChordGrip.tier1`**, not a copied list — a future
  Tier-1 grip appears in Insert for free. The six-of-twelve curation read on device as a *gap*, not a
  curation: the shapes already existed, so wanting a movable m7 meant leaving Insert for Build.
- **Widening Insert collapsed the Build pane, so Build became an action (device call, same day).**
  Once Insert carried all of Tier 1, `MovableChordSheet` existed only for the ten Tier-2 shapes — which
  the chip grid reaches in **two** taps against the sheet's four. Tier 2 folded into Insert as a last,
  initially-collapsed *Sus, 6ths & 9ths* section; the sheet was **deleted** (161 lines), and the
  segmented **Build a chord** segment is now spring-loaded — its binding always reads `.insert` and its
  setter opens `CustomChordSheet`, so nothing stores a `Mode` and dismissing never lands on an empty
  pane. `testInsertNowOffersTheWholeCuratedMovableVocabulary` pins the lossless claim: Insert's two
  movable sets must together equal `ChordGrip.curated`.
- **The sus2/sus4 question is CLOSED (user, on device, 2026-07-29): they keep the muted high e.**
  Folding Tier 2 into the same grid put it under a microscope — same chip style, a couple of sections
  below the widened five — and it reads fine. Don't reopen it: a suspension's voice *is* its 2nd or
  4th, and the four-string form keeps that on top rather than under a doubled 5th.
  `testAShapeSuspensionsAndPowerChordsStayNarrow` holds the line.
- **"Enharmonic preference" was the smaller half of the spelling job.** The rule ("key first,
  preference as tiebreaker") needed a key-aware speller before the toggle meant anything. `NoteSpelling`
  reads the circle of fifths through the **parent major** each scale/arpeggio already declares
  (`relativeMajorSemitones`, reused from the CAGED boxes). Reading a root as its *own* major is the
  trap: C♯ minor's parent is E (a sharp key) but D♭ major is a flat one, so the root-only shortcut
  gets the whole minor family backwards.
- **`keySpelling` returns `nil`, not sharps, where the key doesn't decide** — C (no accidentals) and
  F♯/G♭ (six of each). That single distinction is what lets a key context and a *keyless* one share
  one fallback, and it's what makes the preference a genuine tiebreaker instead of an override.
- **The board learns its key through a transient `FretboardDrill.keySpelling`**, stamped by
  `expanded()` and excluded from `CodingKeys` — the same contract as `noteGroups`/`openMidi`, so no
  persisted-shape change and no migration. The alternative (resolve inside `FretboardGrid` from
  `drill.rootPitchClass` alone, as if it were a major key) needs no new field and is wrong for every
  minor-family drill.
- **Open tunings stay sharp and sit outside the preference.** Open D's third string is F♯, the raised
  third of D major, for everyone — spelling it G♭ on a preference would be plain wrong. That's the
  key-first rule, not an exception to it.
- Two collateral cleanups the spelling work forced: the app had **two glyph conventions** (`C#` on the
  board, `C♯` in the placer, `♭3` in degrees — now uniformly ♯/♭), and **two hand-rolled "friendly"
  root menus** duplicating an unexplained per-note mix in `ChordPickerSheet` and `MovableChordSheet`.
- `MusicalKey.displayName` now spells by key ("D♭ major" for the case stored as `"C#"`); the
  **`rawValue` is schema and stays sharp**, and `parse` already folded both glyphs, so a label still
  round-trips to its own case (pinned by a test over every case).
- `ChordPickerSheet` and `FretboardDrillEditor` each went one line over the 400 ceiling; both had
  their `#Preview` blocks split into `…Previews.swift`, matching `LibraryView`/`RoutineDetailView`.

**Slice 5 — transport redesign — DONE (branch `pocket-204-slice5-transport-redesign`, 2026-07-29).**
All three items landed under **ADR 0124**. Notes worth carrying forward:

- **The speed cap is now the *only* speed cap (user call at kickoff).** The item said "0.25–2.0 in
  `SpeedBar`", but `SpeedBar` was quoting a **literal** `0.25...2.0` while three other surfaces —
  the automator ramp clamp, the loop-run percent field and song play-along — derived theirs from
  `TempoMath`. So "the cap" was never one number. `TempoMath.maxSpeed` moved 2.0 → 1.5 and the slider
  now reads it, taking loop practice from 25–200% to **25–150%** with it. Deliberate: the slow-downer
  must not be able to outrun the ramp it drives. **If loop speed-training ever wants headroom back,
  that's a second bound and it needs its own argument.**
- **Out-of-range is *named*, not clamped** (`TempoMath.parse(speedEntry:)` returns `.outOfRange`
  rather than a clamped value). Silently substituting 1.5 for a typed 2 is indistinguishable from a
  field that ate the keystrokes. The read-side clamp asked for is separate and does exist —
  `TempoMath.clamped(speed:)` on `Loop.resumeSpeed`/`armingSpeed` and `Song.resumeSpeed`.
- **Tests that spelled `200` were the real risk of the cap change,** not the app code.
  `PromoteOfferTests` pinned a `ceiling: 200` literal that still *passed* while describing a ceiling
  that no longer exists; they now read `LoopRunView.percentRange.upperBound`. Worth a look wherever a
  bound is asserted as a number rather than as the constant.
- **A `Button` with `.onLongPressGesture` bolted on fires both on a hold.** The metronome now carries
  the tempo editor on its hold *and* a tap action, so it uses the loop row's proven idiom instead —
  `.contentShape(Rectangle())` + `.onTapGesture` + `.onLongPressGesture` on a plain shape. **Device
  check this one specifically:** a hold that also toggles the click is the failure mode.
- **The metronome has three states, and none of them is a dead button** — grid exists (tap toggles
  the click), tempo known but no 1 (greyed, tap opens the tempo editor), tempo unknown (accent +
  `plus` badge, tap opens it). The badge is the discoverability the retired "Set BPM" capsule was
  carrying; the greyed middle state is Slice 2's **Set the 1** prompt's problem to announce, and this
  is only the second door.
- **Repeat rides `engine.onReachedEnd`, not a full-song `loopRegion`.** The loop path pre-renders and
  crossfades its whole region into memory — fine for four bars, not for a five-minute song. Cost: one
  schedule gap at the wrap seam. Repeat is **session state** (wiped on exit with the other knobs, ADR
  0029) and **disabled while a loop is armed**, since an armed loop never reaches the file's end.
- **`SpeedBar` moved to `WaveformSpeedBar.swift`** — three more jobs took `WaveformSections.swift`
  past 400 lines. Same split as section 8's `WaveformTransportBar.swift`.
- **The skip increment lives in `@AppStorage` on `TransportBar` itself**, not on the model — it's a
  standing habit, not per-song state, the same reasoning as `transportLoopOnLeft` already there.

**Slice 6 — loops & markers multi-select — DONE (branch `pocket-205-slice6-loop-marker-multiselect`,
2026-07-29).** Landed under **ADR 0125**. The open question is settled and three decisions the note
didn't cover were taken at kickoff. Notes worth carrying forward:

- **Where collapse goes: nowhere.** The chevron's slot is reassigned **only while selecting**, so
  browse mode is byte-for-byte unchanged and the whole slice is additive. The alternatives (chevron
  moves leading; chevron dropped, header-tap collapses) both spend a permanently visible affordance
  on a control used rarely, and change the panel grammar for every user to serve the selecting one.
- **Bulk actions are delete · favourite · categories. Bulk *colour* was considered and rejected** —
  the identity colour is identity (ADR 0023 derives it from start-order), so it's the one bulk edit
  that makes rows *less* distinguishable, and it collides with the row-colour change below.
- **The identity colour is on the row all the time (user call), not just while selecting.** Green
  already meant "armed", so the rule is **hue = identity, saturation = state**: the glyph is muted
  (55%) unless armed. Consequence: the **leading bar stays green** as the sole armed marker — tint it
  to the loop's hue as well and nothing says which loop is live. **Verified on device in both
  appearances (2026-07-29)** — 55% reads clearly in light too, and the armed loop is unambiguous.
- **The way *in* is the header hold, not a row hold** — a row's hold already opens the edit sheet
  (ADR 0028), which is how people rename a loop. So the mode opens with nothing selected, and
  select-all is the row circle one level up, in the header (its filled/empty state says which way a
  tap goes, so there's no "Select All"/"Deselect All" text button). Only one panel selects at a time.
- **Bulk delete forced the ADR 0019 undo to change shape, and that's the most consequential part of
  the slice.** The toast rebuilt a deleted loop from a snapshot of its scalars — which silently lost
  its cascade-owned journal (ADR 0038) and takes (ADR 0069) and its nullified routine links (ADR
  0066). Bulk would have multiplied that by the selection size. Deletes here are now **deferred**
  (hide the row, `context.delete` on window close), the same trade Slice 3 took for the practice
  libraries. Slice 3's "every list must filter its own pending rows" applies with one simplification:
  this screen has **one** reader, `WaveformPracticeModel.loops`/`.markers`, so the filter there
  clears the list, the lanes and the minimap at once.
- **The partial editor needed a three-state field.** `focus` is already `Int?` where `nil` means
  "never triaged" (ADR 0039) — a real value — so "leave unchanged" is a *third* state, hence
  `LoopBulkEdit.FieldEdit`. Tags add and remove, never replace; removal only offers tags **every**
  selected loop has, so Remove can't look like it did nothing.
- **Two device findings, both fixed on the branch (2026-07-29):**
  - **The selection bar is pinned above the scroll view**, not inside the panel header. In the header
    it scrolled away, so selecting a row far down the list meant scrolling back up to reach Delete.
    The selecting panel therefore shows no header of its own — the pinned bar names the list.
  - **A `Button` fires its action on the release of a long press too**, so holding an *already open*
    panel entered selection mode **and collapsed it**. This is Slice 5's metronome trap again, and
    `.simultaneousGesture` did **not** avoid it — the fix is not to use a `Button` at all: a plain
    shape with separate `.onTapGesture` / `.onLongPressGesture`, the loop row's idiom. **Treat "a
    `Button` that also needs a hold" as a smell anywhere in this codebase.**
- **Also added on request:** a **Favourite** toggle on the loop edit sheet. Bulk could star a
  selection while the single loop you had open couldn't be starred at all; `LoopEditSnapshot` carries
  `isFavorite` so save-undo covers it.
- `WaveformPanels.swift` split — `WaveformPanels+Markers.swift` — to stay under the 400-line ceiling.

**Slice 7 — routine building — DONE, device-verified (branch `pocket-206-slice7-routine-building`,
2026-07-29).**
Landed under **ADR 0127**. All three items in, plus two kickoff decisions the note didn't cover.
Notes worth carrying forward:

- **"Multi-select" became "the picker doesn't close".** A tap adds the unit immediately and leaves
  the sheet open (checked row · running tally · second tap un-adds); **Done** closes. The two
  alternatives were weighed and rejected: **hold-to-select** (the ADR 0125 grammar) hides the whole
  feature behind a gesture nobody will find in a *transient* sheet — 0125's hold works because a
  panel header is a fixture you return to daily — and **checkboxes committed by "Add 3"** puts a
  confirm step in front of an action that is already provisional (every edit here is sandboxed and
  reversible by Cancel, ADR 0071; it would be the only place in the app you confirm a change twice).
  The accepted cost: a **single** add now needs a Done tap where it used to dismiss itself.
- **Every grouped level gained an "All …" row** (device feedback, 2026-07-29). Grouping assumes you
  remember which template/song a unit landed under, and you often don't. It sits in its own section
  *above* the groups — not a ninth group, the way *past* them — so the groups stay the default path;
  hidden at one group; and the flat exercise rows carry the **template** as context, since the
  section header no longer does. Songs was already flat.
- **The picker holds no state.** The editor keeps `pickID → RoutineItem.uid` for the open session and
  hands the id set back each render, so a checkmark is drawn *because a block exists*. The toggle is
  **session-scoped** — it removes only the block this sheet created, never one added earlier, so a
  routine can still hold the same drill twice (warm-up pass + focused pass is a real shape).
- **The rest guard is one rule and it is authoring-only:** a rest may not sit next to a rest
  (`RoutineBudget.allowsRest(at:in:)`, unit-tested). Head and tail rests stay legal — the append path
  has always produced the trailing one. Nothing in the model changed, so no migration is owed and an
  existing routine holding adjacent rests still loads and runs; we refuse to *create* the shape, not
  to display one.
- **A refused gap still takes the tap** and answers with an anchored popover. Inert and silent would
  leave the user tapping a row that does nothing with no reason given.
- **Rest-insert mode borrows the whole list:** drag and swipe are suspended (`editMode` goes inactive
  *without* leaving edit mode) and block rows go inert in both directions, since every tap on that
  screen is a placement. Leaving edit mode via Save/Cancel leaves rest mode with it — otherwise its
  only exit is an affordance the add section has just hidden.
- **A rest is spliced into the *displayed* order before the insert, not read back after it.** A new
  item sharing an `order` with the block it displaces gets ordered against it by the `uid` tiebreak
  in `RoutineItem.ordered` — a coin flip over which side of the tapped block it lands on.
- **The `Button`-plus-hold trap, third time.** *Insert rest* is a plain shape with separate
  `.onTapGesture`/`.onLongPressGesture`; as a `Button` the hold would enter the mode **and** append a
  stray rest on release (ADRs 0124, 0125). It carries a visible **"Hold to place"** hint — a gesture
  with no affordance is a feature nobody uses.
- Splits to stay under the 400-line cap: `RoutineDetailView+Units.swift` / `+Rests.swift`, and
  `AddRoutineUnitLists.swift` off the picker. `editContext` / `insert` / `nextOrder` went internal —
  a cross-file extension on a `View` can't see `private` members.

**Slice 8 — analytics & privacy — DONE (branch `pocket-207-slice8-analytics`, 2026-07-29).**
ADR 0120 written and accepted; Aptabase Cloud (EU), opt-in and off by default. Notes worth carrying
forward:

- **The legal driver is ePrivacy Art 5(3) / PECR, not GDPR.** Aptabase's irreversible anonymisation
  genuinely does take the data outside GDPR — but Art 5(3) governs *accessing information on a
  device* regardless of whether it's personal, analytics never qualifies as "strictly necessary",
  and the ICO says so. Hence opt-in. The exemption *does* cover the app's existing UserDefaults
  preferences and the consent flag itself. There are no cookies in a native app.
- **"Off-the-grid mode" was dropped, deliberately** — see ADR 0120 §7. It was conceived while the
  plan was still opt-out, where a master switch would have been needed; opt-in makes off-the-grid
  the default state, and with no other network calls in the app the "mode" would govern exactly one
  flag while implying far more. The withdrawal **toggle** stays (Settings ▸ Privacy). Don't rebuild
  it as a mode.
- **The ask sits after a first practice, not in the intake** — putting it in the activation flow
  would tax the metric it exists to measure. The cost, accepted: the intake and the first session
  are permanently unmeasurable, recovered only as the `since_install` bucket on later runs.
- **Aptabase cannot do cross-session user metrics** (no identifier ⇒ no retention curve, no
  funnel/path tooling — the dashboard is counts with breakdowns). Every question must therefore be a
  **ratio between two event counts**. ASC App Analytics + StoreKit own retention and revenue.
- **Its queue is in-memory only** — events are lost if the app is killed while offline, so offline
  sessions are under-counted. Real bias for an app built to work with no network.
- **No kill switch** (no backend), which is why the vocabulary is 13 events and why every event
  whose host can re-appear carries a fire-once latch.
- **Aptabase EU app created and `APTABASE_APP_KEY` set** (2026-07-29), so the pipeline is live for
  anyone who opts in. Debug builds flush every 2s and land in the dashboard's separate debug bucket,
  which is the quickest way to watch the pipeline end-to-end without touching release numbers.
- **Still outstanding:** ~~answer the ASC App Privacy nutrition label (Product Interaction → Analytics
  → not linked, not tracking)~~ — **reversed by ADR 0239 (2026-10-02)**: analytics is removed, so
  Product Interaction comes *off* the label and the usage counts come out of the site's section;
  paste the revised Red Moon section into `decooperations.co.uk/privacy`;
  and **Tier 2** (AdAttributionKit / Apple Search Ads) plus the **marketing-site cookie policy**,
  both separate slices with no code overlap here.

**Slices 9 and 10 — PARKED (user, 2026-07-30). This closes the device-testing plan at eight shipped
slices.** Both are self-contained tails: nothing in Slices 1–8 depends on either, and neither depends
on the other. Their full entries moved to the standing sections that own the subject matter, so
they're found by someone working on that area rather than by re-reading a finished plan:

- **Slice 9 — artist name generator + onboarding copy** → *Onboarding — "the art of creating loops" +
  musician voice*.
- **Slice 10 — song links on creation sheets + the "universally applicable" flag** → the **ADR 0111
  exercise↔song** entry under *Near-term*, as a fourth sub-bullet beside Model / Authoring UI /
  Generator. It **split in two on 2026-07-30**: the creation-sheet link **shipped** (branch
  `pocket-208-song-links-on-create`), and the **flag stays parked**, unanswered — the groundwork
  recorded there explains why it's a bigger decision than "small follow-up" suggested.

**One consequence of parking Slice 10: the no-users schema window (above) no longer has an open
model change riding it.** The batch-the-schema-thinking-across-3b-and-10 advice is spent — 3b shipped,
10 is parked. If Slice 10 is picked up *after* distribution, its flag pays the full additive-optional
cost, and that cost should be weighed against the flag's value at that point rather than assumed.

**Found during the Slice 3 device pass (2026-07-29) — DONE 2026-07-29 (ADR 0126):**

- **The inline nav title sat off-centre in the practice libraries — FIXED.** Confirmed at triage: not
  one screen's bug. Exercises carried two `.topBarLeading` items (a sort menu rendering as a
  variable-width `↑ Recently Added` pill, plus the favourites star) against a lone trailing `+`;
  Routines had the same shape with a wand in place of the sort; Loops carried the same pill on the
  trailing side. Fixed by the second of the two options recorded here — **collapse sort + favourites
  into one icon-only menu** (`LibraryOptionsMenu`), and put it **trailing**, leaving the back button
  alone on the leading side. Moving the pill to trailing was rejected: it rebalances the groups but
  the width still varies, so the title would still drift, just the other way. On Routines the wand
  moved into the menu as a labelled row. See ADR 0126 for the grammar and the costs (the active sort
  key is no longer legible from the bar; favourites is one tap deeper).

**Fixed on the Slice 1 branch (was: needs a device repro):**

- **Dots grey out when a sequence is picked — FIXED 2026-07-28.** The device repro (A minor pentatonic,
  Box, Straight vs Groups of 4) found it: not pass focus, and not *greying* either — **alpha stacking**.
  `SequencePattern.byGroup` emits each note up to four times, and `FretboardGrid.notes()` drew one
  translucent dot per *played slot*, so a position the rolling window hit four times reached ~0.79
  opacity (near-white) while one it hit twice stayed at 0.32 (grey). The bright dots were the anomaly,
  not the dim ones. Fixed by plotting distinct **positions** via the pure `FretboardDrill.plottedPositions`;
  slide cues were stacking identically and are deduped with it.

**Parked pending a clearer product story:**

- ~~**Image attachments on exercises** (reference photos). Parked until we can articulate what the
  user gains.~~ **UNPARKED 2026-08-16 — ADR 0167 is the articulation.** The gain is not "attach a
  picture", it is *keep the thread back to where this came from*: a reference is owned by an
  exercise, song, loop or **routine**, and a tab screenshot is the image form of the URL 0167
  ships first. Two of the open questions are now answered by that ADR: storage follows
  `SongFileStore`/`RecordingStore` (bytes in `Application Support/`, leaf filename in the model) —
  **not** `@Attribute(.externalStorage)`, which is used nowhere here and is the wrong shape for
  CloudKit — and viewing is at the *choosing* moment, never mid-practice (ADR 0077). Still open:
  the upload path (photo picker? camera? files?), downscale on import, a per-owner cap, and an
  alt-text field for VoiceOver. **The URL half shipped 2026-08-17** — `ReferenceLink` exists, with
  `kindRaw` already carrying `.image`, so the image half is now a pure addition to a live table
  rather than a retype. Read `docs/swiftdata-gotchas.md` first: binary blobs on a `@Model`
  are exactly the class of thing that behaves in the simulator and bites on device.

  **SHIPPED 2026-08-31 (`pocket-287-reference-attachments`).** The four open questions below were the whole
  decision list and are now answered in ADR 0167's *Phase 2 built* section: **Photos and Files, no
  camera** (out-of-process pickers, so no `Info.plist` usage string); **2048px longest edge, JPEG
  0.85, enforced inside `ReferenceAttachmentStore.adopt`** so no import surface can opt out; **five per
  owner**, the control disabling with the number in the footer, links uncapped; and **the title
  doubles as the alt text**, not required, an unnamed picture reading as *Image*. The cascade warning
  below turned out to be the sharpest part of the build: `OrphanSweep` is now this directory's
  *primary* collector rather than its backstop. This entry stays here as the record of what was
  decided; it is no longer parked, no longer pending, and nothing in it is owed.

  <details><summary>What the entry said while it was still open</summary>

  **Promoted 2026-08-31 — this is build-ready, and it is the only thing in this file that is.**
  It is not an idea to be weighed; it is **Phase 2 of an Accepted ADR whose Phase 1 has shipped**,
  with the field already on disk (`Pocket/Core/Models/ReferenceLink.swift:17` —
  `ReferenceLinkKind.image`, carried from day one precisely so this stays a pure addition). It is
  filed under *Parked pending a clearer product story* only by inheritance; the story is no longer
  unclear, and the entry should move out of that group the next time this section is touched.

  **The four open questions above are the whole decision list.** Answer them and it is a branch:
  1. **Upload path** — photo picker, camera, or Files?
  2. **Downscale on import** — to what, and enforced where?
  3. **Per-owner cap** — how many, and what happens at the limit?
  4. **Alt text for VoiceOver** — a field, and whether it is required.

  Three things Phase 1 taught that this entry predates using, each of which a fresh reader will
  otherwise get wrong:
  - **`ReferenceLinkStore` is the single write path**, over the `ReferenceLinkOwner` protocol
    (`Pocket/Core/Models/ReferenceLink+Owners.swift`). An image path that does not go through it
    forks the `order` renumbering across five surfaces.
  - **There are four owners** — exercise · song · loop · routine — not just exercises, despite this
    entry's title.
  - ⚠ **Links cascade on owner delete.** *"Deleting an exercise now deletes its links silently"*
    (ADR 0167, Consequences). That is the **opposite** of the nullify rule ADR 0151 gives notes and
    takes, and anyone who internalised 0151 will assume wrongly. An image is bytes on disk, so the
    cascade has to remove the file too or *Reclaim space* (ADR 0182) inherits the orphan.

  **OCR stays out**, and that is a decision, not an omission: a tab screenshot is deliberately the
  non-parsing version of `docs/research/feasibility-tab-to-fretboard.md`, whose Phase T3 is
  explicitly *"not planned"*. A photo you look at collides with nothing. **Still true after the
  build** — the viewer deliberately does not even zoom.

  </details>

**Branding — SVG logo swap — DONE 2026-07-29.**

`RedMoonLogo`, `RedMoonMark` and `RedMoonWordmark` are now SVG with
`preserves-vector-representation`, from the **v5** Pixelmator set. The light/dark appearance pair
stayed, as flagged (the mark is two-tone, so it can't be one template asset tinted in code), and the
**App Icon stayed PNG** — but it was re-cut from the same v5 art (the dark-background mark, no
wordmark) rather than left on the old textured raster. ADR 0061's icon decision is unchanged: same
crescent + stars, same near-black, no text. Notes worth carrying forward:

- **The three assets are generated, not hand-cropped** — `scripts/derive-brand-svgs.py` keeps the
  chosen `<path>` layers from the one supplied lockup and rewrites the viewBox to their exact
  bounding box (true cubic-bezier extrema). A new logo revision is one command, not three crops per
  appearance. The generated files carry a do-not-hand-edit banner.
- **The App Icon is generated too** (`--app-icon`): the mark composited on opaque `#0F0F0F` and
  rasterised through **QuickLook** (`qlmanage`), so there's no librsvg/ImageMagick to install. Both
  the background hex and the 66.8%-of-canvas mark height were **measured off the icon it replaced**,
  so the swap is like-for-like on the home screen. QuickLook hands back RGBA, so the script asserts
  every pixel is opaque and then re-encodes without the alpha channel — a partly-transparent icon is
  an App Store rejection, and the renderer is the one part of the pipeline we don't control.
- **The blood-moon variant is deliberately not in the catalog** — the Blood Moon theme has no
  consumer yet, so it would be a dead asset. `--variants blood` produces it when Slice 2 / ADR 0081
  lands; that's the whole cost.
- **The simplified v5 art changes the aspect ratios**, which the sizing had baked in: the mark went
  from wider-than-tall (raster) to roughly 2:3 (vector), so `ArtistNamePromptSheet` had to cap its
  **height** rather than its width or the crescent would have grown ~80% taller. The lockup likewise
  went from 0.87 to 1.14 — Settings' `maxWidth: 160` now yields a shorter block. Check every consumer
  when the art changes shape, not just that it still renders.

**Colour tokens: no work needed.** *(Superseded 2026-11-08 by ADR 0292: the blood moon is the brand and
Practice wears its terracotta; light-mode Terracotta is now `#B0391B`, not the logo's `#C24A2C`.)* The palette already sits on the logo — `TealCTA` light is
`18698B` against the logo's `17698A`, and `Terracotta` light is `C24A2C`, an *exact* match for the
blood-moon outer colour. Decision: **logos stay their own thing**; the per-space accent families
(Teal / Terracotta / Plum / Gold / Indigo) are what tell you which space you're in and must not be
flattened to brand blue. Optional insurance: add `BrandBlue` / `BrandBlueLight` colorsets used only by
logo-adjacent chrome, so retuning a space accent later can't desync the mark. The blood-moon pair
(`C24A2C` / `E3694A`) is the natural accent for the parked *Blood Moon theme* section below.

## ~~StoreKit purchase path — sandbox validation~~ — **MOOT under ADR 0237** (parked 2026-07-28, closed 2026-10-01)

**Red Moon is free and no longer links StoreKit**, so there is no purchase path left to validate.
Nobody ever subscribed. If the Oracle is ever priced it is strictly additive (0237 D3) and its
StoreKit work starts fresh, against that day's API; the notes below are the record, not a to-do.

**Full checklist: [`docs/plans/storekit-sandbox-validation.md`](plans/storekit-sandbox-validation.md).**
To be folded into a larger work item rather than run as its own branch.

ADR 0112 merged (PR #178, `47fbd83`) with the paywall, the gates and the entitlement layer all built
— but **the purchase itself has never run**, in any environment. Every test used the local
`.storekit` config or the DEBUG `isPro` toggle; neither contacts Apple. The untested chain is
Apple confirms → `Transaction.currentEntitlements` → `isPro` → gates open.

Blocking facts to carry in cold:

- ASC subscriptions are still **drafts**; sandbox won't vend them until "Ready to Submit"
  (Apple's *approval* isn't needed — completed metadata is).
- Two switches fail **silently** and make fake results look real: the run scheme's local StoreKit
  config (`project.yml`), and the DEBUG override — which *replaces* the real entitlement rather than
  influencing it.
- **Trial lapse re-locking is the likeliest breakage** — least-travelled path, never exercised, and it
  has to re-lock all five routine surfaces as well as the exercise gates.
- **Don't ship a paywall build before the ASC products are live**, or `isPro` is permanently false and
  everything Pro-locks with no way to buy.
- ~~Same submission, separate task: the ASC **Content Rights** answer must change from "no third-party
  content" now that *Binta* ships bundled.~~ **Dropped — ADR 0148 §7 removes the demo song, so the
  answer stays "no third-party content".**

## Collection session builder — follow-ups (ADR 0118, parked 2026-07-25)

The `CollectionSessionBuilder` + `CollectionSessionSheet` shipped (branch
`pocket-197-collection-session`, device-verified). Two enhancements raised on device
review, deferred to a later session:

- ~~**Show estimated times on the Length tabs.**~~ **DONE (2026-07-25, branch
  `pocket-198-collection-session-length-caps`).** The Quick / Focused / Full tabs now read
  "Quick · ~10m" etc. — the **truer** estimate (focus + rests + capped play-throughs), not the raw
  focused budget. New pure `CollectionSessionBuilder.estimatedMinutes(for:in:length:)` sums the
  generated blocks' minutes, pinned to the deterministic `.structured` arrangement (the worst case
  for rests) so the figure is a **stable upper bound regardless of the Order dial**. Rendered in
  `CollectionSessionSheet.lengthLabel` with `.monospacedDigit()`, plus a Length-section footer.
  **Paired with a real cap on the whole session (same session):** the generator now budgets the
  *entire* sitting — focus + rests + play-throughs — against a per-preset ceiling
  (`totalCap`: Quick 10 · Focused 30 · Full 60 min), so a Quick session genuinely stays ≤10 min
  rather than the ~22 the focus-only budget produced. Play-throughs are budgeted first, bounded to
  half the cap (`playMinutesCap`) so focus keeps the majority, then `budgetFilled` fills the
  remainder charging a rest before each subsequent focus block so focus **and its rests** fit — the
  cap holds for every order mode (structured is the worst case). Unit-tested
  (`CollectionSessionBuilderTests`: whole-session-within-cap across all length×order, estimate
  within-cap + grows-with-length, sums-the-blocks). Distinct from `SessionLength.minutes`, which the
  V2 planner still reads as its *focused* budget (ADR 0014 R1) — left unchanged.

- ~~**A selectable pool view below the Order tab (Instagram-style ordered multi-select).**~~
  **SCRAPPED (2026-07-25)** in favour of a simpler "template producer" model: the generated
  session is now **editable before Save** — on the review screen a provisional generated
  session (`!existsInStore`) offers "Add exercise, loop or song" (library-wide, so it adds
  drills from **outside** the collection) + "Insert rest", alongside the existing swipe-delete
  and inline rename. So the builder generates a *starting template* the player customises,
  rather than pre-curating a selection. Done this session (`RoutineDetailView.canAddBlocks`);
  applies to **every** generated-session flow that shares the review screen — the collection
  session, the ADR-0111 per-song routine, and the V2 planner's "Generate today's session". A **tally** (exercises ·
  loops · songs) + a "richer collection → fuller session" note now sit on the Build a session
  page (`CollectionSessionSheet`, `CollectionSessionBuilder.pool`). *Not done:* drag-reorder on
  a provisional session still needs Save→Edit (swipe-delete + add work provisionally); enable
  `.onMove` in the provisional state if that gap bites.

## User-testing pass — plan of attack (2026-07-20)

A round of on-device user testing produced ~13 notes (embedded in annotated
screenshots), reviewed and triaged 2026-07-20. **v1 is mid-flight in App Store
review — none of this chases the current submission; treat all as fast-follow /
v2.** Sequenced by impact-per-effort into waves. Details for items that already
have a home live in their own sections (cross-referenced); this is the index.

**Wave 0 — contained cleanups (no ADR, decisions already made):**

- ~~**Note 9 — song card row 3.**~~ **DONE (pocket-159, 2026-07-20).** `SongCard.metadata`
  now emits only `N loops · M markers`; key + BPM dropped from the card (still in the
  song details sheet). Artist row + collection chips unchanged.
- ~~**Note 10 — chord-template de-crowd.**~~ **DONE (pocket-159, 2026-07-20).** Removed the
  `ChordIdentityCaption` ("Looks like …") from each `changeRow` in `ChordProgressionEditor`
  — the row now shows name + length only. The reverse-lookup reading still surfaces while
  *building* a shape (custom-chord board + `MovableChordSheet`), so no capability was lost.
- ~~**Note 3 — default Red Moon artwork.**~~ **DONE (pocket-159, 2026-07-20).** `NowPlayingController`
  now attaches a default `DefaultArtwork` asset (the dark crescent, a copy of the app icon) to the
  now-playing info, so every song shows the Red Moon mark on the lock screen / Control Center instead
  of a blank tile. Pure `NowPlayingState` stays UIKit-free.
- ~~**Note 6 — back-off step toggle + editable tempo.**~~ **DONE for exercises (pocket-159,
  2026-07-20).** A **Back off** switch (`Exercise.includeBackoff`, default on) in Practice Settings,
  and when on an editable **Back-off** floor (`Exercise.backoffTempoOverride: Int?`, additive optional
  mirroring ADR 0075's reach pin; `CommandRamp.backoffOverride`; reset-to-auto) with the back-up step
  row gated off when disabled. Ramp math unit-tested (4 new `CommandRampTests`). **Loop parity DONE
  (pocket-159, 2026-07-20):** the loop path now mirrors it — new `Loop.includeBackoff` (default on) +
  `Loop.backoffSpeedOverride: Double?` (× of original), threaded through `LoopCommandRamp.make`
  (× → % conversion) and surfaced in `LoopSettingsPanel`; loop ramp tests added. **Merged** in
  PR #154 (commit `161a203`, "back-off toggle + editable tempo for loops — note 6 parity") — the
  earlier "loop fields want a device launch before merge" gate is resolved.

**Wave 1 — core loop feel (small ADRs, highest quality lift):**

- ~~**Note 5 — zoom anchor.**~~ **DONE — MERGED (pocket-160, ADR 0098, PR #155).** Pinch-zoom now
  anchors to the **gesture focal point** (`MagnifyGesture.startAnchor`)
  via the pure `WaveformGesture.zoomAnchored` (unit-tested), so the spot under your fingers holds
  still instead of jumping to the playhead. New default-off **Zoom follows playhead** setting
  (Settings → Transport) restores the legacy playhead-anchored paging. Page-mode during playback
  (ADR 0010) untouched. Relates to the parked *rotary haptic zoom mode*.
- ~~**Note 4 — snap free-control near neighbours.**~~ **DONE — MERGED (pocket-161, ADR 0099,
  PR #156).** Both halves shipped: **(1)** a neighbouring loop's edge gets a gap-scaled reduced
  catch radius (`WaveformGesture.yieldedTolerance` = `max(0, min(base, gap/2))`, per-candidate
  tolerance via `loopEdgeSnapCandidates`), so a facing neighbour in a tight gap stops hijacking
  the release while roomy edits still line up (markers/beats keep full radius); and **(2)** the
  **free-control escape** — a ~400 ms long-press mid-drag (`snapSuspended`, `freeDragHoldDuration`)
  suspends snap for the rest of that gesture, confirmed with a medium haptic. Reuses
  `WaveformPracticeModel+Snap` geometry. Deferred follow-ups (ADR 0099 "out of scope"): a visible
  "snap off" indicator; neighbour-yield for a brand-new span's drag; live-drag (not release-only)
  snap.

**Wave 2 — new surfaces (ADR each, design-first):**

- **Note 8 — journal entries tab. DONE (pocket-162, ADR 0100).** A read-only, cross-cutting
  **Journal space** — the 4th Home card (warm-gold) — merging journal notes **and** takes across
  loops + exercises on one day-grouped timeline (pure `JournalTimeline`), All/Notes/Takes filter,
  gold owner captions; takes play in place, authoring stays on the owner. Scope grew from the
  original "entries only" to entries + takes in design. **Folded in the same PR:** the post-run
  completion screen (`RoutineBlockDoneView`) now tags its note with the 🎯/⚡️/🧗/📝/🎬 kinds
  (was a plain note), threaded through all three run hosts — feeds richer, filterable entries into
  the space. See *Journal authoring* / *Notes & journal*.
- ~~**Note 12 — chord picker redesign.**~~ **DONE (pocket-165, ADR 0103).** Search-first
  `ChordPickerSheet`, Insert/Build split, diagram grid, movable barre shapes browsable in Insert
  (tap → root menu). Replaced the flat insert `Menu`; `SavedChordsSheet` removed (management → Toolkit).
- **Note 7 — ear training as "loops, re-surfaced." DONE (pocket-166, ADR 0104).** **Slice 1:** a
  **Train your ear** mode on a loop's edit sheet — ears-only continuous playback of the loop's
  own audio (loop + song shown up top; hum/sing framing; a live −/+ **tempo control** to slow it
  down), with "what you hear" notes saved to the loop's Journal tagged 👂 `.ear`. Self-judged, no
  score (ADR 0094 T2b/T3); reuses the Journal write path (ADR 0100/0058) and loop audio (ADR 0001),
  not the Hear synth (ADR 0097) — the point is to hear the *real* music. **Slice 2:** ear training
  as a **routine block** — a loop `RoutineItem` carries a `LoopRunMode` (`.trainer`/`.ear`), an
  `.ear` block resolves to `RoutineStageKind.earLoop` → `EarLoopRunView` (shared core + routine
  chrome + manual Done, no completion screen), authored from a peer **Ear training** bucket in
  `AddRoutineUnitSheet` (the loop-settings entry stays too). Folded in: the "Coming Soon" **Ear
  Training/Theory** rows removed from the New Exercise picker (ear training is a loop mode, not an
  exercise template). Follow-ups parked: waveform-on-reveal, a dedicated Home Ear destination
  (ADR 0094 T1, deferred).

**Wave 3 — strategy tracks (decide before building — user flagged these need more
thought 2026-07-20):**

- **Note 11 — bandmate sharing (not a forum).** The real need is **sharing prepared
  material with specific people** (bandmates), à la the user's Google-Sheets set-list
  workflow — *not* discovery/community. Start with the **zero-backend** path: export
  an exercise / set-list as a shareable bundle (AirDrop/Messages/Files), import on the
  other end — aligns exactly with **ADR 0064** (exercises shareable, audio never).
  **Profiles + a forum are explicitly out of scope** for the first cut (that's a
  different, moderation-heavy product); layer identity (SIWA)/discovery only later if
  the need proves real. Own ADR. See *Social layer boundaries (ADR 0064)*.
- **Note 1 — local-file → library friction + Bandcamp/legal.** Two tracks: (a) reduce
  *import* friction (clearer drag-in / file-picker / recently-added) — safe within
  **ADR 0001** (local-first); (b) any Bandcamp/mp3-provider "collaboration" is a
  **business-development / API-licensing** conversation, not a design change. Keep the
  app **bring-your-own-DRM-free-file** and agnostic; do **not** reintroduce
  streaming-as-source (the ADR 0001 wall). Legal note (non-authoritative): importing a
  user's *own purchased* DRM-free file for private practice is analogous to importing
  into Apple Music; risk lives in fetching-on-their-behalf or *sharing* audio (already
  closed by ADR 0064). Needs real thought before acting.
- **Note 2 — pricing: lifetime + "own it after 2 years."** *Moot under ADR 0237: the app sells
  nothing.* A **lifetime / one-time
  tier alongside a subscription** is clean and recommended. The **subscribe-2-years →
  own-it** mechanic is parked: no native StoreKit primitive for it, "own it" is
  ambiguous (perpetual license to which version?), and rev-rec gets messy. Fold into
  *Monetization* — decide once the feature set is settled (user's standing call).
- **Note 13 — onboarding: tutorials / walkthroughs / FAQs.** Good pre-growth, not
  pre-submission. Cheapest high-value start: (1) first-run coach-marks on the 3–4 core
  flows (create a loop, run an exercise, save a chord); (2) ✅ **DONE (ADR 0145,
  `pocket-239`)** — an in-app **FAQ/help** screen, in the Toolkit and linked from
  Settings ▸ About. Shipped as a *compiled* catalog, not static markdown: "updatable
  without a release" needs a remote fetch with hosting, caching, an offline fallback
  and a failure state, and a version-locked catalog is the better trade for factual
  claims about the app (0145 D2). Revisit if the answers start changing faster than
  the binary; (3) empty-state hints (already used). **Not** a heavy tutorial engine.
  **(1) is superseded by ADR 0149**, which rejects coach-marks for the creation flow in favour of a
  walkthrough whose steps are real product actions — a coach-mark can only point at a control, and
  what needs teaching here is a method, not a button. (3) remains open and gains weight under 0149:
  getting the first song in is the empty state's job, because the guided flow deliberately cannot
  start before an import exists. Connects to the *Onboarding — "the art of creating loops"*
  vision + musician-voice principle.

## Release sequencing (decided 2026-06-24)

The order below reflects a deliberate scoping call, not just priority:

- **V1 (first release):** practice screen + library + a richer **creation
  experience** + **notes/journal**. **No planner.**
- **Planner → V2, SHIPPED (2026-07-10).** Routine generation and goal-driven selection
  (ADRs 0014 / 0015 / 0016) shipped across Slices 1–4 plus the review-refinements pass, player
  polish, and the reps follow-up (ADR 0076). The planner is functionally complete and live. What
  remains is the deferred tail — **AI decomposition** (gated on the AI phase) and the
  **learned-target reach default** — neither scheduled. See **Practice planner** under "V2 vision".
- **AI layer → late phase.** Every AI feature (note summaries, suggested
  automator settings, etc.) is built only once the rest of the app is solid
  and the foundations are in place: the Claude proxy backend (ADR 0002, still
  paper-only) and a settled pricing/cadence model. Cleanly separable from the
  user-editable foundations below — build those first, gate AI behind them.

## V2 vision (logged 2026-07-05)

The V2 direction was set in a scoping session; the thinking lives in dedicated
docs so this stays a pointer list:

- **Practice planner — ADRs 0014 / 0015 / 0016 (Accepted; IN PROGRESS).** The
  goal-driven session generator: two pure functions — `deriveCandidates` (front-half,
  0015) → `buildSession` (back-half, 0014) — that produce a `Routine` (ADR 0066) run by
  the shipped player. Fully designed 2026-07-08; **cold-start build plan:
  `docs/plans/planner-build-plan.md`**. Decisions locked: self-rated `Exercise.mastery`
  / `lastPracticed` feeding a `dueScore` (no grading — ADR 0070); broad
  `ExerciseTemplate → [SkillID]` skill resolution (no new per-exercise tagging); two
  candidate paths (technique → exercise, repertoire → loop/song via `Goal.targetSong`);
  soft prereq staging (reconciles ADR 0016 with 0071); in-house goal templates; loop
  skill-tagging as a phase-2 slice; **AI suggester deferred** — the planner ships fully
  local-first, no backend. The substrate (routine model + player + presets, PR #102)
  has shipped.
  - **Slice 1 — back-half + mastery parity: DONE (branch `pocket-112-practice-planner`,
    ADR 0072).** `Exercise` gained self-rated `mastery` + `lastPracticed`; pure
    `DueScore` + `SessionBuilder.buildSession` + warm-up LRU (Foundation-only,
    unit-tested); impure `PracticePlanner` projects/materialises a `Routine`; "Quick
    session" ✨ button in the Routines library is the first surface (dueness-only).
  - **Slice 2 — front-half: goals + candidate derivation: DONE (branch
    `pocket-112-practice-planner`, ADR 0073).** `TechniqueTaxonomy` + `SkillFamilyMap`
    (pure tables), `Goal` `@Model`, pure `CandidateDeriver.deriveCandidates` (Path A
    technique→exercise via the family map, Path B repertoire→target-song loops+run,
    soft direct-prereq down-weight), `GoalTemplateLibrary` (4 curated templates), and
    `PracticePlanner.planGoalSession`/library projector + loop/song materialisation
    (songs keyed by a deterministic `PlannerID`). Front-half composes with the back-half
    end-to-end; unit-tested (ADR 0015 property list). No UI yet.
  - **Slice 3 — planner UI: DONE (branch `pocket-112-practice-planner`, ADR 0015/0073).**
    `PlannerView` (the live "Build today's session" entry in Practice): duration selector
    (`SessionLength`), goals list, **Generate** → provisional `Routine` review → shipped
    player, with a no-goals Quick-session fallback. `GoalEditorView`: template picker →
    name → priority (`GoalPriority` Low/Normal/High ↔ `weight`, pure + unit-tested) →
    skill-trim → optional target song → met toggle / delete. `RoutineDetailView`'s
    provisional init broadened to resolve loop/song blocks.
  - **Slice 4 — loop skill-tags: DONE (branch `pocket-112-practice-planner`, ADR 0074).**
    A `Loop.tag` matching a coarse `ExerciseTemplate` bucket (recognised by
    `SkillFamilyMap.recognizedTemplate(for:)`, offered as ✨ suggestions in the loop tag
    editor) lets a technique goal's Path A surface that loop alongside exercises;
    projected onto `PlannerLoop.templates`. Opt-in — untagged loops stay Path-B only;
    reuses ADR 0034 tags (no schema change); pure + unit-tested.
  - **Slices 1–4 complete the V2 planner (all shipped).** Plus the full review-refinements pass
    (R0–R5), player polish (P1–P3), and the reps authoring follow-up (ADR 0076, PR #117). The
    planner is functionally complete and live.
  - **Deferred (user, 2026-07-10), not now:** **Slice 5 (AI decomposition)** — still OUT OF SCOPE,
    gated on the AI phase; and the **learned-target reach default** fast-follow (its own future ADR;
    ADR 0075's manual pins are its data substrate).

- **Exercise content templates — ADR 0065 (Accepted).** A per-exercise "what to
  play" layer (`Exercise.kind` + a versioned `Codable` `templatePayload`, renderer
  switched in `ExerciseRunView`) *over* today's metronome/ramp engine — strumming
  arrow-lane, animated fretboard, chord/progression stepper — mapped from the
  taxonomy's `Default mode` column. Build order strumming → fretboard (shared with
  tab→fretboard Phase R + preset guides) → chords; vibrato/bends/palm-muting
  deliberately get no template. **COMPLETE & merged (PRs #95–#101):** strumming
  (incl. accents/mutes); fretboard renderer + runs + polish; scales & arpeggios on
  a shared CAGED box engine; **chords** (progression drill on a shared
  `ChordVoicing`, absorbed triads); **Strum & Chords** composition; exercise-audio
  seam; global animate toggle. `ExerciseKind`/`ExerciseTemplate` carry all six
  kinds. No template work outstanding.
- **CAGED + triads as a category — RESOLVED (folded into Chords, shipped).** Was
  floated as its own fretboard category, then parked in favour of folding triads into
  the **Chords** template — which has now shipped (PR #97) on a shared `ChordVoicing`.
  A triad is a 3-note chord voicing and the CAGED box engine generates arbitrary note
  sets, so the shape/inversion lives with chords as planned. No separate category.
- **Movable chord shapes + custom-chord placer — ADR 0084 (Accepted, 2026-07-12).**
  From a notes session 2026-07-11 (a movable-barre-shape chart + a "custom chord"
  ask). Written up as ADR 0084 (branch pocket-133, with 0083). Rules M1–M8: generate grips
  don't store a table (M1); a `ChordGrip` = relative geometry + root string + quality,
  placed by root note → auto-named `ChordVoicing` (M2); tiered ceiling (M3, below); custom
  placer is the Tier-3 escape hatch (M4); one output type so the renderer is untouched + the
  two library barres retrofit into grips byte-identically (M5); slide-to-fret must TEACH —
  shared cue with **ADR 0083 S8** (M6); pure + property-tested via `ChordVoicing`'s accessors
  (M7). **3 slices:** (1) `ChordGrip` + transposition + Tier-1 grips + barre retrofit (pure,
  no UI); (2) movable-shape authoring + the shared slide cue + Tier-2 grips; (3) custom placer.
  Two parts over the shipped fretboard renderer (`FretboardContent`, pocket-102) and
  the shared `ChordVoicing`:
  1. **Curated movable shapes.** Add variety to the chord exercise as *movable grips* —
     a relative shape (E-root / A-root grip) + a fret offset (transposition), taught as
     "pick a shape, slide it to the right fret." The note data itself is fully derivable
     (chromatic fret→note on the E/A strings, standard barre grips) — **do not store a
     voicing table**; emit grips programmatically and transpose. **Tier the ceiling**, the
     real product decision (not a knowledge gap — all tiers are generatable):
     - *Tier 1* — triads + 7ths (maj/min/dom7/min7/maj7 × E-root & A-root; the chart's 10).
     - *Tier 2* — + sus2/sus4, 6ths, basic 9ths (guitar-idiomatic voicings; e.g. sus2 is
       voiced A-root, not on the awkward E-shape).
     - *Tier 3* — shells (root-3-7), extensions (9/11/13), altered (7♯9/7♭9/7♯5/7alt).
     Default the curated exercise to **Tier 1–2**; let the placer (below) cover Tier 3 so
     there's no giant voicing table to maintain.
  2. **Custom-chord fretboard placer** — a per-string picker (fretted note / open / muted)
     that composes an arbitrary voicing the curated set can't express. The escape hatch for
     Tier 3 and anything bespoke; persists as a `ChordVoicing`. This is where advanced/jazz
     voicing choices live, since they multiply and get instrument-specific.
  Open design question (now ADR 0084 M6 ⇄ 0083 S8): **how to present** the movable-shape idea
  (slide-to-fret) so it teaches, not just displays — the SAME slide-teaching cue as the
  position-shifting runs; whichever ships first solves it for both. Natural fretboard slice
  after scales.
- **Position-shifting runs + extended pentatonics — ADR 0083 (Accepted, 2026-07-12).** From a
  design session 2026-07-12 (flexible picking runs + two player-supplied extended-pentatonic
  diagrams). One insight: a neck-climbing picking run, a diagonal warm-up, and a diagonal
  extended pentatonic are **the same primitive** — a run whose anchor fret *shifts
  mid-sequence*, with a slide at each same-string seam. Build the shift once, it produces all
  three. Additive over the shipped `FretboardRun` / `ScaleRun` (ADR 0065), timing engine
  untouched. **Three slices:** (1) player-authored shift controls on `FretboardRun`
  (`fretShiftPerPass`/`passCount` horizontal climb + `fretShiftPerString` diagonal) + the
  slide-seam **teaching** cue — cheapest, no scale theory, de-risks the "teach the slide"
  question shared with movable chords (S8); (2) **following viewport** — the board tracks the
  hand for climbing runs (the one non-free piece: today's window is static, `displayLowestFret`
  /`displayFretSpan`); (3) `ScaleRun` **`layout` axis** generating `.extended` (the two reference
  diagrams) **and** a plain `.threePerString` (3-NPS folded IN — same generator/viewport/test-net
  substrate) over that substrate, ADR 0065 property test as the correctness net. Slides reuse the
  existing `FretTechnique.slide` (its first producer). Slice 1 also carries a **come-back
  fingering** choice (S9): `returnStyle` = `.retrace` (today's strict palindrome, 4-3-2-1 down —
  default, keeps the seeded warm-up byte-identical) vs `.restate` (keep 1-2-3-4 per string,
  strings walked back high→low) — small and independent, could ship even ahead of the shift work.
  Resolved at accept: a "pass" = one full `sequence()` at the anchor (up-and-back included); shifts
  clamp to a real neck + editor caps `passCount` (S10); `.extended`/`.threePerString` read
  `position` as start anchor and ignore `octaves`; the run editor tucks the shift controls under a
  "Movement" disclosure. ~~**Sequencing (3s/4s/6s) is a SEPARATE orthogonal future axis over ALL
  layouts — deliberately NOT a 3-NPS feature, its own later ADR.**~~ **DONE (pocket-173, ADR 0108):**
  the `SequencePattern` axis on `ScaleRun` (straight/thirds/fourths/groups-of-3-4) — a pure permutation
  of the played run, orthogonal to every layout, applied in `sequenceWithGroups` so the box stays
  untouched. **Order: slice 1 first** (see ADR). Shares the slide-teaching UX with the movable-chord
  item above.
- ~~**Symmetric scales: diminished + whole-tone (deferred from ADR 0085).**~~ **ADDRESSED via the custom
  scale canvas (pocket-172, ADR 0107), not a generator.** Rather than build the "own placement generator"
  a filtered CAGED box can't provide, symmetric scales (and any sequenced/exotic/hand-shaped run) are now
  **drawn** on the Scales exercise's **Draw your own** canvas, with a **scale guide** that ghosts a chosen
  scale + key's notes to trace — the three symmetric scales ship as pure `ScaleReference` formulas
  (whole-tone + both diminished modes), never touching the CAGED engine or its tests. **Still deferred (if
  ever warranted):** *first-class generated* symmetric scales in `GuitarScale` (a repeating-cell
  generator) — the canvas removes the urgency, so it stays unbuilt rather than speculative. A **scale
  identifier** (name what you drew, the `ChordNamer` analog) is the other ADR-0107 follow-up.
- **Practice routine model — ADR 0066 (Accepted).** The multi-unit *session*
  container (distinct from the intra-exercise ramp staircase): `Routine` +
  `RoutineItem` (typed relationship to Exercise/Loop/Song or a rest block, explicit
  `order`), a player orchestrating the existing per-unit engines, pure budget/rest
  logic. Container + manual authoring + player first; the planner (ADRs
  0014/0015/0016) becomes just another producer of a `Routine`, deferred to its own
  ADR. Unblocks ADR 0014's open output type. **In progress:** branch
  `pocket-107-routine-model` (slice 1 = model + pure ordering/budget helpers + tests).
  **Cold-start build plan: `docs/plans/routines-build-plan.md`** (pick-up-cold; all
  slices, conventions, gotchas). Two decisions locked 2026-07-07: (i) routines live in
  the **Practice space** next to Exercises (Home cards later); (ii) the player
  **auto-advances** — aim is *controlled discomfort, not clean reps* (command tempo is
  a "just outside comfort" reference; pushing past it, where it won't be clean, is the
  point). This diverges from ADR 0016's clean-before-fast at the *session* level →
  capture as its own ADR when the player (slice 3) is built.
  - **Exercises-first direction (decided 2026-07-07).** Lean into exercises as
    first-class routine units, incl. **exercise-only routines** — the model already
    allows it (R4 makes Exercise/Loop/Song equal citizens; zero model change). The
    reasoning, to build with:
    - Exercises and loops are different practice *modes* — **technique** (audio-free,
      click/template-driven, portable) vs **repertoire** (a loop bound to one
      recording). Exercises are exactly the skill-building axis the planner's
      front-half already assumes (ADR 0015: goals → **skills** → exercises).
    - **Exercise routines are the shareable ones** (ADR 0064 §2: exercise is the
      shareable unit, loop never) — the teacher-persona win lives here.
    - **Cold-start unlock:** exercise routines work day one with an *empty library*
      (no imported song/loops needed) — the onboarding wedge loops can't provide.
    - **Presets = content:** now the ADR 0065 template axis is complete, an exercise
      carries *what to play*. Ship a `RoutinePresets` seeder mirroring
      `PracticePresets` (curated in-house ordered exercise sequences — "10-Min
      Warm-Up", "Alt-Picking Builder", "Chord-Change Bootcamp"; same one-time-flag,
      deletion-sticks pattern; encode the method, author all copy in-house).
    - **Build-order consequence (all SHIPPED now):** exercise + loop routines shipped
      first, then **Song items too** — a song block runs the audio-only `SongPlayAlongView`
      (own `SongPlayAlongModel` / `PracticeAudioEngine`; fixed play-along speed, no waveform
      handoff needed after all), authored via `AddRoutineUnitSheet`'s flat **Songs** bucket
      (`onPickSong`) and played by `RoutineSessionPlayer`. The model stayed **freeform** (any
      mix) — no rigid "routine type" enum; exercise-heavy routines curated via presets, not
      schema. No new model ADR needed — lives inside 0066 R4;
      `RoutinePresets` is its own slice after the player works.
  - **`RoutinePresets` — SHIPPED (2026-07-08), folded into the routines PR #102.** Three
    curated in-house starter routines (Morning Warm-up, Picking Builder, Rhythm & Changes)
    seeded once on first launch. The earlier "parked — reintroduces a run-screen freeze" read
    was a **misdiagnosis, twice over**: after a machine reboot the flake reproduced at a
    *different* assertion than claimed — the 5 s wait for a seeded **exercise** cell, never the
    20 s run-screen freeze guard (which fired 0/12 runs). Isolated to seeding latency: `HomeView`
    ran `PracticePresets` then `RoutinePresets` seeding back-to-back on the main actor before
    first paint, so the routine seeder's fetch+insert+save delayed the exercise library
    rendering past the test's tight 5 s window. Fixed by yielding between the two seeders (order
    preserved for by-name resolution) + widening the test timeout 5 s→20 s. Now 5/5 green,
    matching the no-presets control. Lesson: check *which* assertion a UI test fails before
    trusting a stored freeze diagnosis.
- **Social layer boundaries — ADR 0064 (Accepted).** Local-first forever;
  exercises (never loops/audio) are the shareable unit; derived-stats-only
  leaderboards; Sign in with Apple; CloudKit personal sync vs AWS social rails
  kept separate; loop compensation explicitly closed until a rights framework
  reopens it. Backend sizing + data-classification strategy:
  `docs/research/v2-backend-and-data-strategy.md` (S0 recap slice is buildable
  now, with no backend).
- **Song splitting / stems:** `docs/research/feasibility-song-splitting-and-stems.md`
  — loop-region audio export is a cheap V2 win; on-device stem separation is a
  gated spike (server-side rejected on privacy/rights); pitch-shift is nearly
  free when wanted.
- **Practice-take recording — ADR 0069 (Proposed).** Mic-only "audio journal":
  record your playing, relisten, review; sits beside notes/journal. Feasibility in
  `docs/research/feasibility-practice-recording.md`. Deliberately mic-only (no
  mix-in of app playback — that bakes copyrighted audio into a user file, the ADR
  0001/0064 wall). Isolation over a loop is **free on headphones** (coupling is
  acoustic, not digital) and **messaged, not fought, on speakers** via output-route
  detection — no AEC/DSP. Costs: a specific `NSMicrophoneUsageDescription` +
  privacy-manifest review, a `.playAndRecord` session config kept separate from the
  shared `.playback` plumbing, and a new app-owned `Recording` model (AAC files in
  the container). Buildable now; small-to-medium.
- **Tab → fretboard animation:** `docs/research/feasibility-tab-to-fretboard.md`
  — build the animated-fretboard *renderer* over an internal notation model
  first (it powers preset guides and shares its clock/substrate with the
  strumming-pattern animation), ASCII-tab import second, Guitar Pro/MusicXML
  later (licensing-gated), OCR never-planned.
  *Direction: `docs/directions-2026-09.md` §3 — bar ruler and tempo map come first.*
- **Tab → song metadata (FUTURE, gated on the AI/parse phase).** From the notes session
  2026-07-11, flagged "for the future" by the user. Translate imported song tablature into
  structured **song metadata** — key, chord progression, time signature, and played
  **techniques** (slides, vibrato, bends) — so the app can drive fretboard/chord surfaces
  and planner skill-tagging from real song content instead of manual entry. Sits on top of
  the tab-import substrate above (shares the notation model); the technique/key/progression
  inference is the AI-phase piece (ADR 0002 proxy, still paper-only). Not scheduled; a big
  parse+inference feature deliberately deferred behind the tab-import renderer and the AI
  foundations.
- ~~**Strumming-pattern animation + preset expansion (near-term, buildable now):**~~
  **Animation SHIPPED (ADR 0065): `StrummingLaneView` + `StrumPatternPreviewPlayer` render an
  animated D/DU lane driven by `StrumPattern.activeSlotIndex(atBeat:)`, wired to the metronome via
  `clickIntensities`.** **Preset expansion DONE (pocket-170, 2026-07-23):** three more curated
  `StrumPattern` grooves — **Down-Up Eighths**, **Reggae Offbeat** (the up-stroke "skank"), **Boom-Chick**
  (down + muted chuck) — added and seeded as a v10 `PracticePresets` batch. The broader
  *exercise-inventory* preset expansion (warm-ups/spider, hammer-on/pull-off/slide ladders, scale +
  arpeggio runs, open/barre/triad progression changes) is largely covered by the shipped ADR 0065
  template batches (fretboard/scales/arpeggios/chords/strum); remaining curation is incremental. Per the
  content strategy: encode the *methods*, all copy and exercises authored in-house.
- **Backing tracks:** **narrowed by ADR 0135, not resolved.** The first build takes the free route —
  the player's own song sections, flagged as backing tracks and jammed over in place (see "A loop can
  be a backing track", above). *First-party recorded* beds remain the answer for a player whose own
  library has no suitable section (a beginner with three loops, all licks), and remain a
  content-production decision before a code one — outsource vs self-record (start tiny: 3–5
  first-party tracks, common keys / I–IV–V / 12-bar, recorded as owned work product). Technically
  trivial: bundled or downloadable DRM-free files ride the existing engine unchanged; needs only a
  "first-party content" bucket distinct from user imports.
- **Desktop bulk metadata/artwork editing:** door held open by ADR 0064 §7
  (keep metadata logic pure/portable); otherwise deliberately unplanned.

## Launch readiness (pre-submission gate)

From a full pre-launch audit (2026-06-25). The code itself audited clean —
SwiftLint `--strict` 0 violations, build 0 warnings, 313 tests green, no
force-unwraps / `as!` / `fatalError` / debt markers, accurate privacy manifest,
minimal justified permissions. The gating work is **submission assets/config**,
not code. Re-run the audit any time with the `/ready-to-ship` skill.

**Hard blocker — RESOLVED (ADR 0061, 2026-07-02):**

- ~~**App icon + asset catalog.**~~ **DONE.** `Pocket/Resources/Assets.xcassets`
  now exists with an `AppIcon` set — a single 1024×1024 universal iOS icon
  (`icon-1024.png`, no alpha, the crescent + Southern-Cross mark), wired via
  `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon` in `project.yml`. The catalog also
  holds the `RedMoonLogo`/`RedMoonWordmark` in-app marks and the semantic colour
  sets. The stale audit note (2026-06-25, "no `.xcassets` anywhere") predates the
  icon integration. No open code blocker remains for submission.

**Should-fix before submission (no code dependency):**

- ~~**`ITSAppUsesNonExemptEncryption = false`** in `Info.plist`~~ — **DONE**
  (branch `pocket-073`): added, skips the export-compliance prompt on every upload.
- ~~**Bump `MARKETING_VERSION` 0.0.1 → 1.0.0**~~ — **DONE** (branch `pocket-073`):
  bumped in `project.yml` for a public release.
- ~~**Delete `Features/Planner/HomeView.swift`**~~ — **N/A (already gone).** Stale audit
  note: there is no `Features/Planner/` directory, and the app entry now renders the real
  `HomeView()` home hub (ADR 0044), not `LibraryView()`. Nothing to delete.

**Robustness (optional):**

- ~~**Audio-session errors are swallowed**~~ — **DONE** (branch `pocket-097`, pre-V2
  audit): session/engine-start plumbing deduplicated into `AudioPlumbing`, which logs
  failures via `os.Logger`; bookmark-resolution / file-read failures now surface a
  "Couldn't load this song's audio" notice on both practice surfaces (and disable the
  loop run's Start), and a resolved-but-stale bookmark is re-minted and persisted on
  the spot. Remaining (deliberately not built): a user-visible state for a failed
  *audio session* itself — rare, and needs a design pass to avoid a scare banner.

**Standing dev guide — keep new features launch-ready as you build:**

- **Privacy manifest is a living file.** Any new required-reason API
  (file timestamps, system boot time / `mach_absolute_time`, disk space) or any
  off-device data send (e.g. the AI phase's Claude proxy) must add the matching
  `NSPrivacyAccessedAPITypes` / `NSPrivacyCollectedDataTypes` entry in
  `PrivacyInfo.xcprivacy` *in the same PR*. Today's manifest declares
  UserDefaults (CA92.1) and System Boot Time (35F9.1 — the metronome's
  `CACurrentMediaTime()` session/tick timing, added pocket-089); don't let it
  drift further.
- **Permissions stay minimal & specific.** Add an `Info.plist` usage string only
  when a shipping feature exercises it (the parked pedal modeller's mic string is
  correctly absent). Vague strings cause rejection.
- **No live host in Release until the proxy exists.** ✅ **Now enforced rather than
  remembered** (ADR 0187 S0). The `POCKET_API_HOST` setting and its
  `api.pocket.example.com` placeholder — a domain we do not own — are gone. The
  base URL is `POCKET_API_BASE_URL`, set per-config in
  `Configuration/Pocket-{Debug,Release}.xcconfig`, and **Release is deliberately
  empty**: `OracleEndpoint.resolve` returns `nil` for it, so a shipped build cannot
  make an Oracle call at all until ADR 0187 S4 fills it in. An absent address is a
  stronger guard than a fake hostname somebody has to remember to replace.
  **The "zero `URLSession` in V1" line is retired** (ADR 0161): the in-app contact
  form posts to Red Moon's own support server (ADR 0350; Formspree until 1.7), at
  a fixed address that is deliberately *not* `POCKET_API_HOST`. The narrower rule that replaces it: the
  only outbound calls are opt-in analytics and a support message the player typed
  and sent by hand. Any third — especially one that sends without an explicit tap
  — needs its own ADR, its own `NSPrivacyCollectedDataTypes` entry **and** a
  privacy-policy update in the same change.
- **The audit gate is the bar.** A feature isn't "done" if it adds a force-unwrap,
  a silent `try?` over real user data, a TODO marker, or a new entitlement/permission
  without justification. Run `/ready-to-ship` before calling V1 shippable.

## Branding & naming — "Red Moon" (workshopping, 2026-06-25)

Candidate rename of the product from "Pocket" to **Red Moon**, after *Red Moon*
by Tom Misch — the track that turned the idea into a working prototype, and the
song the build keeps getting tested against. The origin story is the moat; the
name carries it.

- **Brand = "Red Moon"** (spoken/marketing). Resist baking a descriptor into the
  brand itself; let an App Store **subtitle** do the functional work (e.g. "Loop,
  slow down, and learn any song"). Keeps the name ownable as the product grows
  past any one feature (it's practice + library + creation + notes, not just loops).
- **Logo:** simple red-moon disc. Colour **#C73818** (burnt vermilion) — not a
  compromise on "red", it's the *actual* colour of a blood/harvest moon, so lean
  into it. Keep one ownable detail that survives at icon size (soft blood-moon
  glow, or a faint crescent shadow so it reads as a moon, not a dot). Feeds the
  hard-blocker **App icon** item above.
- **Name-clearance findings (web search 2026-06-25):** the iOS music/practice
  lane is clear — no "Red Moon" practice/looper app exists. Flags, none fatal:
  1. **"Red Moon Fitness" already on the App Store** — different category (no TM
     issue), but Apple requires unique app *names*, so the bare string "Red Moon"
     may be partly encumbered; expect to need a qualifier to register.
  2. **"Red Moon Label" is an active record label** (+ a RedMoon DJ on
     SoundCloud) — music-services overlap (TM Class 41); not a software blocker,
     but "red moon music" SEO won't be ownable. Glance at this if filing a TM.
  3. **"Red Moon" (Android blue-light filter)** — dormant, Android-only,
     unrelated function; only muddies Google results.
  4. **The song itself** dominates search — a discoverability headwind, not legal;
     arguably on-brand.
- **Next action (do early — resolves flag #1 definitively):** log into App Store
  Connect and try to **reserve "Red Moon"** as the app name. If taken, that
  decides the qualifier (e.g. "Red Moon: Practice"). Reservation is free and
  immediate.

## ~~Blood Moon theme — Slice 2~~ — **BUILT differently by ADR 0292** (parked 2026-07-11, built 2026-11-08)

**Blood Moon is now the only colouring, for everyone, with no picker** (ADR 0292, for 1.4.1). The notes
below are the plan as it stood; the picker they describe was dropped, and the art-vs-tint question was
settled by the designer's blood-moon lockup (`derive-brand-svgs.py` now defaults to it).


The default brand re-theme shipped in **ADR 0081 / Slice 1** (Practice = brand
teal, Metronome = plum, Song library = terracotta `#C24A2C`; mastery tracks the
teal hero). We're **sitting with the default theme for a while** before building the
second, selectable theme. When picked back up:

- **Blood Moon** = a selectable theme that swaps **Practice ↔ Library** so Practice
  (the dominant feature + the "Start today's session" CTA) goes **terracotta** and
  the library goes teal — making terracotta the main colour of the home. Metronome
  stays plum. Mastery tracks the hero (→ terracotta), never plum.
- It's a **role → hue mapping in code**, not a second baked palette — the three hues
  keep their single light+dark asset pairs (the terracotta sets already exist). Add a
  theme abstraction + a **Settings picker** beside Appearance (orthogonal to
  light/dark).
- **Also re-tint the wordmark + Settings logo terracotta** in Blood Moon. Open
  question: the textured **moon logo** is raster art — flat-tinting flattens the
  crater detail, so it needs a terracotta art variant (the wordmark tints cleanly as
  a template). Decide art-vs-tint when we start.
- See ADR 0081 for the full mapping and consequences.

## Multi-instrument support — bass first (logged 2026-07-24, action after tuner)

Extend the fretboard-family features (scales, chords, arpeggios, custom drills) to other
stringed instruments — **bass first** (nearly free), ukulele later and reduced-scope. Do **not**
start until the guitar tuner (ADR 0115, branch pocket-193) is complete; that work already lays the
data foundation (`Instrument` enum + `Tuning` value in `Core/Theory/InstrumentTuning.swift`).

- **Integration model = Option C: instrument as a per-exercise axis with a profile default.**
  Instrument is a property fixed at creation (sibling to the immutable `ExerciseTemplate` axis),
  defaulted from the ADR 0113 profile ("what do you play"), overridable per exercise. **Not** a
  global "mode" and **not** a launch-time path pick — both fight the Library (wrong-instrument
  rendering) and the multi-instrumentalist. Surfaces: profile intake sets default → segmented
  Guitar/Bass on the create/configure step (guitar-only templates like CAGED scale boxes
  hide/disable off-guitar) → Library instrument filter that appears only once >1 instrument's
  content exists (progressive disclosure) → renderer needs no new UI (`FretboardGrid` already draws
  N strings) → tuner/chord-library already per-instrument.

- **String-order mismatch — decided approach: adapt at the boundary, don't unify.** The engine is
  canonically **highest-first** (`FretNote` "0 = high e … 5 = low E", `CAGEDShape.openMidi =
  [64,59,55,50,45,40]`, `ScaleLayout`, `ChordGrip.RootString` enum, renderer row-stacking) and it's
  **persisted** in every stored drill's `FretNote.string` — do not flip it. The tuner's `Tuning` is
  lowest-first (ADR 0115) and isolated. Cross the two in exactly one place — a pure reversal:
  ```swift
  extension Tuning { var engineOpenMidi: [Int] { Array(midiNotes.reversed()) } }  // index 0 = highest
  ```
  Rules: (1) raw `tuning.midiNotes` never reaches engine code — only `engineOpenMidi`; (2) golden
  test `Instrument.guitar.standardTuning.engineOpenMidi == [64,59,55,50,45,40]` proves guitar renders
  byte-for-byte identical post-refactor; (3) de-hardcode string count at the same boundary (replace
  `ChordVoicing.stringCount = 6` / `openMidi.count` assumptions with the tuning length). Reversal is
  valid only for **monotonic** tunings — reentrant ukulele (gCEA) is not a simple reversal, which is
  the same non-monotonicity that breaks CAGED box generation → **uke deferred**, and when it lands
  it's chords + custom drills only, no generated scale boxes.

- **Scope ladder:** guitar (today) → **bass** (interval math identical, mostly the tuning-as-value +
  string-count de-hardcode) → ukulele (chords/drills only, own follow-up). Write an ADR when actioned
  (canonical convention + boundary adapter + de-hardcoding plan close off the "unify the conventions"
  alternative). Bass presets grow a small set over time; existing presets tagged guitar.

## Near-term (active, not parked)

These are scheduled to be picked up shortly — listed here so they're not lost.

- **A command tempo is meaningless without its note rate (logged 2026-07-29).** 80 BPM means four
  different things at quarters / eighths / triplets / sixteenths, and nothing in the model records
  which one a command tempo was earned at. Two independent note-rate axes exist today and **nothing
  syncs them**: `Exercise.subdivision` (the *click* — `Subdivision`, set only at creation, read-only on
  `ExerciseDetailSheet`; both interactive creation paths take the `.none` default and only
  `PracticePresets` passes a real value) and the content's own `notesPerBeat` (`ScaleRun`,
  `ArpeggioRun`, `FretboardDrill`), which **is** editable after creation via the Advanced → **Rhythm**
  dropdown. So a hand-authored sixteenth-note scale run carries `subdivision == .none` alongside
  `notesPerBeat == 4`, and moving Rhythm eighths → sixteenths quadruples the demand while the stored
  command tempo sits at 80 — a *measured* achievement (ADR 0045, not an aspiration) silently revalued
  with no event marking it.
  - **What it does and doesn't break.** The ramp math is **fine and needs no change**: working, reach
    and back-off all derive from command proportionally (`TempoStretch`), so they are note-rate-invariant.
    What breaks is **comparison and edit safety** — the library's command-tempo sort
    (`PracticeLibrarySort`) and the journal's `commandTempoAtEntry` snapshots. (Corrected while
    building 3a: **planner emphasis and the `RoutineStairs` BPM labels are not affected** — the
    planner ranks on mastery + `lastPracticed`, never a tempo, and a staircase is one exercise at one
    rhythm, so neither compares across rhythms.) The seeded presets show the scale of it: *Spider Walk* (80 @
    sixteenths = 320 notes/min) and *Chord Changes* (70 @ none = 70) sort as near-neighbours — a 4.5×
    difference reading as 14%.
  - **Scope decision — notes-per-minute is a *comparison aid*, never a difficulty score.**
    `npm = BPM × notesPerBeat` normalises **one** variable so two exercises can be ranked honestly. It
    is not a measure of how hard something is: triplets at 80 and sixteenths at 60 are both 240 npm and
    are not equally demanding for a picking hand, and a strumming pattern's difficulty has nothing to do
    with its click density. **Do not grow this into a derived difficulty index, a "level", or a
    cross-exercise ranking presented as ability** — that is grading the player, which ADR 0070 rules
    out. It describes, sorts and labels; it never judges. Where npm is shown at all it is secondary to
    the BPM the musician actually sets.
  - ~~**Slice 1 — display + derived npm (no migration, do first).**~~ **DONE 2026-07-29** (branch
    `pocket-202-slice3a-command-tempo-note-rate`; see *Slices 3a & 3b* above for the carry-forward
    notes). Shipped as `NoteRate` + `Exercise.noteRate` / `commandProgressLabel`, the rhythm on the
    exercise rows, routine blocks, the run screen's live readout and the detail sheet's Feel section,
    and the library's Command key ranking on `commandNotesPerMinute`. The **planner** half of this
    bullet was a false alarm — it reads mastery and `lastPracticed`, never a tempo.
  - ~~**Slice 2 — bind the achievement to its rhythm (own ADR).**~~ **DONE 2026-07-29 as ADR 0121**
    (see *Slices 3a & 3b* above). Shipped `commandNotesPerBeat` + the keep-note-speed / re-measure
    prompt, the journal's `commandNotesPerBeatAtEntry`, and the axes unified by **retiring**
    `subdivision` — it was never wired to the click at all, so there was no second axis to follow.
    `nil` means "nothing bound", never "legacy": the one-time backfill stamps every existing
    measured command.
  - **Rejected:** a *stored* `notesPerMinute` field (derivable — a denormalisation that can go stale);
    silently rescaling command on a Rhythm change without telling the user (an unannounced rewrite of a
    measured achievement); and any global difficulty ordering (see the scope decision).

- ~~**Extend "draw your own" to the technique templates (parked 2026-07-23).**~~ **DONE (pocket-180,
  2026-07-23).** The generate-or-draw toggle + hand-drawn `FretboardDrillEditor` canvas with the scale
  **Guide** now extends to all four `.run` bespoke editors — **Warm-up, Picking, Legato, Fingerstyle** —
  at both create (`ConfigureExerciseForm`, extracted from `NewExerciseSheet.swift`) and Edit shape
  (`ExerciseShapeSheet`). A `runMode` (generate/draw) mirrors `scaleMode`; draw mode emits `.custom(drill)`
  from an empty-bar seed, generate mode the declared `FretboardRun`. No model change — rendering keys off
  `FretboardContent.drill`, not the template. Recorded as an ADR 0107 follow-up (no new ADR needed).

- **Link exercises ↔ songs → curated routine generator (logged 2026-07-23).** Decided direction:
  a **direct, user-authored Exercise↔Song edge** (many-to-many) that feeds a **"Build a practice
  routine for this song"** action — pulls the song's linked exercises + its own loops into a fresh
  `Routine`. This is the smallest change with the biggest unlock: curated routines *without* pulling
  forward the deferred V2 planner. Rejected alternatives: routine-only (no reusable link, dies with
  the routine) and reviving the planner `Goal.targetSong`/`skillIDs` machinery (heavier, indirect via
  the skill taxonomy). The planner, when it lands, becomes just a smarter producer of the same edges.
  - **Model — ✅ DONE (pocket-182, ADR 0111, 2026-07-23).** Shipped the edge: `Exercise.linkedSongs`
    + inverse `Song.linkedExercises`, the store's first many-to-many (`@Relationship(inverse:)` on the
    `Exercise` side only, `.nullify` both ways, additive optional → empty set on migration). The
    "Exercise is Song-free" boundary is reversed for repertoire association only (audio/tempo firewall
    stands) and recorded in **ADR 0111** (0109 was taken by the triad-shapes work). In-memory
    `ModelContainer` round-trip + both nullify-not-cascade directions covered in
    `ExerciseSongLinkTests`. **Migration device-verified 2026-07-23** — installed over a populated
    store, launched clean, existing library intact (no wipe).
  - **Authoring UI — ✅ DONE (pocket-182, 2026-07-23).** Both-sides link authoring: a **Songs** section
    on `ExerciseDetailSheet` and an **Exercises for this song** section on `SongDetailsSheet`, over a
    shared presentation-only `LinkPickerSheet` (searchable multi-select, swipe-to-unlink, persists
    immediately). `SongDetailsSheet` is reached from the Library long-press **Details** action (added
    alongside Edit) as well as the waveform title-hold — Edit stays the staged metadata form
    (Cancel-discards), which is why the immediate-persist link UI lives on Details, not Edit. No schema
    change — reads/writes the 0111 edge.
  - **Generator — ✅ DONE (pocket-182, 2026-07-23).** Pure, unit-tested `SongRoutineBuilder`
    (Core/Planner) emits `[SessionBlock]` from a song's linked exercises (`.focus`) + its loops
    (`.focus`) + a trailing `.play` play-through, reusing `RoutineDetailView(generatedSession:)` →
    `PracticePlanner.materialise` so nothing persists until Save (Cancel/back = no orphan). Entry
    point: **Build a routine for this song** in the *Exercises for this song* section on
    `SongDetailsSheet`, disabled unless there's ≥1 linked exercise or loop. No schema change — reads
    the 0111 edge. **This completes the exercise↔song feature** (schema + authoring UI + generator).
  - **Links at creation + a "universally applicable" flag — PARKED 2026-07-30 (was the device-testing
    pass's Slice 10).** Two items that arrived as one small follow-up and are really one small piece
    and one open design question:
    1. **Offer the link on the *new exercise* sheet, every template — ✅ DONE (branch
       `pocket-208-song-links-on-create`, 2026-07-30).** A **Songs** section on
       `ConfigureExerciseForm` over the existing `LinkPickerSheet` (presentation-only, so it took no
       changes), picks staged in local `@State` → `NewExercisePlan.songs` → attached by each host
       **after** `context.insert`, because a relationship assigned to a not-yet-inserted model doesn't
       stick (the constraint `UnitDuplication` documents). Notes:
       - **There are two insert paths, not one.** `ExerciseLibraryView.create` *and* the metronome
         automator's "Save as exercise" seam in `MetronomeAutomatorPanel`, which builds and inserts
         its own `Exercise` inline. Both had to attach the links or a link made on the automator's
         sheet would vanish with no error — the same second-path trap ADR 0120 hit with
         `exerciseCreated` analytics.
       - **The existing link tests all linked two *uninserted* models**, which works; the creation
         path links an already-stored song onto a fresh drill, which is the ordering that actually
         constrains it. Pinned by `testAttachingStoredSongsAfterInsertingTheExerciseLinksBothWays`.
       - **The section hides itself on an empty song library** rather than offering a row that opens
         an empty picker on an already-long form. It reappears once a song is imported.
       - **Adding a `@Query` to a form breaks its previews.** `ConfigureExerciseForm` and both
         `NewExerciseSheet` previews needed a `.modelContainer`; without one a `@Query` traps. Cheap
         to fix, easy to miss, and it only shows up in the canvas — not in a build.
    2. **The flag is not small, and this is why it was parked rather than built.** The original note
       read *"a flag meaning the exercise is tied to no song"* — but **nothing in the app filters by
       song links today**, so the flag has no existing behaviour to label. It would *create* one.
       `CandidateDeriver.techniqueCandidates` (Path A) resolves a goal skill to **every** library
       exercise whose template serves it, song-tied or not; `CollectionSessionBuilder` is purely
       link-driven in the other direction (`pool`/`canBuild` count only `song.linkedExercises` +
       `song.loops`). Three questions have to be answered before any code, and each changes the work:
       - **Stored or derived?** Derived (`linkedSongs.isEmpty`) is free but can't express "linked to
         Binta *and* generally useful", and linking a song would silently drop the drill from the
         universal pool. A stored `Bool` independent of the links can express it, at the cost of a
         field the user has to understand.
       - **Hard filter or soft down-weight in Path A?** A hard filter gives "always eligible" a real
         complement (song-tied drills reach a session only via Path B, a repertoire goal for their
         song) but **can empty the pool** — a player whose drills are all song-linked would derive
         nothing for a technique goal. A soft multiplier on `priority` matches the house precedent
         (`prereqPenalty`/`prereqFloor`, the ADR 0016↔0071 "never refuse what the player asked for"
         shape) and can't empty anything.
       - **Do universal drills top up a thin collection session?** If yes, `pool` and `canBuild` stop
         describing the collection and a Binta session can contain drills unrelated to Binta; if no,
         ADR 0118's deliberate "a thinly-linked collection yields a thinner session" stands.
       Item 1 shipped on its own without answering any of this (user call, 2026-07-30 — *"we'll
       revisit the universal applicable flag another time"*), which is what the original note should
       have said. **The flag remains parked and unanswered.**

- ~~**Futura navigation titles app-wide (spotted in the v1 screenshot shoot, 2026-07-23).**~~ **DONE
  (pocket-181, ADR 0110, 2026-07-23).** Shipped exactly as the decision below: one global
  `UINavigationBarAppearance` in `Pocket/UI/NavigationBarStyle.swift`, applied once from
  `AppDelegate.application(_:didFinishLaunchingWithOptions:)`. Futura-Bold title + large-title
  attributes (`UIFontMetrics`-scaled) in `Ink`; default material on standard/compact, transparent on
  scroll edge; the two `.principal` screens untouched. **Correction to the verify note:** the proxy is
  installed by the app delegate, so it is **not** visible in a SwiftUI `#Preview` — verified on a real
  run (device/sim), not the canvas. Original write-up kept below for record.

  Every SwiftUI `.navigationTitle` renders in **San Francisco**, not Futura — there's no SwiftUI-native
  hook to swap the face. Spotted on the exercise run screen ("A Minor Pentatonic"), but it's
  systemic: **~45 titles across the app**, nearly all `.inline`. Only two screens already dodge it
  by hand-rolling a `.principal` toolbar item in Futura — Home's wordmark and `MetronomeView`'s
  header (`Text(.font(.futura(.headline)))`).
  - **Decision (2026-07-23): one global override, including large titles.** A single
    `UINavigationBarAppearance` set once at launch — new `Pocket/UI/NavigationBarStyle.swift`,
    called from `AppDelegate.application(_:didFinishLaunchingWithOptions:)` in
    `OrientationGate.swift`. Overrides `titleTextAttributes` **and** `largeTitleTextAttributes` to
    **Futura-Bold** (`.headline`/`.largeTitle` sizes, `UIFontMetrics`-scaled so Dynamic Type still
    grows them) in `UIColor(named: "Ink")` (= `PocketColor.textPrimary`). Fonts resolve as
    `"Futura-Bold"` (see `Font.futura`, `DesignTokens.swift`). The two `.principal` screens override
    their own centre, so they're untouched.
  - **Why global, not per-screen:** the app has **zero** per-screen toolbar-background
    customisation (grep: only `WaveformPracticeView` hides its bar; nothing sets
    `.toolbarBackground`), so there's nothing for the proxy to clash with. Editing ~45 call sites
    would churn and drift; the proxy also catches every *future* screen for free.
  - **Preserve the current look:** keep default material for `standardAppearance`/`compactAppearance`
    (shown when content scrolls under the bar) and a **transparent** `scrollEdgeAppearance` (the flat
    black bar at rest, as shown in the screenshot) — only the title text changes.
  - **Reversibility (required):** keep it isolated to that **one file + one call site** so it's
    trivially removable, and gate large titles as a **one-line removal** (drop
    `largeTitleTextAttributes`) if they read wrong at 34pt. Fallback if the proxy misbehaves: a
    per-screen SwiftUI `.principal` Futura modifier mirroring `MetronomeView` (safe, zero background
    risk, but ~40 edit sites) — the proxy is the first choice precisely because it's the easiest to
    undo wholesale.
  - **Verify (Xcode preview, per the usual flow — not sim screenshots):** the run screen's title in
    Futura, the **scrolled-under** bar material on a long screen, and the one large-title screen
    (`LibraryView` has no explicit `.inline`). Small.

- ~~**Add-routine picker: audio previews on loop rows.**~~ **SHIPPED (pocket-166, ADR 0104 Slice 2
  follow-up, 2026-07-22).** A per-row **audition** speaker (reusable `AddRoutineUnitRow` +
  `LoopAudioPreviewPlayer`, one loop at a time per screen) on the **Loops** and **Ear training**
  buckets — and every loop row in search — so indistinctly-named loops ("Loop 5/8") can be told apart
  by ear.
- ~~**Add-routine picker: make the whole picker searchable.**~~ **SHIPPED (pocket-166, ADR 0104
  Slice 2 follow-up, 2026-07-22).** `.searchable` on `AddRoutineUnitSheet` flattens the buckets into
  typed result sections across **all** elements — Exercises · Loops · **Ear training** (same loops) ·
  Songs — matching on unit name + song title.

- ~~**Bulk song import from local/iCloud files.**~~ **SHIPPED (PR #114, pocket-120, 2026-07-10).**
  Multi-select `fileImporter` on both entry points (home hub + library `+`); each file decoded off
  the main thread behind an "Importing N of M…" overlay, partial-failure tolerant (unreadable/DRM
  files skipped, good ones still import) with a summary alert. Home import navigates into the library
  afterwards; library stays put. Pure `SongImportSummary` unit-tested.
- ~~**Loop edit "blocked while playing".**~~ **FIXED (pocket-121, 2026-07-10.)** The real cause
  wasn't playback at all: in a loop's waveform edit sheet the **Focus** and **Type** rows were
  interactive `.menu` `Picker`s in a `LabeledContent` value slot, which need several taps to register and
  never commit their selection at the sheet's partial detent — so those two fields appeared frozen. Both
  are now a plain `Button` opening a `confirmationDialog` that writes the choice directly (a `Menu` of
  `Button`s was tried first but still needed multiple taps). Mastery/Command tempo always worked — not Pickers.

- ~~**Manual target override (loops, and likely exercises).**~~ **SHIPPED (PR #116, pocket-122,
  2026-07-10) — ADR 0075.** Applied to **both** loops (`Loop.targetSpeedOverride: Double?`, ×) and
  exercises (`Exercise.targetTempoOverride: Int?`, BPM) — additive optionals read through effective
  `targetSpeed`/`reachTempo` (`override ?? auto`). The reach is editable in place (run-setup Practice
  Settings + the exercise Tempo section) with **reset-to-auto**; a pin must stay above command, so
  `promoteCommand` **auto-clears** it once command catches up. `Exercise.targetTempo` went vestigial
  (retained, unwritten). Also dropped the redundant idle transport timecode. **Fast-follow deferred:**
  a per-user on-device *learned* reach default over the accumulated pins (own future ADR) — the pins
  are its data substrate; not built (no data to train on yet).

- ~~**Routine block repeats (reps authoring follow-up).**~~ **SHIPPED (PR #117, pocket-123,
  2026-07-10) — ADR 0076.** The R3 `RoutineItem.reps`/`effectiveReps` + reps-aware length estimate
  were infra-only; this added authoring (tap a unit block in edit mode → a `BlockRepsEditor` sheet
  with a stepper, 1–9; a tappable `×N` chip is the affordance) and player looping (a multi-rep block
  runs back-to-back with a "Rep N of M" counter, Done screen only after the last rep; Skip abandons
  remaining reps). Rep stepping lives in the pure `RoutineSessionCursor`.

- **Practice — exercise creation entry point (design experiment).** The create sheet now asks
  for **command tempo** explicitly (working floor + reach derive from it), which fixes the
  earlier mismatch where the entered "working" number resurfaced as "command" on the run screen
  (ADR 0046, branch `pocket-067`). Open question worth A/B-ing: is command the best single number
  to anchor an exercise on, or would starting from the **working** tempo (where you actually
  practise today) or the **target/reach** (the goal) read more naturally to a musician? Try the
  variants and pick the one that needs the least explanation.
- **Loop tags — show existing as well.** DONE (branch `pocket-055`): the tags
  already on a loop now render as removable chips matching the suggestion-chip
  language, in the loop edit sheet. Tags stay edit-sheet-only — no loop-row display
  (ADR 0034 gating holds).
- **Landscape — practice screen only.** DONE (ADR 0042, branch `pocket-056`):
  the practice screen rotates to landscape (waveform claims the width, loops/markers
  to a ~30% side rail); every other screen stays portrait. The bottom song-info
  panel was removed in the same pass.

## Chords & theory (logged 2026-07-17)

Direction sense-checked 2026-07-17: music **theory & ear training are fair game** and do **not**
conflict with "Pocket never grades the player" (ADR 0070) — that rule is about the *subjective* act
of playing; interval/chord/scale identity is *objective* and needs no performance to assess. The
ADR-0086 removal of key/Roman-numerals was scoped to the **chord-template surface only**, so a
dedicated theory/ear-training context isn't bound by it. Worth its own ADR before building.

- ~~**Scrollable custom-chord board + Display toggle.**~~ **DONE (pocket-149, 2026-07-17).** The
  placer scrolls the neck (frets 1–15), mute/open + string names pinned, inlay dots at 3·5·7·9·12·15;
  new **Display** menu (Note / Interval / Off) reusing the scale boards' control and global pref.
  Added `ChordVoicing.noteLabels`.
- **Chord suggestions / chord identifier (ADR 0093).** In the space below the custom-chord board,
  surface likely names for the shape being built (reverse lookup: sounded pitch classes → chord
  name(s), inversions/enharmonics handled). **Slice 1 DONE (pocket-150):** the pure naming engine
  `Core/Theory/ChordNamer` (common-practice vocabulary, ranked candidates, slash inversions, sharp
  spelling, 18 unit tests) — the shared theory core, with a `ChordVoicing` adapter as its first
  consumer. **Slice 2 DONE (pocket-150):** live `ChordIdentifierPanel` under the custom-chord board in
  `CustomChordSheet` — "Looks like Cmaj7" + alternate/inversion chips, tap-to-fill-name, "No common
  name" fallback; hidden until ≥3 distinct notes. Additive & factual (never grades). *Follow-on if
  wanted:* surface the same panel on the movable sheet / progression editor rows.
- **Ear-training & theory space (direction — ADR 0094).** Stay on the clearly-safe side of the
  no-grading line: **reference/exploration** tools (interval player, chord voicer that sounds the
  shape, scale/mode explorer with audio over the existing 12-scale catalog) and **call-and-response,
  self-judged** drills (app plays → you echo on guitar → *you* decide; nothing listens or scores).
  **App-scored right/wrong quizzes are forbidden** (ADR 0094 T2c) — that's the bright line. *(Amended
  by ADR 0378: a quiz may ask what the player knows and show the right answer, never about how they
  play; see **Quizzes** under Agreed.)* No streaks/scores/XP. Direction ratified in ADR 0094; **no build scheduled yet.** A "coach that
  explains the theory" is an **AI** feature → ADR 0092, deferred/paid.
- **Saved custom chords — "My chords" (ADR 0095). DONE (pocket-151):** the placer gains an explicit
  **Save to My chords** button; saved voicings persist as a standalone `SavedChord` `@Model` (voicing as
  an encoded blob, migration-safe) and reappear as a **My chords** section in the Add/swap menus + a
  `SavedChordsSheet` list (tap-to-insert, swipe-to-delete). Interim home; graduates to the hub below.
- **Chords / theory / resources HUB (direction — ADR 0096, PARKED).** A dedicated top-level *reference*
  destination (separate from the exercise editors) carrying **My Chords** (the ADR-0095 library promoted
  to its own screen) + **theory & ear-training** (ADR 0094 tools) + a **glossary/vocabulary** sheet, all
  objective/additive (no grading, no quiz — ADR 0070/0094). Built on the shared `Core/Theory` +
  scale-catalog + `SavedChord` substrates. **IA/design pass DONE (2026-07-17):**
  [`docs/plans/chords-theory-hub-ia.md`](plans/chords-theory-hub-ia.md) resolves the attach point (a
  **fourth home card → own NavigationStack**, matching the teal·plum·terracotta triad), the five-section
  screen inventory (My Chords · chord identifier · scales & modes · intervals & ear · glossary), the
  build/hear/explore/keep flows, and phasing (**Slice 1 = shell + My Chords + Glossary**, the only
  zero-dependency tenants). **D1–D5 ratified 2026-07-17 → ADR 0096 ACCEPTED:** attach = **fourth home card**
  ("**Toolkit**", **indigo/violet**), *Hear*/audio **deferred to Slice 2 + own ADR**, **Slice 1 = shell +
  My Chords + Glossary** (audio-free). **Slice 1 BUILT (pocket-155, 2026-07-17).**
- **Hear / audio-preview across the app (ADR 0097 — resolves 0096 D4). NEXT PRIORITY (player-flagged,
  2026-07-17): build before v1 submission.** On-device spike confirmed a **synthesized** tone (built-in
  `AVAudioUnitSampler`, zero assets) is good enough as a pitch reference; **block chords, no strum** for
  v1. One shared **sequence-capable `ToneEngine`** (`Core/Audio`) with `sound(notes:)` + `sequence(notes:…)`
  feeds every surface, reading MIDI the models already expose (`ChordVoicing.midiNotes`,
  `ScaleRun.sequence`→`CAGEDShape.midi`, `FretboardDrill.notes`). Provisional slice order:
  1. ~~**`ToneEngine` + block-chord Hear in My Chords** (promote the spike; delete `ChordTonePlayer`/`HearSpikeView`).~~ **DONE (pocket-156, 2026-07-17):** shared sequence-capable `ToneEngine` (`Core/Audio/`, built-in tone) shipped; **Hear** button on `MyChordDetailView` sounds the voicing (block); spike files + temporary Toolkit row removed.
  2. ~~**Hear on the chord identifier / custom placer** (sound the shape being built).~~ **DONE (pocket-156, 2026-07-17):** a **Hear** control sounds the live voicing on the **custom placer** (`CustomChordSheet`, beside Display — enabled as soon as any string sounds, before naming) and the **movable-shape sheet** (`MovableChordSheet`, in the live preview). Same block-chord `ToneEngine.sound` path as Slice 1.
  3. ~~**Scale/CAGED-box preview** (sequence asc/desc) + **arpeggios** (a chord's notes, sequenced).~~ **DONE (pocket-156, 2026-07-18):** shared `FretboardHearButton` (audio sibling of `FretboardPlayOnceButton` — Watch walks it, Hear sounds it) added to the **Scales** (`ScaleRunEditor`) and **Arpeggios** (`ArpeggioRunEditor`) editors, beside Watch. Sequences `run.sequence.map(CAGEDShape.midi)` through `ToneEngine.sequence` (asc, then descent when round-trip is on). Same button/table is reusable for Slice 4's fretboard/picking-run editors.
  4. **Fretboard/picking-run preview** — **DONE (pocket-157, 2026-07-18):** `FretboardHearButton` added to `FretboardRunEditor` (picking runs) and `FretboardDrillEditor` (custom grid) — the melodic path is now **rest-aware** (`ToneEngine.sequence` takes `[Int?]`; a `nil` slot keeps its time so empty grid cells stay aligned to the walk). **Glossary "Hear" affordance** on interval/chord terms — **PULLED for now (2026-07-18):** built (pure `GlossaryTerm.demo`/`AudioDemo` + per-row speaker for intervals + Power chord/Triad/Arpeggio) but backed out before the PR — the player judged it more trouble than it's worth for the value; revisit if ear-training (ADR 0094) wants it. Note: the whole Hear surface has known **sync + display rough edges** flagged 2026-07-18 to fine-tune later (audio/highlight drift on some shapes; extended-shape display).
  5. **Intervals / ear-training** playback (ADR 0094, still needs its own build ADR; objective, no quiz).
  *Optional later — CC0 guitar SoundFont (ADR 0097 D4.3):* **built-in tone judged good enough on device
  (2026-07-17), staying as-is for v1** — the clean synth tone is arguably *clearer* for a reference tool
  (dense voicings read as distinct pitches without a guitar's overtones muddying them). Loading a nylon
  guitar `.sf2` is a drop-in over the *same wired code path* (`ToneEngine.loadSoundFontIfPresent`, expects
  `HearGuitar.sf2`) — no rewrite. It's a **trade, not a strict upgrade** and quality is entirely the
  font's, so it's a separate later slice: (1) find a **genuinely CC0/public-domain** font licensed for
  redistribution *as a playable instrument in a shipped app* (same rights posture as the Kontakt/GarageBand
  rejections), (2) **audition candidates on device**, (3) keep or revert. A few MB of bundle weight.
  Deferred, not blocking v1.

- ~~**Chord picker redesign — search-first, Insert/Build split (user-testing Note 12, logged 2026-07-20).**~~
  **DONE (pocket-165, ADR 0103).** Shipped as `ChordPickerSheet`: search field over an Insert grid
  (My chords → Movable shapes → Open shapes) + a Build segment (Movable/Custom cards); movable chips tap →
  root menu → placed grip; `SavedChordsSheet` removed, management lives in Toolkit → My chords (ADR 0103 D5).
  Original write-up kept below for record.
  From a user-testing pass: the chord-**insert** surface felt **dense** and made saved chords **hard to
  find**. Root cause is structural — `voicingMenu`/`addMenu` in
  [`ChordProgressionEditor.swift`](../Pocket/Features/Practice/ChordProgressionEditor.swift) are a single
  flat SwiftUI `Menu` that stacks *Movable shape… → Custom chord… → My chords (unbounded) → Manage… →
  curated `ChordVoicing.library`* in one growing text column with no filter. As the ADR-0095 **My chords**
  library grows, density and findability both degrade and there's no search to escape it. **Proposed shape**
  (mockup: <https://claude.ai/code/artifact/e9681690-b22e-4f76-8ad8-f8f722025105> — interactive, dark-committed
  to match the app):
  1. **Replace the flat `Menu` with a picker sheet** carrying a live **search field** at the top — type
     "maj9"/"lenny" and filter, the fix a growing list can't get from ordering alone (findability).
  2. **Split *Insert* from *Build*** (segmented): *Insert* = pick an existing voicing; *Build* = the two
     authoring actions (Movable shape / Custom chord) as cards. Empties the everyday path of its two
     least-used rows (de-density).
  3. **Diagram grid, not a word list**: mini chord-diagram chips read shape at a glance and pack tighter
     than text, in three browsable groups — **My chords** (surfaced first, badged as yours), **Movable
     shapes**, then **Open shapes**.
  4. **Movable shapes are first-class in Insert (ADR 0084).** The **Movable shapes** group shows common
     generated barre grips (E-/A-shape maj/min/dom7 as `ChordGrip`s, badged "slide to any root") as
     tap-to-insert diagram chips — so the everyday "I want an F barre" no longer requires diving into the
     Build authoring flow. **Build → Movable shape** stays for full grip-to-arbitrary-root placement; the
     two are the browse-vs-author split of the same ADR-0084 substrate (grips generated, never a stored
     table). Chips read `ChordGrip` geometry, so no new data.
  Additive over the shipped surfaces — no model change (reads `ChordVoicing`/`SavedChord` (ADR 0095) +
  `ChordGrip` (ADR 0084); grips generated on the fly); the renderer is untouched. Touches both call sites
  (`addMenu` + `voicingMenu`) plus likely
  [`SavedChordsSheet.swift`](../Pocket/Features/Practice/SavedChordsSheet.swift) /
  [`MyChordsView.swift`](../Pocket/Features/Toolkit/MyChordsView.swift) for consistency. **Needs its own
  ADR** (closes off the native-`Menu` approach for chord insert) before building; small-to-medium. Not yet
  scheduled — sits in Wave 2 of the 2026-07-20 user-testing plan of attack.

- ~~**maj9 / min9 movable A-shapes (ADR 0084 follow-up, requested 2026-07-20).**~~ **DONE — MERGED
  (ADR 0101, PR #158).** Shipped all three — `dom9`/`maj9`/`min9` are in `ChordGrip.Quality` with the
  A-shape grips, `tier2` extension, and the octave-bump guard for the A/B♭ edge; the reopened
  Tier-2/3 "9ths → placer" call was settled by ADR 0101. Original write-up kept below for record. Add ninth
  extensions to the curated movable set (`ChordGrip`), at least the **A-shape** family the request
  named. The ADR-0084 comment parked "basic 9ths" to the custom placer, but the common A-shape ninths
  are clean movable grips — the note under-sold them. Concrete voicings (root on the A string, high-e
  muted like the other A-shapes), offsets high-e-first `[e, B, G, D, A, lowE]`:
  - **maj9** — C maj9 = `x3243x` → `[nil, 0, 1, -1, 0, nil]` (D-string = 3rd, G = maj7, B = 9).
  - **min9** — Cm9 = `x3133x` → `[nil, 0, 0, -2, 0, nil]` (D = ♭3, G = ♭7, B = 9).
  - *(optional)* **dom9** — C9 = `x3233x` → `[nil, 0, 0, -1, 0, nil]`; the most-used of the three and
    the same shape family, so worth folding in unless we deliberately keep it placer-only.
  - **The one wrinkle:** every 9th voicing puts the D string **below** the root fret (offset −1/−2),
    so a root fret of 0 (A) — and fret 1 (B♭) for min9 — would emit a negative fret. Fix is a one-line
    **octave-bump** in `ChordGrip.voicing(rootPitchClass:)`: if any resulting fret < 0, add 12 to the
    root fret (A9 lands at fret 12, a legit playable voicing — the "jumps an octave" the ADR comment
    predicted). Every other root places cleanly with no bump.
  - **Work:** add `maj9`/`min9`(/`dom9`) to `ChordGrip.Quality` (+ `nameSuffix`/`displayName`), the
    A-shape grips, extend `tier2`, add the octave-guard, and **unit-test the A/B♭ edge** (the exact
    slider-style math AGENTS.md requires covered). No renderer or sheet changes — `MovableChordSheet`
    reads the curated list dynamically. **Reopens the ADR-0084 Tier-2/3 "9ths → placer" call**, so it
    wants a short ADR note (or an 0084 amendment) before building. Small.

- **Toolkit hub is thinner than the card promises — only My Chords + Glossary surface
  (found during the v1 screenshot shoot, 2026-07-22).** **Subtitle realigned (pocket-170,
  2026-07-23):** the Home **Toolkit** card now reads "*Your chords & a music glossary*"
  instead of "*Chords, scales & theory reference*", so the copy no longer over-promises the
  not-yet-built sections. **Still open (the deferred build):** the hub carries only **My
  Chords** and **Glossary** — the scales & modes, chord-identifier, and intervals/ear
  sections from the hub IA
  ([`docs/plans/chords-theory-hub-ia.md`](plans/chords-theory-hub-ia.md) sections 2–5)
  were deferred past Slice 1 (see the ADR-0096 entry above). Consequence still to fix:
  there's **no *Hear* / audio-preview reachable from Toolkit** — Hear shipped only as
  inline buttons inside the Practice-side exercise editors (scales/arpeggios/chords/runs,
  ADR 0097), so a user browsing Toolkit as a *reference* destination never meets it.
  Fix path = build the deferred hub slices (scales & modes explorer + intervals/ear per
  ADR 0094 Slice 5) so the reference Hear surfaces there. Relates to the Wave-2
  "split Toolkit into a Learn section" step.
  - **The subtitle now under-promises, and the miss is the tuner (found 2026-08-12).** The
    pocket-170 rewrite above was correct *on the day it shipped*. Since then **two** things landed
    inside the Toolkit and neither was added to the card: the **Tuner** (ADR 0115, #180) and
    **Help & FAQs** (ADR 0145, #224). `HomeView.swift:240` still reads *"Your chords & a music
    glossary"*, and `:246`'s accessibility label repeats it.
  - **Why this one matters more than a copy nit.** The tuner is **free forever** (ADR 0144), needs no
    song, no library and no subscription, and is the thing a guitarist reaches for every single time
    they pick the instrument up — it is the most likely daily-habit hook in the app. It is currently
    behind a card that does not mention it. The closed-beta guide lists the Toolkit as *"tuner (guitar
    and bass), saved chords, glossary"* — so the guide and the app disagree, and the guide is the one
    telling the truth.
  - ~~**Fix is one string plus its accessibility twin.**~~ **DONE (2026-08-12, branch
    `pocket-252`).** The card now reads *"Tuner, your chords & a glossary"*, tuner first. Help &
    FAQs stays unlisted — one line only holds so much, and it has a second door in Settings → About.
    `ToolkitUITests` was already matching on `BEGINSWITH "Toolkit,"` rather than the full label, so
    nothing broke; its comment now records the third rewrite. **The deferred hub slices above are
    untouched** — this fixed the description, not the thinness it was describing.

## Notes & journal — DONE (ADR 0038)

Shipped in PR #50: a per-loop **practice journal** (dated entries snapshotting
mastery + command tempo at write time, immutable; typed entry kinds) opened from
a book icon on the loop row, plus **song notes** (free-text `Song.comment`)
editable inline in the song details sheet. Narrowed ADR 0012's three-scope
forecast to loop-only; markers get neither. AI summaries over the journal remain
in the AI phase (below).

## Journal authoring → Practice screen — SHIPPED (ADR 0058)

**SHIPPED.** Journal authoring lives on the Practice run screens (`ExerciseRunView` /
`LoopRunView` — `JournalSheet(owner:)` + `JournalPreviewSection`), the waveform journal
is read-only, and exercises have their own journal (polymorphic `JournalEntry`, owner =
loop XOR exercise, with the honest `commandBpmAtEntry` snapshot). The migration was
device-verified and merged. The original plan is kept below for record.

**Ownership decided (ADR 0058, 2026-07-01):** one polymorphic `JournalEntry`
(owner = loop **XOR** exercise), reusing the existing list/undo/kind/sheet
machinery; exercises get a new honest `commandBpmAtEntry: Int?` snapshot (no
mastery, absolute BPM) rather than overloading the loop's song-fraction `Double`.
Additive schema (new optional `exercise` relationship + `commandBpmAtEntry`) —
device-verify the migration before merge. **Loops-first is an acceptable partial
ship** if the exercise side slips.

**Built (2026-07-02), device-verified & MERGED.** Model layer + full UI:
`JournalOwner`/`JournalWriter` shared write path, `JournalSheet(owner:readOnly:)`
generalised from the loop-only sheet, book button on both run screens, waveform journal
made read-only, old waveform write helpers retired.


Relocate journal **authoring** to the Practice run screens; make the waveform
journal **read-only** (history view only). Rationale: ADR 0046 makes Practice
*the* run surface — the moment right after a run, where you just felt the
difficulty, is the truthful place to write a note; the waveform screen is
edit/create. A "+" / add-note affordance lives in the run screen's top-right
(where the empty nav slot is today).

- **No data migration / no erasing entries.** This is a UI relocation, not a
  schema change — existing `JournalEntry` rows stay. (Corrects the 2026-07-01
  sense-check premise: the journal never captured automator settings — only
  `masteryAtEntry` + `commandTempoAtEntry`, snapshot unchanged.)
- **Snapshot stays** mastery + command tempo at write time, now read off the
  loop from the run screen instead of the waveform model.
- **Extend to exercises (net-new).** Exercises have *no* journal today —
  `JournalEntry` only relates to `Loop`. Add an `Exercise` journal from scratch:
  new model relationship (`JournalEntry.exercise` or a shared owner), authored
  from `ExerciseRunView`, with its own snapshot (command BPM / mastery-equivalent
  at write time). New ADR — decide the ownership shape (one polymorphic entry vs
  two) before building. Loops-first is acceptable if exercises slip.

## Loop experience (sense-check decided 2026-06-24)

Outcome of a UX review of loop properties + the loop-making flow. Numbering
matches the discussion thread.

**#2 + #4 — DONE (ADR 0039).** The loop row now surfaces **mastery** (dots) and
**command tempo** (a percent badge, the achievement) under the name, shown only when
set — last-practiced speed is *not* shown. The three judgment fields (**mastery,
command tempo, focus**) became Optional with an explicit "unset" state, so a default
never masquerades as a rating (the `1.0` command-tempo "100%" lie is gone). Existing
loops migrated to `nil` for free; `MasteryRollup` skips unrated loops; the edit sheet
gained set/clear affordances (dot walk-down, command-tempo Set/Clear, focus menu).

**#3 — DONE (ADR 0040).** Each loop now remembers the speed you last practised it at
(new `Loop.lastPracticedSpeed`, kept separate from `loop.speed` = automator ramp start to
avoid clobbering it). Persisted on leave via a single `activeLoopID` `didSet` choke point
(not per slider tick); arming a loop — tap or transport skip — restores its speed, falling
back to `loop.speed` when never practised. Session still opens clean (full song, 1×),
refining ADR 0029. The user-defined toggle (loop speed always = command tempo *vs* last
playback) stays V2.

**#6 A/B as the creation primitive — DONE (ADR 0041, branch pocket-054).** The
ephemeral A↔B span is now the single creation primitive: tap A/B to set A then B (or
hold-drag), the span loops with no ✓/✗ gate, its labelled A / B handles drag in place,
**Save as loop** persists it. Dragging a saved loop's edge lifts it back into A/B for a
range edit (**Save changes** writes back), dissolving the three-hop range edit. **Fine
mode and the capture/confirm system were retired** — the transport left column is now
A/B · Marker. Built in 5 slices (pure `ABSpan` state machine → play-along set → handle
adjust → range-edit lift → Fine retirement + hold-drag wiring).

**V2 / planner-era:**

- **#4 test-data seeding** to exercise the planner before real fill-rate exists.
  Validates planner *logic*, not fill-rate — only real usage shows whether users
  actually fill the fields.

**Parked — deliberate, leave as-is:**

- **#5 Multi-select loops:** parked until the friction is real. Useful for bulk
  delete / cleanup and batch re-tag / type / focus, but it's a *scale* feature —
  it only pays off with many loops, or once the planner makes bulk-focus a real
  workflow. At a handful of loops, one-at-a-time editing doesn't hurt, so building
  the selection-mode UI now is speculative. *Inheritance and duplicate were
  considered and rejected* — multi-select is the only bulk move we'd want.
  **Revisit when** one-at-a-time editing starts to hurt, or when the planner lands.
- **#1 Marker→loop bridge:** not needed as an explicit action. Markers already
  snap loop edges during creation (ADR 0021), and a marker is approximate, so an
  "exact marker→loop" would mislead. The passive snap is the right amount.
- **#7 Resume-to-last-loop:** leave as-is (ADR 0029 wipes the active loop on
  exit); revisit via A/B test. Could ride on the `lastPracticed` field cheaply if
  reconsidered.
- **#8 "Loop 1/2/3" naming:** deferred naming (ADR 0019) stays — if a loop's
  unclear you play it to remember, and the glanceable row (#2) lowers the cost
  further.

**Found during the v1 screenshot shoot (2026-07-22) — two loop-practice-library gaps:**

- **Loops practice library shows empty despite songs having loops.** Songs in the
  library carry saved loops (visible in each song's loop trainer), but the centralised
  loops practice library lists none of them — the aggregation isn't surfacing
  song-owned loops. *Verify it's not a seed artefact first:* the shoot's loops were
  inserted programmatically by `ScreenshotSeed`; confirm the gap also reproduces with a
  loop saved by hand via **Save as loop** before treating it as a pure query bug.
- ~~**From the loops practice library, ramp is the only practice mode — ear training
  doesn't surface.**~~ **DONE (pocket-170, 2026-07-23).** `LoopLibraryView` rows now carry a
  per-row **Ear** button beside the ramp tap: tapping the row opens the command-ramp `LoopRunView`
  (unchanged), the Ear button pushes `EarTrainingView` (ADR 0104). Two sibling buttons + programmatic
  `navigationDestination(item:)` so the List routes each tap to its own mode.

## Practice run-setup — persist loop ramp shape — DONE (2026-07-01, ADR 0057 follow-up)

Shipped on `pocket-083`: four dedicated `Loop` fields (`rampWarmupSteps` /
`rampReachSteps` / `rampBackoffSteps` / `rampRepsPerStep`, declaration defaults,
additive migration), decoupled from the ADR-0013 automator. `LoopSetupState` now
tracks all six persisted fields (ramp edits arm Save Changes), `seedIfNeeded`
restores them, shared `persist()` writes them. Original spec below, for record.

Follow-up recorded in **ADR 0057**. The loop run-setup screen exposes four
ramp-shape controls — warm-up intermediate steps, reach steps, back-off steps,
reps per step — that **don't persist**: only `speed` (working) and `commandTempo`
(command) round-trip today, so **Save Changes** never appears for the four, and
they reseed to defaults each visit. Exercises already persist the full shape
(`rampStepBPM` / `rampIntervalCount` / `rampReachSteps` / `rampBackoffSteps`).

**Plan — add four *dedicated* `Loop` fields, decoupled from the legacy automator.**
Do **not** reuse the ADR-0013 automator fields (`automatorStepCount`,
`automatorLoopsPerStep`): they're the waveform-screen ramp with different
semantics ("steps to target" vs "intermediate stops between working and command"),
and coupling the two ramp systems to save four fields is a bug magnet. Add
`rampWarmupSteps` / `rampReachSteps` / `rampBackoffSteps` / `rampRepsPerStep` with
**declaration defaults** (CoreData 134110 rule → additive lightweight migration,
no store wipe). Then: `LoopSetupState` gains the four (so `isDirty` fires for
them), `seedIfNeeded` reads them off the loop, and the shared `persist()` writes
them back. Tests: persist round-trips all four; `isDirty` triggers per field.
**Gate:** it's a live schema change — must be device-verified against a store that
predates the fields (the SwiftData migration-crash lesson), not just in-memory
tests. Scheduled **after** the remaining Cluster 4 items land.

## Loop & marker creation

- **A/B ephemeral span ("not saved").** A transient A↔B selection the musician
  sets on the fly to rehearse **several consecutive saved loops together as
  one**, without persisting a new loop. Distinct from saved region loops
  (ADR 0006); think scratch/rehearsal span. Net-new. *Note:* the A/B span is now
  also the basis for **#6 (A/B as creation primitive)** above — build the span
  once, serve both the rehearsal and the save-as-loop use.
- ~~**Loops accessible outside their song?**~~ **RESOLVED (2026-07-17).** A `Loop`
  still belongs to one `Song`, but cross-song *access* is now delivered in practice:
  **routine** loop blocks reference loops from any song, and the **planner** (V2,
  built) session-builds by pulling loops across songs. The need surfaced and was met
  through loop practice/routines — no separate cross-song loop surface is required.
  Cross-song *filter-by-tag* stays deferred (ADR 0034) as a distinct, lower-priority
  concern.

## Onboarding — "the art of creating loops" + musician voice

A coherent vision, captured for V1's creation experience.

> **The guided flow is now decided — see `docs/decisions/0149-guidance-arrives-with-the-song.md`
> (Proposed, targeted at v1.2).** 0149 keeps the three steps below unchanged and closes the
> "implementation approach TBD" question: it fires on the **first successful import** rather than at
> first launch (the library starts empty since ADR 0148 §7, so there is nothing to guide before
> then), presents as a four-item checklist with the import honestly pre-checked, is offered rather
> than started for experienced players, and is dismissible permanently. **Marker auto-naming is its
> one prerequisite and does not exist yet.** The remaining bullets in this section are still open.

- **Guided creation flow, onboarding-only and skippable — mechanism now in ADR 0149.** An
  opinionated, 3-step path layered over the free-form practice screen, shown during
  onboarding; the user can skip it:
  1. **Listen whole** — original tempo, no speed changes. Think about parts you
     liked / want to recreate. Add a **first journal entry** (goals, aims).
  2. **Mark sections** — replay (author suggests ~0.8–0.9× tempo, musician's
     discretion) and drop **markers** on sections of interest. Markers set
     automatically with a standardised name (see marker auto-naming above),
     renameable anytime.
  3. **Create loops** — with the song signposted by markers, build loops from
     those positions (author suggests 50% tempo, playback starting at 50%,
     zoomed in to a set level).
- **Artist name generator + naming copy (parked 2026-07-30 — was the device pass's Slice 9).** New
  copy for the naming step: *"Every artist earns their name. / You've put in the work. Sign your
  stage name — or spin one up."* Expand `ArtistNameGenerator` and curate it from the ADR 0113 profile
  signals (genre, sound, goals) as generation variables, so a spun name reads like it came from the
  musician's own scene rather than a generic word bag. Small and self-contained: copy plus generator
  logic, no model change, no dependency on the rest of the device-testing plan. Sits naturally with
  the **musician voice** principle below — the naming moment is one of the rituals that bullet
  describes.
- **Musician voice / ritual (cross-cutting design principle).** Address users
  as *musicians* throughout; use language that helps them internalise the
  identity. Frame **completing the first loop** as a small ritual — the moment
  you "become" a musician — felt via tutorial guides and docs/copy. When acted
  on, this belongs in `docs/design-brief.md` as a voice/tone principle and
  should then govern copy app-wide.
- **Rotary haptic zoom mode (net-new interaction).** A zoom mode where finger
  rotation acts like a physical dial/knob — direction-sensed, reflected in
  haptics (rotate one way to zoom in, the other to zoom out). Alternative/
  complement to pinch-to-zoom (ADR 0010). Self-contained; could ship
  independently of the guided flow.
- **Method provenance guardrail:** this flow encodes a practice author's method
  ("the author recommends…"). Per the content strategy, encode the **method**,
  never ship his words — all copy must be ours.
- **User-guide note — mastery vs command tempo are different axes.** When we
  write user guides/help copy, make explicit that **command tempo measures
  speed** (the fastest fraction you own a loop at) while **mastery measures
  cleanliness** (how well you own it). They're deliberately separate fields
  because *for a lot of material the bottleneck isn't speed* — tone, feel,
  expression, a single hard change can be unmastered at full tempo, and a slow
  passage can be perfectly owned. Considered collapsing mastery into a
  derivative of command tempo (2026-06-25) and rejected it for this reason.

## Analytics — SUPERSEDED by ADR 0120 (kept for the reasoning)

> **2026-10-02 — back to this.** ADR 0239 removed Aptabase and every event. The app is Apple-only
> again, which is the 2026-07-16 decision below: usage comes from App Store Connect's App Analytics,
> crashes from Xcode Organizer. The 0120 reasoning in the next paragraph is why it was left once.

> **Resolved 2026-07-29.** The "designated later path" below was taken: Aptabase, opt-in, EU region.
> The "v1 ships no SDK" position was overtaken by the decision to instrument *before* distribution —
> launch week is the only cohort that can show whether a cold install reaches a first practice, and
> it is unrepeatable. See `docs/decisions/0120-anonymous-product-analytics-opt-in.md`.

## Analytics — decision made 2026-07-16 (v1 = Apple-only)

**v1 ships with no in-app analytics SDK, deliberately.** Rely on the free,
Apple-side surfaces that cost zero code and zero privacy: App Store Connect →
**App Analytics** (impressions, downloads, active devices, sessions, retention,
deletions) and Xcode Organizer → **Crashes**. These aggregate from OS-level
opt-in users, so they don't touch the privacy manifest or the "collects nothing"
policy/questionnaire posture we submit at launch.

**Designated later path (when usage funnels are actually wanted):** a
privacy-first Swift SDK — **TelemetryDeck** or **Aptabase** (anonymized,
non-personal events, no third-party ad trackers). Not Firebase/Amplitude/Mixpanel
— those contradict the app's ethos. Adopting one is a clean additive 1.1 change:
add the SDK, flip App Privacy to "Data Collected → not linked to identity",
update the privacy section (the "if a future version processes data differently,
opt-in and disclosed" clause is already pre-written), aligned with ADR 0092.

## AI phase (late — gated on backend + pricing)

*Direction: `docs/directions-2026-09.md` §1 — the Oracle as a layer, and the cadence answer.*

Parked until the foundations above are solid (see Release sequencing). Captured
so the intent isn't lost:

- **AI note summaries** over the song/loop timestamped logs — user-editable
  stays; the AI proposes a summary on top.
- **AI-suggested automator settings** derived from a loop's notes/journal (the
  speed-trainer ramp). Loop notes reachable from the automator make this the
  natural surface.
- **Cadence & monetization question (open):** how often should an AI summary
  refresh? Candidate: ~24h (or weekly) on a free tier, daily/hourly behind
  pay — find the sustainable balance without burning backend cost. Decide
  alongside the backend build (ADR 0002).

## ~~Monetization — first paid lever~~ — **MOOT under ADR 0237** (parked 2026-07-17, closed 2026-10-01)

Decided on 2026-09-24 and recorded in ADR 0237: Red Moon is free, and if anything is ever charged for
it is the Oracle alone, strictly additive. Kept for the reasoning.

Deferred deliberately: settle the full feature set first, *then* design monetization
(user's call, 2026-07-17). Captured so the reasoning isn't lost.

- **Recording (ADR 0069) as a candidate first paid tier — before the AI layer.**
  Rationale: recordings are local (zero marginal cost, high perceived value), so
  they're pure margin if they convert; and shipping a paid feature *before* AI lets
  us build + validate the paywall plumbing (StoreKit 2, entitlements, restore,
  pricing, trust UX — the ADR 0092 "foundations bar") on a simple, no-eval-risk
  feature instead of betting the first paid tier on AI.
- **Caution — don't gate *all* recording.** It's the audio twin of the free-core
  journal and a strong retention hook. Preferred shape: **basic recording free**
  (the hook), **premium = the richer layer** (unlimited/long takes, take
  organization, and later **AI review of takes** — which folds recording into the
  AI story rather than competing with it).
- **Needs its own ADR when picked up** — it closes off "recording is free core" and
  sets monetization architecture; reconcile with **ADR 0092** (AI as *the* paid
  lever) and the V1 free-core scope. Gating is a wrapper added later, so it does
  **not** block finishing the recording feature (slices).

## Haptics — configurable section (parked, build at finishing-touches)

Decided 2026-07-01. Two motion-tracking haptics are worth adding, but only as an
opt-in that stays out of the way by default. **Build these when putting the
finishing touches on the app**, not now — an empty Settings section with dead
toggles is exactly the scaffolding the launch-readiness gate warns against, so
the Settings UI and the mechanism ship together.

**Settings — dedicated "Haptics" section.** Today there's a single `Haptics`
toggle in the *Feel* section of `SettingsView`, governing gesture-confirmation
taps (`AppSettings.hapticsEnabled`, default **on**) — leave that as the master
switch. Promote it into its own **Haptics section** that gains the two toggles
below, each a new `AppSettings.Key` following the existing `resolvedBool`
default-resolution idiom. Both **default off** (opt-in), and both are gated by
the master `hapticsEnabled` switch.

1. **Playback-tracking haptic** — pulses on **bar-line (downbeat) crossings** as
   the song plays. Follows the real playhead, so it scales automatically with
   playback speed (slowing to 50% doubles the interval — a feature). **Gate it
   exactly like the gridlines toggle (ADR 0051): needs tempo + the "1" set** — a
   bar is meaningless without a downbeat anchor. Single medium-impact per bar for
   V1; no strength gradations. Silent during count-in (position-while-playing
   only) unless device testing says otherwise. *Not* a granularity picker
   (bars/beats/off) — bars-only is the opinionated default.
   - **Open sub-decision, revisit at build time:** a distinct heavier tap on the
     **loop wrap** ("I've heard this N times" by feel). Real value for looped
     practice; ship bars-only first and add as a fast follow if it feels missing.
2. **Scrubbing/drag haptic** — detents felt while **dragging the playhead** as it
   crosses bars/beats/markers (the tactile "notch" of scrubbing past a
   structural point). Distinct from the playback pulse; this one fires only
   during an active scrub gesture. Snap points already exist
   (`WaveformPracticeModel+Snap`), so reuse that geometry.

`Haptics.swift` (`Pocket/Features/Waveform/`) is the existing helper both would
route through.

## UI / polish

- **Run screens leave a large empty band on a 6.9" display (logged 2026-08-07, spotted during the
  App Store re-shoot).** On iPhone 17 Pro Max, `ExerciseRunView` (both idle and running), the chord
  run and the routine block list all top-align their content and leave roughly a fifth to a third of
  the screen empty above the bottom bar — most visible on the running scale drill, where the gap
  between the ramp staircase and Pause is about a third of the frame. Three separate screens show it,
  so it is a layout pattern rather than one screen's bug: the vertical rhythm was presumably tuned on
  a shorter phone and nothing claims the extra height. It is not a defect — nothing is cut off or
  unreachable — but it reads as unfinished in a screenshot, and a taller device should feel like it
  is being used. Worth a pass when the iPad layout work (below) is picked up, since it is the same
  question asked about a different axis.
- **Metronome screen shows two identical "▶ Start" buttons (logged 2026-08-07, spotted during the
  App Store re-shoot).** With the automator switched on, the screen presents a purple **▶ Start**
  inside the automator card *and* a second **▶ Start** pinned at the bottom — same label, same icon,
  same apparent weight. In use the difference is presumably "start the ramp" vs "start the plain
  click", but nothing on screen says so, and in a static frame it reads as a duplicated control. It
  was noticeable enough to stop the screenshot session, which is a decent signal. Options: label them
  for what they each do, hide the bottom bar while the automator card is expanded, or collapse to one
  button that respects the automator mode. Decide what the two actually do first — if they do the
  *same* thing, that is the real finding. The shipped screenshot keeps both (an honest frame beats a
  scrolled-to-hide one).
  - **Answered 2026-08-12: they do different things, and the app already knows it.** The bottom bar
    is `engine.toggle()` — the plain click, labelled Start/Pause/Resume (`MetronomeView.swift:206`).
    The card is `startAutomatorRun()` — the ramp climb (`MetronomeAutomatorPanel.swift:70`). So this
    is not a duplicated control; it is **one control with a label that under-describes it**.
  - ~~**The fix is one string.**~~ **DONE (2026-08-12, branch `pocket-252`).** That button's
    `accessibilityLabel` *already* read "Start ramp" / "Stop ramp" (`:84`) — the visible `Label` was
    the only place the distinction was dropped, so a VoiceOver user never had this problem and a
    sighted user always did. The visible label now says what the accessibility label always said. No
    layout change, nothing hidden, no behaviour touched — which retired the "hide the bottom bar" and
    "collapse to one button" options above without having to choose between them.
- **Metronome sound picker — UI polish (logged 2026-07-24, ADR 0114).** The four-voice picker shipped
  functional (row + inline ▶ audition + selected check, `MetronomeSoundSection`) and the *sounds* are
  approved, but the presentation feels plain — a flat list of Form rows. Ideas when picked up: a richer
  selection affordance (cards / a segmented feel), a small waveform or motion cue while a voice
  auditions, tighter play-button styling, maybe a per-voice glyph. Content and behaviour are settled;
  this is purely a visual pass.
- **iPad layout pass (logged 2026-07-20; IN PROGRESS 2026-07-22, ADR 0105, pocket-167).** Pocket is
  phone-first (iOS 17+, portrait-primary); it *runs* on iPad but the UI doesn't use the extra width —
  a first-pass adaptation, not a feature. **Approach (ADR 0105): write the adaptivity now but keep
  `TARGETED_DEVICE_FAMILY: "1"` for v1** — layouts land dormant (no submission risk), and the eventual
  universal flip becomes a one-line flag change + iPad screenshots. Verification is preview-driven
  (forced `.regular` size class) while the flag stays `1`.
  - **DONE so far:** shared `readableWidth()` cap primitive (`PocketLayout`, verified via
    `AdaptiveLayoutTests`) applied to **Home** and **Library**.
  - **DEFERRED to the universal-flip PR** (only observable on a real iPad, so unverifiable now):
    **(a) sheet iPad sizing** — the OS already form-sheet-caps sheets on iPad; the real win is
    `presentationSizing(.page)` (iOS 18+) for content-heavy sheets so they aren't crammed; and
    **(b) a root master-detail / sidebar `NavigationSplitView`** (its own ADR — `LibraryView` is a
    pushed destination, so the split belongs at the app root, not inside Library).
  Concrete offenders to tackle when this is picked up:
  - **Sheets read sparse.** The many `.medium`/`.large` detent sheets (movable/custom chord,
    song details, loop edit, settings) stretch a single narrow column across the iPad. Consider
    width-capped content, `.form`/two-column grouping, or `.presentationSizing` on iPad.
  - **Single-column layouts leave the width empty.** Home, Library, and the Toolkit hub stack
    vertically; a `NavigationSplitView` (sidebar + detail) or an adaptive grid would earn the space.
  - **The practice/waveform screen** already has a landscape path (ADR 0042) — check how it holds
    up at iPad width and whether the side rail proportions still read.
  - **Regular vs. compact size classes** aren't branched on anywhere; that's the lever (not a
    device check). Prerequisite discipline is already in place: every view draws from semantic
    tokens (brief §3) and layouts are geometry-driven, so this is layout tuning, not a rework.
  Not scheduled; captured so the phone-first assumption is a deliberate, revisitable choice. Own
  design pass (likely its own ADR if it changes navigation structure, e.g. adopting split view).

- **Swappable themes (design-system extension, roadmap).** `DesignTokens.swift`
  was built for this from day one — every colour is a semantic role, and the file
  calls out the seam explicitly ("each role becomes a `Theme` property; the current
  values become the 'teal' theme"). Light/dark already ship (ADR 0062/0063); a
  user-selectable **`Theme`** (beyond appearance) is the natural next step. Shape
  when built: a `Theme` protocol/struct whose properties are the current
  `PocketColor` roles, `PocketColor` reading from the active theme, and a Settings
  picker persisted like `AppearancePreference`. Prerequisite already enforced: every
  view (and every ADR-0065 exercise template, rule **T10**) must draw from semantic
  tokens, never literal hex, so themes reskin the whole app — templates included —
  for free. The template-gallery preview demonstrates the payoff (Red Moon / Light /
  Blood Moon, one control reskins all five templates live). Candidate themes to
  explore: the shipped Red Moon dark/light, and a **Blood Moon** register built on
  the brand vermilion `#C73818` (branding note above). Not scheduled; captured so the
  token discipline that keeps the door open is treated as load-bearing, not optional.

- **Fine-tune the song details sheet.** `SongDetailsSheet` (opened by holding the
  song title on the practice screen) currently stands up the read-first overview on
  a plain SwiftUI `Form`. It works, but the presentation is a first pass. Candidate
  refinements:
  - Richer header treatment (artwork? larger title, tighter artist/album/year line).
  - A more bespoke descriptive layout than a stock grouped `Form` — spacing,
    grouping, and typography tuned to the app's design tokens (brief §3).
  - ~~Decide the relationship with the scroll-area `SongInfoPanel`~~ — RESOLVED
    (ADR 0042): `SongInfoPanel` was removed; `SongDetailsSheet` is now the single
    home for the song's key / mastery / collections.
  - Consider inline editing vs. the current Edit → `SongEditSheet` hop.
  - Surface tempo precision / downbeat state if useful (currently shows rounded BPM).

- **Numeric font — explore alternatives to system monospace (parked 2026-07-16).**
  Today Futura carries all prose/UI while numerals (tempo `1.00×`, BPM, timecodes,
  loop bubble) use system monospace (`Font.pocketMono` = SF Mono) — chosen for
  tabular alignment, since Futura ships no monospaced face (`DesignTokens.swift`
  §Typography, ADR 0061). Question raised: could numerals better fit the Futura
  aesthetic? Framing for whoever picks this up:
  - **Reframe:** alignment needs *tabular figures*, not a monospaced font.
    SwiftUI `.monospacedDigit()` turns on tabular digits for any face that ships
    them (letters stay proportional). So monospace is a *stylistic*, not
    *functional*, requirement — one-family alignment is achievable.
  - **Three strategies:** (1) *Unify* — Futura-flavored digits that still align:
    **Jost** (free OFL Futura revival, has tabular figures), or Futura +
    `.monospacedDigit()` (only works if the cut ships tabular metrics — test, may
    be a no-op). (2) *Deliberate companion* — **DIN Alternate** (on iOS, canonical
    Futura pairing, instrument-readout connotation suits BPM/tempo) or **Avenir
    Next** (on iOS, Futura descendant, strong tabular set). (3) *Keep the contrast
    but make it designed* — the display-face-for-voice / mono-for-data register
    split is a legitimate pattern (reads as studio gear, on-brand); if kept, upgrade
    the default SF Mono to an intentional geometric mono like **Space Mono** (free
    OFL).
  - **Cheap to settle:** DIN Alternate and Avenir Next are both on-device (no
    bundling). Prototype = a font toggle on the rate/timecode/BPM readouts, run on
    device, compare the four against real Futura headings. See the four options
    before arguing.

## Transport bar — deferred pieces of V1 feedback #1 (parked 2026-07-04)

Branch `pocket-093` enlarged the Loop/Marker controls into big circular buttons flanking the
transport while **idle** — **Marker far-left, Loop far-right** — and, on device review, **reverts to
the original compact bar once a loop is active** (small stacked Loop/Marker column + ✕ strip), since
the running loop already reads on the existing Loops panel below. So the mock's "dedicated
active-loop Loops panel" is **resolved by reuse** — no new panel needed. One follow-up remains:

- ~~**Home-settings toggle to swap Loop/Marker sides.**~~ **SHIPPED.** Settings has a
  **"Loop control on left"** toggle (`AppSettings.transportLoopOnLeft`, default off = Marker-left /
  Loop-right) which `WaveformTransportBar` reads to swap the two idle flanking controls. Applies to
  the idle buttons only — while a loop is active the compact column + colour strip keep their sides.

## Routines — the container that isn't yet a system (logged 2026-08-16)

Came out of the positioning work (`docs/positioning.md`). Once the market was actually
checked, the evidence was hard to miss: **routines have less surface than looping does.**
A routine is a container you fill and press play on; it is not yet a thing that
accumulates. If the intersection position holds — a session conductor over a real audio
engine — this is the half that needs to catch up.

Ordered by value, highest first.

1. **A routine accumulates no meaning — SHIPPED as ADR 0173** (2026-08-19, branch
   `pocket-277-a-routine-that-remembers`). The routine detail screen now carries one section
   holding estimated length, last practised and how many times, read off the log through the
   pure `PracticeLog.routineHistory`. No schema change, as predicted.

   **The one thing the note below got wrong, and it would have shipped a wrong number:** the log
   holds *one row per completed block*, so counting rows reports a six-block routine run once on a
   Tuesday as "practised 6 times". The count groups through `PracticeLog.sittings` instead. A
   second correction found on the way: `Routine.lastPracticed` already exists but is stamped on
   `.onAppear` — it records the player *opening* the player screen, while the log records runs that
   *finish*, so both facts are taken from the log and the stored field is left to Home's rail.

   `PracticeHistorySeed` also had to grow a routine history, or the new section would have been
   photographed empty in every manual figure of that screen. Original note preserved below.

   **A routine accumulates no meaning. (Highest-value gap.)** `PracticeRun.routineUID`
   is written on every run (`Pocket/Core/Stats/PracticeLogWriter.swift:35,46`, from all
   six run surfaces) and **never read back anywhere**. No run count, no last-run
   summary, no "you've run this eleven times". The one object that should have a history
   is the only one without one. AxeLog ships exactly this. The data is already on disk;
   this is a read, not a schema change — which is what makes it the cheapest big win on
   the list. ⚠ Whatever is shown must be **facts, not verdicts** (design-brief §3.5 no-shame):
   a count and a date, never "on track" or a consistency score, and never a streak.
2. **A routine cannot explain itself — SHIPPED as ADR 0177** (2026-08-22, branch
   `pocket-280-a-routine-that-explains-itself`). `Routine.notes` plus a **Description**
   section on the detail screen, above **Where you learned it** and behind the same Edit
   gate. Additive `String` with a declaration default, as predicted; the starter routine
   ships with one.

   **Two things the note below did not anticipate**, both decided in the build: the
   description is *not* gated on `existsInStore` the way ADR 0167's links are — a `String`
   on the routine itself cannot persist anything the routine's own Save does not, while a
   `ReferenceLink` is a separate `@Model` and can — and `RoutineDetailView` was already at
   the 400-line cap, so the **name** section moved out alongside the new one into
   `RoutineDetailView+Prose.swift`. Original note preserved below.

   **A routine cannot explain itself.** No description or notes field at all
   (`Pocket/Core/Models/Routine.swift` — uid, name, dateAdded, lastPracticed,
   isFavorite, presetSlug, items, and nothing else), unlike `Exercise.notes` and
   `Song.comment`. ADR 0167 covers the *pointer* half (a link out to where the routine
   came from) but not the *prose* half. Additive optional `String`, so the schema freeze
   permits it. **Sharpened 2026-08-17**: the pointer half is now built, so a routine's only
   words about itself are its name and a list of link titles. That is the gap in its clearest
   form — a routine can say *where* it came from and still not say *what it is for*.
3. **A routine cannot be found — SHIPPED as ADR 0178** (2026-08-22, branch
   `pocket-281-a-routine-you-can-find`). Search over name + description, four sort keys
   (Recently Added · Name · Last Practised · Length) through the existing `LibrarySortKey` /
   `LibrarySortPickers` machinery. Two things worth keeping: a **times practised** key was
   considered and rejected (ranking the library by it is a league table of the player's own
   habits — ADR 0070), and a never-practised routine sorts **last** ascending rather than as
   `.distantPast`, which would assert something about practice that never happened. Searching
   the **blocks** stays open — it means walking every block on every keystroke and matching text
   that is nowhere on the row it returns. Original note preserved below.

   **A routine cannot be found.** No search, no sort — fixed newest-first, and the
   toolbar comment says so in as many words (`Pocket/Features/Practice/RoutineLibraryView.swift:93-94`).
   ~~Compounding it: **Estimated length is hidden once the routine is saved**
   (`RoutineDetailView+Length.swift`, `lengthSection` gates on `!existsInStore`), so a
   stored routine never tells you how long it is — the single most useful thing to sort
   or choose by.~~ **The length half is fixed** (ADR 0173): a saved routine states its
   estimated length in the same section as its history. The search-and-sort half stays open,
   now with a length worth sorting by — and, since ADR 0177, with a **description** that
   whatever search lands should match alongside the name.
4. ~~**A routine cannot be given away**~~ — **BOTH halves SHIPPED (ADR 0188 S1 + S2).** The
   *sending* half first:
   (2026-09-03, branch `pocket-293-import-both-doors`). A saved routine now has a share
   control in its detail toolbar and travels as a `.redmoonpractice` file: the routine,
   its blocks, and every exercise they name carried **inline**, since a block points at
   its unit by live relationship and a file that only named uids would resolve to nothing
   on another device. What is *not* in it is the point — the sender's practice
   (`lastPracticed`, the pin, the preset slug) and the sender's measurements (mastery,
   command tempo, linked songs) both stay behind, and no take ever crosses. Loop and song
   blocks arrive as **named orphans** rather than being silently dropped, so the routine
   that lands is never quietly shorter than the one that was sent.

   **The receiving half SHIPPED too, as ADR 0188 S2** (2026-09-03, branch
   `pocket-294-receive-a-routine`), which closes this item: a shared routine now opens by
   tapping the file anywhere in the system (`CFBundleDocumentTypes` is declared and the app
   has its first `.onOpenURL`) or from *Routines ▸ options ▸ Receive a routine…*. The
   player sees what is in the file before anything is written, every received row mints a
   new uid, and nothing in the library is changed or replaced. `schemaVersion` finally has
   a reader (`SchemaVersionGate`).

   **Still open elsewhere: the archive restore** (ADR 0188 S3) — see *An importer to close
   the export loop*. **References still do not cross**: half of them are attachments whose
   bytes stay on the sender's device, and carrying only the URL-backed half is a call ADR
   0188's D4 table does not make. Original note follows.

   **A routine cannot be given away.** No export, no import, no share; `Routine` is not
   `Codable`. ADR 0064 named the *exercise* as the shareable unit, but **the routine is
   what a teacher hands over** — and under the multiplier thesis, a teacher handing over
   a session is the purest form of the product working. Thesis-critical if the
   positioning holds.

   **Cheaper than when this was logged (2026-08-31).** ADR 0181 (*a copy you can keep*,
   merged `232e461`) has since shipped the encode-and-hand-over habit this item lacked a
   precedent for — the export path, the `schemaVersion` seam, and 0181's *"stored
   properties only, never computed ones"* rule, which names `RoutineItem.canRecordTake`
   and `RoutineItem.isOrphaned` outright: *"exporting one freezes a rule that is meant to
   be re-derived."* `Routine` is still not `Codable`, so the
   work is unchanged in kind, but the cost estimate is not. Its **receiving end** is now
   written up as *receive someone else's* under *Practice support — five ideas with no
   home yet* (item 2) — one unit, additive, never destructive.
5. **A hand-added block's kind is invisible and cannot be corrected.** *Corrected
   2026-09-27: this item used to say hand-authoring could not reach the model at all, and
   that was false.* Three of the four kinds are hand-reachable. The picker's
   `RoutineUnitPick.block(order:)` makes an exercise or a loop `.focused`, an ear-training
   loop `.warmup` and an improvise loop or a song `.play` (the factories in
   `Pocket/Core/Models/Routine.swift`); rests are placed separately. The evidence it cited,
   the doc comment on `RoutineItemRow`, predated ADRs 0104 and 0135 and said every unit
   block was focused; the comment is corrected too. The real gap is narrower: the kind is
   a **silent consequence of the pick**. The row draws only a rest as one, nothing lets a
   player change it, and `RoutineItemKind.unitKinds` — the list a picker would offer — has
   no call site. The likely direction is to make the kind visible and editable, keeping the
   pick's default. That needs an ADR. ⚠ `RoutineDetailView.swift` is at 378 of 400 lines,
   so new affordances go in a `RoutineDetailView+…` extension.

   Original note: *"Hand-authoring cannot reach the model. Every hand-added block is
   `.focused` (`RoutineItemRow.swift:6-9` states the reasoning); `warmup` and `play` are
   generator-only. The model carries three kinds and the editor can author one."*
6. **One seeded routine, exercise-only.** Deliberate — "the demo, shown whole", and the
   right call under progressive disclosure — but thin if routines become the headline.
   (The tension this item used to note with ADR 0144's empty free-taste seam is gone: Red Moon
   is free, ADR 0237, so every routine is.)
7. **One rest has three lengths, in two units.** *Corrected 2026-09-27: this item used to
   say the model was more expressive than the editor. It isn't. A stored rest has no length
   at all.* Traced end to end:
   - **Planning** sizes each rest at `RoutineBudget.defaultRestMinutes`, 3 **minutes**:
     `SessionBuilder` threads one between blocks and `CollectionSessionBuilder` charges it
     against the budget up front, both as `SessionBlock.rest(minutes:)`. `minRestMinutes`
     and `maxRestMinutes` (2 and 5) have no consumer anywhere.
   - **Saving** drops the minutes. `PracticePlanner.item(for:…)` turns a planned rest into
     `RoutineItem.rest(order:)`, and `RoutineItem` has no duration field.
   - **The saved routine's estimate** counts a rest as zero
     (`PracticePlanner.estimatedMinutes(forRoutine:)`).
   - **The player** rests `AppSettings.routineRestSeconds`, in **seconds**: `5...60`, default
     20, one global setting (`RoutineSessionPlayer`).

   So a generated Focused or Full session is planned as if each rest took 3 minutes, and
   plays each as 20 seconds. Any ADR here resolves the unit contradiction first: decide what a rest
   *is* before giving it a per-rest field.

   Original note: *"Rest length is one global setting, though `RoutineBudget` already models
   per-rest min/default/max minutes for planning. The model is more expressive than the
   editor."*
8. **No routine UI tests — MOSTLY CLOSED by ADR 0178** (2026-08-22).
   `RoutineLibraryUITests` covers the library's search and the detail screen's
   *Cancel discards, Save keeps* contract on the description, and was proven non-vacuous by
   neutralising `routineMatches`.

   **Still open: anything behind the toolbar `Menu`** — the sort pickers and *Generate a quick
   session*. A toolbar `Menu`'s items do not resolve through `app.buttons[…]` on CI's
   macOS-15 / Xcode 16 toolchain (see `shoot-harness-green-run-traps`), so such a test passes
   locally and fails every CI run. ADR 0127's *authoring* gestures — the hold-to-place rest
   insert, drag reorder — are also still device-only. Original note preserved below.

   **No routine UI tests.** `PocketUITests` has no routine file; ADR 0127's authoring
   gestures are device-verified only. Every other library screen has coverage.

### Progressive disclosure — name it before building it

`hasEarnedAName` (`Pocket/Features/Home/HomeView+ProfileMoment.swift:50-52`) is the
**only** behaviour-gated reveal in the app, and nothing generalises it. Deliberately not
an ADR yet — an ADR for "we should drip-feed" with no mechanism is over-engineering.

Two constraints any design must satisfy, both from `docs/positioning.md` §4:

- **Reveal by relevance and behaviour, never by attainment or permission.** Never lock;
  just don't lead with it. A level system fails this test.
- ~~**It must fit inside the one-month trial** (ADR 0144), or the drip hides the feature
  that would have converted the player.~~ Moot under ADR 0237: there is no trial.

Likeliest first mechanism: generalise `hasEarnedAName` into a small derived "what has
this player met?" read over existing data — exercises practised, loops captured, runs
logged. **No new schema.** Write the ADR when there is a concrete proposal, not before.
