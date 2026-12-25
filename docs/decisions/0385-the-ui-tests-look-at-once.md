# ADR 0385 — The UI tests look at once

- **Status:** Proposed 2026-12-21, on Tomisin's *"fix the waits"*, after calling CI's full run *"a ci I
  already think is too long"*. Built on `pocket-565-ui-waits-look-at-once`.
- **Date:** 2026-12-21
- **Builds on:** ADR 0146 — animations are off in UI tests, one launch wait stands in front of every test,
  and every retry is reported. This leans on all three, and changes none of them.
- **Relates to:** ADR 0191 (where CI's minutes go), ADR 0294 and ADR 0377 (how often the whole suite runs)
- **Schema:** none.

## Context

The UI suite runs once per merge, on CI. It was 51 tests and 22 minutes in October (ADR 0255), 64 and 39 in
November (ADR 0294), and 148 and 94 on 2026-12-21, in a job of about 1 h 45.

Over a third of that is a pause nobody asked for. `waitForExistence(timeout:)`, the wait in nearly every test,
**doesn't look until a second has passed**, even when the thing is already on screen. From the raw log of CI's
full run of 2026-12-21 (run 50701187551, 148 tests):

| | |
|---|---|
| Waits for something to appear | 2,026 |
| Met on the first look | 1,965 (97%) |
| Time spent before that first look | 34.7 min of 93.8 |
| What a look itself takes, median | 0.08 s |

There is rarely anything left to wait for by then. Animations are off in UI tests (ADR 0146 §3), and XCTest's
own `tap()` doesn't return until the app has gone idle. So the next screen is usually up before the test asks.

## Decision

**D1. The UI tests have their own `waitForExistence(timeout:)`, and it looks at once.** It lives in
`PocketUITests/WaitForExistence.swift`, with the same name and signature as XCTest's. Swift chooses a method
declared in the module over an imported one that matches it, so the 779 calls already written use it as they
are, and so does any test written later.

It looks four times in the first 0.6 s, then **hands over to XCTest's own wait** for the rest of the timeout.
So a long wait keeps XCTest's pace, and one that runs out behaves as it always has. That matters because the
element tree a flake gets diagnosed from is saved by XCTest's wait when it runs out, not by the failure.

**D2. A test watches that it is really the one in use.** `PocketLaunchUITests.testAppLaunches`, which runs on
every pull request, fails if no wait went through it. Without that, a compiler that went back to choosing
XCTest's would leave every test passing and the suite over 20 minutes longer.

**D3. A launch keeps one second's rest.** A freshly launched Home can take a tap and do nothing, which is why
`tap(_:until:in:)` exists. The slow waits used to put about two seconds in front of the first touch by
accident. `launchApp()` now rests for one on purpose, about 2½ minutes a run.

**D4. Only waits for something to appear change.** `waitForDisappearance`, `waitForLabel` and the waits on a
value keep XCTest's pace: 276 of them, under 5 minutes a run. They ask about something that is changing, and
an early look can be right for the wrong reason. A banner that hasn't come up yet is as absent as one that has
gone, and the test would pass without having seen it.

**D5. A thing that would come late still gets a second to come.** The suite has 90 checks that something is
absent or off, most of them straight after a wait that now returns at once. For nearly all of them that makes
no difference: the thing would be drawn with the screen or not at all. Thirteen are about something that would
arrive a moment later, like an alert, the Undo banner or a round of puzzles opening again. Those now read
`XCTAssertFalse(thing.waitForExistence(timeout: 1))`, which looks for the whole second where the old pace gave
one look at the end of it. They were found by reading, because no run would have: a check that looks too soon
passes.

**D6. The screenshot run keeps XCTest's pace.** `PocketShootUITests` compiles in `UITestCase.swift` but not the
new file. Its pictures want a screen that has settled.

## Alternatives

- **A new name at every call, with a lint rule against the old one.** It says what it is where it's used. But it
  changes 779 calls in 74 files, and every new test has to know about it.
- **Make every kind of wait look at once.** It would save up to 5 minutes more, at the price in D4.
- **Ask `.exists` and drop the waits.** Then nothing covers a slow runner.
- **Split the suite over several runners.** Tried in November and dropped. The repo may go private, where macOS
  minutes cost money, and some tests pass only because an earlier class left content behind.
- **Fewer tests.** An audit on 2026-12-17 read all 131 there were and found nothing worth deleting.

## Consequences

- **CI's full run lost 22 of its 94 minutes of tests.** The same 148 tests took 71.8 minutes on this branch
  (run 50861998610), against 93.8 with the old waits earlier the same day (run 50701187551), and every one
  passed first time in both. Launching the app took 14.2 of those minutes, against 12.8, and one launch took
  36.7 s. Everything else went from 81.0 minutes to 57.6. The estimate had been about half an hour
  (the 34.7 minutes above, less 2½ for D3), which counted every second before a first look as saved. For the
  two tests timed below, the same sum gave 20 s, and they lost 18 on average.
- **Compare the testing, not the job.** The whole `UI tests` job went from 103 minutes to 87, but the time
  before its first test went from 5.5 minutes to 10.8. That is CI's machines: the same build, about 1,244
  compile steps each time, took between 4.7 and 10.7 minutes across eight jobs on 2026-12-20 and 21.
- **A pull request's checks hardly change.** Its smoke is 14 tests and 5 of the job's 21 minutes. On this
  branch's own checks (run 50862044650) its tests took 4.6 minutes, against 5.2 that morning (run
  50748715519). Without the app's launches, one of which took 43.5 s, they went from 3.56 minutes to 2.36.
  The rest of the job is starting a simulator and building.
- **It holds up on a slow machine.** `StarterTrackUITests`, run from one build with the old and new waits
  taking turns on a Mac with eight processes keeping it busy: the new passed 3 rounds of 3, the old 2 of 3.
  On the same Mac without them, both passed every round, in 52–56 s with the old and 32–44 s with the new.
- **Some tests had leaned on the second.** With it gone five failed on the Mac, all the same way. They held a
  loop in the song player right after opening it, under the *Loading song* overlay, which is up for about half
  a second and takes every touch. Fourteen classes touch the player that early, in 19 places. They now ask
  `songPlayerIsReady(in:)`, which waits for the overlay to go. One more test taps *Remove copy* in a menu and
  then looks for the button that confirms it, which has the same name. It now waits for the menu to close.
- **It turned up a fault in the app.** In *Count the notes*, two views say that a run of the loop has started:
  the row for the pass playing now, on the sheet, and the screen behind it. SwiftUI doesn't promise which goes
  first. When the row did, the pass just counted was taken for the one playing, so it left the list and *Save*
  was off until the loop came round. It's rare, and it doesn't need a fast test: played again 16 times without
  the fix, it happened once, after a two-second rest. Fixed on this branch (`CountTheNotesModel.livePassID` is
  worked out, never stored), with a unit test for each order (`CountTheNotesLivePassTests`), because a UI test
  can't choose the order.
- **What one class leaves for the next can change.** The app doesn't save a song you add: SwiftData's autosave
  does, timed at about 12 s after the song opens. Two of the Export tests now finish before that, so the starter
  track they add may not be there for the classes after them. `ReferenceFilingUITests` had counted on finding a
  song, and now brings its own. The 12 s are a gap in the app too, since a crash in them loses the song. That is
  in the backlog, not fixed here.
- **CI may find others.** A test like that taps, waits for something that was there all along, and reads or
  touches it before the app is ready. It fails, so the run says so, or the retry report does. The fix is to
  wait for what the test needs (`waitForLabel`, `waitForDisappearance`, a wait on the value), never a sleep.
- **A new test has to choose how to check that something is absent** (D5), and nothing enforces it. The rule
  is in the comment on the wait itself.
- **What's left of the job is building and launching.** About 12 minutes go on the build and simulator before
  the first test, and the suite launches the app 150 times at about 5 seconds each.
