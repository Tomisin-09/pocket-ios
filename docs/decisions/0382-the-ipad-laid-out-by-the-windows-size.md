# ADR 0382 — The iPad: laid out by the window's size, built behind Debug

- **Status:** Proposed 2026-12-20. Tomisin raised the iPad on 12-20. After the mockup canvas (eight iPad
  boards, landscape first) the verdict was *"okay, I'm convinced."* Three calls followed the same day.
  Sync waits, and the backup is the way to a second device (D6): *"I think a restore is good enough at
  this point. i'm okay with restore bringing no song audio"*. The scope proposed in chat stands: *"That's
  fine"*. The song's tab beside the player is *"a cool feature, but not a priority"* (D4). Drafted on
  `pocket-561-ipad-adr`. Slice 1 (foundations) is built on `pocket-562-ipad-foundations`.
- **Date:** 2026-12-20
- **Amends:** ADR 0105 — **§2**: the flip can no longer opt out of multitasking. For an app built with
  the iOS 27 SDK, `UIRequiresFullScreen` no longer stops the window being resized. So the iPad build
  takes any window size and all four orientations (D1, D5). The root sidebar that **§4** listed as a
  candidate becomes the plan (D3). **§5** deferred sheet sizing and the root split, and both are now
  slices (D7). §1, §3 and the readable-width cap stand.
- **Amends:** ADR 0042 — on the iPad only. The window turns with the device there, so the orientation
  gate allows all four orientations on an iPad. The practice screen chooses its landscape layout from
  the window's size, not from `verticalSizeClass` (D2, D5). On the iPhone the policy stands, and so
  does 0226's lease.
- **Relates to:** ADR 0090, the root `.sheet(item:)`, which the sidebar keeps (D3). ADR 0181 and
  ADR 0188, the backup and its restore (D6). ADR 0255 and ADR 0294, the UI jobs that run beside the
  required check (D8). `docs/directions-2026-09.md` §2 and §3, option B and the iPad.
  `docs/backlog.md`, *iPhone Duo, iPad and sync*.
- **Slice 0:** ADR 0384, *Built with the iOS 27 SDK* (Proposed 2026-12-21, on
  `pocket-563-ios27-sdk`). It started after slice 1 had merged, and it merges after 1.7 is cut.
  CI stays on `macos-15` and iOS 18.5 (0384 D2), so D8's iPad job runs there too.

## Context

ADR 0105 (2026-07-22) kept Red Moon on the iPhone only, with `TARGETED_DEVICE_FAMILY: "1"`. It added
a readable-width cap ahead of time. It planned the flip to iPad as three steps: change the flag, set
`UIRequiresFullScreen = YES`, add iPad screenshots. `docs/directions-2026-09.md` chose a root sidebar
for the iPad (option B) and ranked the iPad in Tier 4, *not now*. Three things have changed since.

1. **The full-screen opt-out is gone.** Apple's TN3192 says `UIRequiresFullScreen` has been deprecated
   since iPadOS 26. From iPadOS 27 it no longer stops the window being resized, for an app built with
   the iOS 27 SDK. Every upload must be built with that SDK from April 2027. So an iPad Red Moon runs
   in a window the person can resize: beside another app, in Slide Over, or in a window of its own.
   Validation 90474, which 0105 avoided, requires all four orientations for that. Apple also says an
   orientation lock *"is not guaranteed"* to be honoured on iPad.
2. **The iPhone Duo's inner display needs the same work.** It is regular in both size classes and
   ignores the orientations an app supports (backlog, *iPhone Duo, iPad and sync*). Built with the
   iOS 27 SDK, the iPhone app fills most of it. So layouts that follow the window's size serve both
   devices, and the Duo needs no change to the device family.
3. **The mockup.** A [canvas](https://claude.ai/artifact/BPZkTyN5HysDbsTwZJhZkx) of eight boards at
   the 11-inch iPad's 1194 × 834 pt: Home, the Library, the song player in landscape and in portrait,
   Practice, a running exercise, the Journal and the Metronome. It is the reference for D3 and D4.
   A second [canvas](https://claude.ai/artifact/BaiWuCfY8RhHRPjYNU3anD), drawn from the code on
   `main` rather than from screenshots, has 29 boards: every sidebar destination, the main sheets,
   and Home at four window sizes. Its boards are marked as taken from the code or as proposals.

What the code uses today (checked 2026-12-20):

- **Size class:** one read outside previews. `WaveformPracticeView.isLandscape` tests
  `verticalSizeClass == .compact`, which an iPad never reports.
- **Orientation:** the orientation gate (0042, with 0226's lease). Its one caller is the practice
  screen.
- **Navigation:** no `NavigationSplitView`.
- **Width:** 29 `readableWidth()` call sites.
- **Sheets:** 157 `.sheet` and `.fullScreenCover` call sites, 41 `presentationDetents` and no
  `presentationSizing`.

One fact makes the order matter. Developers report that once an app ships with iPad support, App Store
Connect refuses an update that supports fewer devices. Turning the iPad on can't be undone.

## Decision

### D1 — The iPad build takes any window size, one window at a time

There is no `UIRequiresFullScreen`. On iPad the app supports all four orientations, through
`UISupportedInterfaceOrientations~ipad`, which the iPhone never reads. It supports every window size
iPadOS offers.

Only one Red Moon window can be open at a time. The app has one audio engine, one owner of Now Playing
(ADR 0303), one root sheet and one router for deep links. Two windows would mean two players sharing
all of them. The slice that turns the iPad on (slice 1) checks on the device that a second window
can't be opened. It sets `UIApplicationSupportsMultipleScenes` to NO in the Info.plist rather than
relying on a default. Allowing more than one window is not decided here.

### D2 — Layout follows the window's size, never the device or orientation

One pure function, Foundation-only and unit-tested, sits beside `PocketLayout`. It turns the window's
size into one of four layouts, and it is the only place the numbers live:

| Layout | When | What it means |
|---|---|---|
| **Short** | under about 500 pt tall | The phone's landscape layout where a screen has one (the practice screen), the phone layout elsewhere |
| **Phone** | under 700 pt wide | The iPhone app as it is today |
| **Wide column** | 700 to 999 pt wide | One column at the readable width, with the sidebar behind its button |
| **Sidebar** | 1000 pt wide or more | The sidebar beside the screen (D3) |

Height is checked first. 700 pt is 0105's readable-width cap. The numbers are starting values, to be
tuned on the device.

The tests pin them at widths of 375, 744, 756, 834, 1024, 1133, 1194 and 1376 pt. They also cover the
iPhone's own sizes in both orientations: 375 × 667, 402 × 874 and 440 × 956. **On an iPhone the
function gives today's answers:** portrait is Phone and landscape is Short, the same split
`verticalSizeClass` makes there. That is tested, not assumed.

Each screen picks its own columns from its own width, not the window's. For example, the player takes
two columns at 900 pt of its own width (D4), so it changes when the sidebar shows or hides.

Nothing reads `userInterfaceIdiom`, `verticalSizeClass` or the device's orientation to choose a layout.
The orientation gate (D5) is a policy about devices, not a layout, so it may read the idiom.

### D3 — At the widest layout the root becomes a sidebar (option B)

At **Sidebar**, the root is a `NavigationSplitView`. It lists Home first, then the sections of the Home
map, then Settings:

- *Practice*: Practice and Metronome
- *Your stuff*: Song library and Journal
- *Learn*: Toolkit and Puzzles

At **Wide column** the root is the same split view with the sidebar hidden behind its button, as iPad
apps do in portrait. At **Phone** and **Short** the root is today's `NavigationStack` Home, unchanged.
The phone never shows a collapsed sidebar.

The song player and a running exercise hide the sidebar when they open, to give them room. The sidebar
button brings it back.

Three things must keep working whichever root is showing, and slice 2 tests them:

- the root `.sheet(item:)` (ADR 0090);
- deep links and taps on notifications;
- *Jump back in*.

Resizing the window across 700 pt swaps the root, so the swap must keep the open screen. The player
must not fall back to Home.

### D4 — What each screen does with the room

As the mockup shows them:

- **The song player** takes two columns when its own width is 900 pt or more. Speed, the waveform, the
  overview and the transport are on the left; loops, markers and snags are on the right. Below that it
  stacks, as on the phone. The waveform is what widens. An 11-inch iPad in portrait (834 pt) stacks,
  as the mockup draws it: two columns there would leave the waveform about 410 pt beside a 360 pt list.
  In landscape, with the sidebar hidden, it has two. The number is tuned on the device.
- **The waveform keeps its proportions** (Tomisin, 2026-12-20: *"It looks more proportional in the
  earlier mock up than the latest one, could we ensure that it's proportional when built"*).
  - It is drawn as the phone draws it (`WaveformCanvas`): the calmer bar heights of ADR 0049, and bars
    grouped to the same spacing, so a wider waveform has more bars rather than wider gaps. The softer
    reflection, 60% of the bar, sits under the line.
  - Its height follows its width at about the first canvas's ratio, 262 pt for a 722 pt column, so about
    2.8 : 1. It stays between the phone's 140 pt and a cap the player's slice sets. It doesn't stretch to
    fill the column's spare height, as the phone's landscape waveform does; the spare height sits above
    the transport.
  - The second canvas draws it taller (340 pt at 754 pt) with mirrored bars, so it is not the reference
    for the waveform. The player's slice puts the rule in a pure, tested function, and renders the
    waveform at each width beside the first canvas.
- **The song's tab beside the player** is wanted, but not a priority (Tomisin). It is not decided here.
  The mockup's tab column shows the room it would take.
- **A running exercise and the routine player:** the step chart widens and the sidebar hides (D3).
- **The Metronome:** the tempo on the left; the band, the chord card and the automator on the right.
- **The Journal:** the timeline, with the practice log beside it at **Sidebar**.
- **The Library, Practice, Toolkit, Puzzles and Settings:** 0105's readable-width cap, with more
  columns in their grids.
- **Sheets:** the content-heavy ones take `.presentationSizing(.page)`. 0105 gave the chord picker, the
  automator and the routine picker as examples. The modifier needs iOS 18, and the app supports iOS 17,
  so it sits behind `#available`. The other sheets stay form sheets.

The person doesn't arrange the panels: no dragging the player's panels, no choosing what sits where.
Each size has a fixed layout. If arranging is asked for later, the cheapest version is a panel the
person can show or hide, which the app remembers. That would be its own decision.

### D5 — Orientation on the iPad

On iPad the window turns with the device, in all four orientations. The orientation gate (0042) and
its lease apply to the iPhone only, and on an iPad they allow all four. The practice screen takes its
landscape layout at D2's **Short**, not from `verticalSizeClass`. On the iPhone that gives the same
answer as today.

### D6 — A second device gets its library from the backup, not from sync

Tomisin's call: sync waits, and the backup is the way to a second device. A restore (0188) merges, and
it skips any record the device already has (0188 D6). It brings no song audio, so each song needs
relinking (0188 S3). So each device is a separate workstation:

- Each has its own journal, minutes, streaks and week.
- A record changed on both devices is not reconciled. A restore adds what the device doesn't have and
  leaves alone what it does.
- Pro is bought per Apple ID, so it should carry over to the iPad. The switch-on (D9) checks that with
  a sandbox account.

CloudKit sync is not decided here. The case weighed on 2026-11-28 in `docs/backlog.md` still holds.
*Alternatives considered* explains why sync is not much cheaper done first. The manual describes the
two-workstation setup at the switch-on.

### D7 — Built behind Debug, one slice at a time

Debug sets `TARGETED_DEVICE_FAMILY: "1,2"` for the app and the share extension, and for the test
targets (D8). Release keeps `"1"` until D9. The iPad build runs on the simulator and on Tomisin's iPad
Pro 11-inch (2nd generation, A12Z, which iPadOS 27 supports). TestFlight and the App Store keep
getting the iPhone app.

The layouts themselves are in every build. The one iPhone that reaches them is the Duo's inner display,
once the app is built with the iOS 27 SDK. That is the Duo's share of the work, so every slice has to
stand on its own. A screen not yet done keeps 0105's width cap, as it does now.

Each slice gets its own `pocket-5xx` branch and pull request:

0. **The iOS 27 SDK move.** It is owed by April 2027 whatever happens here. It goes on its own branch
   and never inside a release cut. It goes first if possible, so the iPad is judged on the SDK it will
   ship with: TN3192 describes how that SDK behaves.
1. **Foundations.** D2's function and its tests, the Debug device family and the iPad's four
   orientations. Also the gate on the iPhone only (D5), and the practice screen reading the function.
   The iPhone sees no change.
2. **The sidebar root** (D3). This is the riskiest slice, and it brings the iPad smoke tests (D8).
3. **The song player.**
4. **A running exercise and the routine player.**
5. **The Metronome**, then **the Journal**.
6. **The Library, Practice, Toolkit, Puzzles and Settings.**
7. **Sheets** (`presentationSizing`).

Every slice brings wide previews (0105 §3) and renders at D2's test widths. Each is also checked on the
iPad, in portrait and in a resized window. A green build doesn't prove a layout.

### D8 — CI: the required check is unchanged, and the iPad gets its own smoke tests

- **The required check**, `Lint · Build · Test`, stays on the iPhone simulator and runs `PocketLogic`.
  D2's function is pure, so its tests run there.
- **A new job, `iPad smoke`**, runs on pull requests. It is not required, like `UI smoke` (ADR 0255,
  ADR 0294). It boots an iPad Pro 11-inch simulator through `scripts/ci-simulator.sh` and runs a new
  test plan, `PocketiPad`, of about five UI tests:
  - each sidebar destination opens;
  - the player shows two columns in landscape and stacks in portrait;
  - a sheet saves;
  - an exercise runs.

  The job arrives with slice 2.
- **The phone's UI suite stays on the iPhone.** It walks the phone's Home, which the iPad's
  **Sidebar** layout doesn't show. The iPad's tests grow in their own plan.
- **The toolchain:** the SDK move needs a runner whose Xcode has the iOS 27 SDK. That image may not
  still carry the iOS 18 runtime CI deliberately tests on; the SDK move settles that.
- Docs-only pushes still skip the build (`scripts/docs-only.sh`), and `ci.yml` still has no
  `paths-ignore` (ADR 0133).
- The cost is one more macOS job per pull request, from slice 2.

### D9 — Switching it on needs its own go

Release takes `"1,2"` for the app and the share extension only on Tomisin's word, recorded as an
amendment to this ADR. The step can't be undone. The change that switches it on also carries:

- iPad screenshots at 13 inches. The shoot harness (`scripts/shoot-manual.sh`) and
  `scripts/appstore-frames.swift` both need to handle the iPad.
- The manual: its paths, such as *Home ▸ Practice*, gain the sidebar's paths, and it explains that two
  devices are two separate workstations (D6).
- `/ready-to-ship` and `scripts/main-ui-green.sh` read the iPad job, which then runs on `main` too. An
  iPhone pass never counts as an iPad pass.
- A pull request on the `site` branch, if the site says *iPhone*.
- The App Review submission, with the iPad screenshots.

## Alternatives considered

- **Sync first, then the iPad.** Tomisin asked whether CloudKit would be cheaper first. It would not,
  by much:
  - The two touch different layers: the iPad's work is views, sync's is the store.
  - The order changes little. If people build a library on two devices before sync arrives, their own
    records will need merging. But each install already seeds its own built-in exercises and routines,
    so removing duplicates when merging is owed whenever sync comes.
  - The models have no unique attributes (checked 2026-12-20), which is CloudKit's hardest rule. Its
    other rules, that every attribute is defaulted or optional and every relationship optional, have
    not been checked.
  - Sync's costs are permanent. A production CloudKit schema can only grow, and songs, takes and
    references live outside SwiftData (ADR 0148).

  Not decided here.
- **Keep `UIRequiresFullScreen` (0105 §2).** It stops working with the iOS 27 SDK.
- **Lay out by size class.** Regular covers every full-screen iPad width from 744 to 1376 pt in both
  orientations. It can't tell a mini in portrait from a 13-inch in landscape. The bands make the
  distinctions size class can't.
- **Lay out by device (`userInterfaceIdiom`).** That gives the wrong layout in Slide Over, Split View, a
  resized window, and on the Duo's inner display.
- **A split view at every width.** At phone width it collapses to its sidebar list, which would replace
  the phone's Home. The phone keeps its Home.
- **More than one window.** Not now (D1).
- **Panels the person arranges.** Not now (D4).
- **Turn the iPad on in Release straight away.** Rejected: an update can't take iPad support away
  again, and half the screens would ship stretched.
- **The Duo first, the iPad later.** It is the same work: the layouts serve both, and the Duo needs
  only the SDK move. Building the iPad behind Debug lets the work be seen and tested on the device at
  hand, an iPad Pro.

## Consequences

- Nothing changes for iPhone users through slices 1 to 7. D2 gives today's answers at iPhone sizes, and
  its tests pin that. The Duo's inner display gets each finished screen once the SDK move has shipped.
- The iPad build exists from slice 1, in Debug, on the simulator and Tomisin's iPad. It never reaches
  TestFlight or the App Store before D9.
- From slice 2, CI runs one more macOS job on each pull request, and it is not required. The required
  check doesn't change.
- Two devices are two separate workstations. The manual explains this at D9.
- This change writes the back edges in 0105 (§2 no longer holds; §4 and §5 are scheduled) and in 0042
  (the iPad). `docs/directions-2026-09.md` §3, whose item 4 still says *`UIRequiresFullScreen`*, and
  `docs/backlog.md` (*iPhone Duo, iPad and sync*) now point here.
- Still open, and not decided here: sync, more than one window, the tab beside the player, and panels
  the person arranges.
- Questions the second canvas raised, for the slice that builds each screen:
  - **The Metronome as a sidebar destination** (slice 5). On the phone it is a full-screen cover, and
    closing it ends the session. As a sidebar row it has no Back, and picking another row would remove
    it and stop the click. Whether it keeps playing is that slice's decision.
  - **The toolbar at Wide column** (slice 2), where the sidebar is hidden. The canvas proposes the
    sidebar button and *Add a song*, with Settings in the sidebar.
  - **The band's Ramp tile at Sidebar width** (slice 5). With the automator on the right (D4), the tile
    that opens it as a sheet repeats it.
